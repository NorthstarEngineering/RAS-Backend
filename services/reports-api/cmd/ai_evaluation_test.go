package main

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestModelEvaluationEndpointReturnsExperimentalSampleMetrics(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	api := router.Group("/api/v1")
	registerAIRoutes(api)

	request := httptest.NewRequest(http.MethodGet, "/api/v1/ai/model-evaluation", nil)
	response := httptest.NewRecorder()
	router.ServeHTTP(response, request)

	if response.Code != http.StatusOK {
		t.Fatalf("expected status %d, got %d", http.StatusOK, response.Code)
	}
	body := response.Body.String()
	for _, expected := range []string{
		"overall_status",
		"Sales Forecasting",
		"Ingredient Demand",
		"Inventory Waste",
		"Staffing Anomaly Detection",
		"Public Sushi Data Analytics sample dataset",
		"Not approved for operational recommendations.",
	} {
		if !contains(body, expected) {
			t.Errorf("response is missing %q", expected)
		}
	}
}

func contains(value, fragment string) bool {
	return len(value) >= len(fragment) && index(value, fragment) >= 0
}

func index(value, fragment string) int {
	for i := 0; i+len(fragment) <= len(value); i++ {
		if value[i:i+len(fragment)] == fragment {
			return i
		}
	}
	return -1
}
