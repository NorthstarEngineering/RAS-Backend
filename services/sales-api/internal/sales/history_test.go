package sales

import (
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
)

func TestOptionalUUIDUsesNullForMissingFilter(t *testing.T) {
	if got := optionalUUID(""); got != nil {
		t.Fatalf("optionalUUID(empty) = %#v, want nil", got)
	}
	const id = "11111111-1111-4111-8111-111111111111"
	if got := optionalUUID(id); got != id {
		t.Fatalf("optionalUUID(id) = %#v, want %q", got, id)
	}
}

func TestParseHistoryFilterAppliesBranchManagerScopeAndDefaults(t *testing.T) {
	gin.SetMode(gin.TestMode)
	request := httptest.NewRequest("GET", "/sales?shift_id=11111111-1111-4111-8111-111111111111", nil)
	ctx, _ := gin.CreateTestContext(httptest.NewRecorder())
	ctx.Request = request
	ctx.Set(CtxUserRole, "BRANCH_MANAGER")
	ctx.Set(CtxBranchID, "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa")

	filter, ok := NewHandler(nil).parseHistoryFilter(ctx, false)
	if !ok {
		t.Fatal("parseHistoryFilter() rejected valid branch-manager query")
	}
	if filter.BranchID != "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa" || filter.Page != 1 || filter.PageSize != 25 || filter.ShiftID == "" {
		t.Fatalf("filter = %+v, want branch scope and default pagination", filter)
	}
}

func TestParseHistoryFilterRejectsCrossBranchAndUntrustedRole(t *testing.T) {
	gin.SetMode(gin.TestMode)
	for _, tc := range []struct {
		name, role, branch, query string
	}{
		{name: "cross branch", role: "BRANCH_MANAGER", branch: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa", query: "?branch_id=bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb"},
		{name: "unsupported role", role: "SUPPLY_MANAGER", branch: "", query: ""},
	} {
		t.Run(tc.name, func(t *testing.T) {
			ctx, _ := gin.CreateTestContext(httptest.NewRecorder())
			ctx.Request = httptest.NewRequest("GET", "/sales"+tc.query, nil)
			ctx.Set(CtxUserRole, tc.role)
			ctx.Set(CtxBranchID, tc.branch)
			if _, ok := NewHandler(nil).parseHistoryFilter(ctx, false); ok {
				t.Fatal("parseHistoryFilter() accepted unauthorized query")
			}
		})
	}
}

func TestParseHistoryFilterRejectsInvalidPagination(t *testing.T) {
	gin.SetMode(gin.TestMode)
	ctx, _ := gin.CreateTestContext(httptest.NewRecorder())
	ctx.Request = httptest.NewRequest("GET", "/sales?page_size=101", nil)
	ctx.Set(CtxUserRole, "CEO")
	if _, ok := NewHandler(nil).parseHistoryFilter(ctx, false); ok {
		t.Fatal("parseHistoryFilter() accepted a page size above the maximum")
	}
}
