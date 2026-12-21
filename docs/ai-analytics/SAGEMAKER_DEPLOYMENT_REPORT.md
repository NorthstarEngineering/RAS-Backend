# Amazon SageMaker AI Deployment Report

## AWS Environment

- **Account ID**: `109573999710`
- **Region**: `eu-west-3`
- **S3 Bucket**: `pochinki-restaurant-109573999710-eu-west-3`
- **Verified Model Artifacts** (`ras-ai/outputs/models/`):
  - `sales_forecasting.joblib` (2,819,313 bytes, `2026-12-19T13:46:13+00:00`)
  - `ingredient_demand.joblib` (12,775,457 bytes, `2026-12-19T13:46:19+00:00`)
  - `inventory_waste.joblib` (15,644,225 bytes, `2026-12-19T13:46:23+00:00`)
  - `staffing_anomaly.joblib` (3,107,641 bytes, `2026-12-19T13:46:26+00:00`)

## Deployment Mode & Cost Analysis

- **Selected Mode**: **SageMaker Serverless Inference** (`2048 MB` memory, `max_concurrency = 2`) hosting a single shared container (`ras-ai-inference`) that routes `/invocations` by `route` to all four models (~34.3 MB total).
- **Why Serverless**: Zero idle cost when no requests are sent, fits the 34.3 MB model footprint easily, and aligns with intermittent mobile analytics traffic.
- **Account Plan & Free Tier Status** (verified via `aws freetier get-account-plan-state`):
  - `accountPlanType`: `FREE`
  - `accountPlanStatus`: `ACTIVE`
  - `accountPlanRemainingCredits`: `$78.6724 USD` (expires `2027-02-02T15:16:41+00:00`)
  - SageMaker Serverless Inference Free Tier: 150,000 seconds/month for the first 2 months.
  - Supporting services (ECR storage, S3 requests, CloudWatch Logs) have small separate usage-based costs covered by remaining credits.

## Terraform Resources (`infra/terraform/sagemaker/`)

- `aws_ecr_repository.ai_inference` (`ras-ai-inference`, immutable tags, scan on push)
- `aws_iam_role.sagemaker_execution` (`ras-ai-sagemaker-execution-role`, least-privilege S3 read on `ras-ai/outputs/models/*`, ECR pull, CloudWatch Logs)
- `aws_sagemaker_model.ras_ai` (gated by `var.deploy_endpoint = false` by default)
- `aws_sagemaker_endpoint_configuration.ras_ai` (Serverless 2048 MB)
- `aws_sagemaker_endpoint.ras_ai` (`ras-ai-inference`)

## Deployment Status

- **Current Status**: **Endpoint Provisioning Failed (`Failed`)**
  - **ECR Image Published**: `109573999710.dkr.ecr.eu-west-3.amazonaws.com/ras-ai-inference:365e640aacc48a0132e8b45cbaeedf0237aa24a7` (Docker v2 manifest, `--provenance=false --sbom=false`)
  - **IAM Execution Role Created**: `arn:aws:iam::109573999710:role/ras-ai-sagemaker-execution-role`
  - **SageMaker Model Created**: `ras-ai-inference-365e640aacc4`
  - **SageMaker Endpoint Config Created**: `ras-ai-inference-cfg-365e640aacc4` (Serverless `2048 MB`, `max_concurrency = 2`)
  - **SageMaker Endpoint**: `ras-ai-inference` entered `Failed` after ~6m35s with `Request to service failed. If failure persists after retry, contact customer support.` and no CloudWatch log group `/aws/sagemaker/Endpoints/ras-ai-inference` was created (internal SageMaker Serverless provisioning failure on this `FREE` plan account in `eu-west-3`).
  - **GitHub Actions Run**: [`50737168488`](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/50737168488) (`test-python`: PASS, `test-go`: PASS, `validate-terraform`: PASS, `deploy-sagemaker`: FAILED at `aws_sagemaker_endpoint.ras_ai[0]`).
