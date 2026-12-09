# Cloud kubeadm automation — Free Tier verification required

This directory contains isolated cloud-host configuration for a private kubeadm cluster. No playbook has been run against cloud hosts. The required EC2/EBS/NAT/ECR/ALB Free Tier coverage is not verified for the current AWS account. Promotional credits cannot pay for usage outside applicable allowances.

The playbook is intentionally fail-closed until the operator explicitly sets `cloud_cost_gate_acknowledged=true`. That variable is a local safety interlock, not proof of Free Tier eligibility. Use it only after the account/region allowance and aggregate usage are verified.

## Intended sequence after Free Tier eligibility verification

1. Provision a new isolated Terraform root under `infra/terraform/kubeadm/` only if all enabled resources are verified within Free Tier allowances. Do not use the legacy `infra/terraform/dev` state.
2. Configure a private inventory and controller connection path. This is currently incomplete: the inventory has no tested SSM connection plugin or SSH ProxyCommand. SSM access to the private Bastion is the intended laptop entry; private-node Ansible access still needs a verified mechanism. Do not put SSH private keys in this repository.
3. Run `ansible-playbook -i inventory.ini site.yml --syntax-check` from a supported Linux Ansible controller first.
4. Run the playbook only against the isolated deployment hosts after Free Tier eligibility is verified. Bootstrap installs containerd and kubeadm/kubelet/kubectl from the official `pkgs.k8s.io` v1.37 repository, initializes one control plane, installs Cilium through a pinned Helm chart after requiring an operator-verified Helm checksum and Cilium/Kubernetes compatibility flag, then joins workers using a 15-minute kubeadm token hidden by Ansible `no_log`.
5. The play installs Argo CD 10.20.4 on the control plane with private ClusterIP services only. It does not copy `/etc/kubernetes/admin.conf` to the Bastion. `bastion-access.yml` is a separately gated playbook that creates a short-lived (one hour) ServiceAccount token and a namespace-limited, read-only/port-forward kubeconfig. It grants no Secret reads or workload changes; the token is kept in Ansible memory with `no_log` and written to `/etc/ras/observer.kubeconfig` on Bastion as root:root 0600. Kubeconfig renewal replaces the file; the prior token remains valid until its one-hour expiration.
6. EBS CSI is not installed by the playbook. Optional Terraform IRSA role output `ebs_csi_controller_role_arn` is scoped to AWS's `AmazonEBSCSIDriverPolicyV2` and trusts exactly `system:serviceaccount:kube-system:ebs-csi-controller-sa`; the public kubeadm OIDC issuer/provider and `amazon-eks-pod-identity-webhook` remain external prerequisites. Do not attach CSI permissions to node roles. ECR credential-provider configuration remains incomplete. The application ingress is a Traefik Helm child Application managed by Argo CD: it owns HTTP NodePort `30080`, matching the Terraform ALB target group, and does not require an AWS Load Balancer Controller. Prometheus/Grafana have separate chart dependencies. PostgreSQL and migration Helm charts are not installed by Ansible.

## Operator-provided inventory

Create an ignored local inventory using `inventory.ini.example`. Host groups must be `bastion`, `control_plane`, and `workers`. The Bastion is an administration jump host; it is not an application gateway. Use SSM for access by default. Do not copy kubeconfig credentials into source control.

## Restricted Bastion operations

The following playbook is **not run automatically** by `site.yml`. It requires both `cloud_cost_gate_acknowledged=true` and `bastion_access_enabled=true`; these are local fail-closed interlocks and do not prove Free Tier eligibility. It expects existing `ras`, `monitoring`, and `argocd` namespaces and a private control-plane endpoint ending in `:6443`.

After cluster configuration with verified Free Tier eligibility, the intended operator flow is:

