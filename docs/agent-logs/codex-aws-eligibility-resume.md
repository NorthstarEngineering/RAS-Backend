# AWS Free Tier eligibility recheck

## 2026-12-07T12:47:21+02:00

- Agent: `aws_eligibility`.
- Task: Read-only reconciliation of actual account Free Tier eligibility and AWS offer terms for the RAS kubeadm deployment in `eu-west-3`.
- Files inspected: `AGENTS.md`, `docs/PROJECT_CHECKLIST.md`, `docs/AI_SHARED_LOG.md`, `docs/aws-free-tier-audit.md`, and `docs/aws-kubeadm-cost-gate.md`.
- Files changed: this individual log only. No shared files were edited.
- Commands executed:
  - `aws freetier get-account-plan-state --region us-east-1 --no-cli-pager`
  - `aws account get-account-information --region us-east-1 --no-cli-pager`
  - `aws freetier get-free-tier-usage --region us-east-1 --no-cli-pager`
  - `aws freetier list-account-activities --region us-east-1 --max-results 100 --no-cli-pager`
  - `aws ec2 describe-instance-types --region eu-west-3 --filters Name=free-tier-eligible,Values=true --query 'InstanceTypes[*].[InstanceType,VCpuInfo.DefaultVCpus,MemoryInfo.SizeInMiB]' --output table --no-cli-pager`
- Result: PASS — all five read-only AWS CLI calls succeeded. No Terraform init/plan/apply, AWS mutation, publish, or deploy ran.

## Account evidence

- Account creation: `2026-07-31T05:42:02Z`; account ACTIVE.
- Account plan: `FREE / ACTIVE`, expiry `2027-02-02T15:16:41Z`.
- Free Tier usage rows returned for Glue, SQS, CloudWatch, SNS, and KMS. SNS includes an `eu-west-3` Always Free request row. There were no rows for EC2, EBS, ECR, ELB, public IPv4, or RDS. Missing rows alone do not prove ineligibility.
- EC2 and RDS onboarding activities show completed rewards as promotional credits, not usage-hour/storage allowances.
- Paris EC2 inventory marks `t3.micro`, `t3.small`, `t4g.micro`, `t4g.small`, `t8i.micro`, `t8i.small`, `c7i-flex.large`, and `m7i-flex.large` as `free-tier-eligible`. This is a SKU label and does not prove this account can run them without credits or that aggregate usage is covered.
- AWS's current Free Tier plan guide says Free-plan accounts have Always Free offers active; short-term trials are available on Paid plans. AWS's EC2 offer for accounts created on/after 2025-07-15 lasts six months or until credits are consumed. Since this account was created 2026-07-31 and is on the Free plan, I found no verified no-credit EC2 instance-hour allowance. EC2+kubeadm compute therefore cannot currently be certified within this project's allowance policy.

## Resource allowance matrix (account-specific)

| Resource | Account/region evidence | Decision for this project |
|---|---|---|
| EC2 | Post-transition account; EC2 offer is credit-backed; no EC2 Free Tier usage row; instance type labels are not account entitlement. | **NOT VERIFIED / BLOCKING.** No eligible compute route is verified independent of credits. Required kubeadm deployment must not be provisioned. |
| EBS | No EBS usage row. Public EBS Free Tier page advertises legacy/new-customer storage terms alongside the post-2025 credit plan; the account-specific Always Free allowance and remaining headroom are not exposed by this evidence. | **NOT VERIFIED.** Do not assume the generic 30-GB statement applies as an Always Free allowance to this account. Multi-node roots plus PostgreSQL/monitoring PVCs require an aggregate allowance calculation. |
| ECR Private | No account ECR usage row. AWS page describes 500 MB/month for new customers for one year; post-transition credit terms and account-specific availability remain unverified. | **NOT VERIFIED.** No private push. |
| ECR Public | AWS pricing page advertises 50 GB/month public storage Always Free and up to 5 TB/month internet transfer for authenticated pulls; in-region transfer to AWS compute is described as free. | **GENERIC ALWAYS-FREE CANDIDATE, account use still subject to offer/limit checks.** Public image visibility/security and exact storage/transfer must be reviewed; does not solve missing EC2 compute. No image was published. |
| Public IPv4 | AWS VPC documentation advertises 750 hours/month of public IPv4 usage with EC2 Free Tier; VPC price page states public IPv4 is metered hourly outside applicable coverage. Existing account already has an ALB-managed public address; usage must aggregate. | **NOT VERIFIED for new nodes.** The dependency on EC2 Free Tier entitlement and shared account use prevents certification. |
| Data transfer | AWS EC2 pricing advertises 100 GB/month data transfer out aggregated across services/regions, with exceptions and normal in-region/other traffic rules. | **GENERIC MONTHLY ALLOWANCE, remaining aggregate use not established by current CLI output.** NAT processing, inter-AZ transfer, cross-region ECR pulls, and other service charges are separate. |
| ELB / ALB | AWS ELB pricing presents 750 hours + LCU/data processing as a new-customer offer; after 2025-07-15 offer is credit-backed. Existing ALB is preserved. | **NOT VERIFIED for a new deployment under this policy.** Avoid new ALB until account offer and usage are proven. |
| NAT Gateway | No Always Free allowance was found in the account output; AWS pricing is hourly plus processing/IP charges. | **NOT VERIFIED; do not use.** |
| CloudWatch | Account output shows Always Free 5 GB/mo log storage and 5 GB/mo ingestion allowances with very low current forecast, plus actual Always Free usage in other services. | **PARTIAL ALLOWANCE VERIFIED.** Future aggregate headroom and added logging/metrics need continuous monitoring; this does not subsidize EC2-hosted Prometheus/Grafana compute/storage. |
| RDS | No RDS allowance row; RDS is not part of target architecture. | **Not applicable.** Do not substitute for the shared in-cluster PostgreSQL architecture. |
| SSM Standard | No account usage row checked in Free Tier API; SSM can reduce direct admin exposure but requires EC2 and managed-node networking. | **Not a compute alternative.** Confirm service/traffic details before any future use. |

