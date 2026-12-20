package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/aws/aws-sdk-go-v2/aws"
	awsconfig "github.com/aws/aws-sdk-go-v2/config"
	"github.com/aws/aws-sdk-go-v2/service/sagemakerruntime"
	"github.com/gin-gonic/gin"
	"github.com/jmoiron/sqlx"
)

type sageMakerInvoker interface {
	InvokeEndpoint(ctx context.Context, params *sagemakerruntime.InvokeEndpointInput, optFns ...func(*sagemakerruntime.Options)) (*sagemakerruntime.InvokeEndpointOutput, error)
}

type aiInferenceClient struct {
	baseURL         string
	client          *http.Client
	sagemaker       sageMakerInvoker
	endpointByRoute map[string]string
}

func firstNonEmpty(values ...string) string {
	for _, v := range values {
		if trimmed := strings.TrimSpace(v); trimmed != "" {
			return trimmed
		}
	}
	return ""
}

func newAIInferenceClient() (*aiInferenceClient, error) {
	defaultEndpoint := strings.TrimSpace(getEnv("SAGEMAKER_ENDPOINT_NAME", ""))
	endpointByRoute := map[string]string{
		"/v1/forecast/sales":             firstNonEmpty(getEnv("SAGEMAKER_SALES_ENDPOINT", ""), defaultEndpoint),
		"/v1/forecast/ingredient-demand": firstNonEmpty(getEnv("SAGEMAKER_INGREDIENT_ENDPOINT", ""), defaultEndpoint),
		"/v1/forecast/ingredients":       firstNonEmpty(getEnv("SAGEMAKER_INGREDIENT_ENDPOINT", ""), getEnv("SAGEMAKER_WASTE_ENDPOINT", ""), defaultEndpoint),
		"/v1/anomalies/staffing":         firstNonEmpty(getEnv("SAGEMAKER_STAFFING_ENDPOINT", ""), defaultEndpoint),
	}

	var smClient sageMakerInvoker
	hasEndpoint := defaultEndpoint != ""
	for _, ep := range endpointByRoute {
		if ep != "" {
			hasEndpoint = true
			break
		}
	}
	if hasEndpoint {
		region := firstNonEmpty(getEnv("AWS_REGION", ""), "eu-west-3")
		if cfg, err := awsconfig.LoadDefaultConfig(context.Background(), awsconfig.WithRegion(region)); err == nil {
			smClient = sagemakerruntime.NewFromConfig(cfg)
		}
	}

	base := strings.TrimRight(strings.TrimSpace(getEnv("AI_INFERENCE_BASE_URL", "")), "/")
	if base == "" && smClient == nil {
		return nil, errors.New("AI inference service is not configured")
	}
	if base != "" {
		parsed, err := url.Parse(base)
		if err != nil || parsed.Scheme == "" || parsed.Host == "" {
			return nil, errors.New("AI inference service URL is invalid")
		}
	}
	return &aiInferenceClient{
		baseURL:         base,
		client:          &http.Client{Timeout: 20 * time.Second},
		sagemaker:       smClient,
		endpointByRoute: endpointByRoute,
	}, nil
}

