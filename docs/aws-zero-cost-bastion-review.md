# AWS Free Tier and Central Bastion Feasibility Review

> **Policy correction (2026-12-07):** This report was originally written under an incorrect strict `$0` actual-cost requirement. That requirement is superseded. AWS usage covered by applicable account Free Tier allowances is acceptable even when the public list price is nonzero. This report's strict-zero conclusions and alternatives are historical and are not deployment policy. Use `docs/aws-kubeadm-cost-gate.md` and `docs/aws-free-tier-audit.md` for current evaluation. Promotional credits do not count as Free Tier allowances.

**Prepared:** 2026-12-06T15:30:50Z  
**Region under review:** `eu-west-3` (Europe/Paris)  
**Scope:** Read-only eligibility/usage review and architecture feasibility. No AWS resources were created, modified, or deleted. This document is not an apply approval.

## Decision

The requested always-on AWS kubeadm environment plus dedicated bastion has not yet been verified against the actual account's Free Tier eligibility and remaining usage limits. The AWS Free Plan API reported ACTIVE status and finite promotional credits; those credits are not a Free Tier allowance and must not pay for otherwise-paid usage. Nonzero list prices alone do not establish ineligibility.

This report does not authorize AWS changes. Continue account/region/offer and aggregate-usage investigation; obtain exact-operation approval before any AWS resource mutation as required by repository policy.

## Account and regional evidence

Read-only AWS CLI calls on 2026-12-06 verified account `109573999710` / `devops_omar`, ACTIVE account, account plan `FREE`/`ACTIVE`, and the finite balance/expiry above. AWS Free Tier usage showed current global account usage including CloudWatch log storage forecast `0.007466 GB-Mo` against `5 GB-Mo`, CloudWatch ingestion forecast `0.03599 GB` against `5 GB`, KMS forecast `5.17` requests against `20,000`, plus Glue catalog requests. These are shared-account totals; adding monitoring/logging uses the same quotas. Missing service rows do not prove entitlement or remaining allowance.

Enabled regions include `eu-west-3` and others. This does not prove each SKU is available or eligible in each region. The account inventory found in `eu-west-3` an associated public IPv4 address, an active application load balancer, and an ECR repository. Their ownership, hourly billing, and relationship to this RAS task are not established here. Inventory calls for EC2/RDS/NAT/storage/API Gateway/Lambda/S3 were incomplete or stalled; CloudWatch Logs inventory could not run because the installed AWS CLI does not expose `logs describe-log-groups`. Do not assume the account is otherwise empty or that these resources are free.

## Cost matrix

The target is to keep actual usage within applicable account Free Tier eligibility and limits, without promotional credits paying for usage outside them. “Unverified” means investigate offer eligibility, region, remaining quota, aggregate usage and dependencies before provisioning; it does not mean the resource is automatically disallowed.

