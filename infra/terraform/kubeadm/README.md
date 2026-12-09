# RAS kubeadm cloud draft — Free Tier review required

This is an isolated kubeadm infrastructure draft with a private SSM-managed bastion, ECR, and an HTTPS application load balancer. It has not been deployed. The AWS account's applicable Free Tier does not currently verify coverage for the compute and metered dependencies required by this topology.

## Hard gates

- This work does not run `terraform plan`, `terraform apply`, or AWS CLI/SDK mutations. Local `terraform init`/`validate` are allowed. The owner's standing authorization applies to isolated resource creation only when actual Free Tier coverage and aggregate remaining allowance are verified.
- This root has no backend block, no reference to `infra/terraform/dev`, and no shared state. Its local state remains separate from legacy state.
- The `free_tier_allowance_verified` input defaults to `false` and validation blocks planning until changed. It is only a local interlock; changing it does not prove Free Tier coverage. The root `AGENTS.md` grants standing authorization for eligible, isolated resource creation, but does not permit usage outside verified allowances.
- Promotional credits are not Free Tier allowances and must not cover otherwise-paid usage. Verify account/region eligibility and remaining aggregate quotas; covered usage with nonzero public list price is acceptable.

## Cost-bearing resources represented

The Terraform describes a VPC, public and private subnets, Internet Gateway, optional NAT Gateway and Elastic IP, optional Application Load Balancer, private SSM Bastion, kubeadm control plane/workers, EBS volumes, ECR repositories, and IAM resources. Compute, NAT processing/hourly charges, EBS, public IPv4, ALB hours/LCUs, ECR storage, and data transfer all incur potential charges; see the cost report. The `ebs_csi_controller_role_arn` output is a dedicated optional IRSA role scoped to the upstream `AmazonEBSCSIDriverPolicyV2`, which limits volume/snapshot management to CSI-tagged resources. It requires a pre-existing public OIDC issuer and IAM provider plus the self-managed `amazon-eks-pod-identity-webhook`; this root does not configure them and the role defaults off. Do not attach CSI permissions to all node roles.

The optional Bastion operator IAM policy only allows SSM sessions against this stack's Bastion and named Session Manager documents; it is not attached to a human IAM principal. Its session cleanup permission uses the `aws:username` variable and is suitable for an IAM user; federated role callers need a separately reviewed policy scoped to their session-name format. The Bastion's instance role can start SSM sessions to nodes tagged as this project's control plane or workers; it has no broad `TerminateSession`/`ResumeSession` permission. The generated Kubernetes kubeconfig is a separate one-hour bearer-token identity with namespace-scoped read/port-forward RBAC and no Secret, workload mutation, ClusterRole, or cluster-admin permission. Account-specific Free Tier eligibility and remaining usage are not yet verified; list price is not itself a Free Tier determination.

No Terraform plan or apply has been run. Before provisioning, verify each resource's account/region Free Tier eligibility and aggregate remaining allowance. Standing authorization applies only when those conditions are met.

## Exact Terraform resource Free Tier status — 2026-12-08

| Terraform resources/configuration | Default quantity | Account Free Tier status |
|---|---:|---|
| VPC, Internet Gateway, subnets, route tables/associations, security groups/rules, IAM roles/policies/profiles | 1 VPC, 1 IGW, 4 subnets, 2 route tables, 3 security groups, IAM scaffold | No direct hourly resource charge is normally incurred for these objects. This is not a compute allowance and does not cover traffic, public IPv4, or attached services. |
| EC2 Bastion, control plane, workers | 4 total when `enable_cluster_compute=true`: 1 `t3.small`, 1 `t3.large`, 2 `t3.large` | **Not verified as covered for this account.** The account's post-2025 Free plan has no verified EC2 instance-hour allowance independent of credits. Do not enable under the current policy. |
| EBS gp3 root volumes | 4 × 30 GiB when compute is enabled | **Not verified as covered.** Provisioned EBS capacity and snapshots can be billed. |
| NAT Gateway and Elastic IP | 1 each when `enable_nat_gateway=true` | **Not verified as covered; metered hourly and by data processed/public IPv4.** |
| Application Load Balancer, target group, listeners, public IPv4 | 1 ALB when `enable_application_alb=true` | **Not verified as covered; ALB hours/LCUs and public IPv4 can be billed.** |
| Private ECR repositories | 11 when `enable_ecr=true` | **Not verified as covered for this account.** Storage and transfer limits must be checked. |
| PostgreSQL | No Terraform RDS resource; Helm deploys one StatefulSet with a 30 GiB gp3 PVC | **Not verified as covered.** PVC uses EBS capacity; no RDS is created by this Terraform root. |

The compute/NAT/ECR validation requires all three toggles together; ALB is separately opt-in. All are disabled in `terraform.tfvars.example`. As configured by default, this root does not deploy the backend or Kubernetes; it only describes network and IAM scaffolding, and `free_tier_allowance_verified=false` intentionally blocks a Terraform plan. **The complete Terraform-backed deployment is not Free Tier verified for this AWS account.**

