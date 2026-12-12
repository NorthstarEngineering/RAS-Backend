data "aws_caller_identity" "current" {}

data "aws_ec2_managed_prefix_list" "cloudfront_origin_facing" {
  name = "com.amazonaws.global.cloudfront.origin-facing"
}

data "aws_ssm_parameter" "ubuntu_2404_ami" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

locals {
  resolved_ami_id = var.ami_id != "" ? var.ami_id : data.aws_ssm_parameter.ubuntu_2404_ami.value
  public_subnets  = { for i, cidr in var.public_subnet_cidrs : tostring(i) => cidr }
  private_subnets = { for i, cidr in var.private_subnet_cidrs : tostring(i) => cidr }
  ecr_repositories = toset([
    "ras-auth-api", "ras-branch-api", "ras-attendance-api", "ras-central-kitchen-api",
    "ras-menu-api", "ras-sales-api", "ras-cost-api", "ras-transfer-api",
    "ras-reports-api", "ras-inventory-api", "ras-db-migrations", "ras-frontend", "ras-frontend"
  ])
  private_instance_arns = "arn:aws:ec2:${var.aws_region}:*:instance/*"
}

resource "aws_s3_bucket" "ansible_ssm" {
  bucket        = "ras-kubeadm-ssm-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
  force_destroy = true
  tags = {
    Name              = "ras-kubeadm-ssm-transfer"
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
}

resource "aws_s3_bucket_public_access_block" "ansible_ssm" {
  bucket                  = aws_s3_bucket.ansible_ssm.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id
  rule { object_ownership = "BucketOwnerEnforced" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "ansible_ssm" {
  bucket = aws_s3_bucket.ansible_ssm.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

resource "aws_vpc" "cluster" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "${var.name_prefix}-vpc" }
}

resource "aws_internet_gateway" "cluster" {
  vpc_id = aws_vpc.cluster.id
  tags   = { Name = "${var.name_prefix}-igw" }
}

resource "aws_subnet" "public" {
  for_each                = local.public_subnets
  vpc_id                  = aws_vpc.cluster.id
  cidr_block              = each.value
  availability_zone       = var.availability_zones[tonumber(each.key)]
  map_public_ip_on_launch = false
  tags                    = { Name = "${var.name_prefix}-public-${each.key}", Tier = "public" }
}

resource "aws_subnet" "private" {
  for_each          = local.private_subnets
  vpc_id            = aws_vpc.cluster.id
  cidr_block        = each.value
  availability_zone = var.availability_zones[tonumber(each.key)]
  tags              = { Name = "${var.name_prefix}-private-${each.key}", Tier = "private" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.cluster.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cluster.id
  }
  tags = { Name = "${var.name_prefix}-public" }
}

resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"
  tags   = { Name = "${var.name_prefix}-nat-eip" }
}

resource "aws_nat_gateway" "private_egress" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public["0"].id
  depends_on    = [aws_internet_gateway.cluster]
  tags          = { Name = "${var.name_prefix}-nat" }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.cluster.id
  dynamic "route" {
    for_each = var.enable_nat_gateway ? [1] : []
    content {
      cidr_block     = "0.0.0.0/0"
      nat_gateway_id = aws_nat_gateway.private_egress[0].id
    }
  }
  tags = { Name = "${var.name_prefix}-private" }
}

resource "aws_route_table_association" "private" {
  for_each       = aws_subnet.private
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private.id
}

resource "aws_security_group" "application_alb" {
  name        = "${var.name_prefix}-alb"
  description = "HTTP origin for the CloudFront HTTPS edge; inbound is restricted to CloudFront origin-facing IP ranges."
  vpc_id      = aws_vpc.cluster.id
  tags        = { Name = "${var.name_prefix}-alb" }
}

resource "aws_security_group" "bastion" {
  name        = "${var.name_prefix}-bastion"
  description = "Private SSM-managed administration host; no inbound SSH or public IP."
  vpc_id      = aws_vpc.cluster.id
  egress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Outbound SSM and package access through the metered NAT gateway"
  }
  tags = { Name = "${var.name_prefix}-bastion" }
}

