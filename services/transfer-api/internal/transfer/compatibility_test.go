package transfer

import (
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

func TestParseFilterAcceptsFlutterQueryAliases(t *testing.T) {
	gin.SetMode(gin.TestMode)
	branchID := uuid.New()
	ctx, _ := gin.CreateTestContext(httptest.NewRecorder())
	ctx.Request = httptest.NewRequest("GET", "/transfers?branchId="+branchID.String()+"&search=flour&status=received", nil)

	filter, err := parseFilter(ctx)
	if err != nil {
		t.Fatalf("parseFilter() error = %v", err)
	}
	if filter.BranchID == nil || *filter.BranchID != branchID {
		t.Fatalf("BranchID = %v, want %s", filter.BranchID, branchID)
	}
	if filter.Search != "flour" || filter.Status != StatusReceived {
		t.Fatalf("filter = %+v, want search and received status", filter)
	}
}

func TestCompatReviewMapsApprovedQuantityAndNote(t *testing.T) {
	transferID := uuid.New()
	approved := true
	approve, reject, isApprove, err := compatReviewRequestToDomain(transferID, compatReviewRequest{
		Approved: &approved,
		Decision: "approved",
		Notes:    "approved by source branch",
		ApprovedQuantities: map[string]float64{
			transferID.String(): 4.5,
		},
	})
	if err != nil {
		t.Fatalf("compatReviewRequestToDomain() error = %v", err)
	}
	if !isApprove || approve.ApprovedQuantity == nil || *approve.ApprovedQuantity != 4.5 || approve.Note != "approved by source branch" {
		t.Fatalf("approve = %+v, isApprove = %t", approve, isApprove)
	}
	if reject.Reason != "" {
		t.Fatalf("unexpected reject request: %+v", reject)
	}
}

func TestCompatReviewRequiresExplicitRejectionReason(t *testing.T) {
	transferID := uuid.New()
	approved := false
	_, _, _, err := compatReviewRequestToDomain(transferID, compatReviewRequest{
		Approved: &approved,
		Decision: "rejected",
	})
	if err != ErrReasonRequired {
		t.Fatalf("error = %v, want %v", err, ErrReasonRequired)
	}
}

func TestCompatReviewRejectsConflictingDecisionAndApproval(t *testing.T) {
	transferID := uuid.New()
	approved := true
	_, _, _, err := compatReviewRequestToDomain(transferID, compatReviewRequest{
		Approved: &approved,
		Decision: "rejected",
		Notes:    "reason",
	})
	if err == nil {
		t.Fatal("expected conflicting decision to be rejected")
	}
}

func TestTransferCompatibilityRoutesAreRegisteredBeforeIDRoute(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	NewHandler(nil).Register(router.Group("/api/v1"))

	want := map[string]bool{
		"GET /api/v1/transfers/metrics":     false,
		"GET /api/v1/transfers/history":     false,
		"GET /api/v1/transfers/branches":    false,
		"GET /api/v1/transfers/items":       false,
		"POST /api/v1/transfers/:id/review": false,
	}
	for _, route := range router.Routes() {
		key := route.Method + " " + route.Path
		if _, exists := want[key]; exists {
			want[key] = true
		}
	}
	for route, registered := range want {
		if !registered {
			t.Errorf("compatibility route %q was not registered", route)
		}
	}
}
