package attendance

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

const (
	historyBranchA  = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
	historyBranchB  = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb"
	historyRecordID = "11111111-1111-4111-8111-111111111111"
	historyDedID    = "22222222-2222-4222-8222-222222222222"
)

func TestListAttendanceHistoryAppliesBranchScopeAndIncludesDeduction(t *testing.T) {
	workDate := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	repo := &attendanceQARepo{
		historyRecords:    []AttendanceRecord{{ID: historyRecordID, BranchID: historyBranchA, WorkDate: workDate, CheckInAt: workDate.Add(8 * time.Hour), Status: StatusClosed, Source: SourceManual}},
		historyTotal:      4,
		historyDeductions: map[string]*Deduction{historyRecordID: {ID: historyDedID, AttendanceID: historyRecordID, BranchID: historyBranchA, WorkDate: workDate, OriginalAmount: 12, Source: "automatic", CreatedAt: workDate}},
	}
	svc := NewService(nil, repo, NewMockEmployeeReader(), NewMockBranchReader())
	result, err := svc.ListAttendanceHistory(context.Background(), AttendanceHistoryInput{
		Filter: AttendanceHistoryFilter{Page: 2, PageSize: 10}, ActorRole: "BRANCH_MANAGER", ActorBranchID: historyBranchA,
	})
	if err != nil {
		t.Fatalf("ListAttendanceHistory() error = %v", err)
	}
	if repo.historyFilter.BranchID != historyBranchA || result.Total != 4 || result.Page != 2 || result.PageSize != 10 {
		t.Fatalf("scope/pagination = filter %+v response %+v", repo.historyFilter, result)
	}
	if len(result.Records) != 1 || result.Records[0].Deduction == nil || result.Records[0].Deduction.ID != historyDedID {
		t.Fatalf("records = %+v, expected associated deduction", result.Records)
	}
}

func TestListAttendanceHistoryRejectsCrossBranchBeforeRepositoryRead(t *testing.T) {
	repo := &attendanceQARepo{}
	svc := NewService(nil, repo, NewMockEmployeeReader(), NewMockBranchReader())
	_, err := svc.ListAttendanceHistory(context.Background(), AttendanceHistoryInput{
		Filter: AttendanceHistoryFilter{BranchID: historyBranchB, Page: 1, PageSize: 25}, ActorRole: "BRANCH_MANAGER", ActorBranchID: historyBranchA,
	})
	if !errors.Is(err, ErrUnauthorizedBranch) || repo.historyReads != 0 {
		t.Fatalf("error=%v repository reads=%d, want branch denial before read", err, repo.historyReads)
	}
}

func TestAttendanceHistoryHandlerValidatesQueryAndReturnsPaginatedContract(t *testing.T) {
	gin.SetMode(gin.TestMode)
	repo := &attendanceQARepo{
		historyRecords: []AttendanceRecord{{ID: historyRecordID, BranchID: historyBranchA, WorkDate: time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC), CheckInAt: time.Date(2026, 12, 1, 8, 0, 0, 0, time.UTC), Status: StatusOpen, Source: SourceManual}},
		historyTotal:   1,
	}
	router := gin.New()
	router.Use(func(c *gin.Context) {
		c.Set(CtxUserRole, "BRANCH_MANAGER")
		c.Set(CtxBranchID, historyBranchA)
		c.Next()
	})
	NewHandler(newAttendanceQAService(repo, &attendanceQAEmployee{}, &attendanceQABranch{}, time.Now())).RegisterRoutes(router.Group("/api/v1"))

	bad := httptest.NewRecorder()
	router.ServeHTTP(bad, httptest.NewRequest(http.MethodGet, "/api/v1/attendance/history?page_size=101", nil))
	if bad.Code != http.StatusBadRequest {
		t.Fatalf("invalid page_size status=%d body=%s", bad.Code, bad.Body.String())
	}

	denied := httptest.NewRecorder()
	router.ServeHTTP(denied, httptest.NewRequest(http.MethodGet, "/api/v1/attendance/history?branch_id="+historyBranchB, nil))
	if denied.Code != http.StatusForbidden || repo.historyReads != 0 {
		t.Fatalf("cross-branch status=%d reads=%d body=%s", denied.Code, repo.historyReads, denied.Body.String())
	}

	response := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/api/v1/attendance/history?from_date=2026-12-01&to_date=2026-12-31&status=open", nil)
	router.ServeHTTP(response, req)
	if response.Code != http.StatusOK || !strings.Contains(response.Body.String(), `"records"`) || !strings.Contains(response.Body.String(), `"total":1`) || !strings.Contains(response.Body.String(), historyRecordID) {
		t.Fatalf("history response status=%d body=%s", response.Code, response.Body.String())
	}
}