resource "aws_security_group" "kubernetes_nodes" {
  name        = "${var.name_prefix}-nodes"
  description = "Private control plane and worker nodes. No public API or admin listener."
  vpc_id      = aws_vpc.cluster.id
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
    description = "Private node-to-node Kubernetes and CNI traffic"
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Node package, SSM, ECR and image registry access through NAT"
  }
  tags = { Name = "${var.name_prefix}-nodes" }
}

# Separate rule resources prevent dependency cycles between the three security
# groups while keeping the source group and port boundaries explicit.
resource "aws_vpc_security_group_ingress_rule" "cloudfront_to_alb" {
  count             = var.enable_application_alb ? 1 : 0
  security_group_id = aws_security_group.application_alb.id
  prefix_list_id    = data.aws_ec2_managed_prefix_list.cloudfront_origin_facing.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  description       = "CloudFront origin-facing edge network to the application ALB"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_ingress" {
  security_group_id            = aws_security_group.application_alb.id
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  ip_protocol                  = "tcp"
  from_port                    = 30080
  to_port                      = 30080
  description                  = "ALB to Traefik HTTP NodePort"
}

resource "aws_vpc_security_group_ingress_rule" "nodes_from_alb" {
  security_group_id            = aws_security_group.kubernetes_nodes.id
  referenced_security_group_id = aws_security_group.application_alb.id
  ip_protocol                  = "tcp"
  from_port                    = 30080
  to_port                      = 30080
  description                  = "Traefik HTTP NodePort from the ALB only"
}

resource "aws_vpc_security_group_egress_rule" "bastion_to_nodes_ssh" {
  security_group_id            = aws_security_group.bastion.id
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "Bastion to private node SSH for Ansible"
}

resource "aws_vpc_security_group_egress_rule" "bastion_to_kubernetes_api" {
  security_group_id            = aws_security_group.bastion.id
  referenced_security_group_id = aws_security_group.kubernetes_nodes.id
  ip_protocol                  = "tcp"
  from_port                    = 6443
  to_port                      = 6443
  description                  = "kubectl from Bastion to the private API"
}

resource "aws_vpc_security_group_ingress_rule" "nodes_ssh_from_bastion" {
  security_group_id            = aws_security_group.kubernetes_nodes.id
  referenced_security_group_id = aws_security_group.bastion.id
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  description                  = "SSH from private Bastion for Ansible"
}

resource "aws_vpc_security_group_ingress_rule" "kubernetes_api_from_bastion" {
  security_group_id            = aws_security_group.kubernetes_nodes.id
  referenced_security_group_id = aws_security_group.bastion.id
  ip_protocol                  = "tcp"
  from_port                    = 6443
  to_port                      = 6443
  description                  = "kubectl from private Bastion"
}

resource "aws_iam_role" "nodes" {
  name = "${var.name_prefix}-nodes"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = { Name = "${var.name_prefix}-nodes" }
}

