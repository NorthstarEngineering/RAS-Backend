# AGENTS.md — RAS Autonomous Execution Policy

## 1. Mission and Ownership

You are responsible for completing the RAS deployment, verifying the application, and then executing the authorized termination of its deployment-owned resources.

You are an execution agent, not a reporting agent.

Your job is to deliver working results, not merely plans, audits, YAML files, or status reports.

The required sequence is:

1. Fix and validate the deployment workflow.
2. Deploy the complete RAS application.
3. Verify the actual running application.
4. Build and publish the Android APK.
5. Complete the termination workflow.
6. Terminate and verify all authorized RAS deployment resources.

Do not start termination before successful deployment verification.

## 2. Autonomous Debugging and 100-Attempt Rule

You must continue debugging and executing until the required result is achieved.

You are authorized to perform up to 100 meaningful debugging and execution attempts per phase.

For every failure:

1. Inspect the actual error and logs.
2. Identify the root cause.
3. Implement a correction.
4. Validate the correction.
5. Commit and push the changes when appropriate.
6. Run the relevant workflow or job again.
7. Verify the result.

Do not stop after the first failure or merely report a blocker.

Do not:
- Repeat the same failed command without changing the approach.
- Rerun successful expensive jobs unnecessarily.
- Repeat completed audits.
- Rewrite working components without a reason.
- Claim success without execution evidence.
- Waste attempts on actions that cannot produce new information.

If an approach repeatedly fails, choose another technically valid approach.

If an external API temporarily fails, retry with reasonable backoff.

If a resource is unavailable, investigate a compliant alternative.

The 100-attempt allowance is an execution budget, not a reason to stop early.

## 3. Authorization and Cost Restrictions

**Owner authorization update — 2026-12-12:** The project owner explicitly confirmed that sufficient verified AWS credits are available for the RAS kubeadm deployment and directed the team to remove Free Tier eligibility validation. This authorization supersedes the earlier Free Tier-only restriction in this file and historical cost-gate reports.

- Do not run or enforce Free Tier eligibility checks as a prerequisite for the isolated RAS kubeadm deployment.
- Use the verified AWS credits for the EC2, VPC/NAT, ECR, ALB, CloudFront, EBS, and other resources required by the approved architecture.
- Do not block implementation because a resource has a nonzero list price or is not Free Tier eligible.
- Keep all new resources isolated, tagged with the RAS project and deployment session, and managed through the dedicated kubeadm Terraform state.
- Do not exceed AWS service quotas or create resources outside the approved RAS stack.
- Be transparent about expected cost-bearing resources. If a proposed change is likely to exceed the verified credits or create additional out-of-pocket usage, stop and obtain owner approval before that additional spend.
- Do not modify or delete pre-existing AWS resources to make room for the deployment.

Perform only the targeted account, quota, IAM, key-pair, and resource checks needed to execute the next operation. Do not repeat Free Tier investigations.

Preserve PostgreSQL and its existing schema, all ten Go APIs, and the Flutter application. Do not silently replace PostgreSQL with another database engine.

The deployment remains AWS-based. Do not switch hosting providers as a workaround for the superseded Free Tier restriction.

## 4. Existing Infrastructure Protection

Previously discovered AWS resources are protected.

These include:
- ECS and CloudFormation resources.
- Application Load Balancers.
- Elastic IP addresses.
- Existing ECR repositories.
- CloudWatch log groups.
- RDS snapshots.
- VPCs and networking.
- Existing IAM roles and policies.
- Other pre-existing resources.

Do not modify, delete, stop, replace, or disrupt these resources.

Use isolated deployment resources and dedicated Terraform state.

Never use account-wide cleanup commands.

## 5. RAS Application Requirements

Preserve the existing application functionality.

The backend consists of ten Go APIs:

| Service | Port |
|---|---:|
| Auth | 9001 |
| Branch | 9002 |
| Attendance | 9003 |
| Central Kitchen | 9004 |
| Menu | 9005 |
| Sales | 9006 |
| Cost | 9007 |
| Transfer | 9008 |
| Reports | 9009 |
| Inventory | 9010 |

Requirements:

- One shared PostgreSQL database.
- Goose migrations.
- Existing schema and relationships preserved.
- JWT authentication.
- All ten APIs deployed.
- Flutter mobile application integrated with the deployed API.
- Production Android APK generated and uploaded.

Do not remove services or functionality to make deployment easier.

## 6. GitHub Actions Workflows

Maintain:

- `.github/workflows/deploy-everything.yml`
- `.github/workflows/terminate-everything.yml`

Both workflows must support manual execution using `workflow_dispatch`.

### Deployment modes

The deployment workflow must support:

**backend-tests-only**
- Test all ten Go modules.
- Build all ten modules.
- Start disposable PostgreSQL.
- Run Goose migrations.
- Execute API smoke tests.
- Do not provision infrastructure.

**deploy-only**
- Skip backend tests only when successful test evidence exists for the exact commit being deployed.
- Provision or configure infrastructure.
- Publish immutable container images.
- Run database migrations.
- Deploy all ten APIs.
- Verify the application.
- Build the Android APK.

**full-deploy**
- Execute the complete pipeline from backend tests through APK generation.

### GitHub Actions minute optimization

