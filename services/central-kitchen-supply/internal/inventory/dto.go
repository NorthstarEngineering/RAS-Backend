package inventory

import (
	"strings"
	"time"
)

// ============================================================
// Request DTOs
// ============================================================

// CreateMovementRequest - POST /api/v1/inventory/movements
// Ref: FR-INV-002, FR-INV-003
type CreateMovementRequest struct {
	BranchID string `json:"branch_id"` // ← ضيفي السطر ده
	ActorID  string `json:"actor_id"`  // ← ضيفي السطر ده

	GoodID   string  `json:"good_id"   binding:"required,uuid"`
	Type     string  `json:"type"      binding:"required,oneof=IN OUT ADJUSTMENT"`
	Quantity float64 `json:"quantity"  binding:"required,gt=0"`
	Reason   string  `json:"reason"`
}

// ============================================================
// Response DTOs
// ============================================================

type InventoryResponse struct {
	ID        string  `json:"id"`
	BranchID  string  `json:"branch_id"`
	GoodID    string  `json:"good_id"`
	Quantity  float64 `json:"quantity"`
	UpdatedAt string  `json:"updated_at"`
}

type MovementResponse struct {
	ID          string  `json:"id"`
	InventoryID string  `json:"inventory_id"`
	Type        string  `json:"type"`
	Quantity    float64 `json:"quantity"`
	Reason      string  `json:"reason"`
	CreatedBy   string  `json:"created_by"`
	CreatedAt   string  `json:"created_at"`
}

// CreateMovementResponse - الرد بعد عمل حركة مخزون
type CreateMovementResponse struct {
	Inventory InventoryResponse `json:"inventory"`
	Movement  MovementResponse  `json:"movement"`
}

// ============================================================
// Error Response
// ============================================================

type ErrorResponse struct {
	Error ErrorBody `json:"error"`
}

type ErrorBody struct {
	Code    string `json:"code"`
	Message string `json:"message"`
}

// ============================================================
// Mappers
// ============================================================

func (i *Inventory) ToResponse() InventoryResponse {
	return InventoryResponse{
		ID:        i.ID,
		BranchID:  i.BranchID,
		GoodID:    i.GoodID,
		Quantity:  i.Quantity,
		UpdatedAt: i.UpdatedAt.UTC().Format(time.RFC3339),
	}
}

func (m *InventoryMovement) ToResponse() MovementResponse {
	return MovementResponse{
		ID:          m.ID,
		InventoryID: m.InventoryID,
		Type:        string(m.Type),
		Quantity:    m.Quantity,
		Reason:      m.Reason,
		CreatedBy:   m.CreatedBy,
		CreatedAt:   m.CreatedAt.UTC().Format(time.RFC3339),
	}
}

type CreateGoodRequest struct {
	SKU          string  `json:"sku"           binding:"required"`
	Name         string  `json:"name"          binding:"required"`
	Category     string  `json:"category"`
	Description  string  `json:"description"`
	Unit         string  `json:"unit"          binding:"required"`
	UnitCost     float64 `json:"unit_cost"     binding:"required,gte=0"`
	ReorderLevel float64 `json:"reorder_level"`
	MaxCapacity  float64 `json:"max_capacity"`
	InitialQty   float64 `json:"initial_qty"`
}

// ============================================================
// Supply Requests DTOs
// ============================================================

type CreateSupplyRequestReq struct {
	BranchID string              `json:"branch_id" binding:"required,uuid"`
	Notes    string              `json:"notes"`
	Priority string              `json:"priority"`
	Items    []SupplyRequestItem `json:"items" binding:"required,min=1,dive"`
}

type ApproveSupplyRequestReq struct {
	ActorRole string           `json:"actor_role"`
	Items     []ApproveItemReq `json:"items" binding:"required,min=1,dive"`
}

type ApproveItemReq struct {
	ItemID      string  `json:"item_id" binding:"required,uuid"`
	ApprovedQty float64 `json:"approved_qty" binding:"required,gte=0"`
}

type SupplyRequestResponse struct {
	ID        string                  `json:"id"`
	BranchID  string                  `json:"branch_id"`
	Status    string                  `json:"status"`
	CreatedBy string                  `json:"created_by"`
	Notes     *string                 `json:"notes,omitempty"`
	Priority  string                  `json:"priority"`
	Items     []SupplyRequestItemResp `json:"items,omitempty"`
	CreatedAt string                  `json:"created_at"`
}

type SupplyRequestItemResp struct {
	ID           string   `json:"id"`
	GoodID       string   `json:"good_id"`
	RequestedQty float64  `json:"requested_qty"`
	ApprovedQty  *float64 `json:"approved_qty,omitempty"`
	ReceivedQty  *float64 `json:"received_qty,omitempty"`
}