resource "aws_iam_role_policy_attachment" "node_ssm" {
  role       = aws_iam_role.nodes.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "node_ecr_read" {
  name = "${var.name_prefix}-ecr-read"
  role = aws_iam_role.nodes.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken"], Resource = "*" },
      {
        Effect   = "Allow"
        Action   = ["ecr:BatchCheckLayerAvailability", "ecr:BatchGetImage", "ecr:GetDownloadUrlForLayer"]
        Resource = "arn:aws:ecr:${var.aws_region}:*:repository/${var.name_prefix}/*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "nodes" {
  name = "${var.name_prefix}-nodes"
  role = aws_iam_role.nodes.name
}

resource "aws_iam_role" "bastion" {
  name = "${var.name_prefix}-bastion"
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
  tags = { Name = "${var.name_prefix}-bastion" }
}

resource "aws_iam_role_policy_attachment" "bastion_ssm" {
  role       = aws_iam_role.bastion.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "bastion_sessions" {
  name = "${var.name_prefix}-private-node-sessions"
  role = aws_iam_role.bastion.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:StartSession"]
        Resource = local.private_instance_arns
        Condition = {
          StringEquals = {
            "ssm:resourceTag/Project"           = "RAS-Kubeadm-Temporary"
            "ssm:resourceTag/DeploymentSession" = var.deployment_session_id
            "ssm:resourceTag/Role"              = ["control-plane", "worker"]
          }
        }
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:StartSession"]
        Resource = "arn:aws:ssm:${var.aws_region}::document/AWS-StartInteractiveCommand"
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:DescribeInstanceInformation", "ec2:DescribeInstances"]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "bastion" {
  name = "${var.name_prefix}-bastion"
  role = aws_iam_role.bastion.name
}

resource "aws_instance" "bastion" {
  count                       = var.enable_cluster_compute ? 1 : 0
  ami                         = local.resolved_ami_id
  key_name                    = var.key_pair_name
  instance_type               = var.instance_types.bastion
  subnet_id                   = aws_subnet.private["0"].id
  vpc_security_group_ids      = [aws_security_group.bastion.id]
  iam_instance_profile        = aws_iam_instance_profile.bastion.name
  associate_public_ip_address = false
  monitoring                  = false
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_gib
    encrypted             = true
    delete_on_termination = true
  }
  volume_tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
    Name              = "${var.name_prefix}-bastion"
    Role              = "bastion"
  }
  lifecycle { create_before_destroy = true }
}

resource "aws_instance" "control_plane" {
  count                       = var.enable_cluster_compute ? 1 : 0
  ami                         = local.resolved_ami_id
  key_name                    = var.key_pair_name
  instance_type               = var.instance_types.control_plane
  subnet_id                   = aws_subnet.private["0"].id
  vpc_security_group_ids      = [aws_security_group.kubernetes_nodes.id]
  iam_instance_profile        = aws_iam_instance_profile.nodes.name
  associate_public_ip_address = false
  monitoring                  = false
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_gib
    encrypted             = true
    delete_on_termination = true
  }
  volume_tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
    Name              = "${var.name_prefix}-control-plane"
    Role              = "control-plane"
  }
  lifecycle { create_before_destroy = true }
}

resource "aws_instance" "workers" {
  count                       = var.enable_cluster_compute ? var.worker_count : 0
  ami                         = local.resolved_ami_id
  key_name                    = var.key_pair_name
  instance_type               = var.instance_types.worker
  subnet_id                   = aws_subnet.private[tostring(count.index % length(var.private_subnet_cidrs))].id
  vpc_security_group_ids      = [aws_security_group.kubernetes_nodes.id]
  iam_instance_profile        = aws_iam_instance_profile.nodes.name
  associate_public_ip_address = false
  monitoring                  = false
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }
  root_block_device {
    volume_type           = "gp3"
    volume_size           = var.root_volume_gib
    encrypted             = true
    delete_on_termination = true
  }
  volume_tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
    Name              = "${var.name_prefix}-worker-${count.index + 1}"
    Role              = "worker"
  }
  lifecycle { create_before_destroy = true }
}

resource "aws_lb" "application" {
  count              = var.enable_application_alb ? 1 : 0
  name               = "${var.name_prefix}-app"
  internal           = false
  load_balancer_type = "application"
  subnets            = [for subnet in aws_subnet.public : subnet.id]
  security_groups    = [aws_security_group.application_alb.id]
  tags               = { Name = "${var.name_prefix}-app" }
}

resource "aws_lb_target_group" "ingress" {
  count       = var.enable_application_alb ? 1 : 0
  name        = "${var.name_prefix}-ingress"
  port        = 30080
  protocol    = "HTTP"
  vpc_id      = aws_vpc.cluster.id
  target_type = "instance"
  health_check {
    enabled             = true
    protocol            = "HTTP"
    path                = "/healthz"
    matcher             = "200-399"
    port                = "30080"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    timeout             = 5
    interval            = 30
  }
  tags = { Name = "${var.name_prefix}-ingress" }
}

resource "aws_lb_target_group_attachment" "workers" {
  for_each         = var.enable_application_alb && var.enable_cluster_compute ? { for i, worker in aws_instance.workers : tostring(i) => worker } : {}
  target_group_arn = aws_lb_target_group.ingress[0].arn
  target_id        = each.value.id
  port             = 30080
}

