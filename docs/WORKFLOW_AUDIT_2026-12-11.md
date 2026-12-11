# GitHub Actions workflow audit

**Audit date:** 2026-12-11  
**Repository:** `NorthstarEngineering/RAS-Backend`  
**Scope:** Current `.github/workflows/*.yml` definitions and the 100 most recent workflow-run records returned by the GitHub Actions API (793 total runs exist in the repository). This is a recent-history snapshot, not a claim that every one of the 793 records was individually opened.

## Executive result

- Latest PR commit `1b93727cf1df7bb5711085874fb93063d9083ed5`: the visible CI checks passed, including API module validation, database migration validation, Docker stack validation, Terraform validation, and the no-AWS cloud build/config validation.
- The most recent full deployment attempt `48427022839` completed backend tests, image publication, Goose migration, SSM deployment, and all 11 health endpoints with HTTP 200. It then failed at the CEO login smoke test with HTTP 401. The Android APK job was skipped because deployment did not succeed.
- An earlier full deployment `48288005274` failed during database bootstrap: the migration role could not grant the PostgreSQL REPLICATION attribute.
- An earlier reset-and-deploy `48265599625` failed in its reset/destroy stage because the Terraform role lacked delete permissions. Later deployment `48427022839` successfully reused the existing infrastructure, so the reset path is not needed for application redeployment.
- An earlier deploy-only attempt `48246899820` attempted to create EC2 and was denied `ec2:RunInstances`. Do not widen IAM permissions to make this pass; the current deployment workflow correctly reuses already-applied infrastructure.
- Terraform preflight failures included missing local modules and provider-lock checksum setup. Subsequent preflight runs passed.
- No workflow should destroy or reset the existing infrastructure or database as part of ordinary deployment.

## Recent workflow-run summary

Counts below cover only the 100 most recent records returned by the API, grouped by workflow file.

| Workflow | Runs in sample | Passed | Failed | Cancelled |
|---|---:|---:|---:|---:|
| auth-api.yml | 8 | 8 | 0 | 0 |
| database.yml | 5 | 5 | 0 | 0 |
| branch-api.yml | 8 | 8 | 0 | 0 |
| attendance-api.yml | 7 | 7 | 0 | 0 |
| docker-stack.yml | 7 | 7 | 0 | 0 |
| aws-cloud-build-manual.yml | 12 | 11 | 1 | 0 |
| terraform-validate.yml | 18 | 16 | 2 | 0 |
| deploy-everything.yml | 25 | 11 | 13 | 1 |
| terraform-preflight.yml | 9 | 5 | 4 | 0 |
| terraform-apply.yml | 1 | 1 | 0 | 0 |

The other current workflow files were not represented in this 100-run sample: `api-contract.yml`, `deploy-development.yml`, `feature-service-tests.yml`, `go-test-report.yml`, and `terminate-everything.yml`. This means no recent run was observed in this sample; it does not prove they have never run.

## Confirmed successes

1. **Service CI:** latest PR validation passed for auth, branch, and attendance services; the Docker stack smoke passed; database migration validation passed.
2. **Cloud configuration validation:** the latest `aws-cloud-build-manual.yml` run passed Go module tests/builds, Terraform format/init/validate for the isolated kubeadm root, cloud Helm lint/render, YAML parsing, and Ansible syntax checks. It intentionally does not publish to AWS or sync Argo CD.
3. **Terraform apply:** run `48270916230` completed all steps, including plan allowlist and apply. It was a scoped update workflow, not proof that a new Kubernetes cluster was provisioned.
4. **Latest deployment infrastructure reuse:** run `48427022839` successfully verified AWS account/state, existing RAS-owned EC2, SSM Online, ECR access, published 11 images, and deployed all ten APIs.

## Confirmed failures and interpretation

### 1. Latest full deployment: CEO login smoke returned 401

Run: [48427022839](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48427022839)

- All health endpoints returned HTTP 200: `/health` and the ten API health routes.
- Image build/publication and SSM deployment steps passed.
- The final login request to `/api/v1/auth/login` returned HTTP 401; curl exited 22. Therefore the protected `/api/v1/auth/me` request was never reached.
- The Android job was skipped.
- The failure is isolated to the credential/account bootstrap or credential secret alignment, not API process health.
- The repository's December 10 seeding report records a successful login for `omar@gmail.com`, but that conflicts with the December 9 deployment secret smoke. Neither a report nor an old run proves the current password is correct.
- `auth-api` only invokes `SeedCEO` when `APP_ENV=development`; the deployment host is configured for production. The seed function is a no-op if a CEO already exists. Do not change it to overwrite an existing CEO password or create a second CEO.
- **Required next fix:** securely compare the live CEO account state with the configured GitHub environment secret, using an authorized SSM/database session. Do not print the password, reset the CEO account blindly, or add plaintext credentials to Git. The current connected tools cannot read/update GitHub environment secrets or access the live database.

