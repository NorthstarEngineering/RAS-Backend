# Full System Integration Audit

**Date:** 2026-12-09  
**Frontend Repository:** `D:\Projects\RAS-Mobile-Validation` (branch: `codex/backend-operations-integration`, commit `f9fa753`)  
**Backend Repository:** `C:\Users\myfin\OneDrive\Desktop\RAS-backend` (branch: `main`, commit `bff9874`)  
**Live Frontend:** `http://127.0.0.1:4173` (Flutter Web CanvasKit)  
**Live Backend:** `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev` (AWS HTTP API Gateway -> EC2 `i-0d596467ee2beab15` / `10.40.0.193` -> RDS PostgreSQL `ras-backend-dev.cfe2k86wicq6.eu-west-3.rds.amazonaws.com`, DB `restaurant_db`)

---

## 1. Frontend Architecture (`D:\Projects\RAS-Mobile-Validation`)
- **Framework:** Flutter Web (CanvasKit), `GoRouter`, `GetIt` (`sl`), `flutter_bloc` (`AuthBloc`), `package:http` (20s timeout, `AuthenticatedApi` wrapper with automatic `401` -> `POST /api/v1/auth/refresh` retry).
- **Feature Modules:**
  - `auth`: Login, Splash, Forgot/OTP/Reset Password (stubbed), Change Password, Profile, CEO Account Management (`/auth/ceo/accounts`), Role-Based Home (`/home`).
  - `branches`: Branch List, Create Branch, Branch Details/Edit.
  - `employees`: Employee List, Create Employee, Employee Details, Edit Employee, Compensation.
  - `attendance`: Attendance List (check-in/check-out), Attendance Details, Deduction Adjustment (UI stubbed).
  - `overtime`: Overtime List, Create Overtime, Overtime Review (approve/reject).
  - `menu` & `cost`: Master Menu, Categories, Create/Edit Menu Item, Menu Item Details (+ `MenuItemCostPanel`), Menu Item Requests & Review.
  - `operations`: Dynamic form-driven module for `sales`, `inventory`, `stock`, `reports`, `supply`, and `transfers`.
  - `pricing`: Mocked (`MockPricingRepository`); routes redirected to `/under-development`.

## 2. Backend Architecture (`C:\Users\myfin\OneDrive\Desktop\RAS-backend`)
10 Go microservices sharing PostgreSQL (`restaurant_db`) with Goose migrations in `database/migrations/`:
1. `auth-api` (port `9001`): `/api/v1/auth/*`, `/api/v1/users/*`
2. `branch-api` (port `9002`): `/api/v1/branches/*`
3. `attendance-api` (port `9003`): `/api/v1/attendance/*`, `/api/v1/employees/*`, `/api/v1/overtime/*`
4. `central-kitchen-supply` (port `9004`): `/api/v1/inventory/goods/*`, `/api/v1/supply/*`, `/api/v1/supply/requests/*`
5. `inventory-api` (port `8080`): `/api/v1/inventory`, `/api/v1/inventory/summary`, `/api/v1/inventory/items/:good_id`, `/api/v1/inventory/movements*`, `/api/v1/inventory/value`
6. `menu-api` (port `9005`): `/api/v1/menu/items*`, `/api/v1/menu/requests*`, `/api/v1/menu/categories*`
7. `sales-api` (port `9006`): `/api/v1/sales/*` (shifts, sales, discounts)
8. `cost-api` (port `9007`): `/api/v1/cost/items*`
9. `reports-api` (port `9009`): `/api/v1/reports/*` (audit, sales, inventory, attendance, approvals)
10. `transfer-api` (port `8080`): `/api/v1/transfers/*`

## 3. Live AWS Environment Status
- **API Gateway (`rpmix36gd2`):** HTTP API in `eu-west-3`, stage `dev`. CORS configured for `http://127.0.0.1:4173`, `http://localhost:4173`, `http://127.0.0.1:5175`, `http://localhost:5175`; methods `POST,PUT,OPTIONS,PATCH,GET,DELETE`; headers `authorization,content-type,x-request-id`.
- **EC2 (`i-0d596467ee2beab15`):** Running (`15.188.74.94` / `10.40.0.193`).
- **Health Checks:** All 11 live endpoints (`/health`, `/api/v1/{auth,branches,attendance,central-kitchen,menu,sales,cost,transfers,reports,stock}/health`) returned HTTP `200`.