1. Run the playbook from the approved Ansible controller after standard Ansible syntax validation:

   ```powershell
   ansible-playbook -i .\inventory.ini .\bastion-access.yml `
     -e cloud_cost_gate_acknowledged=true `
     -e bastion_access_enabled=true `
     -e kube_control_plane_endpoint=<private-dns-or-ip>:6443
   ```

   Do not pass tokens, database passwords, or private keys in extra vars. The short-lived observer token is obtained internally by the playbook, suppressed from output, and not written to the controller filesystem.

2. Connect from Windows using the separately reviewed caller IAM permissions and the AWS Session Manager plugin:

   ```powershell
   .\scripts\Connect-RasBastion.ps1 -BastionInstanceId i-<approved-instance-id> -Region eu-west-3
   ```

3. In that Bastion shell, start a kubectl port-forward and leave the shell open. Each forwards a cluster service only to Bastion loopback; substitute the real Service name from `kubectl get services -n <namespace>`:

   ```bash
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl -n ras port-forward --address 127.0.0.1 svc/<postgres-service> 15432:5432
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl -n monitoring port-forward --address 127.0.0.1 svc/<grafana-service> 13000:80
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl -n argocd port-forward --address 127.0.0.1 svc/argocd-server 18443:443
   ```

   With the same config, inspect cluster/app status or API logs using only the granted read verbs:

   ```bash
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl get nodes,namespaces,storageclasses
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl get deployments,pods,services,jobs -n ras
   sudo env KUBECONFIG=/etc/ras/observer.kubeconfig kubectl logs -n ras deploy/<api-deployment> --all-containers --tail=100
   ```

4. From a second Windows PowerShell terminal, establish a separate SSM local-port tunnel to the loopback port on Bastion:

   ```powershell
   .\scripts\Start-RasSsmPortForward.ps1 -BastionInstanceId i-<approved-instance-id> -LocalPort 15432 -BastionLoopbackPort 15432 -Region eu-west-3
   ```

   Repeat using ports `13000` and `18443` for Grafana and Argo CD. Open `http://127.0.0.1:13000` for Grafana and `https://127.0.0.1:18443` for Argo CD. Supply dashboard credentials through the approved credential channel; the observer role does not read Kubernetes Secrets.

5. PostgreSQL can be reached from Windows only after starting the database port-forward and approved caller credentials are available. Use a trusted copy of the CA certificate and connect with hostname validation. Set `PGHOST=postgres.ras.svc.cluster.local`, `PGHOSTADDR=127.0.0.1`, `PGPORT=15432`, `PGSSLMODE=verify-full`, and `PGSSLROOTCERT=<path-to-ras-postgres-client-ca.crt>`, then run `psql -U <authorized-role> -d <database>`; libpq prompts for the password. Clear the environment variables after exiting. The TLS server certificate must include `postgres.ras.svc.cluster.local` in its SAN. Do not use `sslmode=require` for administrative database access.

The Argo root Application bootstrap is opt-in (`argocd_bootstrap_enabled=false` by default). The public `NorthstarEngineering/RAS-Backend` repository needs no credentials. For a private fork, set `argocd_repository_secret_required=true` and provide the externally managed `argocd` Secret named `ras-gitops-repository`; the playbook validates the Secret without printing credentials. Root sync can consume cluster compute and EBS storage, so verify eligibility and remaining aggregate allowance for all synced workloads before enabling it.

The Terraform `bastion_operator_policy_arn` is an optional, unattached caller policy and is disabled by default. It can start SSM sessions only against the tagged Bastion and the interactive/local-port-forward documents; its self-session cleanup resource uses `aws:username`, so it is for IAM users only. An AWS account administrator must separately review and attach appropriate permissions to the authorized human IAM principal; federated callers require a separately reviewed session-name policy. This Terraform root does not modify caller identities. The Bastion observer cannot mutate workloads; Helm/GitOps writes should go through the separately authenticated Argo CD workflow.

Cloud connectivity, machine sizing, package downloads/checksums, kubeadm initialization, Cilium, worker joins, Argo CD, storage, ECR authentication, database TLS, ingress, Bastion RBAC, and idempotent recovery have not been exercised. `cloud_cost_gate_acknowledged=true` and required compatibility/checksum variables are local safeguards, not approval. This playbook must not be described as deployment-ready until the blockers are resolved and checks are performed in an explicitly approved environment.
