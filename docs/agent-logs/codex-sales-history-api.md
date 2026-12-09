# Codex — Sales history API

## 2026-12-07T12:33:58+02:00

- Agent: Codex sub-agent `sales_history_api`.
- Task: Add authenticated, branch-scoped paginated Sales API endpoints for shift, sale, and discount history.
- Action/commands: Inspected `AGENTS.md`, project checklist/shared log, frontend/backend contract, Sales service/repository/DTO/auth source, and shared migration schema. A first formatter/test invocation used a repository-relative `.tools` path from the service directory and failed to resolve; corrected the path to `..\\..\\.tools\\go1.27.2\\go\\bin`. Ran `gofmt` on the changed Go files and `go test ./...` from `services/sales-api`.
- Result: PASS — `cmd` and `docs` packages compile; `internal/authn` tests pass; `internal/sales` tests pass, including branch-scope, role, pagination validation tests.
- Changes: Added `GET /api/v1/sales/shifts`, `GET /api/v1/sales`, and `GET /api/v1/sales/discounts`; response envelope is `{items,total,page,page_size}`. Lists sort newest-first and accept `page` (default 1), `page_size` (default 25, max 100), CEO-only optional `branch_id`, optional `shift_id`, and endpoint-specific `status`. Branch managers are always constrained to their JWT branch; CEO and branch manager roles only; invalid role, branch, UUID, status, and pagination are rejected. Sales history includes its persisted item snapshots.
- Error/problem: Initial test command path was invalid because the shell working directory was the module directory; no code/test failure occurred. No database-backed integration test environment was used. Generated Swagger files have not been regenerated (no `swag` executable was available).
- Resolution/next action: Parent should update the shared integration contract and decide whether to regenerate Swagger JSON/YAML using the project’s documentation generation tool. Runtime SQL behavior remains to be integration-tested against PostgreSQL.
- Files changed: `services/sales-api/internal/sales/dto.go`, `handler.go`, `repository.go`, `service.go`, `history_test.go`; this individual log.
