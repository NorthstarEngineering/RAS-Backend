# Kubeadm deployment completion matrix

**Updated:** 2026-12-12  
**Pull request:** #45 — Make RAS development rebuild seed and SSH-ready  
**Scope:** isolated EC2 + kubeadm + Helm + Argo CD deployment. This matrix distinguishes source changes from a verified AWS deployment.

## Current result

**Not ready for the operator to run yet.** The changes below improve Terraform repeatability, but neither a successful Terraform apply nor a complete Kubernetes/application deployment has been demonstrated. Do not treat static source changes as a successful deployment.

## Requirement matrix

| Requirement | Status | Evidence / remaining work |
|---|---|---|
| Remove the Free Tier eligibility gate | Complete in kubeadm Terraform/Ansible source | The kubeadm compute/NAT/ECR toggles are enabled by default and the explicit Free Tier validation was removed. |
| Ubuntu 24.04 AMI | Improved; static only | Terraform now resolves Canonical's regional SSM AMI parameter when `ami_id` is empty. No live AMI lookup or EC2 launch has been run. |
| Dedicated Terraform remote state | Configured; unverified | Kubeadm root now declares an S3 backend. The deploy/destroy workflows still need to initialize the exact isolated key, and the GitHub role needs verified S3 state/lock access. |
| EC2 key pair `depi-task` | Configured; unverified | Terraform attaches the named key pair. The key pair must exist in eu-west-3; the local PEM must remain at `C:\\Users\\myfin\\.ssh\\depi-task.pem`. |
| Terminal SSH access | Documented; unverified | SSM tunnel + local PEM instructions exist. Operator SSM permissions, Session Manager plugin, SSM online state, and actual SSH handshake are not yet verified. |
| kubeadm control plane and workers | Incomplete | Terraform defines EC2 instances, but no end-to-end workflow has yet provisioned them and completed kubeadm init/join. |
| Kubernetes / Cilium compatibility | Improved; static only | Kubernetes default is pinned to 1.36 to align with the stable Cilium 1.20 compatibility matrix. Runtime bootstrap remains untested. |
| Helm | Improved; static only | Ansible's Helm pin was moved to 3.22.1. Its checksum is not yet wired through a tested workflow execution. |
| Argo CD | Incomplete | Playbook tasks exist, but the workflow has not connected to private nodes, installed Argo CD, synced the root Application, or checked child Application health. |
| PostgreSQL + migrations + seed fixtures | Incomplete | Charts and migration/seed assets exist. Cloud secret creation, storage provisioning, migration Job completion, and database readiness are not yet wired and verified end to end. |
| CEO account | Source support exists; secret not configured/verified | Auth supports guarded CEO bootstrap. Configure `TF_VAR_APP_SECRET_JSON` as a GitHub environment secret with `SEED_CEO_NAME`, `SEED_CEO_EMAIL=omar@gmail.com`, and `SEED_CEO_PASSWORD`. The password must not be committed to Terraform, SQL, or workflow source. |
| Ten backend APIs | Manifests/build assets exist; deployment incomplete | Ten service charts/images are present, but ECR publish, Argo sync, and ten live health checks have not been verified for kubeadm. |
| Prometheus | Chart/Application source exists; deployment incomplete | Needs a functioning persistent StorageClass and successful Argo sync/target checks. |
| Grafana | Chart/Application source exists; deployment incomplete | Needs a functioning persistent StorageClass and successful Argo sync/login check. |
| Loki | Incomplete | No complete Loki Argo Application/chart/storage integration is present in the kubeadm app-of-apps. |
| Frontend | Incomplete | The separate Flutter repository has no verified kubeadm frontend image/chart, public/private ingress wiring, or deployed web endpoint in this PR. |
| Application ingress / browser URL | Incomplete | The ALB is disabled because no domain/ACM certificate/allowlist was supplied. Traefik is defined, but a user-facing endpoint and access procedure are not yet verified. |
| Health checks and seeded login | Incomplete | No cloud deployment report exists for all ten APIs, CEO login, JWT-protected route, frontend, and monitoring. |
| Complete termination workflow | Incomplete | Existing `terminate-everything.yml` only targets the legacy `infra/terraform/dev` state. A matching kubeadm destroy workflow with isolated-state and ownership checks still needs to be added and validated. |
| Full lifecycle verification | Not verified | No workflow has been dispatched, no AWS resources have been created/destroyed by this PR, and no end-to-end runtime evidence exists. |

## Changes made in this PR

- Added Canonical Ubuntu 24.04 regional SSM AMI resolution as the default, eliminating the invalid example AMI placeholder.
- Added a dedicated S3 backend declaration to the kubeadm Terraform root; it is separate from the legacy `infra/terraform/dev` state.
- Made `ami_id` an optional override rather than a required placeholder.
- Aligned the kubeadm Kubernetes minor default and Ansible package repository to 1.36.
- Updated the Ansible Helm version pin to 3.22.1.
- Preserved the `depi-task` EC2 key-pair name and laptop-only PEM handling.

## Required before first run

1. Add/verify the GitHub environment variable `AWS_TERRAFORM_ROLE_TO_ASSUME` and ensure its role can provision and destroy only this kubeadm stack, use the dedicated S3 state key/lock, and use SSM.
2. Verify EC2 key pair `depi-task` exists in eu-west-3 and the operator has the matching PEM locally.
3. Configure the GitHub environment secret `TF_VAR_APP_SECRET_JSON` with all database credentials, a JWT secret, and the CEO seed values. Do not paste plaintext credentials into the repository.
4. Finish and test the paired kubeadm deploy/destroy workflows, SSM-to-Ansible transport, storage driver/StorageClass, Loki, and frontend release path.
5. Run validation and review the workflow checks before any manual dispatch.

No AWS deployment or termination was performed while making these source changes.
