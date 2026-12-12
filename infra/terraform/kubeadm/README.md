# RAS kubeadm cloud infrastructure

This Terraform root creates the isolated self-managed Kubernetes environment used by the manual full-build workflow. It uses a dedicated remote state key, separate from the legacy development Terraform state.

## Infrastructure

- VPC with two public and two private subnets, Internet Gateway, and NAT Gateway.
- Private SSM-managed Bastion, one kubeadm control plane, and two workers by default.
- Encrypted gp3 root volumes (80 GiB by default) for the nodes.
- Private ECR repositories for ten Go APIs, Goose migrations, and Flutter web.
- Existing EC2 key-pair name `depi-task`; the PEM remains on the operator laptop.
- Ubuntu 24.04 AMI auto-resolved from Canonical's regional SSM parameter unless an explicit AMI override is supplied.
- Dedicated encrypted, public-access-blocked, non-versioned S3 bucket for temporary Ansible-over-SSM module transfer.
- CloudFront HTTPS default-domain endpoint with an ALB HTTP origin restricted to CloudFront origin-facing IP ranges.

## State isolation

The workflow initializes this root with:

```text
bucket = ras-backend-tfstate-109573999710-eu-west-3
key    = ras-kubeadm/terraform.tfstate
region = eu-west-3
```

The shared state bucket is not part of this Terraform root and is never deleted by the kubeadm termination workflow. The dedicated SSM transfer bucket is a separate resource in this root and is removed during teardown.

## Kubernetes and application components

The paired workflows configure kubeadm 1.36, Cilium 1.20.5, Helm 3.22.1, Argo CD, the Kubernetes ECR credential provider, and the Rancher local-path provisioner. Argo CD deploys PostgreSQL, migrations, all ten APIs, Traefik, Prometheus, Grafana, Loki, Grafana Alloy, and the Flutter frontend.

PostgreSQL and monitoring PVCs use local-path on encrypted node root EBS volumes. This is not HA storage and is not an independent backup. The destroy workflow requires explicit database data-loss confirmation.

See:
- [KUBEADM_FULL_BUILD_WORKFLOW.md](../../../docs/deployment/KUBEADM_FULL_BUILD_WORKFLOW.md) for GitHub environment setup, manual deployment, and teardown.
- [KUBEADM_COMPLETION_MATRIX.md](../../../docs/deployment/KUBEADM_COMPLETION_MATRIX.md) for requirement status.
- [KUBEADM_TERMINAL_ACCESS.md](../../../docs/deployment/KUBEADM_TERMINAL_ACCESS.md) for the local PEM + SSM terminal tunnel.

## Verification boundary

The source includes the deployment and teardown workflows. Static CI must pass before merge. No AWS apply, cluster bootstrap, Argo synchronization, public health/login check, or teardown is claimed until the operator runs the corresponding manual workflow successfully.
