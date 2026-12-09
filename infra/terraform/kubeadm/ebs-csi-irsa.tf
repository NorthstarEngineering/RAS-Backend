# Optional and fail-closed: this role is usable only after a separate public
# kubeadm OIDC issuer/provider and the IRSA webhook have been configured.
# Its AWS-managed policy restricts EBS volume/snapshot operations to resources
# tagged ebs.csi.aws.com/cluster=true. It is not attached to EC2 node roles.
data "aws_iam_policy_document" "ebs_csi_controller_assume_role" {
  count = var.enable_ebs_csi_irsa ? 1 : 0

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.ebs_csi_oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${trimprefix(trimsuffix(var.ebs_csi_oidc_issuer_url, "/"), "https://")}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${trimprefix(trimsuffix(var.ebs_csi_oidc_issuer_url, "/"), "https://")}:sub"
      values   = ["system:serviceaccount:kube-system:ebs-csi-controller-sa"]
    }
  }
}

resource "aws_iam_role" "ebs_csi_controller" {
  count              = var.enable_ebs_csi_irsa ? 1 : 0
  name               = "${var.name_prefix}-ebs-csi-controller"
  assume_role_policy = data.aws_iam_policy_document.ebs_csi_controller_assume_role[0].json
  tags               = { Name = "${var.name_prefix}-ebs-csi-controller", Component = "ebs-csi-controller" }
}

resource "aws_iam_role_policy_attachment" "ebs_csi_controller" {
  count      = var.enable_ebs_csi_irsa ? 1 : 0
  role       = aws_iam_role.ebs_csi_controller[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicyV2"
}
