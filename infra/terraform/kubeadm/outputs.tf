output "application_load_balancer_dns" {
  value       = var.enable_application_alb ? aws_lb.application[0].dns_name : "DISABLED — use the documented SSM tunnel for private access"
  description = "Public ALB origin DNS; ingress is restricted to CloudFront origin-facing addresses."
}
output "control_plane_instance_id" {
  value       = var.enable_cluster_compute ? aws_instance.control_plane[0].id : "DISABLED"
  description = "Control-plane EC2 instance ID for SSM sessions and lifecycle operations."
}
output "worker_instance_ids" {
  value       = [for worker in aws_instance.workers : worker.id]
  description = "Worker EC2 instance IDs for SSM bootstrap and lifecycle operations."
}
output "private_control_plane_ip" {
  value       = var.enable_cluster_compute ? aws_instance.control_plane[0].private_ip : "DISABLED"
  description = "Private control-plane IP used as the SSH tunnel destination."
}
output "private_worker_ips" {
  value       = [for worker in aws_instance.workers : worker.private_ip]
  description = "Private kubeadm worker addresses for Ansible inventory."
}
output "bastion_instance_id" {
  value       = var.enable_cluster_compute ? aws_instance.bastion[0].id : "DISABLED"
  description = "Private SSM-managed Bastion instance ID for laptop-to-node SSH tunneling."
}
output "ec2_key_pair_name" {
  value       = var.key_pair_name
  description = "EC2 key-pair name attached to the instances; matching PEM remains on the operator laptop."
}
output "ecr_repository_urls" {
  value       = { for name, repo in aws_ecr_repository.service : name => repo.repository_url }
  description = "ECR URLs for immutable application and migration images."
}
output "ebs_csi_controller_role_arn" {
  value       = var.enable_ebs_csi_irsa ? aws_iam_role.ebs_csi_controller[0].arn : "DISABLED — external kubeadm OIDC/IRSA required"
  description = "Dedicated IAM role for the EBS CSI controller service account."
}
output "bastion_operator_policy_arn" {
  value       = var.enable_bastion_operator_policy ? aws_iam_policy.bastion_operator[0].arn : "DISABLED — attach a separately reviewed SSM client policy"
  description = "Unattached least-privilege client policy ARN for one Bastion."
}

output "application_url" {
  value       = var.enable_application_alb ? "https://${aws_cloudfront_distribution.application[0].domain_name}" : "DISABLED"
  description = "HTTPS CloudFront URL for the Flutter frontend and API ingress."
}

output "github_publish_role_arn" {
  value       = var.enable_ecr ? aws_iam_role.github_publish[0].arn : "DISABLED"
  description = "GitHub OIDC role for immutable ECR image publishing from the main branch deployment workflow."
}

output "ansible_ssm_bucket_name" {
  value       = aws_s3_bucket.ansible_ssm.bucket
  description = "Dedicated non-versioned, encrypted S3 bucket used for temporary Ansible-over-SSM module transfers."
}

output "application_distribution_id" {
  value       = var.enable_application_alb ? aws_cloudfront_distribution.application[0].id : "DISABLED"
  description = "CloudFront distribution ID used by deployment and termination verification."
}
