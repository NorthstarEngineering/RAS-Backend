# Cloud kubeadm Ansible automation

The manual deployment workflow provisions EC2 with Terraform, waits for all nodes to become SSM Online, then runs this playbook using the `amazon.aws.aws_ssm` connection plugin. A dedicated encrypted, non-versioned S3 transfer bucket is used for temporary Ansible module files; it is separate from the Terraform state bucket.

## Bootstrap sequence

1. Validate the Bastion, one control plane, and worker inventory.
2. Install containerd and Kubernetes 1.36 packages.
3. Initialize the control plane and join workers.
4. Install Cilium 1.20.5 from the pinned Helm chart.
5. Install the official Kubernetes ECR credential-provider binary on every node and configure kubelet to obtain/refresh ECR credentials using the EC2 node role.
6. Install the Rancher local-path provisioner and set its StorageClass reclaim policy to Retain.
7. Install private Argo CD.
8. Create the application namespace, runtime Secret, and PostgreSQL CA/server TLS Secrets.
9. Apply the root Argo CD Application with immutable ECR registry, repository prefix, and commit SHA.
10. Wait for all child Applications, PostgreSQL, and all ten API health endpoints.

## Security and credentials

- The private `depi-task.pem` is never transferred to GitHub Actions or committed.
- Grafana's administrator password comes from `GRAFANA_ADMIN_PASSWORD` in the GitHub environment secret bundle and is stored in its own `grafana-admin` Secret, not injected into API pods. The initial CEO password comes from GitHub environment secret `RAS_CEO_INITIAL_PASSWORD`; it is merged into the Kubernetes Secret at runtime only.
- `TF_VAR_APP_SECRET_JSON` provides the JWT secret and database passwords.
- PostgreSQL server TLS uses a private CA and a certificate SAN for `postgres.ras.svc.cluster.local`.
- Argo CD, Kubernetes API, Grafana, and PostgreSQL remain private. Use SSM port forwarding for administration.
- ECR pulls use the node IAM role and kubelet credential provider, not an expiring 12-hour static imagePullSecret.

See [KUBEADM_FULL_BUILD_WORKFLOW.md](../../docs/deployment/KUBEADM_FULL_BUILD_WORKFLOW.md) for exact variables, secrets, and workflow dispatch instructions.

## Validation boundary

Ansible syntax validation and runtime execution are separate. The workflow runs syntax-check before connecting to the private nodes. The actual kubeadm join, Argo reconciliation, storage, PostgreSQL migration, and API smoke tests are only proven by a successful manual deployment run.
