# AWS Free Tier eligibility review

- Agent name: aws_free_tier_review
- Assigned task: Read-only verification of account-specific AWS Free Tier eligibility, usage, regional instance options, and feasible compute for RAS kubeadm.
- Exact timestamp: 2026-12-07T12:29:46+02:00

## Actions and command evidence

- Read `AGENTS.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/aws-free-tier-audit.md`, and `docs/aws-kubeadm-cost-gate.md` before investigation.
- PASS — `aws freetier get-account-plan-state --region us-east-1 --no-cli-pager`: plan `FREE`, status `ACTIVE`, expiry `2027-02-02T15:16:41.098Z`. Credit balance observed but intentionally not repeated here; it is not an allowance and must not be used to infer eligibility.
- PASS — `aws account get-account-information --region us-east-1 --no-cli-pager`: account creation date `2026-07-31`, state ACTIVE. This is after AWS's `2025-07-15` transition to the new Free/Paid account plan offers.
- PASS — `aws freetier get-free-tier-usage --region us-east-1 --no-cli-pager`: current Always Free rows: Glue 310 forecast / 1,000,000 requests; SQS 4.43 / 1,000,000 requests; CloudWatch storage 0.0064 / 5 GB-Mo; CloudWatch ingestion 0.0309 / 5 GB; KMS 4.43 / 20,000 requests. No rows for EC2, EBS, ECR, ELB/public IPv4, or RDS. This absence alone is not proof of ineligibility.
- PASS — `aws freetier list-account-activities --region us-east-1 --max-results 100 --no-cli-pager`: the EC2 launch and RDS creation activities are marked completed and reward credits. They are credits, not resource-hour/storage allowances.
- PASS — `aws ec2 describe-instance-types --region eu-west-3 --filters Name=free-tier-eligible,Values=true --query 'InstanceTypes[*].[InstanceType,VCpuInfo.DefaultVCpus,MemoryInfo.SizeInMiB]' --output table --no-cli-pager`: marked types available in this region include c7i-flex.large (2 vCPU/4 GiB), m7i-flex.large (2/8 GiB), t3.micro (2/1 GiB), t3.small (2/2 GiB), t4g.micro (2/1 GiB), t4g.small (2/2 GiB), t8i.micro (2/1 GiB), and t8i.small (2/2 GiB). `free-tier-eligible` is a type label, not proof of this account's available allowance.
- PASS — `aws ec2 describe-instance-type-offerings --region eu-west-3 --location-type region --filters Name=location,Values=eu-west-3 --query 'InstanceTypeOfferings[*].InstanceType' --output text --no-cli-pager`: confirms a large set of instance types is offered in Paris; availability is not Free Tier eligibility evidence.
- No AWS resource mutations, Terraform plan/apply, image push, or deployment occurred.

## Offer interpretation

AWS's current account-plan docs state that Free-account plans have Always Free offers active, while paid plans may also have short-term trials. The EC2 page lists account-created-on/after-2025-07-15 instance types as eligible for six months or until credits are exhausted; its usage limit is the sign-up/activity credit program. EBS and ELB pages describe their new-customer offers alongside Free Tier credits. Therefore, although the account has EC2 instance types with the `free-tier-eligible` flag, I found no verified no-credit EC2 instance-hour allowance for this post-transition Free-plan account. Under this project rule, **no AWS EC2 compute path can currently be certified to comply without relying on credits**. This is based on the account's post-transition date, Free plan, offer terms, and absent usage allowance evidence—not merely on missing API rows or nonzero list price.

Sources (official AWS):
- Free Tier offer behavior by account plan: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html
- Plan comparison and restrictions: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html
- Account-specific usage tracking: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/tracking-free-tier-usage.html
- EC2 free-tier-eligible types and post-transition credit usage: https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html
- EBS offer and credits: https://aws.amazon.com/ebs/pricing/
- ELB trial/credit offer and public IPv4/data-transfer notes: https://aws.amazon.com/elasticloadbalancing/pricing/
- ECR offers: https://aws.amazon.com/ecr/pricing/
- AWS account Free Tier terms: https://aws.amazon.com/free/terms/

## Capacity and allowance findings

- The current cloud draft uses one Bastion, one control plane, and two workers: 4 instances × 730 hours ≈ 2,920 instance-hours/month, plus 175 GiB planned EBS (120 GiB EC2 roots and 55 GiB persistent claims). A three-instance reduced topology is still ≈ 2,190 instance-hours/month. No matching EC2/EBS account allowance or remaining quota was returned by the account Free Tier API.
- The draft's `t3.large` nodes are not in the Paris `free-tier-eligible` type results. The marked choices include small memory sizes (1–2 GiB) and `m7i-flex.large` at 8 GiB; the type label still does not certify account-funded free usage. These small shapes do not establish adequate capacity for kubeadm plus ten APIs, shared PostgreSQL, Argo CD, Prometheus/Grafana, and Flutter.
- ECR private-repository allowance, ALB hours/LCUs, public IPv4, RDS, data transfer, NAT, EBS/PVC/snapshot storage, and CloudWatch aggregate headroom for the proposed monitoring volume remain unverified for this account and region. Existing resources identified by the audit were not modified.
- Candidate alternative for registry only: ECR Public has an advertised Always Free storage/transfer allowance; verify public-image security and actual account/region terms before adopting it. It does not solve the absent verified EC2 compute allowance.
- Current account plan expires 2027-02-02. Any architecture that outlasts that plan also needs a verified post-expiry Always Free path; do not assume the plan's included credits continue.

## Result and next action

- Result: **BLOCKED for AWS provisioning under current evidence.** Account-specific Free Tier policy does not permit counting the finite credit balance as compute allowance. No compliant EC2 hours have been established, and there is no AWS-only alternative that preserves the user's EC2 + kubeadm workload requirement without EC2 compute.
- Remaining verification: Account Free Tier console offer detail/legacy eligibility confirms the Free Plan offer set; per-service EBS/ECR/ELB/RDS and transfer limits/aggregate usage; post-expiry offer availability. The account is confirmed created 2026-07-31, so legacy pre-2025 offers do not apply.
- Resolution/next action: Root should report the precise EC2 allowance blocker and preserve the current draft without creating resources. Do not propose deployment using credits, do not alter existing audited resources, and do not claim EC2 Free Tier compliance from the instance-type label.
- Files changed: `docs/agent-logs/codex-aws-free-tier-review.md` only. Shared log and checklist are owned by root.
