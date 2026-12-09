# Resource Preservation Matrix

| Resource | Identifier | Action | Reason |
|---|---|---|---|
| Existing EC2 Host | `i-0d596467ee2beab15` (`ras-backend-dev-app-host`) | **PRESERVE** | Live working RAS dev backend |
| Existing RDS | `ras-backend-dev` (`restaurant_db`) | **PRESERVE** | Live dev database & business data |
| Existing API Gateway | `rpmix36gd2` (`ras-backend-dev`) | **PRESERVE** | Live API endpoint |
| Existing Lambdas | `ras-backend-dev-request-proxy`, `ras-backend-dev-jwt-authorizer` | **PRESERVE** | Live API Gateway authorizer & proxy |
| Existing VPC | `vpc-0452d623c59e30edb` (`ras-backend-dev-vpc`) | **PRESERVE** | Existing dev network |
| Existing TF State Bucket | `ras-backend-tfstate-109573999710-eu-west-3` | **PRESERVE** | Existing state backend (use separate key for `ras-k8s-lab`) |
| Existing ECR Repos | `ras-*-api`, `ras-db-migrations` | **PRESERVE** | Shared immutable container registry |
