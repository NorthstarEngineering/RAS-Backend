# Integration Repair Plan

## Completed Locally (Verified with `flutter analyze`)
1. **Base URLs (`D:\Projects\RAS-Mobile-Validation`)**: Updated `RAS_API_BASE_URL`, `RAS_MENU_API_BASE_URL`, `RAS_COST_API_BASE_URL`, `RAS_SALES_API_BASE_URL`, `RAS_SUPPLY_API_BASE_URL`, `RAS_STOCK_API_BASE_URL`, `RAS_REPORTS_API_BASE_URL`, and `RAS_TRANSFER_API_BASE_URL` defaults to `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev`.
2. **Operations Route Paths (`D:\Projects\RAS-Mobile-Validation\lib\features\operations\operations_api.dart`)**: Aligned `/api/v1/stock*` -> `/api/v1/inventory*`, `/api/v1/central-kitchen/inventory/goods*` -> `/api/v1/inventory/goods*`, and `/api/v1/central-kitchen/supply/requests*` -> `/api/v1/supply/requests*`.

## Next Repairs (Ordered)
1. **Rebuild & Re-serve Flutter Web (`http://127.0.0.1:4173`)**: Rebuild `D:\Projects\RAS-Mobile-Validation` so the running web bundle picks up the updated base URLs and Operations paths.
2. **Wire `DeductionAdjustmentScreen` (`lib/features/attendance/presentation/screens/deduction_adjustment_screen.dart`)**: Connect `_onSave` to `ApiAttendanceRepository.adjustDeduction(...)` instead of showing a stub SnackBar.
3. **Authenticated End-to-End QA**: Once dedicated test credentials are provided, log in on `http://127.0.0.1:4173` and test every screen, form, button, and API workflow (Branches, Employees, Attendance, Overtime, Menu, Cost, Operations: Sales/Inventory/Stock/Supply/Transfers/Reports).
4. **Fix Any Runtime Contract Mismatches**: Address any HTTP 400/404/422/500 or response-parsing issues discovered during live authenticated testing.