## Conclusion and next action

- **Eligible compute route verified:** **No.** The account's post-transition Free plan plus credit-backed EC2 offer does not establish eligible instance hours without consuming promotional credits. The EC2+kubeadm architecture is blocked under the current rule; do not switch architecture silently or use credits.
- Generic Always Free candidates (notably ECR Public, CloudWatch limits, and aggregate internet data transfer) are not sufficient to host this application without a verified compute allowance. The Free plan expires on 2027-02-02, so any future proposal also needs a valid post-expiry account-access/usage path.
- Account-specific remaining EBS, ECR Private, public IPv4, ALB, and aggregate transfer allowances remain unknown. Billing/Free Tier console offer detail or authoritative account-level evidence is needed; no AWS mutation is authorized by this report.
- Preserve all existing audited AWS resources. Re-evaluate only if the owner supplies/obtains a qualifying EC2 allowance that is not promotional-credit-funded, or changes the project policy/architecture through an explicit decision.

Official sources reviewed:

- [AWS Free Tier plans and offers](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html)
- [AWS EC2 Free Tier usage](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html)
- [AWS EBS pricing and Free Tier terms](https://aws.amazon.com/ebs/pricing/)
- [AWS ECR pricing](https://aws.amazon.com/ecr/pricing/)
- [AWS ELB pricing](https://aws.amazon.com/elasticloadbalancing/pricing/)
- [AWS public IPv4 usage](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html)
- [AWS EC2 data transfer pricing](https://aws.amazon.com/ec2/pricing/on-demand/)
- [AWS CloudWatch pricing](https://aws.amazon.com/cloudwatch/pricing/)

## Live account recheck — 2026-12-07T12:57:05+02:00

- Agent: `/root/aws_free_tier`.
- Task: Recheck account-specific Free Tier state, EC2 Paris SKU inventory, and EC2/EBS allowance evidence using read-only AWS APIs; no plan or mutation.
- Commands: `aws sts get-caller-identity`; `aws account get-account-information`; `aws freetier get-account-plan-state --region us-east-1`; `aws freetier get-free-tier-usage --region us-east-1`; `aws ec2 describe-instance-types --region eu-west-3 --filters Name=free-tier-eligible,Values=true ...`; `aws ec2 describe-addresses --region eu-west-3 ...`; `aws ec2 describe-volumes --region eu-west-3 ...`.
- Result: PASS — account is ACTIVE, created `2026-07-31`, plan `FREE/ACTIVE` through `2027-02-02`; displayed credit balance is $98.701737 (not treated as an allowance). Free Tier API again returned Always Free rows for Glue, SQS, CloudWatch, SNS and KMS, with no EC2/EBS/ECR/ELB/RDS rows. Paris EC2 API labels t3.micro/small, t4g.micro/small, t8i.micro/small, c7i-flex.large and m7i-flex.large `free-tier-eligible`; labels alone do not establish account allowance. One existing EIP and no EBS volumes were returned in eu-west-3, consistent with earlier inventory.
- AWS current documentation rechecked: Free-plan accounts have Always Free offers active; EC2 benefits for accounts created on/after 2025-07-15 list eligible SKU labels but end after six months or when credits are used. The account is post-transition and no standalone EC2 instance-hour entitlement independent of credits was found. Thus this refresh does not lift the EC2+kubeadm deployment gate. This is not a conclusion based solely on missing API rows; it follows the account plan, account creation date, credit-backed EC2 terms, and lack of a separate entitlement signal.
- Problem/next action: No verified no-credit EC2 allowance and no account-specific EBS allowance/headroom. Do not provision EC2 or dependent storage. AWS mutation, Terraform plan/apply, publish, and deployment were not performed. Eligibility must be revisited only with account evidence establishing covered usage independent of promotional credits.
- Files changed: this individual report only.
- Sources: https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier.html ; https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html
