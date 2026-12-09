# Deployment vs Local Comparison

- **Frontend (`D:\Projects\RAS-Mobile-Validation`):**
  - Branch: `codex/backend-operations-integration` (`f9fa753`).
  - Local edits applied for base URLs (`rpmix36gd2`) and Operations paths (`/api/v1/inventory*`, `/api/v1/supply/requests*`); `http://127.0.0.1:4173` is currently serving the pre-edit build.
- **Backend (`C:\Users\myfin\OneDrive\Desktop\RAS-backend`):**
  - Branch: `main` (`bff9874`), with 1 uncommitted file (`infra/terraform/dev/github-oidc.tf`).
  - Live AWS API Gateway `rpmix36gd2` (`dev` stage) and EC2 `i-0d596467ee2beab15` (`15.188.74.94` / `10.40.0.193`) are running; all 11 service `/health` endpoints return HTTP `200`, and CORS for `http://127.0.0.1:4173` is active.