## Target topology

```mermaid
flowchart LR
  Laptop[Windows laptop] -->|AWS SSM session| Bastion[Private Bastion]
  Bastion -->|private 6443 / SSH| CP[Private kubeadm control plane]
  Bastion -->|kubectl port-forward / psql| Services[Private cluster services and PostgreSQL]
  Internet -->|HTTPS| ALB[Public ALB]
  ALB -->|HTTP NodePort 30080| Workers[Private kubeadm workers]
  Workers -->|private networking| DB[(One shared PostgreSQL PVC)]
  Workers -->|image pulls| ECR[Private ECR]
  PrivateNodes[Private nodes and Bastion] -->|package / SSM / ECR egress| NAT[NAT Gateway]
  NAT --> IGW[Internet Gateway]
```

The ALB is the application entry point and is not routed through the Bastion. Kubernetes API, PostgreSQL, Grafana, and Argo CD remain private. Bastion ingress is SSM-only; it has no public IPv4 and no inbound SSH rule. A NAT Gateway is included for private-node bootstrap/updates, SSM, and image pulls; it is a recurring cost and requires verification of account/region Free Tier coverage and aggregate usage.

## Bootstrap order after Free Tier eligibility is verified

1. Verify account/region eligibility, available allowance, aggregate use, and indirect costs for every enabled resource; do not count finite credits.
2. Provision this root in a new environment/state only if each enabled resource is covered by the verified allowance.
3. Review `ansible/cloud/README.md`. The gated playbook installs prerequisites, initializes one control plane, installs Cilium, joins workers, and installs private Argo CD. It requires operator-provided verified binary checksums, a verified Cilium/Kubernetes compatibility selection, and approved host connectivity.
4. The local Windows connection is prepared under `ansible/cloud/scripts/`: `Connect-RasBastion.ps1` opens an SSM shell; `Start-RasSsmPortForward.ps1` opens an SSM local-port tunnel to a port-forward listener on Bastion loopback. An authorized AWS caller policy must be attached outside this root; no AWS principal is changed here. Ansible node connection remains incomplete (no tested SSM ProxyCommand/connection plugin or controller-to-host path).
5. `ansible/cloud/bastion-access.yml` can create a short-lived read-only observer identity after the three target namespaces exist. It writes only `/etc/ras/observer.kubeconfig` on the Bastion (root mode 0600); the token lasts one hour and is held in Ansible process memory with `no_log`. RBAC grants read access to workload objects and logs in `ras`, and port-forward creation in `ras`, `monitoring`, and `argocd`; cluster-scoped rights are limited to node, namespace, and StorageClass reads. It cannot read Secrets or mutate workloads. Direct Helm writes are intentionally not granted; GitOps/Argo is the deployment path.
6. To tunnel a dashboard or database, first run a `kubectl port-forward --address 127.0.0.1 ...` from a separate Bastion SSM shell using the observer kubeconfig, then run the PowerShell SSM port-forward script from Windows. Use only internal service names and local ports; never publish Grafana, Argo CD, PostgreSQL, or the Kubernetes API. PostgreSQL clients must use `sslmode=verify-full` with the chart owner's CA Secret (`ras-postgres-client-ca`) and the hostname `postgres.ras.svc.cluster.local`. Database credentials are not part of the observer identity and must be supplied through an approved secret retrieval method.
7. The play installs Argo CD 10.20.4 on the control plane with private ClusterIP services only. It does not copy `/etc/kubernetes/admin.conf` to the Bastion. Review `deploy/helm/cloud/README.md` for external Argo repo credentials/root sync and the planned private access workflow.
8. PostgreSQL, ECR kubelet auth, HTTPS ingress/controller IAM, TLS backup/recovery and Alertmanager receiver integration remain chart/runtime dependencies. Review the chart documentation; static chart validation is not runtime evidence.
9. The manual workflow is test/build-only. It cannot publish images, change Git, deploy, or synchronize Argo CD. Any future publisher/deployer must preserve the Free Tier eligibility and aggregate-usage gate.

## Current readiness

Terraform was initialized with its backend disabled, and local `terraform validate` passed. No Terraform plan/apply was run. The AWS account audit is read-only; no AWS resource was changed. Local Terraform formatting/validation, YAML parsing, and Helm lint/template checks are static checks only. Local Ansible syntax-check is blocked because Windows Python 3.14 Ansible fails with WinError 87/1; a Linux syntax-check was added to the GitHub validation workflow but has not yet run. Remote bootstrap, service-account OIDC/webhook, worker joins, storage, ingress, image pulls, monitoring, and Argo reconciliation remain unverified. The design is not production-ready and does not establish whether actual usage fits applicable Free Tier limits.