### 2. Earlier full deployment: PostgreSQL bootstrap role privilege

Run: [48288005274](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48288005274)

- Tests, Terraform state checks, existing host verification, SSM readiness, ECR login, image builds and image pushes passed.
- Deployment failed on the first `migrate` command.
- Exact database error: `permission denied to alter role`; the executing role lacked the PostgreSQL `REPLICATION` attribute needed by `database/bootstrap/roles.sql`.
- The repository subsequently includes commit `781a6352` titled “Fix RDS role bootstrap replication privilege”; later deployment passed migrations and all API deployments. Treat this specific historical failure as fixed in the later code path, but retain a regression test.

### 3. Earlier reset-and-deploy: deletion permissions denied

Run: [48265599625](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48265599625)

- The reset stage attempted to delete existing resources.
- AWS denied deletes for API Gateway routes/stages, ECR lifecycle policies, route-table associations, security-group rules, and IAM roles.
- Later steps were skipped. The job did not complete a reset.
- This is not a reason to grant broad delete permissions. The current operating requirement is to preserve existing infrastructure and data. Do not use the reset/destroy mode.

### 4. Earlier deploy-only: EC2 creation denied

Run: [48246899820](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48246899820)

- The workflow planned 24 resources to add and no changes/deletions, then attempted EC2 `RunInstances`.
- AWS denied `ec2:RunInstances` to the Terraform role.
- This is consistent with the intended least-privilege boundary. Do not grant EC2 creation to the application deployment role. Use the existing application host for the current app deployment path.

### 5. Terraform preflight: local module initialization ordering

Run: [48269589379](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48269589379)

- Bootstrap module initialized and validated.
- Development provider-lock step ran before local Terraform modules had been installed, causing `Module not installed`.
- Later `terraform-preflight.yml` now initializes the development root before locking providers and subsequent preflight runs passed. This failure is fixed in the current preflight workflow.

### 6. Other Terraform validation failure

Run: [48267812614](https://github.com/NorthstarEngineering/RAS-Backend/actions/runs/48267812614)

- This historical validation run failed during Terraform formatting/validation in the IAM permission changes.
- A subsequent formatting commit and later Terraform validation runs passed. The failure is historical, not a current red check in the latest PR sample.

## Workflow design issues fixed in this branch

1. `feature-service-tests.yml` previously ran `gofmt -w` inside CI. A test workflow should validate formatting, not rewrite checked-out source. It now uses `gofmt -l` and fails with the exact file list; it also excludes vendored/tool directories and fails if no modules are found.
2. `terraform-validate.yml` used Terraform 1.10.5 while the current preflight and deployment workflows use Terraform 1.16.0. It is now aligned to 1.16.0 to avoid testing the same Terraform roots with an older CLI.

## Still unresolved / blocked

- CEO login 401 in the live deployment smoke. Requires secure live account/secret reconciliation; cannot safely be solved by changing source code alone.
- Android APK build remains skipped until the full deployment workflow succeeds. Flutter build/test state is not proven by backend CI.
- Kubernetes cluster provisioning, Argo CD installation/sync, Prometheus, and Grafana are not proven deployed. The cloud workflow only validates their configuration; it intentionally does not provision or publish.
- Account-specific Free Tier allowance for new EC2/EBS/ECR/ELB/RDS use remains unverified. Do not bypass the explicit cost gate.
- `deploy-development.yml` and older `docker-stack.yml` contain overlapping deployment logic. Keep `deploy-everything.yml` as the canonical integrated deployment path; avoid running legacy deploy workflows in parallel.
- The connected GitHub API session used for this audit can read runs, jobs, and logs, but cannot dispatch workflows or read/write environment secrets. No AWS or database changes were performed during this audit.

## Safe operating rules

- Never run `terminate-everything.yml` or a Terraform destroy/reset path for this work.
- Do not apply Terraform changes to the existing application environment as part of an app release.
- Do not widen the Terraform role to create EC2 or grant broad delete permissions.
- Do not rerun production migrations or seed SQL manually without first inspecting current migration state and data.
- Resolve the CEO login through authorized secret/account reconciliation, then rerun the canonical full deployment workflow. Only after it passes should the Android APK job be expected to run.
