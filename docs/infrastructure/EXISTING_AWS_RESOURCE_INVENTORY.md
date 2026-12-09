# Existing AWS Resource Inventory (`eu-west-3`, Account `109573999710`)

**Discovery Date:** 2026-12-10  
**Scope:** Read-only AWS CLI inventory in `eu-west-3` (Paris).

## 1. EC2 Instances
| Instance ID | Name | State | Private IP | Public IP | VPC |
|---|---|---|---|---|---|
| `i-0d596467ee2beab15` | `ras-backend-dev-app-host` | `running` | `10.40.0.193` | `15.188.74.94` | `vpc-0452d623c59e30edb` (`ras-backend-dev-vpc`) |

## 2. Networking (VPCs & Subnets)
| VPC ID | Name | CIDR | Purpose |
|---|---|---|---|
| `vpc-0452d623c59e30edb` | `ras-backend-dev-vpc` | `10.40.0.0/16` | Existing RAS dev environment (PRESERVE) |
| `vpc-007df8b330785ba5e` | `omar-vpc` | `10.0.0.0/16` | Existing account VPC (PRESERVE) |

Subnets in `ras-backend-dev-vpc`: `10.40.0.0/24` (`public-0`), `10.40.1.0/24` (`public-1`), `10.40.10.0/24` (`private-0`), `10.40.11.0/24` (`private-1`).

## 3. Databases (RDS)
| Identifier | Engine | Status | Endpoint |
|---|---|---|---|
| `ras-backend-dev` | `postgres` | `available` | `ras-backend-dev.cfe2k86wicq6.eu-west-3.rds.amazonaws.com` |

## 4. API Gateway, Lambda, S3 & ECR
- **API Gateway (HTTP API):** `rpmix36gd2` (`ras-backend-dev`), endpoint `https://rpmix36gd2.execute-api.eu-west-3.amazonaws.com`
- **Lambda Functions:** `ras-backend-dev-request-proxy` (`nodejs22.x`), `ras-backend-dev-jwt-authorizer` (`nodejs22.x`)
- **S3 Buckets:** `ras-backend-tfstate-109573999710-eu-west-3` (Terraform state bucket)
- **ECR Repositories (12):** `ras-auth-api`, `ras-branch-api`, `ras-attendance-api`, `ras-central-kitchen-api`, `ras-inventory-api`, `ras-menu-api`, `ras-sales-api`, `ras-cost-api`, `ras-transfer-api`, `ras-reports-api`, `ras-db-migrations`, `omar`
