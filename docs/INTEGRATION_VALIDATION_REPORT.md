# Integration Validation Report

**Date:** 2026-12-09  
**Target Environment:** `http://127.0.0.1:4173` -> `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev`

---

## 1. Live Infrastructure & CORS Tests

| Test Name | Request URL | Method | Expected | Actual | Status |
|---|---|---|---|---|---|
| CORS Preflight (`auth/login`) | `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev/api/v1/auth/login` | `OPTIONS` | `204` + `access-control-allow-origin: http://127.0.0.1:4173` | `204 No Content`, `access-control-allow-origin: http://127.0.0.1:4173` | PASS |
| Empty POST (`auth/login`) | `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com/dev/api/v1/auth/login` | `POST` | `400` + CORS headers | `400 Bad Request` (`VALIDATION_ERROR`), `access-control-allow-origin: http://127.0.0.1:4173` | PASS |
| All 11 Service Health Checks | `/health`, `/api/v1/{auth,branches,attendance,central-kitchen,menu,sales,cost,transfers,reports,stock}/health` | `GET` | `200` | All 11 returned `200` | PASS |

## 2. Browser UI Tests (`http://127.0.0.1:4173/#/login`)

| Test Name | Preconditions | Action | Expected | Actual | Status |
|---|---|---|---|---|---|
| Initial Load | None | Open `http://127.0.0.1:4173` | Login screen renders, 0 console/CORS errors | Rendered Arabic RTL login card; 16 static assets `200`; 0 console/CORS errors | PASS |
| Empty Form Submit | On `/#/login` | Click `"تسجيل الدخول للجهاز"` with empty fields | Client-side validation error | Red banner: `"يرجى إدخال رقم الموظف أو البريد الإلكتروني"`, 0 network requests | PASS |
| Password Visibility Toggle | On `/#/login` | Click eye icon | Toggles masked/plaintext | Toggled `visibility` <-> `visibility_off`, plaintext shown | PASS |
| Forgot Password Link | On `/#/login` | Click `"نسيت كلمة المرور؟"` | Opens recovery view | Opens internal OTP recovery sheet (0 network requests; stubbed) | PASS |
| Card/Badge Tap | On `/#/login` | Click `"مرّر الكارت"` | Action or feedback | No UI change, 0 network requests (static indicator) | FAIL |
| Invalid Login | On `/#/login` | Submit `qa_invalid@example.com` / `WrongPass123!` | `POST /api/v1/auth/login` -> `401`, error banner | `OPTIONS 204` + `POST 401`, no CORS error, banner shows `"Invalid email or password"` | PASS |
| Authenticated Modules | Valid test credentials | Login & test all modules | End-to-end CRUD & UI validation | Blocked: waiting for dedicated testing account credentials | BLOCKED |