| Resource | Quantity | Free Tier eligibility | Expected monthly cost | Hidden/additional costs |
|---|---:|---|---:|---|
| Bastion EC2 | 1 always-on | Account report historically cited `t3.micro`, but current SKU-specific remaining monthly hours not verified. Free Plan credits are not a permanent free allowance. | **Eligibility/allowance unverified; investigate** | Instance-hours, CPU credit mode/surplus, EBS root volume, public IPv4, snapshots, egress. SSM can avoid inbound SSH but does not make EC2 free. |
| kubeadm EC2 nodes | At least 1; practically 2 or more | No current account/region offer and remaining aggregate usage verified. Kubernetes, database, Argo CD and Prometheus/Grafana exceed a credible micro-instance resource envelope. | **Eligibility/allowance unverified; investigate** | Instance-hours, EBS per node, public IPv4 if assigned, egress, control-plane/worker sizing. One node is a single failure domain and still consumes compute. |
| EBS volumes | Bastion + nodes + PostgreSQL | Historical report mentioned 8 GiB gp3 EC2 and 20 GiB gp2 RDS assumptions, not proof of current Free Tier eligibility or remaining allowance. | **Eligibility/allowance unverified; investigate** | Provisioned GB-month, IOPS/throughput above included baseline, snapshots, retained volumes. PVC deletion/reclaim behavior can destroy data. |
| Public IPv4 | Minimize; SSM may avoid bastion address | Public IPv4 is metered in current AWS pricing; any free allowance is account/date-specific and unverified. | **Potential usage; verify applicable Free Tier offer/limit** | Each in-use address/hour, idle address, data transfer. One associated address already observed in eu-west-3, ownership/cost unknown. |
| NAT Gateway | 0 in the earlier design | Not included in that design | No new NAT charge if absent | If needed, verify offer/usage limits; hourly, processing, and public IPv4 usage count toward applicable limits. |
| Load Balancer | 0 new | Existing ALB observed; its ownership/cost is unknown. No new ALB. | $0 if absent; existing unknown | ALB hours, capacity units/LCUs, public IPv4, data. Existing ALB must not be repurposed without dependency/approval review. |
| RDS PostgreSQL | 1 shared-database option to compare with in-cluster PostgreSQL | Existing report historically described `db.t4g.micro` Free Plan eligibility, but current account-specific remaining hours/storage/backups not verified. | **Eligibility/allowance unverified; investigate** | DB instance-hours, storage, I/O, backup/snapshot storage, public IP/network egress. |
| EC2 PostgreSQL alternative | 0 additional; colocating on worker is rejected for production | Compute allowance not verified and competes with Kubernetes/bastion. | **Eligibility/allowance unverified; investigate** | Same EC2/EBS/IP costs, backup and recovery risk, noisy-neighbor risk. |
| S3 | 0 new buckets | Existing Terraform state bucket is documented; allowance and current storage/requests not freshly verified. | **Eligibility/remaining allowance unverified; investigate** | Storage, requests, replication, versions, retrieval/transfer. Existing state bucket must be retained and its cost/ownership verified. |
| ECR | 0 new repos | Existing repository observed; historical report cited 500 MB for eligible new accounts/one-year offer. Current remaining allowance and stored bytes not verified. | **Unverified for extra storage** | Stored image GB-month, lifecycle retention, transfer, vulnerability scanning options. |
| CloudWatch | Minimal/no new log groups | API shows global usage below 5 GB-Mo storage and 5 GB ingestion at query time; allowance shared and forecast only. | $0 only while verified usage remains inside applicable allowance; **not guaranteed** | Ingestion, storage, metric/custom metric, alarms, dashboards, retention and exports. Logs/metrics may exceed quota; monitoring stack should not assume unlimited allowance. |
| Route 53 | 0 hosted zones/domains | Not verified as free; domain registration is paid. | **Potential usage; verify applicable Free Tier offer/limit** | Hosted zone monthly charge, queries, domain registration/renewal, health checks. |
| VPC endpoints | 0 | Interface endpoints are metered; gateway endpoint treatment differs. No endpoints proposed. | $0 if absent | Endpoint-hours and processing for interface endpoints; cross-AZ/data charges. |
| VPC, subnets, route tables, SG, IGW | Minimal | Often no direct hourly charge, but not a guarantee for attached/related usage. | $0 direct where applicable | Public IPv4, NAT, transfer, endpoints, inter-AZ transfer; related resources dominate cost. |
| API Gateway / Lambda | 0 new | Historical report described usage offers, but current request/free-tier entitlement and limits were not fully verified for this architecture. | **Eligibility/allowance unverified; investigate** | Requests, Lambda duration/memory, VPC networking, logs, data transfer, authorizer/proxy invocations. |
| Data transfer | N/A | Account-wide free transfer allowance not verified. | **Unverified** | Internet egress, cross-AZ and inter-region traffic, image pulls and dashboard/API traffic. |
| Backups/snapshots | 0 by default | Storage offers/allowance unverified. Disabling backups avoids this line item but risks permanent data loss. | $0 only if none retained | Snapshot GB-month, automated backup storage over allowance, cross-region copies. Not suitable to disable for valuable data just to claim free. |
| EKS | 0 | Explicitly excluded; user requires kubeadm. | $0 if absent | EKS control-plane hourly charges in addition to node costs. |
| Promotional credits | Not counted as Free Tier | Account has finite remaining credits, distinct from Free Tier limits. | Excluded from eligibility calculation | Do not use credits to pay for usage outside applicable Free Tier allowances. |

### Published-price examples (not account-specific estimates)

