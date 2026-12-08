package sales

import (
	"errors"
	"log"
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// ============================================================
// Context keys
// ============================================================
const (
	CtxUserID   = "user_id"
	CtxUserRole = "user_role"
	CtxBranchID = "branch_id"
)

// ============================================================
// Handler
// ============================================================
type Handler struct {
	svc *Service
}

func NewHandler(svc *Service) *Handler {
	return &Handler{svc: svc}
}

// RegisterRoutes - بيسجل الـ Endpoints
func (h *Handler) RegisterRoutes(r *gin.RouterGroup) {
	sales := r.Group("/sales")
	{
		// Shifts
		sales.GET("/shifts", h.listShifts)
		sales.POST("/shifts/open", h.openShift)
		sales.PATCH("/shifts/:id/close", h.closeShift)
		sales.GET("/shifts/:id/summary", h.getShiftSummary)
		// Sales
		sales.GET("", h.listSales)
		sales.POST("/", h.recordSale)

		// Discounts
		sales.GET("/discounts", h.listDiscounts)
		sales.POST("/discounts", h.createDiscount)
		sales.PATCH("/discounts/:id/cancel", h.cancelDiscount)

	}
}

func (h *Handler) parseHistoryFilter(c *gin.Context, withStatus bool) (HistoryFilter, bool) {
	role := c.GetString(CtxUserRole)
	if role != "CEO" && role != "BRANCH_MANAGER" {
		writeError(c, http.StatusForbidden, "forbidden", "sales history is not permitted for this role")
		return HistoryFilter{}, false
	}
	page, err := queryInt(c, "page", 1)
	if err != nil || page < 1 {
		writeError(c, http.StatusBadRequest, "invalid_query", "page must be a positive integer")
		return HistoryFilter{}, false
	}
	pageSize, err := queryInt(c, "page_size", 25)
	if err != nil || pageSize < 1 || pageSize > 100 {
		writeError(c, http.StatusBadRequest, "invalid_query", "page_size must be between 1 and 100")
		return HistoryFilter{}, false
	}
	branchID := c.Query("branch_id")
	if role == "BRANCH_MANAGER" {
		ownBranch := c.GetString(CtxBranchID)
		if _, err := uuid.Parse(ownBranch); err != nil {
			writeError(c, http.StatusForbidden, "forbidden", "branch manager must have a valid assigned branch")
			return HistoryFilter{}, false
		}
		if branchID != "" && branchID != ownBranch {
			writeError(c, http.StatusForbidden, "forbidden", "branch managers may only access their assigned branch")
			return HistoryFilter{}, false
		}
		branchID = ownBranch
	}
	if branchID != "" {
		if _, err := uuid.Parse(branchID); err != nil {
			writeError(c, http.StatusBadRequest, "invalid_query", "branch_id must be a UUID")
			return HistoryFilter{}, false
		}
	}
	shiftID := c.Query("shift_id")
	if shiftID != "" {
		if _, err := uuid.Parse(shiftID); err != nil {
			writeError(c, http.StatusBadRequest, "invalid_query", "shift_id must be a UUID")
			return HistoryFilter{}, false
		}
	}
	status := ""
	if withStatus {
		status = c.Query("status")
	}
	return HistoryFilter{Page: page, PageSize: pageSize, BranchID: branchID, ShiftID: shiftID, Status: status}, true
}

func queryInt(c *gin.Context, name string, defaultValue int) (int, error) {
	value := c.Query(name)
	if value == "" {
		return defaultValue, nil
	}
	return strconv.Atoi(value)
}

// @Summary      List shifts
// @Tags         Shifts
// @Produce      json
// @Param        branch_id query string false "Branch UUID (CEO only; branch managers are scoped)"
// @Param        status query string false "OPEN, REVIEW, or CLOSED"
// @Param        page query int false "One-based page (default 1)"
// @Param        page_size query int false "Page size 1-100 (default 25)"
// @Success      200 {object} PaginatedShiftsResponse
// @Router       /sales/shifts [get]
func (h *Handler) listShifts(c *gin.Context) {
	filter, ok := h.parseHistoryFilter(c, true)
	if !ok {
		return
	}
	if filter.Status != "" && filter.Status != "OPEN" && filter.Status != "REVIEW" && filter.Status != "CLOSED" {
		writeError(c, http.StatusBadRequest, "invalid_query", "shift status must be OPEN, REVIEW, or CLOSED")
		return
	}
	response, err := h.svc.ListShifts(c.Request.Context(), filter)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, response)
}

// @Summary      List sales history
// @Tags         Sales
// @Produce      json
// @Param        branch_id query string false "Branch UUID (CEO only; branch managers are scoped)"
// @Param        shift_id query string false "Shift UUID"
// @Param        page query int false "One-based page (default 1)"
// @Param        page_size query int false "Page size 1-100 (default 25)"
// @Success      200 {object} PaginatedSalesResponse
// @Router       /sales [get]
func (h *Handler) listSales(c *gin.Context) {
	filter, ok := h.parseHistoryFilter(c, false)
	if !ok {
		return
	}
	response, err := h.svc.ListSales(c.Request.Context(), filter)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, response)
}

