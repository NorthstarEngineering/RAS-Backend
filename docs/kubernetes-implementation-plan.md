> **Historical planning snapshot — superseded 2026-12-12.** The owner authorized use of verified AWS credits and removed the Free Tier-only restriction. The current deployment source of truth is [KUBEADM_FULL_BUILD_WORKFLOW.md](deployment/KUBEADM_FULL_BUILD_WORKFLOW.md) and [KUBEADM_COMPLETION_MATRIX.md](deployment/KUBEADM_COMPLETION_MATRIX.md). Do not use the old Free Tier/$0 gate in this historical document as a deployment requirement.

# Kubernetes Implementation Plan

## Assessment and scope

The checked-in application is a Go monorepo with ten API images, a shared PostgreSQL database, a Goose migration runner, and an existing ECR/GitHub OIDC workflow. `services/inventory-api` is the dedicated inventory API image; it listens on port 9010, has `/healthz` and database-aware `/readyz`, and expects `DATABASE_URL`. The project also has a Central Kitchen service that imports inventory domain code. There is no Spring Boot source or Notification Lambda implementation in this checkout. Existing Lambda code belongs to the older API Gateway authorizer/proxy design.

The existing Terraform root is `infra/terraform/dev`, backed by an S3 state key. Existing definitions include an EC2 Docker host, RDS, ECR, Lambda, and API Gateway. They remain untouched. The read-only account check on 2026-12-06 found AWS Free Plan `ACTIVE` with $99.544983 finite credits expiring 2027-02-02; this is not a recurring free allowance and the user prohibits credit use. The current regional inventory was incomplete/stalled; it did observe an associated public IPv4, an active ALB, and an ECR repository in `eu-west-3`, ownership/cost unknown. Do not rely on older claims that the account has no EC2/RDS resources.

The mandatory financial policy is to keep all AWS usage within applicable Free Tier eligibility and limits. Normal charges covered by an allowance are acceptable; promotional credits must not pay for otherwise-paid usage. The audit has not verified remaining EC2/EBS/ECR/ELB/RDS allowances. Investigate account and regional eligibility, aggregate usage, and eligible alternatives before a feasibility decision. The resource matrix is in `docs/aws-kubeadm-cost-gate.md`.

## Intended target

1. **In progress — Free Tier investigation:** verify each resource's offer, region/account eligibility and remaining aggregate allowance. Keep the separate Terraform root isolated from legacy state and limited to new resources.
2. If reconsidered, use a dedicated bastion as the central admin gateway; prefer SSM with no inbound SSH. Keep kubeadm nodes, API, PostgreSQL, Grafana, and Argo CD private. Publish app APIs only through a distinct HTTPS app entrypoint. Never expose the bastion as the normal app path.
3. Use Ansible for OS/kernel/containerd/Kubernetes prerequisites, then automate `kubeadm init`, CNI installation, worker join, and recovery-safe configuration. Store join credentials and kubeconfig outside Git.
4. Package the existing Go inventory image with Helm, with a dedicated namespace, bounded resources, liveness/readiness probes, ConfigMap settings, externally supplied credentials, and an Ingress. Build/publish immutable image tags to ECR using GitHub OIDC.
5. Keep one shared PostgreSQL service. If no separately managed shared DB is available, deploy PostgreSQL as a StatefulSet with a persistent EBS-backed claim and credentials provided outside Git; coordinate the existing migration/role-bootstrap steps rather than adding a second schema authority.
6. Install Argo CD and the kube-prometheus-stack by Helm. Commit declarative Argo CD Application definitions, Prometheus scrape config, Grafana data source/dashboard provisioning, Kubernetes/application dashboards, and alert rules. No post-install Grafana clicks should be required.
7. Preserve existing CI build/test behavior and add a GitOps image update flow. CI publishes the immutable image and updates the declarative tag; Argo CD performs deployment/recovery.
8. Run validation locally/in CI (Terraform fmt/validate/plan, Ansible syntax checks, Helm lint/template, workflow validation, image build/tests). Do not claim a live rollout until nodes, application, DB, ingress, dashboards, and alerts are verified.

## Infrastructure sizing and access decision

No AWS sizing is approved. A one-node kubeadm deployment plus PostgreSQL/Argo/monitoring is a single failure domain and exceeds a credible micro-instance resource envelope. Adding a separate always-on bastion and a worker increases compute and EBS consumption. Finite promotional credits are not Free Tier allowances. Current instance-hour/storage/IP entitlement and quota remain unverified; assess these against current applicable offers rather than using list price as a proxy.

Public app access needs HTTPS/DNS. The bastion is only for administration. Avoid new public IPs, ALBs, NAT, Route 53, and endpoints until every charge is priced and explicitly allowed. Keep PostgreSQL, Kubernetes API, Grafana, and Argo CD private; laptop dashboard/database access uses SSM port forwarding or an approved secure tunnel.

## Execution sequence

1. Complete read-only AWS/tool checks and confirm the Go inventory service scope.
2. Keep `AGENTS.md`, shared/individual logs, and checklist current.
3. Implement isolated Terraform and validate its plan for only intended creates.
4. Implement Ansible and kubeadm bootstrap; validate syntax and idempotent setup where possible.
5. Implement/lint Helm application and PostgreSQL configuration.
6. Add ECR/GitHub Actions and Argo CD GitOps manifests.
7. Add monitoring Helm values, scrape configuration, dashboards, and alert rules.
8. **Pending Free Tier verification and approval:** verify actual account/region eligibility and aggregate remaining limits for the complete design, then present the exact new-resource Terraform plan, expected usage and uncovered charges, risks, and rollback for explicit approval before apply.
9. Verify rollout, ingress, persistence, monitoring, and recovery. Update all docs/logs/checklist with command evidence.

## Current constraints

- Windows environment has Terraform 1.16.0, AWS CLI, Minikube, kubectl, Helm, Docker CLI, and portable Go 1.27.2. The existing Minikube was started and Ready, but later Docker BuildKit and Kubernetes CLI calls became unresponsive during image builds. The Ansible launcher fails under Python 3.14.
- AWS profile authentication works. The current account Free Plan has finite $99.544983 credits and expires 2027-02-02. Read-only checks observed a public IPv4, active ALB, and ECR repository in eu-west-3; ownership/cost is unknown. Inventory was incomplete/stalled and CloudWatch Logs inventory was unavailable from this CLI. See the Free Tier account audit and resource cost/usage review.
- User requires AWS usage to remain within applicable Free Tier limits without promotional credits paying for otherwise-paid usage, and requires a dedicated central bastion. Implementation remains unverified because service eligibility, remaining usage, and aggregate demand need investigation. No AWS changes or Terraform plans were generated/applied.
