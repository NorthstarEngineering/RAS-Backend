# Argo CD cloud deployment

Argo CD is installed by `ansible/cloud/site.yml` using the pinned community chart version 10.20.6 and Argo CD image tag v3.6.6. The CLI is pinned to v3.6.6. Argo CD runs only with private ClusterIP services; no public Argo CD ingress or ALB route is configured.

## GitOps source

The root Application is `application.yaml` and points to the public `NorthstarEngineering/RAS-Backend` repository at `main`, under `deploy/helm/cloud/argocd/applications`. No Git credential Secret is needed for this public source repository. The chart values keep admin endpoints private and enable health-aware Application status for app-of-apps sync waves.

## Application set

The root chart creates child Applications for:
- Traefik ingress.
- PostgreSQL and database migration Jobs.
- Ten Go APIs.
- Prometheus/Grafana and observability configuration.
- Loki and Grafana Alloy.
- Flutter web frontend.

The deployment workflow waits for the required child Applications to report Healthy and Synced.

## Access

Use the SSM tunnel and the local `depi-task.pem` procedure documented in [KUBEADM_TERMINAL_ACCESS.md](../../../docs/deployment/KUBEADM_TERMINAL_ACCESS.md). Do not expose Argo CD, Kubernetes API, Grafana, or PostgreSQL publicly.

## Credentials

The public Git repository requires no credentials. Runtime database/JWT/CEO secrets are provisioned separately by Ansible from GitHub environment secrets; do not put credentials in Argo CD values or Git.