func (r *SupplyRequest) ToResponse() SupplyRequestResponse {
	var items []SupplyRequestItemResp
	for _, i := range r.Items {
		items = append(items, SupplyRequestItemResp{
			ID: i.ID, GoodID: i.GoodID, RequestedQty: i.RequestedQty,
			ApprovedQty: i.ApprovedQty, ReceivedQty: i.ReceivedQty,
		})
	}
	return SupplyRequestResponse{
		ID: r.ID, BranchID: r.BranchID, Status: r.Status, CreatedBy: r.CreatedBy,
		Notes: r.Notes, Priority: r.Priority, Items: items,
		CreatedAt: r.CreatedAt.UTC().Format(time.RFC3339),
	}
}

// FlutterSupplyRequestResponse preserves the field names consumed by the Flutter
// Supply screens while the canonical /supply/requests contract remains stable.
type FlutterSupplyRequestResponse struct {
	ID                    string                             `json:"id"`
	OrderNumber           string                             `json:"order_number"`
	Branch                string                             `json:"branch"`
	BranchName            string                             `json:"branch_name"`
	SourceKitchenID       string                             `json:"source_kitchen_id"`
	SourceKitchenName     string                             `json:"source_kitchen_name"`
	DestinationBranchID   string                             `json:"destination_branch_id"`
	Status                string                             `json:"status"`
	Summary               string                             `json:"summary"`
	Time                  string                             `json:"time"`
	TotalCost             float64                            `json:"total_cost"`
	RequestedDeliveryDate string                             `json:"requested_delivery_date"`
	Items                 []FlutterSupplyRequestItemResponse `json:"items"`
}

type FlutterSupplyRequestItemResponse struct {
	ID                  string   `json:"id"`
	StockItemID         string   `json:"stock_item_id"`
	StockItemIDCamel    string   `json:"stockItemId"`
	Name                string   `json:"name"`
	RequestedQuantity   float64  `json:"requested_quantity"`
	RequestedQuantityCC float64  `json:"requestedQuantity"`
	DispatchedQuantity  *float64 `json:"dispatched_quantity,omitempty"`
	ReceivedQuantity    *float64 `json:"received_quantity,omitempty"`
	Unit                string   `json:"unit"`
	UnitCost            float64  `json:"unit_cost"`
}

func (r *SupplyRequest) ToFlutterResponse() FlutterSupplyRequestResponse {
	items := make([]FlutterSupplyRequestItemResponse, 0, len(r.Items))
	var totalCost float64
	var summaryParts []string
	for _, item := range r.Items {
		items = append(items, FlutterSupplyRequestItemResponse{
			ID: item.ID, StockItemID: item.GoodID, StockItemIDCamel: item.GoodID,
			Name: item.GoodName, RequestedQuantity: item.RequestedQty,
			RequestedQuantityCC: item.RequestedQty, DispatchedQuantity: item.ApprovedQty,
			ReceivedQuantity: item.ReceivedQty, Unit: item.Unit, UnitCost: item.UnitCost,
		})
		quantity := item.RequestedQty
		if item.ApprovedQty != nil {
			quantity = *item.ApprovedQty
		}
		totalCost += quantity * item.UnitCost
		if item.GoodName != "" {
			summaryParts = append(summaryParts, item.GoodName)
		}
	}

	status := r.Status
	switch r.Status {
	case "PENDING":
		status = "pending"
	case "APPROVED":
		status = "preparing"
	case "SHIPPED":
		status = "shipped"
	case "FULFILLED":
		status = "received"
	case "REJECTED":
		status = "rejected"
	}

	branch := r.BranchName
	if branch == "" {
		branch = r.BranchID
	}
	summary := strings.Join(summaryParts, " • ")
	if summary == "" {
		summary = "Supply request"
	}
	return FlutterSupplyRequestResponse{
		ID: r.ID, OrderNumber: r.ID, Branch: branch, BranchName: branch,
		// The current schema has no kitchen entity/foreign key, so do not emit a
		// fabricated source identifier. The display name reflects the existing
		// service boundary only.
		SourceKitchenName: "Central Kitchen", DestinationBranchID: r.BranchID,
		Status: status, Summary: summary, Time: r.CreatedAt.UTC().Format(time.RFC3339),
		TotalCost: totalCost, Items: items,
	}
}

type RejectSupplyRequestReq struct {
	Reason    string `json:"reason" binding:"required"`
	ActorRole string `json:"actor_role"`
}
type ReceiveSupplyRequestReq struct {
	ActorRole string           `json:"actor_role"`
	Items     []ReceiveItemReq `json:"items" binding:"required,min=1,dive"`
}

type ReceiveItemReq struct {
	ItemID      string  `json:"item_id" binding:"required,uuid"`
	ReceivedQty float64 `json:"received_qty" binding:"required,gte=0"`
}
