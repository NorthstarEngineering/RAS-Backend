# Cloud kubeadm Ansible automation

This directory contains host configuration for a private self-managed kubeadm cluster. The explicit Free Tier eligibility gate has been removed as requested. Normal operational safeguards remain: exact target inventory, supported Ubuntu version, pinned component checksums, and compatibility checks.

## Playbook sequence

`site.yml` is intended to:

1. Validate one Bastion, one control plane, and at least one worker.
2. Install containerd and Kubernetes packages on nodes.
3. Initialize one kubeadm control plane.
4. Install Cilium from a pinned Helm chart.
5. Join workers using short-lived kubeadm tokens hidden by Ansible `no_log`.
6. Install Argo CD with private ClusterIP services and apply the root GitOps Application.
7. Install optional administration tools on Bastion when that play is included.

The playbook has not been executed against the AWS instances. The automated workflow still needs to provide a working private-node transport and all required pinned checksum/compatibility variables. The existing laptop access path uses SSM and the local `depi-task.pem`; do not commit that PEM.

## Remaining cloud integration

- GitHub Actions OIDC role permissions for the dedicated kubeadm Terraform state and resource lifecycle.
- Tested SSM-to-Ansible connectivity from the GitHub runner to private instances.
- EBS CSI and the `gp3-encrypted-retain` StorageClass required by the PostgreSQL and monitoring charts.
- Creation of the Kubernetes application Secret from the GitHub environment secret, including CEO seed values.
- Argo child Application sync and health verification.
- Loki, frontend deployment, application endpoint, and complete deploy/destroy workflows.

The current status is maintained in [KUBEADM_COMPLETION_MATRIX.md](../../docs/deployment/KUBEADM_COMPLETION_MATRIX.md). Static Ansible syntax validation and live cloud execution remain outstanding.
