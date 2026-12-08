package inventory

import (
	"encoding/json"
	"net/http"
	"testing"
	"time"
)

func TestFlutterSupplyListRouteFiltersAndReturnsFlutterFields(t *testing.T) {
	request := &SupplyRequest{
		ID: "request-1", BranchID: supplyRequestQABranchID, BranchName: "Downtown",
		Status: "SHIPPED", CreatedAt: time.Date(2026, 12, 7, 8, 0, 0, 0, time.UTC),
		Items: []*SupplyRequestItem{{ID: supplyRequestQAItemID, GoodID: supplyRequestQAGoodID, GoodName: "Beans", Unit: "kg", UnitCost: 2.5, RequestedQty: 5}},
	}
	repo := &supplyRequestQARepositoryStub{requests: []*SupplyRequest{
		request,
		{ID: "request-2", BranchID: supplyRequestQABranchID, Status: "PENDING"},
	}}
	res := supplyRequestQARequest(
		supplyRequestQARouter(NewService(nil, repo), "SUPPLY_MANAGER"),
		http.MethodGet,
		"/api/v1/supply?status=in_transit&search=beans",
		"",
	)
	if res.Code != http.StatusOK {
		t.Fatalf("list status = %d, want %d; body=%s", res.Code, http.StatusOK, res.Body.String())
	}
	var response []FlutterSupplyRequestResponse
	if err := json.Unmarshal(res.Body.Bytes(), &response); err != nil {
		t.Fatalf("decode response: %v", err)
	}
	if len(response) != 1 || response[0].ID != "request-1" || response[0].Status != "shipped" || response[0].Branch != "Downtown" {
		t.Fatalf("list response = %+v; want filtered shipped order with branch name", response)
	}
	if len(response[0].Items) != 1 || response[0].Items[0].StockItemID != supplyRequestQAGoodID || response[0].Items[0].Name != "Beans" || response[0].Items[0].RequestedQuantity != 5 {
		t.Fatalf("line items = %+v; want Flutter stock ID/name/quantity mapping", response[0].Items)
	}
}

func TestFlutterSupplyDetailRouteReturnsNotFound(t *testing.T) {
	repo := &supplyRequestQARepositoryStub{}
	res := supplyRequestQARequest(supplyRequestQARouter(NewService(nil, repo), "CEO"), http.MethodGet, "/api/v1/supply/missing", "")
	supplyRequestQAAssertError(t, res, http.StatusNotFound, "not_found")
}

func TestFlutterSupplyDetailRouteMapsOrderAndItemFields(t *testing.T) {
	repo := &supplyRequestQARepositoryStub{request: &SupplyRequest{
		ID: "request-1", BranchID: supplyRequestQABranchID, BranchName: "Downtown", Status: "FULFILLED",
		Items: []*SupplyRequestItem{{ID: supplyRequestQAItemID, GoodID: supplyRequestQAGoodID, GoodName: "Beans", Unit: "kg", RequestedQty: 5}},
	}}
	res := supplyRequestQARequest(supplyRequestQARouter(NewService(nil, repo), "CEO"), http.MethodGet, "/api/v1/supply/request-1", "")
	if res.Code != http.StatusOK {
		t.Fatalf("detail status = %d, want %d; body=%s", res.Code, http.StatusOK, res.Body.String())
	}
	var response FlutterSupplyRequestResponse
	if err := json.Unmarshal(res.Body.Bytes(), &response); err != nil {
		t.Fatalf("decode response: %v", err)
	}
	if response.ID != "request-1" || response.Status != "received" || response.DestinationBranchID != supplyRequestQABranchID || len(response.Items) != 1 || response.Items[0].StockItemID != supplyRequestQAGoodID {
		t.Fatalf("detail response = %+v; want Flutter-compatible order and item fields", response)
	}
}

func TestFlutterReceiveRouteMapsCamelCaseItemsToExistingLifecycle(t *testing.T) {
	db, txStats := newSupplyRequestQATransactionDB(t)
	approved := 4.0
	repo := &supplyRequestQALifecycleRepository{
		request: &SupplyRequest{ID: "request-1", BranchID: supplyRequestQABranchID, Status: "SHIPPED", Items: []*SupplyRequestItem{{ID: supplyRequestQAItemID, GoodID: supplyRequestQAGoodID, ApprovedQty: &approved}}},
		inventories: map[[2]string]*Inventory{{supplyRequestQABranchID, supplyRequestQAGoodID}: {ID: "branch-inventory", BranchID: supplyRequestQABranchID, GoodID: supplyRequestQAGoodID, Quantity: 1}},
	}
	res := supplyRequestQALifecycleRequest(
		supplyRequestQALifecycleRouter(NewService(db, repo), supplyRequestQAActorID, "CEO"),
		http.MethodPost,
		"/api/v1/supply/request-1/receive",
		`{"checked":true,"items":[{"itemId":"`+supplyRequestQAItemID+`","stockItemId":"`+supplyRequestQAGoodID+`","receivedQuantity":3}]}`,
	)
	if res.Code != http.StatusOK {
		t.Fatalf("receive status = %d, want %d; body=%s", res.Code, http.StatusOK, res.Body.String())
	}
	var response FlutterSupplyRequestResponse
	if err := json.Unmarshal(res.Body.Bytes(), &response); err != nil {
		t.Fatalf("decode response: %v", err)
	}
	if response.ID != "request-1" || response.Status != "received" || len(repo.movements) != 1 || repo.movements[0].Quantity != 3 {
		t.Fatalf("receive response/lifecycle = %+v, movements=%+v", response, repo.movements)
	}
	assertSupplyRequestQACommit(t, txStats)
}

func TestFlutterRejectRouteKeepsRequiredReasonAndLifecycle(t *testing.T) {
	db, txStats := newSupplyRequestQATransactionDB(t)
	repo := &supplyRequestQALifecycleRepository{request: &SupplyRequest{ID: "request-1", BranchID: supplyRequestQABranchID, Status: "PENDING"}}
	router := supplyRequestQALifecycleRouter(NewService(db, repo), supplyRequestQAActorID, "SUPPLY_MANAGER")
	missingReason := supplyRequestQALifecycleRequest(router, http.MethodPost, "/api/v1/supply/request-1/reject", "")
	supplyRequestQAAssertError(t, missingReason, http.StatusBadRequest, "validation_error")
	res := supplyRequestQALifecycleRequest(router, http.MethodPost, "/api/v1/supply/request-1/reject?reason=duplicate", "")
	if res.Code != http.StatusOK {
		t.Fatalf("reject status = %d, want %d; body=%s", res.Code, http.StatusOK, res.Body.String())
	}
	var response FlutterSupplyRequestResponse
	if err := json.Unmarshal(res.Body.Bytes(), &response); err != nil {
		t.Fatalf("decode response: %v", err)
	}
	if response.ID != "request-1" || response.Status != "rejected" {
		t.Fatalf("reject response = %+v", response)
	}
	assertSupplyRequestQACommit(t, txStats)
}