- AWS lists public IPv4 at **$0.005/hour**, which is **$3.60 per 30-day month for one continuously assigned address**; a public bastion or public ALB/NAT addresses add this charge. See [Amazon VPC pricing](https://aws.amazon.com/vpc/pricing/).
- AWS lists gp3 baseline volume storage at **$0.08/GB-month** on its published general-purpose volumes page. At that example rate, a continuously provisioned 8 GiB volume is about **$0.64/month**, before snapshots/transfer/other options. Regional rates can differ; see [EBS general-purpose volume pricing](https://aws.amazon.com/ebs/general-purpose/).
- AWS's T3 product page shows `t3.micro` at **$0.0104/hour in us-east-1**, or about **$7.59 per 30-day month**. This is not the `eu-west-3` rate and cannot be substituted for regional pricing; it demonstrates that ordinary on-demand compute is metered absent a verified allowance. See [EC2 T3 pricing](https://aws.amazon.com/ec2/instance-types/t3/).

AWS says the Free account plan ends after six months or when credits are exhausted, whichever is first; after expiry, usage can be billed at standard rates (or resources/account access can be closed according to account-plan terms). See [AWS Free account plan](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html) and [avoiding charges after Free Tier](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/avoid-charges-after-free-tier.html).

Published pricing references must be checked again before any future plan: [EC2 pricing](https://aws.amazon.com/ec2/pricing/on-demand/), [EBS pricing](https://aws.amazon.com/ebs/pricing/), [VPC pricing](https://aws.amazon.com/vpc/pricing/), [public IPv4 pricing](https://aws.amazon.com/vpc/pricing/), [RDS pricing](https://aws.amazon.com/rds/postgresql/pricing/), [NAT Gateway pricing](https://aws.amazon.com/vpc/pricing/), [ELB pricing](https://aws.amazon.com/elasticloadbalancing/pricing/), [ECR pricing](https://aws.amazon.com/ecr/pricing/), [CloudWatch pricing](https://aws.amazon.com/cloudwatch/pricing/), [Route 53 pricing](https://aws.amazon.com/route53/pricing/), [S3 pricing](https://aws.amazon.com/s3/pricing/), [API Gateway pricing](https://aws.amazon.com/api-gateway/pricing/), [Lambda pricing](https://aws.amazon.com/lambda/pricing/), and [AWS Free Tier terms](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html). Public prices are not account-specific eligibility proof.

## Secure central bastion design

After verifying Free Tier eligibility and aggregate remaining usage, and obtaining exact AWS operation approval, the target administration path should be:

```mermaid
flowchart LR
  Laptop[Windows laptop]
  SSM[AWS Systems Manager Session Manager]
  Bastion[Dedicated bastion in public subnet or SSM-managed private host]
  K8s[Private kubeadm control plane and workers]
  DB[(Private shared PostgreSQL)]
  Grafana[Private Grafana]
  Argo[Private Argo CD]
  Apps[Private Go services]
  Laptop -->|IAM-authenticated SSM session; no inbound SSH| SSM
  SSM --> Bastion
  Bastion -->|private API endpoint / restricted RBAC| K8s
  Bastion -->|TCP 5432| DB
  Bastion -->|kubectl port-forward / SSH tunnel| Grafana
  Bastion -->|kubectl port-forward / SSH tunnel| Argo
  K8s --> Apps
  Apps -->|private TCP 5432| DB
  Laptop -->|HTTPS app endpoint, separate from bastion| Apps
```

Security design: no public PostgreSQL, Kubernetes API, Grafana, or Argo CD listener; no `0.0.0.0/0` management rules. Prefer SSM Session Manager over inbound SSH; require MFA/short-lived IAM credentials; allow bastion egress only to required private endpoints and package/update sources. Use a dedicated least-privilege Kubernetes RBAC identity and short-lived kubeconfig; do not grant service accounts cluster-admin. Keep the app's HTTPS ingress independent of the bastion. Grafana/Argo access should use SSM port forwarding or SSH local forwarding only if a public bastion is separately cost-approved.

### Laptop access patterns (future, not currently usable)

With SSM and a managed-instance target, use AWS CLI port forwarding to a bastion-side local proxy or use `AWS-StartPortForwardingSessionToRemoteHost` with an authorized managed node and private target. Example form (fill verified IDs only; do not run now):

```powershell
aws ssm start-session --target <managed-instance-id> --document-name AWS-StartPortForwardingSessionToRemoteHost --parameters '{"host":["<private-grafana-host>"],"portNumber":["3000"],"localPortNumber":["3000"]}' --region eu-west-3
# Browser: http://127.0.0.1:3000
```

Use the same pattern for Argo CD port 443 (local 8443) and PostgreSQL port 5432. Then, in a second PowerShell terminal:

```powershell
$env:PGPASSWORD = '<retrieve securely; never paste into shell history>'
psql -h 127.0.0.1 -p 5432 -U <authorized-db-role> -d restaurant_db
Remove-Item Env:PGPASSWORD
```

For Kubernetes administration, use SSM to reach the bastion shell and run `kubectl` with the restricted kubeconfig; do not expose the API server publicly. Helm, AWS CLI, Ansible, psql, Git, and optionally Docker/Argo CD CLIs should be installed idempotently by Ansible. Terraform should create the instance, IAM instance profile, SSM permissions, subnet placement, and narrow security groups; Ansible should configure tools/users/access from versioned playbooks. These resources are not prepared/applied in this change because cost feasibility is unresolved.

## Alternatives considered (historical strict-$0 analysis; not an eligibility decision)

1. **Use laptop Minikube** for local development when available. This avoids AWS usage and can complement, but does not replace, evaluating the requested AWS Free Tier deployment.
2. **Use an existing organization-managed cluster and bastion** only if its owner confirms no marginal charge, sufficient capacity, no shared quota/cost impact, and grants least-privilege access. This is an external dependency, not assumed available.
3. **Stop resources when unused** can reduce usage but is not continuous always-on infrastructure; storage/public-IP/backup usage may continue and must be counted against applicable limits.
4. **Use a self-hosted local/private lab** for kubeadm, PostgreSQL, Grafana, and Argo CD; expose only the dev app through an approved secure tunnel if needed. This avoids AWS infrastructure charges but has availability and laptop-network limitations.

## Bastion workflow deliverables status

Not implemented in this earlier report: Bastion Terraform, Ansible playbooks, Bastion SG rules, PowerShell connect/tunnel scripts, or AWS kubeconfig provisioning. The separate cloud draft now exists under `infra/terraform/kubeadm/` and `ansible/cloud/`; validate all resources against current Free Tier offers and remaining aggregate limits, then prepare the exact plan for review and approval. Do not treat list-price exposure as automatic disqualification.
