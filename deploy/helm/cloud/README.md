# RAS cloud Helm and Argo CD deployment

These Helm charts and Argo CD Applications are deployment source, not evidence of a running cluster. They describe a shared PostgreSQL database, migration/bootstrap Jobs, ten Go API services, Traefik ingress, Prometheus, Grafana, blackbox probes, and observability configuration.

## Deployment prerequisites

- A provisioned kubeadm cluster with working Cilium networking.
- A functioning persistent StorageClass. PostgreSQL and Prometheus/Grafana currently request `gp3-encrypted-retain`; the EBS CSI driver and its least-privilege controller identity are not yet integrated.
- Kubernetes Secret `ras-cloud-secrets` containing database passwords, `JWT_SECRET`, and CEO seed values. The password must be supplied through a GitHub environment secret and must never be committed to SQL, Terraform variables files, or workflow source.
- PostgreSQL TLS server/client CA Secrets with a certificate whose SAN matches `postgres.ras.svc.cluster.local`.
- ECR images published for all ten APIs and the Goose migration runner.
- Argo CD access to the source repository and successful child-Application reconciliation.
- A reviewed application access path. The ALB is disabled because no domain, ACM certificate, or allowlist was provided; Traefik NodePort is private and currently has no verified public browser endpoint.

## Monitoring status

Prometheus and Grafana Application definitions exist. Their PVCs depend on the missing StorageClass. Alertmanager currently expects the `ras-alertmanager-webhook` Secret; a real receiver URL and delivery path are not configured. Loki is not yet integrated. Therefore the monitoring stack is not deployment-ready.

## Frontend status

The Flutter frontend lives in the separate `NorthstarEngineering/RAS-Mobile-Frontend` repository. This backend PR does not yet build/publish a web frontend image, provide a frontend Helm chart, wire its ingress/API origin, or verify a browser endpoint.

## Validation boundary

Chart lint/render and manifest inspection are static checks. No Argo sync, database migration, API deployment, monitoring deployment, frontend deployment, or live health check has been completed for this kubeadm environment.

See [KUBEADM_COMPLETION_MATRIX.md](../../../docs/deployment/KUBEADM_COMPLETION_MATRIX.md) for the current complete/incomplete requirement ledger.
