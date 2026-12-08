package attendance

import (
	"errors"
	"log/slog"
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

// ============================================================
// Context keys — نفس المفاتيح اللي بنستخدمها مع الـ middleware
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

// RegisterRoutes — بيسجّل الـ endpoints على Gin router group
func (h *Handler) RegisterRoutes(r *gin.RouterGroup) {
	att := r.Group("/attendance")
	{
		att.GET("/history", h.listHistory)
		att.POST("/check-in", h.checkIn)
		att.POST("/check-out", h.checkOut)
		att.PATCH("/deductions/:id", h.adjustDeduction)
	}
}

// AttendanceHistory godoc
// @Summary List attendance history
// @Description Returns attendance records and any associated deduction. Branch managers are restricted to their JWT branch.
// @Tags attendance
// @Produce json
// @Param branch_id query string false "Branch UUID (CEO only; branch managers are scoped)"
// @Param employee_id query string false "Employee UUID"
// @Param from_date query string false "Inclusive work date, YYYY-MM-DD"
// @Param to_date query string false "Inclusive work date, YYYY-MM-DD"
// @Param status query string false "open or closed"
// @Param page query int false "One-based page (default 1)"
// @Param page_size query int false "Page size 1-100 (default 25)"
// @Success 200 {object} AttendanceHistoryResponse
// @Failure 400 {object} ErrorResponse
// @Failure 403 {object} ErrorResponse
// @Router /attendance/history [get]
func (h *Handler) listHistory(c *gin.Context) {
	page, err := queryInteger(c, "page", 1)
	if err != nil || page < 1 {
		writeError(c, http.StatusBadRequest, "invalid_query", "page must be a positive integer")
		return
	}
	pageSize, err := queryInteger(c, "page_size", 25)
	if err != nil || pageSize < 1 || pageSize > 100 {
		writeError(c, http.StatusBadRequest, "invalid_query", "page_size must be between 1 and 100")
		return
	}
	branchID, employeeID := c.Query("branch_id"), c.Query("employee_id")
	for name, id := range map[string]string{"branch_id": branchID, "employee_id": employeeID} {
		if id != "" {
			if _, err := uuid.Parse(id); err != nil {
				writeError(c, http.StatusBadRequest, "invalid_query", name+" must be a UUID")
				return
			}
		}
	}
	role := c.GetString(CtxUserRole)
	if role != "CEO" && role != "BRANCH_MANAGER" {
		writeError(c, http.StatusForbidden, "forbidden", "attendance history is not permitted for this role")
		return
	}
	if role == "BRANCH_MANAGER" {
		if _, err := uuid.Parse(c.GetString(CtxBranchID)); err != nil {
			writeError(c, http.StatusForbidden, "forbidden", "branch manager must have a valid assigned branch")
			return
		}
		if branchID != "" && branchID != c.GetString(CtxBranchID) {
			writeError(c, http.StatusForbidden, "forbidden", "branch managers may only access their assigned branch")
			return
		}
	}
	fromDate, err := parseHistoryDate(c.Query("from_date"))
	if err != nil {
		writeError(c, http.StatusBadRequest, "invalid_query", "from_date must use YYYY-MM-DD")
		return
	}
	toDate, err := parseHistoryDate(c.Query("to_date"))
	if err != nil {
		writeError(c, http.StatusBadRequest, "invalid_query", "to_date must use YYYY-MM-DD")
		return
	}
	if fromDate != nil && toDate != nil && fromDate.After(*toDate) {
		writeError(c, http.StatusBadRequest, "invalid_query", "from_date must not be after to_date")
		return
	}
	status := c.Query("status")
	if status != "" && status != string(StatusOpen) && status != string(StatusClosed) {
		writeError(c, http.StatusBadRequest, "invalid_query", "status must be open or closed")
		return
	}
	result, err := h.svc.ListAttendanceHistory(c.Request.Context(), AttendanceHistoryInput{
		Filter:    AttendanceHistoryFilter{BranchID: branchID, EmployeeID: employeeID, FromDate: fromDate, ToDate: toDate, Status: status, Page: page, PageSize: pageSize},
		ActorRole: role, ActorBranchID: c.GetString(CtxBranchID),
	})
	if err != nil {
		writeDomainError(c, err)
		return
	}
	c.JSON(http.StatusOK, result)
}

func queryInteger(c *gin.Context, name string, fallback int) (int, error) {
	value := c.Query(name)
	if value == "" {
		return fallback, nil
	}
	return strconv.Atoi(value)
}

func parseHistoryDate(value string) (*time.Time, error) {
	if value == "" {
		return nil, nil
	}
	parsed, err := time.Parse("2006-01-02", value)
	if err != nil {
		return nil, err
	}
	return &parsed, nil
}

// ============================================================
// POST /attendance/check-in
// Ref: FR-ATT-001, FR-ATT-003
// ============================================================

// CheckIn godoc
//
//	@Summary		Record employee check-in
//	@Description	Records an employee check-in and automatically calculates lateness deduction if applicable
//	@Tags			attendance
//	@Accept			json
//	@Produce		json
//	@Param			request	body		CheckInRequest	true	"Check-in data"
//	@Success		201		{object}	CheckInResponse
//	@Failure		400		{object}	ErrorResponse
//	@Failure		404		{object}	ErrorResponse
//	@Failure		409		{object}	ErrorResponse
//	@Failure		500		{object}	ErrorResponse
//	@Router			/attendance/check-in [post]
func (h *Handler) checkIn(c *gin.Context) {
	var req CheckInRequest

	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	actorID := c.GetString(CtxUserID)

	result, err := h.svc.CheckIn(c.Request.Context(), CheckInInput{
		EmployeeID:    req.EmployeeID,
		ActorID:       actorID,
		ActorRole:     c.GetString(CtxUserRole),
		ActorBranchID: c.GetString(CtxBranchID),
		Source:        EventSource(req.Source),
	})
	if err != nil {
		writeDomainError(c, err)
		return
	}

	resp := CheckInResponse{
		Record: result.Record.ToResponse(),
	}
	if result.Deduction != nil {
		d := result.Deduction.ToResponse()
		resp.Deduction = &d
	}
	c.JSON(http.StatusCreated, resp)
}

// ============================================================
// POST /attendance/check-out
// Ref: FR-ATT-002
// ============================================================

// CheckOut godoc
//
//	@Summary		Record employee check-out
//	@Description	Records check-out for the currently open attendance record
//	@Tags			attendance
//	@Accept			json
//	@Produce		json
//	@Param			request	body		CheckOutRequest	true	"Check-out data"
//	@Success		200		{object}	AttendanceRecordResponse
//	@Failure		400		{object}	ErrorResponse
//	@Failure		404		{object}	ErrorResponse
//	@Failure		500		{object}	ErrorResponse
//	@Router			/attendance/check-out [post]
func (h *Handler) checkOut(c *gin.Context) {
	var req CheckOutRequest

	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	actorID := c.GetString(CtxUserID)

	record, err := h.svc.CheckOut(c.Request.Context(), CheckOutInput{
		EmployeeID:    req.EmployeeID,
		ActorID:       actorID,
		ActorRole:     c.GetString(CtxUserRole),
		ActorBranchID: c.GetString(CtxBranchID),
	})
	if err != nil {
		writeDomainError(c, err)
		return
	}

	c.JSON(http.StatusOK, record.ToResponse())
}

// ============================================================
// PATCH /attendance/deductions/:id
// Ref: FR-DED-006..009
// ============================================================

// AdjustDeduction godoc
//
//	@Summary		Adjust or cancel a deduction
//	@Description	Allows CEO or Branch Manager to adjust (increase/decrease) or cancel a deduction. BM is limited to their own branch.
//	@Tags			attendance
//	@Accept			json
//	@Produce		json
//	@Param			id		path		string					true	"Deduction ID (UUID)"
//	@Param			request	body		AdjustDeductionRequest	true	"Adjustment data"
//	@Success		200		{object}	DeductionResponse
//	@Failure		400		{object}	ErrorResponse
//	@Failure		403		{object}	ErrorResponse
//	@Failure		404		{object}	ErrorResponse
//	@Failure		409		{object}	ErrorResponse
//	@Failure		500		{object}	ErrorResponse
//	@Router			/attendance/deductions/{id} [patch]
func (h *Handler) adjustDeduction(c *gin.Context) {
	id := c.Param("id")
	if id == "" {
		writeError(c, http.StatusBadRequest, "missing_id", "deduction id is required")
		return
	}

	var req AdjustDeductionRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		writeError(c, http.StatusBadRequest, "invalid_payload", err.Error())
		return
	}

	// Validation إضافي مش covered by binding tags
	if !req.Cancel && req.NewAmount == nil {
		writeError(c, http.StatusBadRequest, "no_adjustment",
			"provide either new_amount or cancel=true")
		return
	}

	actorID := c.GetString(CtxUserID)
	actorRole := c.GetString(CtxUserRole)
	actorBranchID := c.GetString(CtxBranchID)

	d, err := h.svc.AdjustDeduction(c.Request.Context(), AdjustDeductionInput{
		DeductionID:   id,
		ActorID:       actorID,
		ActorRole:     actorRole,
		ActorBranchID: actorBranchID,
		NewAmount:     req.NewAmount,
		Cancel:        req.Cancel,
		Reason:        req.Reason,
	})
	if err != nil {
		writeDomainError(c, err)
		return
	}

	c.JSON(http.StatusOK, d.ToResponse())
}