resource "aws_lb_listener" "http_forward" {
  count             = var.enable_application_alb ? 1 : 0
  load_balancer_arn = aws_lb.application[0].arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.ingress[0].arn
  }
}

resource "aws_cloudfront_cache_policy" "application_no_cache" {
  name        = "${var.name_prefix}-application-no-cache"
  comment     = "Disable caching for the authenticated RAS SPA and API."
  min_ttl     = 0
  default_ttl = 0
  max_ttl     = 0
  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config { cookie_behavior = "none" }
    headers_config { header_behavior = "none" }
    query_strings_config { query_string_behavior = "none" }
  }
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
}

resource "aws_cloudfront_origin_request_policy" "application_all_viewer_except_host" {
  name    = "${var.name_prefix}-application-origin-headers"
  comment = "Forward authorization, cookies, query strings and application headers to Traefik."
  headers_config {
    header_behavior = "allExcept"
    headers { items = ["Host"] }
  }
  cookies_config { cookie_behavior = "all" }
  query_strings_config { query_string_behavior = "all" }
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
}

resource "aws_cloudfront_distribution" "application" {
  count               = var.enable_application_alb ? 1 : 0
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "RAS application HTTPS edge distribution"
  default_root_object = "index.html"
  price_class         = "PriceClass_100"
  retain_on_delete    = false
  http_version        = "http2and3"
  origin {
    domain_name = aws_lb.application[0].dns_name
    origin_id   = "ras-application-alb"
    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }
  default_cache_behavior {
    target_origin_id         = "ras-application-alb"
    viewer_protocol_policy   = "redirect-to-https"
    allowed_methods          = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods           = ["GET", "HEAD"]
    compress                 = true
    cache_policy_id          = aws_cloudfront_cache_policy.application_no_cache.id
    origin_request_policy_id = aws_cloudfront_origin_request_policy.application_all_viewer_except_host.id
  }
  restrictions {
    geo_restriction { restriction_type = "none" }
  }
  viewer_certificate {
    cloudfront_default_certificate = true
    minimum_protocol_version        = "TLSv1.2_2021"
  }
  depends_on = [aws_lb_listener.http_forward]
  tags = {
    Project           = "RAS-Kubeadm-Temporary"
    DeploymentSession = var.deployment_session_id
    Owner             = var.deployment_owner
  }
}

resource "aws_ecr_repository" "service" {
  for_each             = var.enable_ecr ? local.ecr_repositories : toset([])
  name                 = "${var.name_prefix}/${each.value}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true
  image_scanning_configuration { scan_on_push = true }
  encryption_configuration { encryption_type = "AES256" }
  tags = { Name = each.value }
}

resource "aws_ecr_lifecycle_policy" "service" {
  for_each   = aws_ecr_repository.service
  repository = each.value.name
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged layers after 7 days"
        selection    = { tagStatus = "untagged", countType = "sinceImagePushed", countUnit = "days", countNumber = 7 }
        action       = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep at most 10 tagged images per repository"
        selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 10 }
        action       = { type = "expire" }
      }
    ]
  })
}

resource "aws_iam_role" "github_publish" {
  count                = var.enable_ecr ? 1 : 0
  name                 = "${var.name_prefix}-github-publish"
  max_session_duration = 14400
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = var.github_oidc_provider_arn }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:NorthstarEngineering@341364035/RAS-Backend@1414575415:environment:development-publish"
        }
      }
    }]
  })
  tags = { Name = "${var.name_prefix}-github-publish" }
}

resource "aws_iam_role_policy" "github_publish" {
  count = var.enable_ecr ? 1 : 0
  name  = "${var.name_prefix}-ecr-publish"
  role  = aws_iam_role.github_publish[0].id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken"], Resource = "*" },
      { Effect = "Allow", Action = ["ecr:BatchCheckLayerAvailability", "ecr:CompleteLayerUpload", "ecr:InitiateLayerUpload", "ecr:PutImage", "ecr:UploadLayerPart"], Resource = [for repo in aws_ecr_repository.service : repo.arn] }
    ]
  })
}
