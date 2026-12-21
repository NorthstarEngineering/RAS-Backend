# SageMaker InvokeEndpoint permission

The SageMaker endpoint is deployed and reports `InService`, but the GitHub smoke test cannot invoke it because the assumed role `ras-backend-dev-github-terraform` lacks `sagemaker:InvokeEndpoint`.

The least-privilege policy is stored in `infra/terraform/sagemaker/policies/ras-ai-invoke-endpoint.json`. It grants only `sagemaker:InvokeEndpoint` on:

`arn:aws:sagemaker:eu-west-3:109573999710:endpoint/ras-ai-inference`

An AWS administrator must attach it as a separate inline policy to the GitHub Actions verification role:

```powershell
aws iam put-role-policy \
  --role-name ras-backend-dev-github-terraform \
  --policy-name ras-ai-sagemaker-invoke \
  --policy-document file://infra/terraform/sagemaker/policies/ras-ai-invoke-endpoint.json
```

This does not grant AdministratorAccess and does not change the SageMaker endpoint or create paid resources.

The deployed Reports API also needs `sagemaker:InvokeEndpoint` on its own runtime/task role before application requests can call SageMaker. Identify that runtime role from the actual Reports API deployment configuration and attach the same resource-scoped statement to that role; do not assume the GitHub Actions role is the application runtime role.

After the permission is attached, rerun the **SageMaker endpoint smoke test** workflow. It checks `InService` and makes a real one-day sales-forecast invocation, validating the returned JSON.