func (c *aiInferenceClient) post(ctx context.Context, path string, payload any) (map[string]any, int, error) {
	if endpoint := c.endpointByRoute[path]; endpoint != "" && c.sagemaker != nil {
		envelope, err := json.Marshal(map[string]any{
			"route":   path,
			"payload": payload,
		})
		if err != nil {
			return nil, 0, err
		}
		callCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
		defer cancel()
		out, err := c.sagemaker.InvokeEndpoint(callCtx, &sagemakerruntime.InvokeEndpointInput{
			EndpointName: aws.String(endpoint),
			ContentType:  aws.String("application/json"),
			Accept:       aws.String("application/json"),
			Body:         envelope,
		})
		if err != nil {
			return nil, http.StatusServiceUnavailable, err
		}
		var result map[string]any
		if err := json.Unmarshal(out.Body, &result); err != nil {
			return nil, http.StatusServiceUnavailable, err
		}
		return result, http.StatusOK, nil
	}
	body, err := json.Marshal(payload)
	if err != nil { return nil, 0, err }
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.baseURL+path, bytes.NewReader(body))
	if err != nil { return nil, 0, err }
	req.Header.Set("Content-Type", "application/json")
	resp, err := c.client.Do(req)
	if err != nil { return nil, 0, err }
	defer resp.Body.Close()
	raw, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil { return nil, resp.StatusCode, err }
	var result map[string]any
	if err := json.Unmarshal(raw, &result); err != nil {
		return nil, resp.StatusCode, fmt.Errorf("inference service returned invalid JSON")
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return result, resp.StatusCode, fmt.Errorf("inference service returned HTTP %d", resp.StatusCode)
	}
	return result, resp.StatusCode, nil
}

