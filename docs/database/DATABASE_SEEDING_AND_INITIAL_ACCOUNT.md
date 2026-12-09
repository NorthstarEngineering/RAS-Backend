# Database Seeding and Initial Account Verification

**Date:** 2026-12-10  
**Schema:** Consolidated Goose migrations in `database/migrations/` (PostgreSQL `restaurant_db`)

## 1. Seed Mechanism
- **SQL Seed:** `database/seeds/dev.sql` (idempotent `ON CONFLICT DO NOTHING`, guarded by `app.environment=development`).
- **Initial Admin Provisioning:** `services/auth-api/cmd/api/main.go` (`SeedCEO`) provisions the initial `CEO` user from `SEED_CEO_NAME`, `SEED_CEO_EMAIL`, `SEED_CEO_PASSWORD` using `auth-api`'s password hashing if no `CEO` exists.
- **No plaintext passwords or secrets** are stored in SQL seed files or committed to GitHub.

## 2. Verified Demo Account & Seeded Data
- **Account:** `omar@gmail.com` | **Role:** `CEO` | **Auth Test (`POST /api/v1/auth/login`):** `200 OK` (verified).
- **Seeded Records Verified via Live API:**
  - Branches: `2884bd4c-21d7-4c2b-92e7-0a3e9fd6389a`, `37167d8d-24d3-4c56-a9e0-b16fc6fa56f3` (`QA_TEST_20261209_BRANCH_2`)
  - Employees: `QA_TEST_20261209_EMP_1..3`
  - Menu: `QA_TEST_20261209_CAT_1`, `QA_TEST_20261209_MENU_1`
  - Inventory Goods: `QA_TEST_20261209_GOOD_1`
  - Supply Request: `d42a22ae-8e9e-4ebc-beca-23aa6cfe6294`
  - Sales Shift: `1a114f8c-1a47-4f38-804b-35592847337e`