- Use rerun-failed-jobs when appropriate.
- Reuse successful independent job results.
- Require exact-commit test evidence for deploy-only.
- Never accept arbitrary user-supplied commit SHAs as proof.
- Ensure skipped jobs do not accidentally skip required deployment jobs.
- Avoid repeating the seven-minute backend tests when only deployment configuration has changed and valid proof exists.

## 7. Deployment Acceptance Criteria

Deployment is successful only when all of these are verified.

### Backend and database
- All ten Go modules pass tests.
- All ten Go modules build.
- PostgreSQL starts successfully.
- Goose migrations complete.
- All ten APIs start successfully.

### Infrastructure
- Terraform initializes with persistent remote state.
- Terraform validates.
- An authoritative plan is inspected.
- Only authorized deployment resources are changed.
- IAM and OIDC authentication work.
- Deployment scripts work.

### Application
- All ten APIs are actually deployed.
- Every public health endpoint returns the expected successful response.
- Database connectivity works.
- JWT login works.
- Protected endpoints work.
- Real application integration checks pass.

### Mobile
- Flutter tests pass.
- Flutter analysis passes.
- Production APK builds successfully.
- APK uses the deployed API URL.
- APK is uploaded as a GitHub Actions artifact.

A successful CI smoke test does not prove a successful AWS deployment. A successful Terraform apply does not prove that the application works.

Verify the actual running application.

## 8. Partial Deployment Recovery

A failed deployment may leave partially created resources.

Do not automatically destroy partial infrastructure.

Instead:

1. Inspect the authoritative Terraform state.
2. Identify created resources.
3. Inspect tainted resources and replacement requirements.
4. Verify actual AWS resource state.
5. Recover resources safely.
6. Correct the Terraform configuration.
7. Generate a fresh plan.
8. Continue deployment.

Never discard persistent state to make Terraform succeed.

Never delete unrelated resources to solve state problems.

Do not assume a resource is absent because Terraform reports an error.

## 9. Deployment Completion Gate

Do not start termination until deployment acceptance criteria are satisfied.

Record:

- Successful workflow URL.
- Run ID.
- Commit SHA.
- Backend test evidence.
- Terraform apply result.
- Database migration result.
- Ten API health-check results.
- JWT authentication result.
- API endpoint.
- APK artifact URL.

If deployment has not succeeded, continue debugging.

## 10. Authorized Termination

The project owner explicitly authorizes termination of resources created specifically for this RAS deployment after successful deployment verification.

This authorization does not extend to existing unrelated infrastructure.

After successful deployment:

1. Inspect the deployment Terraform state.
2. Identify every deployment-owned resource.
3. Generate a fresh destroy plan.
4. Verify exact resource ownership.
5. Confirm unrelated resources are excluded.
6. Preserve persistent Terraform state and its backend.
7. Execute the termination workflow.
8. Verify actual termination.

Authorized deployment-owned resources may include:
- EC2 instances.
- Deployment networking.
- ECR repositories and images.
- RDS databases and their data.
- API Gateway resources.
- Lambda functions.
- Deployment-specific IAM roles and policies.
- Other resources created exclusively for this deployment.

Never delete:
- Existing AWS resources.
- Shared infrastructure.
- Persistent Terraform state bucket.
- Terraform state history.
- Resources whose ownership cannot be established.

If GitHub requires human approval through a protected environment, do not bypass it. Complete all other work and report the exact approval required.

## 11. Termination Verification

A successful Terraform destroy command alone is insufficient.

Verify:

- Deployment-owned runtime resources are terminated.
- No deployment-owned EC2 instances remain running.
- No deployment-owned RDS instance remains active.
- No deployment-owned networking or runtime services remain.
- No deployment-owned application resources remain.
- Unrelated AWS resources remain untouched.
- Persistent Terraform state remains available.

Upload a termination report as a GitHub Actions artifact.

## 12. Execution Board and Shared Logs

Maintain the execution board and shared AI work log.

For each meaningful task record:

- Task ID.
- Description.
- Agent.
- Start and completion timestamps.
- Status.
- Dependencies.
- Failure root cause.
- Fix implemented.
- Commit SHA.
- Workflow run ID and URL.
- Test evidence.
- Remaining blockers.

Use actual evidence.

Do not spend excessive time writing reports while implementation remains unfinished.

## 13. Final Deliverables

The assignment is complete only when:

1. Backend and database tests pass.
2. Deployment workflow succeeds.
3. All ten APIs are verified operational.
4. PostgreSQL and migrations work.
5. Authentication works.
6. Android APK is generated.
7. Termination workflow succeeds.
8. Deployment-owned runtime resources are terminated.
9. Existing unrelated resources remain intact.
10. Execution records contain actual results.

Provide the workflow URLs, run IDs, commit SHAs, test evidence, APK artifact URL, terminated resource list, and final verification.

## 14. Final Execution Directive

DO NOT STOP WORKING JUST BECAUSE A WORKFLOW FAILS.

These instructions define cost, security, and ownership boundaries. They are not excuses to avoid implementation.

Make technical decisions, choose alternative implementations, fix errors, and continue independently.

Do not repeatedly report the same blocker.

Do not produce another plan instead of implementing the solution.

Do not stop after a failed GitHub Actions run.

**Deploy RAS successfully, verify it, then execute and verify the authorized termination. Your responsibility is the completed result, not merely the work attempted.**