func registerAIPredictionRoutes(api *gin.RouterGroup, db *sqlx.DB) {
	api.GET("/ai/sales-forecast", func(c *gin.Context) {
		branch, ok := aiAuthorizedBranch(c, "BRANCH_MANAGER")
		if !ok { return }
		horizon, ok := aiHorizon(c)
		if !ok { return }
		rows := []struct { Date string `db:"date"`; Revenue float64 `db:"daily_revenue"` }{}
		query := `SELECT created_at::date::text AS date, SUM(net_amount)::float8 AS daily_revenue
			FROM sales WHERE ($1 = '' OR branch_id::text = $1)
			GROUP BY created_at::date ORDER BY created_at::date DESC LIMIT 730`
		if err := db.SelectContext(c.Request.Context(), &rows, query, branch); err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error":"could not load sales history"}); return
		}
		if len(rows) < 30 {
			c.JSON(http.StatusUnprocessableEntity, gin.H{"error":"insufficient_history","message":"Sales forecasting requires at least 30 daily observations."}); return
		}
		reverseAI(rows)
		client, err := newAIInferenceClient()
		if err != nil { c.JSON(http.StatusServiceUnavailable, gin.H{"error":"ai_unavailable","message":err.Error()}); return }
		history := make([]map[string]any, 0, len(rows))
		for _, row := range rows { history = append(history, map[string]any{"date":row.Date,"daily_revenue":row.Revenue}) }
		result, status, err := client.post(c.Request.Context(), "/v1/forecast/sales", map[string]any{"history":history,"horizon_days":horizon})
		if err != nil { aiInferenceError(c,status,err); return }
		forecast, _ := result["forecast"].([]any)
		points := make([]gin.H,0,len(forecast)); total := 0.0
		for _, item := range forecast {
			p, _ := item.(map[string]any); predicted := aiFloat(p["predicted_revenue"]); total += predicted
			points = append(points,gin.H{"date":p["date"],"actual":nil,"predicted":predicted})
		}
		c.JSON(http.StatusOK,gin.H{"horizon_days":horizon,"points":points,"total_predicted_revenue":total,"average_daily_predicted":total/float64(maxInt(horizon,1)),"total_actual_revenue":nil,"is_sample_data":true,"data_source":"public_sample_dataset","branch_id":branch})
	})

	api.GET("/ai/ingredient-demand", func(c *gin.Context) {
		branch, ok := aiAuthorizedBranch(c, "BRANCH_MANAGER","SUPPLY_MANAGER")
		if !ok { return }
		horizon, ok := aiHorizon(c); if !ok { return }
		ingredientID := strings.TrimSpace(c.Query("ingredient_id"))
		rows := []struct { Date string `db:"date"`; ID string `db:"ingredient_id"`; Name string `db:"ingredient_name"`; Unit string `db:"unit"`; Used float64 `db:"units_used"` }{}
		query := `SELECT s.created_at::date::text AS date, g.id::text AS ingredient_id, g.name AS ingredient_name, g.unit,
			SUM(si.quantity * rc.quantity)::float8 AS units_used
			FROM sales s JOIN sale_items si ON si.sale_id=s.id
			JOIN recipe_components rc ON rc.menu_item_id=si.menu_item_id
			JOIN goods g ON g.id=rc.good_id
			WHERE ($1='' OR s.branch_id::text=$1) AND ($2='' OR g.id::text=$2)
			GROUP BY s.created_at::date,g.id,g.name,g.unit ORDER BY s.created_at::date
			LIMIT 20000`
		if err:=db.SelectContext(c.Request.Context(),&rows,query,branch,ingredientID); err!=nil {
			c.JSON(http.StatusInternalServerError,gin.H{"error":"could not load ingredient usage history"}); return
		}
		counts:=map[string]int{}; for _,r:=range rows { counts[r.ID]++ }
		if len(rows)==0 { c.JSON(http.StatusUnprocessableEntity,gin.H{"error":"insufficient_history","message":"No ingredient usage history is available."}); return }
		for id,n:=range counts { if n<30 { c.JSON(http.StatusUnprocessableEntity,gin.H{"error":"insufficient_history","message":"At least 30 daily usage observations are required for every selected ingredient.","ingredient_id":id}); return } }
		client,err:=newAIInferenceClient(); if err!=nil { c.JSON(http.StatusServiceUnavailable,gin.H{"error":"ai_unavailable","message":err.Error()}); return }
		history:=make([]map[string]any,0,len(rows)); for _,r:=range rows { history=append(history,map[string]any{"date":r.Date,"ingredient":r.Name,"units_used":r.Used}) }
		result,status,err:=client.post(c.Request.Context(),"/v1/forecast/ingredient-demand",map[string]any{"history":history,"horizon_days":horizon})
		if err!=nil { aiInferenceError(c,status,err); return }
		raw,_:=result["forecast"].([]any); grouped:=map[string]gin.H{}; totals:=map[string]float64{}
		metadata:=map[string]struct{ID,Name,Unit string}{}
		for _,r:=range rows { metadata[r.Name]=struct{ID,Name,Unit string}{r.ID,r.Name,r.Unit} }
		for _,item:=range raw { p,_:=item.(map[string]any); name,_:=p["ingredient"].(string); m,exists:=metadata[name]; if !exists {continue}; v:=aiFloat(p["predicted_units_used"]); totals[m.ID]+=v; grouped[m.ID]=gin.H{"ingredient_id":m.ID,"ingredient_name":m.Name,"unit":m.Unit,"predicted_quantity":totals[m.ID],"historical_quantity":0,"series":[]any{}} }
		items:=make([]gin.H,0,len(grouped)); for _,v:=range grouped {items=append(items,v)}
		c.JSON(http.StatusOK,gin.H{"horizon_days":horizon,"items":items,"is_sample_data":true,"data_source":"public_sample_dataset","branch_id":branch})
	})

	api.GET("/ai/inventory-waste", func(c *gin.Context) {
		if _,ok:=aiAuthorizedBranch(c,"BRANCH_MANAGER","SUPPLY_MANAGER"); !ok { return }
		c.JSON(http.StatusServiceUnavailable,gin.H{"error":"ai_unavailable","message":"Waste forecasting is disabled until genuine, reason-coded waste history is available. Inventory OUT movements are not treated as waste."})
	})

	api.GET("/ai/staffing-anomalies", func(c *gin.Context) {
		branch,ok:=aiAuthorizedBranch(c,"BRANCH_MANAGER"); if !ok {return}
		rows:=[]struct{ EmployeeID string `db:"employee_id"`; EmployeeName string `db:"employee_name"`; BranchName string `db:"branch_name"`; Date string `db:"work_date"`; Hours float64 `db:"hours_worked"` }{}
		query:=`SELECT e.id::text employee_id,e.name employee_name,b.name branch_name,a.work_date::text work_date,
			EXTRACT(EPOCH FROM (a.check_out_at-a.check_in_at))/3600.0 AS hours_worked
			FROM attendance_records a JOIN employees e ON e.id=a.employee_id JOIN branches b ON b.id=a.branch_id
			WHERE a.status='closed' AND a.check_out_at IS NOT NULL AND ($1='' OR a.branch_id::text=$1)
			ORDER BY e.id,a.work_date ASC LIMIT 5000`
		if err:=db.SelectContext(c.Request.Context(),&rows,query,branch); err!=nil {c.JSON(http.StatusInternalServerError,gin.H{"error":"could not load closed attendance history"});return}
		history:=map[string][]float64{}
		client,err:=newAIInferenceClient(); if err!=nil {c.JSON(http.StatusServiceUnavailable,gin.H{"error":"ai_unavailable","message":err.Error()});return}
		items:=make([]gin.H,0)
		for _,r:=range rows {
			prior:=history[r.EmployeeID]
			if len(prior)>=2 {
				result,status,err:=client.post(c.Request.Context(),"/v1/anomalies/staffing",map[string]any{"employee_id":r.EmployeeID,"date":r.Date,"hours_worked":r.Hours,"historical_hours":prior})
				if err!=nil {aiInferenceError(c,status,err);return}
				score:=aiFloat(result["anomaly_score"])
				items=append(items,gin.H{"employee_id":r.EmployeeID,"employee_name":r.EmployeeName,"date":r.Date,"recorded_hours":r.Hours,"expected_hours":medianAI(prior),"anomaly_score":score,"reason":"Statistical deviation in recorded hours; not evidence of misconduct.","branch_name":r.BranchName})
			}
			history[r.EmployeeID]=append(prior,r.Hours)
		}
		c.JSON(http.StatusOK,gin.H{"items":items,"is_sample_data":true,"data_source":"public_sample_dataset","branch_id":branch})
	})
}

