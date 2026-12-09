# QA CRUD Execution Report

**Date:** 2026-12-09  
**Frontend:** `http://127.0.0.1:4173` (`D:\Projects\RAS-Mobile-Validation`)  
**Backend:** `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev`

| Entity | Test record name | Operation | Submitted data | Record ID | Endpoint | HTTP method | Status code | Response data | UI result | Persistence | Result | Evidence |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Auth (Invalid Login) | `qa_invalid@example.com` | LOGIN | `email: qa_invalid@example.com` | — | `/api/v1/auth/login` | `POST` | `401` | `{"error":{"message":"Invalid email or password"}}` | Red error banner displayed | N/A | PASS | `browser_evidence/7053fa60-9428-4407-9bb7-c046d9725f4f/final_step_32.png` |
| Auth (Valid Login) | `omar@gmail.com` | LOGIN | `email: omar@gmail.com` | — | `/api/v1/auth/login` | `POST` | `200` | `SessionResponse` (CEO) | Navigated to `#/home` | Verified | PASS | `browser_evidence/7053fa60-9428-4407-9bb7-c046d9725f4f/final_step_40.png` |
| Branches | `QA_TEST_20261209_BRANCH_2` | CREATE | `name: QA_TEST_20261209_BRANCH_2, type: branch, address: QA Test Address 2, official_start_time: 09:00, late_rate: 25` | `37167d8d-24d3-4c56-a9e0-b16fc6fa56f3` | `/api/v1/branches` | `POST` | `201` | `BranchResponse` | Verified via API | Verified | PASS | Live API run |
| Branches | `QA_TEST_20261209_BRANCH_2` | UPDATE | `address: QA Test Address 2 Updated` | `37167d8d-24d3-4c56-a9e0-b16fc6fa56f3` | `/api/v1/branches/37167d8d-24d3-4c56-a9e0-b16fc6fa56f3` | `PATCH` | `200` | `address: QA Test Address 2 Updated` | Verified via API | Verified | PASS | Live API run |
| Employees | `QA_TEST_20261209_EMP_1` | CREATE | `name: QA_TEST_20261209_EMP_1, phone: 01012345678, national_id: 29901011234561, payment_type: daily, payment_amount: 500` | `06113cbc-b9d9-4258-8991-1acfe251102a` | `/api/v1/employees` | `POST` | `201` | `EmployeeResponse` | Verified via API | Verified | PASS | Live API run |
| Employees | `QA_TEST_20261209_EMP_1` | UPDATE | `job_title: Senior Cashier, payment_amount: 550` | `06113cbc-b9d9-4258-8991-1acfe251102a` | `/api/v1/employees/06113cbc-b9d9-4258-8991-1acfe251102a` | `PATCH` | `200` | `job_title: Senior Cashier, payment_amount: 550` | Verified via API | Verified | PASS | Live API run |
| Employees | `QA_TEST_20261209_EMP_2` | CREATE | `name: QA_TEST_20261209_EMP_2, phone: 01012345679, national_id: 29901011234562, payment_type: daily, payment_amount: 500` | `0fd0110e-7dac-43b1-a97d-692770dce311` | `/api/v1/employees` | `POST` | `201` | `EmployeeResponse` | Verified via API | Verified | PASS | Live API run |
| Employees | `QA_TEST_20261209_EMP_3` | CREATE | `name: QA_TEST_20261209_EMP_3, phone: 01012345680, national_id: 29901011234563, payment_type: monthly, payment_amount: 8000` | `7cefe0b2-3174-4bec-b716-810b305ee50d` | `/api/v1/employees` | `POST` | `201` | `EmployeeResponse` | Verified via API | Verified | PASS | Live API run |
| Menu Categories | `QA_TEST_20261209_CAT_1` | CREATE | `name: QA_TEST_20261209_CAT_1, sort_order: 99` | `a1137369-ab66-49f3-b367-c50d817daddc` | `/api/v1/menu/categories` | `POST` | `201` | `CategoryResponse` | Verified via API | Verified | PASS | Live API run |
| Menu Items | `QA_TEST_20261209_MENU_1` | CREATE | `sku: QA-MENU-001, name: QA_TEST_20261209_MENU_1, selling_price: 120` | `61e19504-58c2-4867-ab2c-b6bfeb97c171` | `/api/v1/menu/items` | `POST` | `201` | `MenuItemResponse` | Verified via API | Verified | PASS | Live API run |
| Inventory Goods | `QA_TEST_20261209_GOOD_1` | CREATE | `sku: QA-GOOD-001, name: QA_TEST_20261209_GOOD_1, unit: kg, unit_cost: 45.5` | `7f99e051-8c84-4dcd-9227-604486100ab5` | `/api/v1/central-kitchen/inventory/goods` | `POST` | `201` | `Good` | Verified via API | Verified | PASS | Live API run |
