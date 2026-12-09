# Codex — Attendance history API

## 2026-12-07T12:40:36+02:00

- Agent: Codex sub-agent `sales_history_api`.
- Task: Implement Attendance history/list API with authorization/branch scoping, tests, and a service-level contract.
- Inspected: Repository guidance was already read in the prior task. Checked the integration request, Attendance route/auth code, DTO/model/repository/service, the shared attendance schema migration, and Attendance module tests.
- Schema evidence: Existing `attendance_records` contains employee, branch, work date, check-in/out timestamps, status, source and timestamps. Existing `deductions` links by `attendance_id`; `attendance_app` already has SELECT permission. No migration/schema change is needed.
- Action/commands: Implemented the route and repository/service path; ran `gofmt`; ran `go test ./...` in `services/attendance-api`; ran `git diff --check -- internal/attendance docs/API_CONTRACT.md`.
- Result: PASS — all Attendance API module packages compile and tests pass (`internal/attendance`, `internal/authn`, `internal/employee`, `internal/overtime`). `git diff --check` passed (Git only emitted existing LF-to-CRLF working-copy warnings).
- Contract: `GET /api/v1/attendance/history`; optional `branch_id` (CEO filter; BM forced to JWT branch), `employee_id`, inclusive `from_date`/`to_date` in `YYYY-MM-DD`, `status=open|closed`, one-based `page` default 1, and `page_size` default 25/max 100. Response `{records:[AttendanceRecordResponse...],total,page,page_size}`; each record contains an optional nested `deduction` using the existing response DTO. Authenticated CEO and Branch Manager roles only; BM cross-branch access returns 403.
- Test issue: First new service test intentionally supplied a foreign branch for a Branch Manager while expecting scope override; observed `ErrUnauthorizedBranch` (test setup mismatch). Corrected the test to omit branch filter when verifying forced scope; the explicit cross-branch test asserts denial. The complete module suite then passed.
- Remaining limits: PostgreSQL query was not run against a live database. Checked-in generated Swagger files were not regenerated; annotations are present, and API_CONTRACT.md explicitly records this.
- Next action: Parent should integrate the verified contract into shared frontend/backend sync documentation. Consider regenerating Swagger JSON/YAML in a separate doc-generation step.
- Files changed: `services/attendance-api/internal/attendance/dto.go`, `handler.go`, new `history.go`, new `history_test.go`, `service_qa_test.go`, `services/attendance-api/docs/API_CONTRACT.md`, and this log.
