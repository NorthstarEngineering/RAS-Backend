# RAS kubeadm terminal and application access (Windows PowerShell)

## EC2 key pair

Terraform attaches the existing EC2 key pair named `depi-task` to the Bastion, control-plane, and worker instances. Keep the matching private key only on your laptop:

```text
C:\Users\myfin\.ssh\depi-task.pem
```

Never commit or upload the PEM. Terraform receives only the AWS key-pair name; GitHub Actions cannot access a file stored on your laptop.

## Requirements

- AWS CLI v2 configured for the correct AWS account and `eu-west-3`.
- Session Manager plugin installed on Windows.
- The operator IAM identity needs `ssm:StartSession` permission for `AWS-StartPortForwardingSessionToRemoteHost`, plus permission to resume/terminate its own session and describe EC2/SSM instances.
- The EC2 key pair `depi-task` must exist in `eu-west-3`, and the PEM must match it.

## Read Terraform outputs

From the initialized `infra/terraform/kubeadm` directory:

```powershell
$bastion = terraform output -raw bastion_instance_id
$controlPlaneIp = terraform output -raw private_control_plane_ip
$applicationUrl = terraform output -raw application_url
$applicationUrl
```

## Window 1: open the SSM tunnel

Keep this PowerShell window open:

```powershell
$Parameters = @{
  host            = @($controlPlaneIp)
  portNumber      = @("22")
  localPortNumber = @("2222")
} | ConvertTo-Json -Compress

aws ssm start-session --region eu-west-3 --target $bastion `
  --document-name AWS-StartPortForwardingSessionToRemoteHost `
  --parameters $Parameters
```

## Window 2: SSH using the local PEM

```powershell
$Pem = "$HOME\.ssh\depi-task.pem"
ssh -i $Pem -p 2222 -o IdentitiesOnly=yes ubuntu@127.0.0.1
```

Verify the SSH host fingerprint through your trusted AWS administration channel before accepting it. Do not disable host-key checking globally.

## Run kubectl and Helm

After SSH connects:

```bash
sudo -i
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl get nodes -o wide
kubectl get pods -A
helm list -A
kubectl get applications -n argocd
```

Exit SSH, then press Ctrl+C in the SSM tunnel window.

## Private monitoring and GitOps dashboards

Keep the SSM tunnel to the control plane on local port 2222 open. In the SSH session on the control plane, start one port-forward at a time:

```bash
# Grafana
kubectl -n monitoring port-forward --address 127.0.0.1 svc/kube-prometheus-stack-grafana 13000:80

# Prometheus (run in a separate SSH session)
kubectl -n monitoring port-forward --address 127.0.0.1 svc/kube-prometheus-stack-kube-prometheus-prometheus 19090:9090

# Loki (run in a separate SSH session)
kubectl -n monitoring port-forward --address 127.0.0.1 svc/loki 13100:3100

# Argo CD (run in a separate SSH session)
kubectl -n argocd port-forward --address 127.0.0.1 svc/argocd-server 18443:443
```

For each selected port-forward, open another Windows PowerShell window and create a local SSH forward through the already-open SSM tunnel. Example for Grafana:

```powershell
ssh -i "$HOME\.ssh\depi-task.pem" -p 2222 -N -L 13000:127.0.0.1:13000 ubuntu@127.0.0.1
```

Then open `http://127.0.0.1:13000`. Grafana username is `admin`; its password is the `GRAFANA_ADMIN_PASSWORD` value you configured in GitHub Secrets. Use the same pattern with local ports `19090`, `13100`, and `18443` for Prometheus, Loki, and Argo CD. Argo CD uses HTTPS with its generated certificate, so the browser may show a local certificate warning.

To retrieve the initial Argo CD admin password directly on the control plane, run:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```

Treat that password as sensitive and do not paste it into chat or commit it. The Kubernetes API, PostgreSQL, Grafana, Prometheus, Loki, and Argo CD remain private; use these tunnels rather than public ingress.

## Public application URL

The full deployment workflow publishes the Flutter web app behind a CloudFront HTTPS default domain and routes API paths through the ALB/Traefik ingress. The ALB accepts origin traffic only from CloudFront's managed origin-facing prefix list. The CloudFront-to-ALB origin hop is HTTP; the browser-facing endpoint is HTTPS. Admin endpoints (Kubernetes API, PostgreSQL, Grafana, and Argo CD) remain private and should be accessed through the SSM tunnel/port-forward procedures, not exposed publicly.

## CEO account and secrets

The initial CEO account is `omar@gmail.com`. The workflow reads the initial password from the GitHub environment secret `RAS_CEO_INITIAL_PASSWORD`, merges it into the runtime Kubernetes Secret, and never writes it to repository files, Terraform state, SQL, or workflow source. The Auth API remains in production mode and uses the explicit guarded bootstrap flag. The CEO account is marked to change its password at first login.

The separate `TF_VAR_APP_SECRET_JSON` GitHub environment secret contains the JWT secret and database passwords only. Do not put plaintext credentials in Terraform, SQL seed files, workflow YAML, or Git history.