func aiAuthorizedBranch(c *gin.Context, allowed ...string) (string,bool) {
	role:=c.GetString("user_role"); permitted:=role=="CEO"
	for _,r:=range allowed {if role==r {permitted=true}}
	if !permitted {c.JSON(http.StatusForbidden,gin.H{"error":"role is not allowed to access AI analytics"});return "",false}
	if role=="BRANCH_MANAGER" {
		branch:=c.GetString("branch_id"); if branch=="" {c.JSON(http.StatusForbidden,gin.H{"error":"branch assignment is required"});return "",false}; return branch,true
	}
	return strings.TrimSpace(c.Query("branch_id")),true
}
func aiHorizon(c *gin.Context)(int,bool){ n:=7; if raw:=c.Query("horizon_days");raw!="" {v,e:=strconv.Atoi(raw);if e!=nil||v<1||v>30 {c.JSON(http.StatusBadRequest,gin.H{"error":"horizon_days must be between 1 and 30"});return 0,false};n=v };return n,true }
func aiInferenceError(c *gin.Context,status int,err error){ if status==422 {c.JSON(http.StatusUnprocessableEntity,gin.H{"error":"insufficient_history","message":err.Error()});return}; c.JSON(http.StatusServiceUnavailable,gin.H{"error":"ai_unavailable","message":"AI inference service is unavailable"}) }
func aiFloat(v any)float64{n,_:=v.(float64);return n}
func reverseAI[T any](v []T){for i,j:=0,len(v)-1;i<j;i,j=i+1,j-1{v[i],v[j]=v[j],v[i]}}
func medianAI(v []float64)float64{if len(v)==0{return 0};x:=append([]float64(nil),v...);for i:=1;i<len(x);i++{for j:=i;j>0&&x[j]<x[j-1];j--{x[j],x[j-1]=x[j-1],x[j]}};m:=len(x)/2;if len(x)%2==1{return x[m]};return (x[m-1]+x[m])/2}
func maxInt(a,b int)int{if a>b{return a};return b}

var _ context.Context
