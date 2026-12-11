output "cost_gate" {
  value       = "FREE TIER ELIGIBILITY AND REMAINING USAGE MUST BE VERIFIED BEFORE PROVISIONING"
  description = "This output is an eligibility reminder, not a deployment status or authorization."
}

output "application_load_balancer_dns" {
  value       = var.enable_application_alb ? aws_lb.application[0].dns_name : "DISABLED — no public application endpoint"
  description = "HTTPS application endpoint hostname only when the ALB is enabled after Free Tier coverage verification."
}

output "control_plane_instance_id" {
  value       = var.enable_cluster_compute ? aws_instance.control_plane[0].id : "DISABLED"
  description = "Control-plane EC2 instance ID for SSM bootstrap and lifecycle operations."
}

output "worker_instance_ids" {
  value       = [for worker in aws_instance.workers : worker.id]
  description = "Worker EC2 instance IDs for SSM bootstrap and lifecycle operations."
}

output "private_control_plane_ip" {
  value       = var.enable_cluster_compute ? aws_instance.control_plane[0].private_ip : "DISABLED — EC2 cost gate is off"
  description = "Private Kubernetes API host only when cluster compute is enabled after Free Tier coverage verification."
}

output "private_worker_ips" {
  value       = [for worker in aws_instance.workers : worker.private_ip]
  description = "Private kubeadm worker addresses for a controlled Ansible inventory."
}

output "bastion_instance_id" {
  value       = var.enable_cluster_compute ? aws_instance.bastion[0].id : "DISABLED — EC2 cost gate is off"
  description = "Private SSM-managed Bastion instance ID only when compute is enabled after Free Tier coverage verification."
}

output "ecr_repository_urls" {
  value       = { for name, repo in aws_ecr_repository.service : name => repo.repository_url }
  description = "ECR URLs for immutable application and migration images."
}

output "ebs_csi_controller_role_arn" {
  value       = var.enable_ebs_csi_irsa ? aws_iam_role.ebs_csi_controller[0].arn : "DISABLED — external kubeadm OIDC/IRSA required"
  description = "Dedicated IAM role for kube-system/ebs-csi-controller-sa. The EBS CSI controller Helm chart must annotate that ServiceAccount with this ARN."
}

output "bastion_operator_policy_arn" {
  value       = var.enable_bastion_operator_policy ? aws_iam_policy.bastion_operator[0].arn : "DISABLED — attach a separately reviewed SSM client policy"
  description = "Unattached least-privilege client policy ARN for one Bastion. Must be explicitly enabled and separately attached to the authorized human AWS principal."
}
