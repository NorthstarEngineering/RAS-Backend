## AWS Free Tier-Only Deployment Policy and Execution Authorization

### 1. Absolute cost restriction

- All AWS resources and usage MUST remain within the actual account's applicable AWS Free Tier allowances and remaining quotas.
- Normal AWS charges fully covered by an applicable Free Tier allowance are acceptable.
- Promotional or finite credits MUST NOT pay for usage outside Free Tier allowances.
- No paid usage, unexpected charges, or exceeding Free Tier quotas is permitted.
- Verify actual account eligibility, region, offer limits, remaining allowance, and aggregate usage.
- Never assume a resource is free based only on its name, instance type, advertised offer, or public pricing.

### 2. Deployment authorization

The project owner has granted standing authorization to CREATE and configure new, isolated resources required to deploy RAS, provided that:

- Their actual usage is covered by applicable Free Tier allowances.
- Their aggregate usage remains within the available quotas.
- They do not modify, delete, stop, replace, or disrupt pre-existing resources.
- They use deployment-specific names, tags, and isolated Terraform state.
- They follow least-privilege security practices.

**Agents MUST NOT request repeated approval for individual provisioning operations that satisfy these conditions. Start deployment once the minimum required eligibility and quota checks are established.**

This authorization does not permit paid usage, credit-funded usage outside Free Tier, or destructive operations.

### 3. Execution instead of repeated investigation

- Do not repeat completed AWS account audits or previously established eligibility findings.
- Reuse existing evidence and update it only when necessary.
- Perform only the minimum targeted checks needed for the next deployment operation.
- Do not produce another architecture proposal when an implementable solution has already been selected.
- If a resource is not eligible, immediately select an eligible alternative and continue.
- If EC2 is unavailable, consider other genuinely free compute and deployment providers.
- If RDS PostgreSQL is eligible, use it as the preferred database.
- If RDS is not eligible, use another genuinely free PostgreSQL hosting option. Preserve PostgreSQL, the existing schema, and Goose migrations wherever possible.
- Do not silently replace PostgreSQL with another database engine.

### 4. Existing infrastructure protection

The owner has NOT authorized destructive changes to existing infrastructure.

Preserve all previously discovered ECS, CloudFormation, ALB, EIP, ECR, CloudWatch, snapshots, VPC, IAM, and other resources.

Do not delete, stop, modify, replace, or clean up pre-existing resources without separate explicit authorization for the specific operation.

Deploy using new, isolated resources.

### 5. Resource identification and tracking

Every newly created supported resource must have deployment-specific tags:

- `Project`
- `DeploymentSession`
- `Owner`

Maintain:
- Exact resource IDs.
- Resource purpose and dependencies.
- Terraform state isolated to this deployment.
- Actual Free Tier eligibility evidence.
- Usage and quota tracking.
- Recovery instructions.

Keep secrets, credentials, Terraform state, and sensitive billing information out of Git and reports.

### 6. Deployment execution

- Terraform, Ansible, Helm, Kubernetes, and CI/CD agents are covered by this policy.
- Agents may provision eligible new resources without asking for repeated approval.
- Use GitHub Actions and secure identity mechanisms where supported.
- Deploy the backend, PostgreSQL, mobile application integration, and required infrastructure.
- Fix implementation and deployment failures rather than merely reporting them.
- Continue until the application is deployed and real integration workflows pass.

### 7. Teardown

No automatic teardown of the deployment is authorized.

Never delete resources simply to reduce costs or clean up after testing without the owner's separate authorization.

If temporary resources are created, report their IDs and Free Tier usage. Preserve them until explicitly instructed otherwise.