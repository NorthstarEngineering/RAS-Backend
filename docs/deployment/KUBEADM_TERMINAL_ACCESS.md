# RAS kubeadm terminal access (Windows PowerShell)

## EC2 key pair

Terraform attaches the existing EC2 key pair named `depi-task` to the Bastion, control-plane, and worker instances. Keep the matching private key only on your laptop:

`C:\Users\myfin\.ssh\depi-task.pem`

Never commit or upload the PEM. Terraform only receives the AWS key-pair name; GitHub Actions cannot access a file stored on your laptop.

## Access method

All nodes are private and port 22 is not exposed to the internet. Use AWS Systems Manager port forwarding to the private Bastion, then SSH to the control plane through the tunnel with your local PEM.

Requirements:
- AWS CLI v2 configured for the correct AWS account and `eu-west-3`.
- Session Manager plugin installed.
- The operator IAM identity needs SSM session permissions, including `ssm:StartSession` for `AWS-StartPortForwardingSessionToRemoteHost`, plus resume/terminate and EC2/SSM describe permissions.
- The EC2 key pair `depi-task` must exist in `eu-west-3`, and the PEM must match it.

## Read Terraform outputs

From `infra/terraform/kubeadm`:

```powershell
$bastion = terraform output -raw bastion_instance_id
$controlPlaneIp = terraform output -raw private_control_plane_ip
terraform output -raw ec2_key_pair_name
```

## Window 1: open the SSM tunnel

Keep this window open:

```powershell
$Parameters = @{
  host            = @("<CONTROL_PLANE_PRIVATE_IP>")
  portNumber      = @("22")
  localPortNumber = @("2222")
} | ConvertTo-Json -Compress

aws ssm start-session --region eu-west-3 --target <BASTION_INSTANCE_ID> `
  --document-name AWS-StartPortForwardingSessionToRemoteHost `
  --parameters $Parameters
```
powershell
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
```

Exit SSH, then press Ctrl+C in the SSM tunnel window.

## Why the public ALB is disabled

No owned domain or ACM certificate ARN was supplied. The Terraform example therefore sets `enable_application_alb = false`; it does not create an unusable HTTPS listener or expose login traffic over plain HTTP. Terminal administration remains available through the private SSM tunnel. A public browser URL can be enabled later after a real domain and matching ACM certificate are available.

## CEO seed secret

The Auth service provisions the initial CEO through its guarded bootstrap and hashes the password. Do not place a plaintext password in Terraform, SQL seed files, workflow YAML, or Git history.

Set the GitHub Actions environment/repository secret `TF_VAR_APP_SECRET_JSON` to a JSON object with:

```json
{
  "SEED_CEO_NAME": "CEO",
  "SEED_CEO_EMAIL": "omar@gmail.com",
  "SEED_CEO_PASSWORD": "SET_THIS_IN_THE_GITHUB_SECRET_UI"
}
```

Enter the requested password value in the GitHub secret UI only. The Auth service enforces a 10–72 byte password with at least one letter and one digit. The initial account may require a password change on first login.
