# AWS Support Case: SageMaker Serverless Endpoint Provisioning Failure

## Case summary

**Service:** Amazon SageMaker AI — Serverless Inference  
**AWS account:** 109573999710  
**Region:** eu-west-3  
**Endpoint:** `ras-ai-inference`  
**Endpoint configuration:** `ras-ai-inference-cfg-365e640aacc4`  
**SageMaker model:** `ras-ai-inference-365e640aacc4`  
**Execution role:** `arn:aws:iam::109573999710:role/ras-ai-sagemaker-execution-role`

## Issue

The SageMaker Serverless endpoint entered the `Failed` state during provisioning with this failure reason:

`Request to service failed. If failure persists after retry, contact customer support.`

The endpoint configuration uses Serverless Inference with 2048 MB memory and maximum concurrency of 2.

The endpoint did not create the expected CloudWatch log group:

`/aws/sagemaker/Endpoints/ras-ai-inference`

This suggests that provisioning failed before the inference container started. This is an observation, not a confirmed root cause.

## Checks already performed

- SageMaker endpoint description confirmed `EndpointStatus: Failed`.
- The endpoint references configuration `ras-ai-inference-cfg-365e640aacc4`.
- The expected endpoint CloudWatch log group was not found.
- CloudTrail inspection found no IAM/permission errors in the inspected events.
- Service quota checks in `eu-west-3` reported:
  - Maximum number of serverless endpoints: 5.
  - Maximum total concurrency: 10.
- The SageMaker execution role was created successfully.
- The SageMaker model and endpoint configuration were created successfully through GitHub Actions.
- The inference image was published to ECR using a Docker v2 manifest.

## Request to AWS Support

Please investigate why Serverless Inference endpoint provisioning fails for this account and region with the generic service error above.

Specifically, please:

1. Inspect the SageMaker control-plane provisioning failure for endpoint `ras-ai-inference`.
2. Confirm whether Serverless Inference is enabled and supported for this account in `eu-west-3`.
3. Identify any account-level restrictions, service-side provisioning failures, or regional capacity issues.
4. Explain why no endpoint CloudWatch log group was created.
5. Provide the corrective action required to successfully provision a Serverless endpoint.

## Deployment and cost constraints

The account has no active SageMaker Free Tier usage reported by the AWS Free Tier API. It has promotional credits, but paid Real-Time endpoint deployment has **not** been approved.

Do not provision a paid Real-Time endpoint or consume promotional credits without explicit account-owner approval.

## Relevant deployment evidence

- Repository: [NorthstarEngineering/RAS-Backend](https://github.com/NorthstarEngineering/RAS-Backend)
- Branch: `codex/ai-integration-readiness`
- Deployment workflow: [GitHub Actions run 50737168488](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/50737168488)
- Workflow result: Go tests, Python tests, and Terraform validation passed; SageMaker endpoint creation failed.
- ECR image:
  `109573999710.dkr.ecr.eu-west-3.amazonaws.com/ras-ai-inference:365e640aacc48a0132e8b45cbaeedf0237aa24a7`

## Information to attach when opening the case

Attach the endpoint description, endpoint configuration description, model description, relevant CloudTrail event JSON, and the exact UTC timestamps of the failed CreateEndpoint operation. Include any AWS request IDs and service event details available from the account.

**Note:** This document records the observed state and checks. It does not claim that AWS Support has been contacted or that AWS has confirmed the root cause.