// ============================================================
// Error Mapping — Domain Error → HTTP Status
// ============================================================

func writeDomainError(c *gin.Context, err error) {
	switch {
	case errors.Is(err, ErrEmployeeNotFound),
		errors.Is(err, ErrBranchNotFound),
		errors.Is(err, ErrDeductionNotFound),
		errors.Is(err, ErrNotCheckedIn):
		writeError(c, http.StatusNotFound, "not_found", err.Error())

	case errors.Is(err, ErrAlreadyCheckedIn),
		errors.Is(err, ErrAlreadyCheckedOut),
		errors.Is(err, ErrAlreadyCancelled):
		writeError(c, http.StatusConflict, "conflict", err.Error())

	case errors.Is(err, ErrUnauthorizedBranch),
		errors.Is(err, ErrForbiddenAction):
		writeError(c, http.StatusForbidden, "forbidden", err.Error())

	case errors.Is(err, ErrInvalidAttendanceHistoryFilter):
		writeError(c, http.StatusBadRequest, "invalid_query", err.Error())

	case errors.Is(err, ErrEmployeeInactive),
		errors.Is(err, ErrCentralKitchenNotAllowed),
		errors.Is(err, ErrReasonRequired),
		errors.Is(err, ErrInvalidAmount),
		errors.Is(err, ErrNoAdjustmentSpecified):
		writeError(c, http.StatusBadRequest, "validation_error", err.Error())

	default:
		slog.Error("internal operation failed", "service", "attendance-api", "request_id", c.GetString("request_id"), "area", "attendance")
		writeError(c, http.StatusInternalServerError, "internal_error", "something went wrong")
	}
}

func writeError(c *gin.Context, status int, code, msg string) {
	c.JSON(status, ErrorResponse{
		Error: ErrorBody{
			Code:    code,
			Message: msg,
		},
	})
}
