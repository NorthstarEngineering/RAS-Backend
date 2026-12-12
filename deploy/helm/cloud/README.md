# RAS cloud Helm and Argo CD applications

This directory contains the charts and Argo CD child Applications used by the manual kubeadm full-build workflow.

## Application graph

- PostgreSQL StatefulSet with TLS and local-path persistent volume.
- Database bootstrap and Goose migration Jobs.
- Ten Go API deployments and ClusterIP Services.
- Traefik ingress on HTTP NodePort 30080, reached only through the CloudFront-restricted ALB origin.
- Prometheus and Grafana with local-path PVCs, blackbox exporter probes, dashboard configuration, and a dedicated existingSecret for the Grafana administrator.
- Loki single-binary deployment with local-path persistence.
- Grafana Alloy collector that discovers Kubernetes pods and forwards container logs to Loki.
- Flutter web frontend served by Nginx on port 8080.

The root Application is applied by Ansible only after the namespace, runtime secrets, PostgreSQL TLS Secrets, ECR credential provider, and local-path StorageClass are prepared. Child Applications are synchronized in waves; the workflow waits for them to report Healthy and Synced.

## Runtime credentials and image pulls

The deployment workflow builds immutable images tagged with the exact backend commit SHA and pushes them to stack-scoped ECR repositories. Kubelet uses the official ECR credential-provider plugin and EC2 node role to pull images without storing long-lived credentials in Kubernetes.

The runtime Secret `ras-cloud-secrets` contains database passwords, `JWT_SECRET`, and the guarded CEO bootstrap values. It is created by Ansible from GitHub environment secrets; it is not committed.

## Public and private access

CloudFront provides the browser-facing HTTPS default domain. Its ALB origin is restricted to CloudFront origin-facing IP ranges. Traefik routes the Flutter app and API prefixes through the same origin, avoiding browser CORS configuration. The ALB origin hop is HTTP; CloudFront viewer traffic is HTTPS.

Kubernetes API, Argo CD, Grafana, PostgreSQL, and Loki remain private. Do not expose these administration services through public ingress.

## Storage and backups

PostgreSQL, Prometheus, Grafana, and Loki use the local-path StorageClass on encrypted EC2 root volumes. PVCs are retained during chart removal, but local-path is not HA storage and node/stack destruction can make data unavailable. The teardown workflow requires explicit confirmation of database data loss. Production durability requires a separate EBS CSI/backup/restore design.

## Validation boundary

Helm lint/render, Terraform validation, and Ansible syntax-check are static checks. Actual Argo synchronization, persistent volume binding, PostgreSQL migration, all ten API health checks, log ingestion into Loki, frontend access, and CEO login require a successful manual deployment run.
