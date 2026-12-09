# Optional client policy for the human Windows/AWS CLI caller. It is not
# attached to any user/role by this Terraform root. Review the IAM principal
# and AWS account trust model separately before attaching it.
resource "aws_iam_policy" "bastion_operator" {
  count       = var.enable_bastion_operator_policy && var.enable_cluster_compute ? 1 : 0
  name        = "${var.name_prefix}-bastion-operator"
  description = "SSM connect/port-forward permission for the single private RAS Bastion only."
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "StartSessionOnRASBastion"
        Effect   = "Allow"
        Action   = ["ssm:StartSession"]
        Resource = aws_instance.bastion[0].arn
        Condition = {
          StringEquals = {
            "ssm:resourceTag/Project"           = "RAS-Kubeadm-Temporary"
            "ssm:resourceTag/DeploymentSession" = var.deployment_session_id
            "ssm:resourceTag/Role"              = "bastion"
          }
        }
      },
      {
        Sid    = "UseOnlyInteractiveAndLocalPortForwardingDocuments"
        Effect = "Allow"
        Action = ["ssm:StartSession"]
        Resource = [
          "arn:aws:ssm:${var.aws_region}::document/AWS-StartInteractiveCommand",
          "arn:aws:ssm:${var.aws_region}::document/AWS-StartPortForwardingSession"
        ]
      },
      {
        Sid      = "ManageOnlyTheCallersOwnSessions"
        Effect   = "Allow"
        Action   = ["ssm:ResumeSession", "ssm:TerminateSession"]
        Resource = "arn:aws:ssm:${var.aws_region}:*:session/$${aws:username}-*"
      }
    ]
  })
  tags = { Name = "${var.name_prefix}-bastion-operator" }
}