// @Summary      List discount history
// @Tags         Discounts
// @Produce      json
// @Param        branch_id query string false "Branch UUID (CEO only; branch managers are scoped)"
// @Param        shift_id query string false "Shift UUID"
// @Param        status query string false "ACTIVE or CANCELED"
// @Param        page query int false "One-based page (default 1)"
// @Param        page_size query int false "Page size 1-100 (default 25)"
// @Success      200 {object} PaginatedDiscountsResponse
// @Router       /sales/discounts [get]
func (h *Handler) listDiscounts(c *gin.Context) {
	filter, ok := h.parseHistoryFilter(c, true)
	if !ok {
		return
	}
	if filter.Status != "" && filter.Status != "ACTIVE" && filter.Status != "CANCELED" {
		writeError(c, http.StatusBadRequest, "invalid_query", "discount status must be ACTIVE or CANCELED")
		return
	}
	response, err := h.svc.ListDiscounts(c.Request.Context(), filter)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, response)
}

// ============================================================
// Helpers
// ============================================================
func writeError(c *gin.Context, status int, code, msg string) {
	c.JSON(status, gin.H{
		"error": gin.H{
			"code":    code,
			"message": msg,
		},
	})
}

func writeDomainError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, ErrShiftNotFound),
		errors.Is(err, ErrMenuItemNotFound),
		errors.Is(err, ErrDiscountNotFound):
		writeError(c, http.StatusNotFound, "not_found", err.Error())

	case errors.Is(err, ErrShiftNotOpen),
		errors.Is(err, ErrShiftNotClosed):
		writeError(c, http.StatusConflict, "invalid_state", err.Error())

	case errors.Is(err, ErrInvalidChannel):
		writeError(c, http.StatusBadRequest, "invalid_channel", err.Error())

	default:
		log.Printf("[sales] internal error: %v", err)
		writeError(c, http.StatusInternalServerError, "internal_error", "something went wrong")
	}
}

// ============================================================
// Shifts
// ============================================================

// @Summary      Open Shift
// @Tags         Shifts
// @Accept       json
// @Produce      json
// @Param        request body OpenShiftRequest true "Open Shift Data"
// @Success      201  {object}  ShiftResponse
// @Router       /sales/shifts/open [post]
func (h *Handler) openShift(c *gin.Context) {
	var req OpenShiftRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	shift, err := h.svc.OpenShift(c.Request.Context(), req)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusCreated, shift.ToResponse())
}

// @Summary      Close Shift
// @Tags         Shifts
// @Accept       json
// @Produce      json
// @Param        id path string true "Shift ID"
// @Success      200  {object}  ShiftResponse
// @Router       /sales/shifts/{id}/close [patch]
func (h *Handler) closeShift(c *gin.Context) {
	id := c.Param("id")
	actorID := c.GetString(CtxUserID)
	actorRole := c.GetString(CtxUserRole)
	if actorID == "" || actorRole == "" {
		writeError(c, http.StatusUnauthorized, "unauthorized", "authenticated user context is required")
		return
	}

	shift, err := h.svc.CloseShift(c.Request.Context(), CloseShiftRequest{ShiftID: id, ActorID: actorID, ActorRole: actorRole})
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, shift.ToResponse())
}

// ============================================================
// Sales
// ============================================================

// @Summary      Record Sale
// @Tags         Sales
// @Accept       json
// @Produce      json
// @Param        request body RecordSaleRequest true "Sale Data"
// @Success      201  {object}  SaleResponse
// @Router       /sales [post]
func (h *Handler) recordSale(c *gin.Context) {
	var req RecordSaleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	actorID := c.GetString(CtxUserID)
	if actorID == "" {
		actorID = "99999999-9999-9999-9999-999999999999" // Default للاختبار
	}

	sale, items, err := h.svc.RecordSale(c.Request.Context(), req, actorID)
	if err != nil {
		writeDomainError(c, err)
		return
	}

	c.JSON(http.StatusCreated, sale.ToResponse(items))
}

// ============================================================
// Discounts
// ============================================================

// @Summary      Create Discount
// @Tags         Discounts
// @Accept       json
// @Produce      json
// @Param        request body CreateDiscountRequest true "Discount Data"
// @Success      201  {object}  DiscountResponse
// @Router       /sales/discounts [post]
func (h *Handler) createDiscount(c *gin.Context) {
	var req CreateDiscountRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	actorID := c.GetString(CtxUserID)
	if actorID == "" {
		actorID = "99999999-9999-9999-9999-999999999999"
	}

	discount, err := h.svc.CreateDiscount(c.Request.Context(), req, actorID)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusCreated, discount.ToResponse())
}

// @Summary      Cancel Discount
// @Tags         Discounts
// @Accept       json
// @Produce      json
// @Param        id path string true "Discount ID"
// @Param        request body CancelDiscountRequest true "Cancel Reason"
// @Success      200  {object}  DiscountResponse
// @Router       /sales/discounts/{id}/cancel [patch]
func (h *Handler) cancelDiscount(c *gin.Context) {
	id := c.Param("id")

	var req CancelDiscountRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	actorID := c.GetString(CtxUserID)
	if actorID == "" {
		actorID = "99999999-9999-9999-9999-999999999999"
	}

	discount, err := h.svc.CancelDiscount(c.Request.Context(), id, req, actorID)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, discount.ToResponse())
}

// @Summary      Get Shift Summary
// @Tags         Shifts
// @Produce      json
// @Param        id path string true "Shift ID"
// @Success      200  {object}  ShiftSummaryResponse
// @Router       /sales/shifts/{id}/summary [get]
func (h *Handler) getShiftSummary(c *gin.Context) {
	id := c.Param("id")

	summary, err := h.svc.GetShiftSummary(c.Request.Context(), id)
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, summary)
}
