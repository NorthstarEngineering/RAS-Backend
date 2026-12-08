package attendance

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/lib/pq"
)

var ErrInvalidAttendanceHistoryFilter = errors.New("invalid attendance history filter")

// AttendanceHistoryFilter is fully validated and authorization-scoped before
// it reaches the repository. Dates are inclusive UTC calendar dates.
type AttendanceHistoryFilter struct {
	BranchID   string
	EmployeeID string
	FromDate   *time.Time
	ToDate     *time.Time
	Status     string
	Page       int
	PageSize   int
}

type attendanceHistoryRepository interface {
	ListAttendanceHistory(context.Context, AttendanceHistoryFilter) ([]AttendanceRecord, int, error)
	ListHistoryDeductions(context.Context, []string) (map[string]*Deduction, error)
}

type AttendanceHistoryInput struct {
	Filter        AttendanceHistoryFilter
	ActorRole     string
	ActorBranchID string
}

func (s *Service) ListAttendanceHistory(ctx context.Context, in AttendanceHistoryInput) (*AttendanceHistoryResponse, error) {
	filter := in.Filter
	switch in.ActorRole {
	case "CEO":
	case "BRANCH_MANAGER":
		if in.ActorBranchID == "" || (filter.BranchID != "" && filter.BranchID != in.ActorBranchID) {
			return nil, ErrUnauthorizedBranch
		}
		filter.BranchID = in.ActorBranchID
	default:
		return nil, ErrForbiddenAction
	}
	if filter.Page < 1 || filter.PageSize < 1 || filter.PageSize > 100 ||
		(filter.Status != "" && filter.Status != string(StatusOpen) && filter.Status != string(StatusClosed)) ||
		(filter.FromDate != nil && filter.ToDate != nil && filter.FromDate.After(*filter.ToDate)) {
		return nil, ErrInvalidAttendanceHistoryFilter
	}
	repo, ok := s.repo.(attendanceHistoryRepository)
	if !ok {
		return nil, ErrNotImplemented
	}
	items, total, err := repo.ListAttendanceHistory(ctx, filter)
	if err != nil {
		return nil, err
	}
	ids := make([]string, len(items))
	for i := range items {
		ids[i] = items[i].ID
	}
	deductions, err := repo.ListHistoryDeductions(ctx, ids)
	if err != nil {
		return nil, err
	}
	response := &AttendanceHistoryResponse{Records: make([]AttendanceRecordResponse, 0, len(items)), Total: total, Page: filter.Page, PageSize: filter.PageSize}
	for i := range items {
		items[i].Deduction = deductions[items[i].ID]
		response.Records = append(response.Records, items[i].ToResponse())
	}
	return response, nil
}

func (r *postgresRepo) ListAttendanceHistory(ctx context.Context, f AttendanceHistoryFilter) ([]AttendanceRecord, int, error) {
	const where = `
		WHERE ($1::uuid IS NULL OR branch_id = $1::uuid)
		  AND ($2::uuid IS NULL OR employee_id = $2::uuid)
		  AND ($3::date IS NULL OR work_date >= $3::date)
		  AND ($4::date IS NULL OR work_date <= $4::date)
		  AND ($5::text = '' OR status = $5::text)`
	var total int
	args := []any{nullableString(f.BranchID), nullableString(f.EmployeeID), f.FromDate, f.ToDate, f.Status}
	if err := r.db.GetContext(ctx, &total, `SELECT COUNT(*) FROM attendance_records `+where, args...); err != nil {
		return nil, 0, fmt.Errorf("count attendance history: %w", err)
	}
	args = append(args, f.PageSize, (f.Page-1)*f.PageSize)
	query := `SELECT id, employee_id, branch_id, work_date, check_in_at, check_out_at, status, source, created_at, updated_at FROM attendance_records ` + where + ` ORDER BY work_date DESC, check_in_at DESC, id DESC LIMIT $6 OFFSET $7`
	records := make([]AttendanceRecord, 0)
	if err := r.db.SelectContext(ctx, &records, query, args...); err != nil {
		return nil, 0, fmt.Errorf("list attendance history: %w", err)
	}
	return records, total, nil
}

func (r *postgresRepo) ListHistoryDeductions(ctx context.Context, attendanceIDs []string) (map[string]*Deduction, error) {
	deductions := make(map[string]*Deduction, len(attendanceIDs))
	if len(attendanceIDs) == 0 {
		return deductions, nil
	}
	var rows []Deduction
	const query = `SELECT DISTINCT ON (attendance_id) id, attendance_id, employee_id, branch_id, work_date, late_minutes, completed_hours, rate_per_hour, original_amount, adjusted_amount, adjustment_reason, adjusted_by, adjusted_at, cancelled, cancelled_by, cancelled_at, cancel_reason, source, created_at FROM deductions WHERE attendance_id = ANY($1) ORDER BY attendance_id, created_at, id`
	if err := r.db.SelectContext(ctx, &rows, query, pq.Array(attendanceIDs)); err != nil {
		return nil, fmt.Errorf("list attendance history deductions: %w", err)
	}
	for i := range rows {
		d := rows[i]
		deductions[d.AttendanceID] = &d
	}
	return deductions, nil
}

func nullableString(value string) any {
	if value == "" {
		return nil
	}
	return value
}

var _ attendanceHistoryRepository = (*postgresRepo)(nil)
