data "aws_caller_identity" "current" {}

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  terraform_role_name = "ras-backend-dev-github-terraform"
  project_tag_condition = {
    StringEquals = {
      "aws:RequestTag/Project"           = "RAS-backend"
      "aws:RequestTag/DeploymentSession" = "ras-dev"
      "aws:RequestTag/Owner"             = "RAS-project-owner"
    }
  }
  resource_region_condition = {
    StringEquals = { "aws:RequestedRegion" = var.aws_region }
  }
  runtime_role_arns = [
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-backend-dev-host",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-backend-dev-jwt-authorizer",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-backend-dev-request-proxy",
    "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-backend-dev-github-ecr-publish",
  ]
  host_instance_profile_arn = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/ras-backend-dev-host"
  ecr_repo_arn              = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/ras-*"
  lambda_arn                = "arn:aws:lambda:${var.aws_region}:${data.aws_caller_identity.current.account_id}:function:ras-backend-dev-*"
  db_arn                    = "arn:aws:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:db:ras-backend-dev"
  ssm_arn                   = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/ras-backend/dev/*"
  state_bucket_arn          = "arn:aws:s3:::${var.state_bucket_name}"
}

resource "aws_iam_role" "github_terraform" {
  name                 = local.terraform_role_name
  max_session_duration = 14400

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = [
            "repo:NorthstarEngineering@341364035/RAS-Backend@1414575415:environment:${var.github_environment}",
            "repo:NorthstarEngineering@341364035/RAS-Backend@1414575415:environment:ras-termination",
          ]
        }
      }
    }]
  })

  tags = {
    Name = local.terraform_role_name
  }
}

resource "aws_iam_role_policy" "github_terraform" {
  name = "ras-backend-dev-terraform-deploy"
  role = aws_iam_role.github_terraform.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "ReadRegionalDeploymentMetadata"
        Effect    = "Allow"
        Action    = ["ec2:Describe*", "rds:Describe*", "ecr:DescribeRepositories", "ecr:ListTagsForResource", "apigateway:GET", "ssm:DescribeParameters", "ssm:GetParameter"]
        Resource  = "*"
        Condition = local.resource_region_condition
      },
      {
        Sid      = "ReadGithubAndProjectIam"
        Effect   = "Allow"
        Action   = ["sts:GetCallerIdentity", "iam:ListOpenIDConnectProviders", "iam:GetOpenIDConnectProvider", "iam:GetRole", "iam:GetInstanceProfile", "iam:GetRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies", "iam:ListInstanceProfilesForRole"]
        Resource = "*"
      },
      {
        Sid      = "ReadStateBucketConfiguration"
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation", "s3:GetBucketTagging", "s3:GetBucketVersioning", "s3:GetEncryptionConfiguration", "s3:GetBucketPublicAccessBlock", "s3:GetBucketOwnershipControls", "s3:ListBucket"]
        Resource = local.state_bucket_arn
      },
      {
        Sid      = "InspectTerraformStateBucket"
        Effect   = "Allow"
        Action   = "s3:ListAllMyBuckets"
        Resource = "*"
      },
      {
        Sid       = "CreateTaggedProjectNetworkingAndHost"
        Effect    = "Allow"
        Action    = ["ec2:CreateVpc", "ec2:CreateInternetGateway", "ec2:CreateTags"]
        Resource  = "*"
        Condition = merge(local.resource_region_condition, local.project_tag_condition)
      },
      {
        Sid      = "CreateNetworkChildrenOnlyInsideTaggedProjectVpc"
        Effect   = "Allow"
        Action   = ["ec2:CreateSubnet", "ec2:CreateRouteTable", "ec2:CreateSecurityGroup"]
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:vpc/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid    = "TagNewNetworkChildrenForThisDeployment"
        Effect = "Allow"
        Action = ["ec2:CreateSubnet", "ec2:CreateRouteTable", "ec2:CreateSecurityGroup"]
        Resource = [
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subnet/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:route-table/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*",
        ]
        Condition = merge(local.resource_region_condition, local.project_tag_condition)
      },
      {
        Sid      = "ConfigureTaggedProjectNetworkingAndHost"
        Effect   = "Allow"
        Action   = ["ec2:ModifyVpcAttribute", "ec2:ModifySubnetAttribute", "ec2:AttachInternetGateway", "ec2:AssociateRouteTable", "ec2:CreateRoute", "ec2:ModifyInstanceAttribute"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid      = "RevokeEgressOnlyOnTaggedProjectSecurityGroups"
        Effect   = "Allow"
        Action   = "ec2:RevokeSecurityGroupEgress"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid       = "CreateTaggedProjectRds"
        Effect    = "Allow"
        Action    = ["rds:CreateDBInstance", "rds:CreateDBSubnetGroup", "rds:AddTagsToResource"]
        Resource  = [local.db_arn, "arn:aws:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subgrp:ras-backend-private-db"]
        Condition = merge(local.resource_region_condition, local.project_tag_condition)
      },
      {
        Sid      = "ModifyOnlyTaggedProjectRds"
        Effect   = "Allow"
        Action   = "rds:ModifyDBInstance"
        Resource = local.db_arn
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"     = var.aws_region
            "aws:ResourceTag/Project" = "RAS-backend"
          }
        }
      },
      {
        Sid      = "ReadTagsOnlyOnProjectDatabaseResources"
        Effect   = "Allow"
        Action   = "rds:ListTagsForResource"
        Resource = [local.db_arn, "arn:aws:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subgrp:ras-backend-private-db"]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.aws_region }
        }
      },
      {
        Sid       = "ManageProjectIamRoles"
        Effect    = "Allow"
        Action    = ["iam:CreateRole", "iam:TagRole", "iam:UntagRole", "iam:CreateInstanceProfile", "iam:TagInstanceProfile", "iam:UntagInstanceProfile"]
        Resource  = concat(local.runtime_role_arns, [local.host_instance_profile_arn])
        Condition = local.project_tag_condition
      },
      {
        Sid      = "ConfigureAndDeleteOnlyProjectIamRoles"
        Effect   = "Allow"
        Action   = ["iam:GetRole", "iam:UpdateAssumeRolePolicy", "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy", "iam:DeleteRole", "iam:DetachRolePolicy", "iam:GetInstanceProfile", "iam:AddRoleToInstanceProfile", "iam:RemoveRoleFromInstanceProfile", "iam:DeleteInstanceProfile", "iam:ListInstanceProfilesForRole"]
        Resource = concat(local.runtime_role_arns, [local.host_instance_profile_arn])
      },
      {
        Sid      = "PassOnlyToRuntimeServices"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = local.runtime_role_arns
        Condition = {
          StringEquals = { "iam:PassedToService" = ["ec2.amazonaws.com", "lambda.amazonaws.com"] }
        }
      },
      {
        Sid      = "AttachSsmCoreToProjectHost"
        Effect   = "Allow"
        Action   = ["iam:AttachRolePolicy", "iam:DetachRolePolicy"]
        Resource = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-backend-dev-host"]
        Condition = {
          ArnEquals = { "iam:PolicyARN" = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore" }
        }
      },
      {
        Sid      = "GetEcrUploadToken"
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Sid       = "ManageProjectEcr"
        Effect    = "Allow"
        Action    = ["ecr:CreateRepository", "ecr:PutLifecyclePolicy", "ecr:GetLifecyclePolicy", "ecr:TagResource"]
        Resource  = local.ecr_repo_arn
        Condition = local.resource_region_condition
      },
      {
        Sid       = "ManageProjectParameters"
        Effect    = "Allow"
        Action    = ["ssm:PutParameter", "ssm:AddTagsToResource", "ssm:RemoveTagsFromResource", "ssm:ListTagsForResource"]
        Resource  = local.ssm_arn
        Condition = local.resource_region_condition
      },
      {
        Sid       = "ManageProjectLambda"
        Effect    = "Allow"
        Action    = ["lambda:CreateFunction", "lambda:UpdateFunctionCode", "lambda:UpdateFunctionConfiguration", "lambda:AddPermission", "lambda:RemovePermission", "lambda:TagResource", "lambda:UntagResource", "lambda:ListTags", "lambda:GetFunction", "lambda:GetFunctionConfiguration", "lambda:GetFunctionCodeSigningConfig", "lambda:GetPolicy", "lambda:ListVersionsByFunction"]
        Resource  = local.lambda_arn
        Condition = local.resource_region_condition
      },
      {
        Sid      = "ManageProjectHttpApi"
        Effect   = "Allow"
        Action   = ["apigateway:GET", "apigateway:POST", "apigateway:PUT", "apigateway:PATCH"]
        Resource = "arn:aws:apigateway:${var.aws_region}::/apis*"
      },
      {
        Sid      = "TagProjectHttpApi"
        Effect   = "Allow"
        Action   = ["apigateway:GET", "apigateway:POST", "apigateway:PUT"]
        Resource = "arn:aws:apigateway:${var.aws_region}::/tags/*"
      },
      {
        Sid    = "TagOnlyProjectHttpApiStages"
        Effect = "Allow"
        Action = "apigateway:TagResource"
        Resource = [
          "arn:aws:apigateway:${var.aws_region}::/apis/*/stages",
          "arn:aws:apigateway:${var.aws_region}::/apis/*/stages/*",
        ]
      },
      {
        Sid       = "ManageProjectLambdaLogs"
        Effect    = "Allow"
        Action    = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents", "logs:DescribeLogGroups"]
        Resource  = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/ras-backend-dev-*:*"
        Condition = local.resource_region_condition
      },
      {
        Sid      = "CreateAndMaintainPrivateTerraformState"
        Effect   = "Allow"
        Action   = ["s3:CreateBucket", "s3:PutBucketTagging", "s3:PutBucketPublicAccessBlock", "s3:PutBucketOwnershipControls", "s3:PutEncryptionConfiguration", "s3:PutBucketVersioning"]
        Resource = local.state_bucket_arn
      },
      {
        Sid      = "ReadAndWriteOnlyDeploymentState"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = ["${local.state_bucket_arn}/ras-backend/dev/terraform.tfstate", "${local.state_bucket_arn}/ras-backend/dev/terraform.tfstate.tflock"]
      },
      {
        Sid      = "ReleaseDeploymentStateLock"
        Effect   = "Allow"
        Action   = "s3:DeleteObject"
        Resource = "${local.state_bucket_arn}/ras-backend/dev/terraform.tfstate.tflock"
      },
      {
        Sid    = "DestroyTaggedProjectNetworking"
        Effect = "Allow"
        Action = ["ec2:RevokeSecurityGroupIngress", "ec2:DisassociateRouteTable"]
        Resource = [
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group-rule/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:route-table/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subnet/*",
        ]
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid       = "DeleteProjectEcrLifecyclePolicies"
        Effect    = "Allow"
        Action    = "ecr:DeleteLifecyclePolicy"
        Resource  = local.ecr_repo_arn
        Condition = local.resource_region_condition
      },
      {
        Sid      = "DeleteProjectHttpApiRoutesAndStages"
        Effect   = "Allow"
        Action   = "apigateway:DELETE"
        Resource = "arn:aws:apigateway:${var.aws_region}::/apis/*"
      },
      {
        Sid    = "DestroyTaggedProjectComputeAndNetworking"
        Effect = "Allow"
        Action = [
          "ec2:TerminateInstances", "ec2:DeleteSecurityGroup", "ec2:DeleteSubnet", "ec2:DeleteRouteTable",
          "ec2:DeleteInternetGateway", "ec2:DetachInternetGateway", "ec2:DeleteVpc",
          "ec2:DeleteNetworkInterface", "ec2:DeleteRoute", "ec2:RevokeSecurityGroupEgress",
          "ec2:RevokeSecurityGroupIngress", "ec2:DisassociateRouteTable",
        ]
        Resource = [
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group-rule/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subnet/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:route-table/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:internet-gateway/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:vpc/*",
          "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:network-interface/*",
        ]
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid      = "DeleteOnlyRasDevelopmentDatabase"
        Effect   = "Allow"
        Action   = ["rds:DeleteDBInstance", "rds:DeleteDBSubnetGroup"]
        Resource = [local.db_arn, "arn:aws:rds:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subgrp:ras-backend-private-db"]
        Condition = {
          StringEquals = { "aws:RequestedRegion" = var.aws_region }
        }
      },
      {
        Sid       = "DeleteOnlyRasDevelopmentParameters"
        Effect    = "Allow"
        Action    = "ssm:DeleteParameter"
        Resource  = local.ssm_arn
        Condition = local.resource_region_condition
      },
      {
        Sid       = "DeleteOnlyRasDevelopmentEcr"
        Effect    = "Allow"
        Action    = ["ecr:DeleteLifecyclePolicy", "ecr:DeleteRepository"]
        Resource  = local.ecr_repo_arn
        Condition = local.resource_region_condition
      },
      {
        Sid       = "DeleteOnlyRasDevelopmentLambda"
        Effect    = "Allow"
        Action    = ["lambda:DeleteFunction"]
        Resource  = local.lambda_arn
        Condition = local.resource_region_condition
      },
    ]
  })
}

resource "aws_iam_policy" "github_terraform_ec2_launch" {
  name        = "ras-backend-dev-github-terraform-ec2-launch"
  description = "Least-privilege EC2 launch and security-group rule permissions for the RAS dev host."
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "LaunchT3MicroNetworkInterfaceInDeploymentVpc"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:network-interface/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.aws_region
          }
          StringLike = {
            "ec2:Vpc" = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:vpc/*"
          }
        }
      },
      {
        Sid      = "LaunchOnlyInTaggedRasSubnet"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:subnet/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid      = "LaunchTaggedT3MicroInstance"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"              = var.aws_region
            "aws:RequestTag/Project"           = "RAS-backend"
            "aws:RequestTag/DeploymentSession" = "ras-dev"
            "aws:RequestTag/Owner"             = "RAS-project-owner"
            "ec2:InstanceType"                 = "t3.micro"
          }
        }
      },
      {
        Sid      = "LaunchOnlyTaggedSmallRootVolume"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:volume/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"              = var.aws_region
            "aws:RequestTag/Project"           = "RAS-backend"
            "aws:RequestTag/DeploymentSession" = "ras-dev"
            "aws:RequestTag/Owner"             = "RAS-project-owner"
            "ec2:VolumeType"                   = "gp3"
          }
          NumericLessThanEquals = {
            "ec2:VolumeSize" = "8"
          }
        }
      },
      {
        Sid      = "UseOnlyTaggedRasSecurityGroup"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid      = "UseOnlyCanonicalUbuntuImage"
        Effect   = "Allow"
        Action   = "ec2:RunInstances"
        Resource = "arn:aws:ec2:${var.aws_region}::image/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.aws_region
            # RunInstances authorization supplies the canonical AMI owner alias
            # (`amazon`) even when the AMI catalog OwnerId is numeric.
            "ec2:Owner" = "amazon"
          }
        }
      },
      {
        Sid      = "AuthorizeRulesOnTaggedRasSecurityGroups"
        Effect   = "Allow"
        Action   = ["ec2:AuthorizeSecurityGroupIngress", "ec2:AuthorizeSecurityGroupEgress"]
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"               = var.aws_region
            "ec2:ResourceTag/Project"           = "RAS-backend"
            "ec2:ResourceTag/DeploymentSession" = "ras-dev"
          }
        }
      },
      {
        Sid      = "TagRasSecurityGroupRulesAtCreation"
        Effect   = "Allow"
        Action   = ["ec2:AuthorizeSecurityGroupIngress", "ec2:AuthorizeSecurityGroupEgress"]
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:security-group-rule/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"              = var.aws_region
            "aws:RequestTag/Project"           = "RAS-backend"
            "aws:RequestTag/DeploymentSession" = "ras-dev"
            "aws:RequestTag/Owner"             = "RAS-project-owner"
          }
        }
      },
    ]
  })
  tags = {
    Project           = "RAS-backend"
    DeploymentSession = "ras-dev"
    Owner             = "RAS-project-owner"
  }
}

resource "aws_iam_role_policy_attachment" "github_terraform_ec2_launch" {
  role       = aws_iam_role.github_terraform.name
  policy_arn = aws_iam_policy.github_terraform_ec2_launch.arn
}

resource "aws_s3_bucket" "terraform_state" {
  bucket = var.state_bucket_name
  tags = {
    Name = var.state_bucket_name
  }
}

resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket                  = aws_s3_bucket.terraform_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule { object_ownership = "BucketOwnerEnforced" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "AES256" }
  }
}

resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration { status = "Enabled" }
}


# Dedicated permission set for the isolated kubeadm stack. The state key is
# separate from the legacy development Terraform state and is never deleted.
resource "aws_iam_role_policy" "github_terraform_kubeadm" {
  name = "ras-kubeadm-isolated-lifecycle"
  role = aws_iam_role.github_terraform.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadOnlyRegionalDiscovery"
        Effect   = "Allow"
        Action   = ["sts:GetCallerIdentity", "ec2:Describe*", "elasticloadbalancing:Describe*", "ssm:GetParameter", "ssm:DescribeParameters", "ssm:DescribeInstanceInformation", "iam:GetRole", "iam:GetRolePolicy", "iam:GetPolicy", "iam:ListPolicyVersions", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies", "iam:GetInstanceProfile", "iam:ListInstanceProfilesForRole", "iam:ListOpenIDConnectProviders", "iam:GetOpenIDConnectProvider", "ecr:DescribeRepositories", "ecr:ListTagsForResource"]
        Resource = "*"
      },
      {
        Sid      = "KubeadmStateBucketMetadata"
        Effect   = "Allow"
        Action   = ["s3:GetBucketLocation", "s3:ListBucket"]
        Resource = local.state_bucket_arn
        Condition = { StringLike = { "s3:prefix" = ["ras-kubeadm/*"] } }
      },
      {
        Sid      = "KubeadmDedicatedStateAndLock"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = ["${local.state_bucket_arn}/ras-kubeadm/terraform.tfstate", "${local.state_bucket_arn}/ras-kubeadm/terraform.tfstate.tflock"]
      },
      {
        Sid      = "ReleaseKubeadmStateLock"
        Effect   = "Allow"
        Action   = "s3:DeleteObject"
        Resource = "${local.state_bucket_arn}/ras-kubeadm/terraform.tfstate.tflock"
      },
      {
        Sid    = "CreateTaggedKubeadmRegionalResources"
        Effect = "Allow"
        Action = [
          "ec2:CreateVpc", "ec2:CreateInternetGateway", "ec2:CreateSubnet", "ec2:CreateRouteTable",
          "ec2:CreateSecurityGroup", "ec2:CreateTags", "ec2:AllocateAddress",
          "ec2:CreateNatGateway", "ec2:RunInstances", "ec2:CreateNetworkInterface", "ec2:CreateVolume"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion"   = var.aws_region
            "aws:RequestTag/Project" = "RAS-Kubeadm-Temporary"
            "aws:RequestTag/Owner"   = "NorthstarEngineering"
          }
          StringLike = { "aws:RequestTag/DeploymentSession" = "ras-kubeadm-*" }
        }
      },
      {
        Sid    = "ConfigureAndDeleteOnlyTaggedKubeadmResources"
        Effect = "Allow"
        Action = [
          "ec2:AuthorizeSecurityGroupIngress", "ec2:AuthorizeSecurityGroupEgress",
          "ec2:RevokeSecurityGroupIngress", "ec2:RevokeSecurityGroupEgress",
          "ec2:DeleteTags", "ec2:ModifyVpcAttribute", "ec2:ModifySubnetAttribute",
          "ec2:AttachInternetGateway", "ec2:DetachInternetGateway", "ec2:AssociateRouteTable",
          "ec2:DisassociateRouteTable", "ec2:CreateRoute", "ec2:DeleteRoute",
          "ec2:ReleaseAddress", "ec2:DeleteNatGateway", "ec2:TerminateInstances",
          "ec2:ModifyInstanceAttribute", "ec2:DeleteSecurityGroup", "ec2:DeleteSubnet",
          "ec2:DeleteRouteTable", "ec2:DeleteInternetGateway", "ec2:DeleteVpc",
          "ec2:DeleteNetworkInterface", "ec2:AttachVolume", "ec2:DetachVolume", "ec2:DeleteVolume"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.aws_region
            "ec2:ResourceTag/Project" = "RAS-Kubeadm-Temporary"
            "ec2:ResourceTag/Owner" = "NorthstarEngineering"
          }
          StringLike = { "ec2:ResourceTag/DeploymentSession" = "ras-kubeadm-*" }
        }
      },
      {
        Sid      = "ManageKubeadmIamRolesAndProfiles"
        Effect   = "Allow"
        Action   = [
          "iam:CreateRole", "iam:TagRole", "iam:UntagRole", "iam:UpdateAssumeRolePolicy",
          "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy", "iam:AttachRolePolicy",
          "iam:DetachRolePolicy", "iam:DeleteRole", "iam:CreateInstanceProfile",
          "iam:TagInstanceProfile", "iam:UntagInstanceProfile", "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile", "iam:DeleteInstanceProfile", "iam:GetRole",
          "iam:GetInstanceProfile", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies",
          "iam:ListInstanceProfilesForRole"
        ]
        Resource = [
          "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-kubeadm-*",
          "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/ras-kubeadm-*"
        ]
      },
      {
        Sid      = "PassOnlyKubeadmNodeRolesToEc2"
        Effect   = "Allow"
        Action   = "iam:PassRole"
        Resource = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/ras-kubeadm-*"
        Condition = { StringEquals = { "iam:PassedToService" = "ec2.amazonaws.com" } }
      },
      {
        Sid      = "ManageKubeadmEcrRepositories"
        Effect   = "Allow"
        Action   = [
          "ecr:CreateRepository", "ecr:DeleteRepository", "ecr:PutLifecyclePolicy",
          "ecr:DeleteLifecyclePolicy", "ecr:GetLifecyclePolicy", "ecr:TagResource",
          "ecr:UntagResource", "ecr:DescribeRepositories", "ecr:ListTagsForResource",
          "ecr:BatchDeleteImage"
        ]
        Resource = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/ras-kubeadm-*"
      },
      {
        Sid      = "ManageKubeadmLoadBalancersOnly"
        Effect   = "Allow"
        Action   = ["elasticloadbalancing:*"]
        Resource = [
          "arn:aws:elasticloadbalancing:${var.aws_region}:${data.aws_caller_identity.current.account_id}:loadbalancer/app/ras-kubeadm-*/*",
          "arn:aws:elasticloadbalancing:${var.aws_region}:${data.aws_caller_identity.current.account_id}:targetgroup/ras-kubeadm-*/*",
          "arn:aws:elasticloadbalancing:${var.aws_region}:${data.aws_caller_identity.current.account_id}:listener/app/ras-kubeadm-*/*/*",
          "arn:aws:elasticloadbalancing:${var.aws_region}:${data.aws_caller_identity.current.account_id}:listener-rule/app/ras-kubeadm-*/*/*/*"
        ]
      },
      {
        Sid      = "CreateKubeadmCloudFrontResources"
        Effect   = "Allow"
        Action   = ["cloudfront:CreateDistribution", "cloudfront:CreateCachePolicy", "cloudfront:CreateOriginRequestPolicy"]
        Resource = "*"
      },
      {
        Sid      = "TagOnlyNewKubeadmCloudFrontResources"
        Effect   = "Allow"
        Action   = "cloudfront:TagResource"
        Resource = [
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:distribution/*",
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:cache-policy/*",
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:origin-request-policy/*"
        ]
        Condition = {
          StringEquals = {
            "aws:RequestTag/Project" = "RAS-Kubeadm-Temporary"
            "aws:RequestTag/Owner"   = "NorthstarEngineering"
          }
          StringLike = { "aws:RequestTag/DeploymentSession" = "ras-kubeadm-*" }
        }
      },
      {
        Sid      = "ManageOnlyTaggedKubeadmCloudFrontResources"
        Effect   = "Allow"
        Action   = [
          "cloudfront:GetDistribution", "cloudfront:GetDistributionConfig", "cloudfront:UpdateDistribution",
          "cloudfront:DeleteDistribution", "cloudfront:ListTagsForResource", "cloudfront:UntagResource",
          "cloudfront:GetCachePolicy", "cloudfront:GetCachePolicyConfig", "cloudfront:UpdateCachePolicy",
          "cloudfront:DeleteCachePolicy", "cloudfront:GetOriginRequestPolicy",
          "cloudfront:GetOriginRequestPolicyConfig", "cloudfront:UpdateOriginRequestPolicy",
          "cloudfront:DeleteOriginRequestPolicy"
        ]
        Resource = [
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:distribution/*",
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:cache-policy/*",
          "arn:aws:cloudfront::${data.aws_caller_identity.current.account_id}:origin-request-policy/*"
        ]
        Condition = {
          StringEquals = {
            "aws:ResourceTag/Project" = "RAS-Kubeadm-Temporary"
            "aws:ResourceTag/Owner"   = "NorthstarEngineering"
          }
          StringLike = { "aws:ResourceTag/DeploymentSession" = "ras-kubeadm-*" }
        }
      },
      {
        Sid      = "StartSsmSessionsOnlyOnKubeadmInstances"
        Effect   = "Allow"
        Action   = "ssm:StartSession"
        Resource = "arn:aws:ec2:${var.aws_region}:${data.aws_caller_identity.current.account_id}:instance/*"
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = var.aws_region
            "ssm:resourceTag/Project" = "RAS-Kubeadm-Temporary"
          }
          StringLike = { "ssm:resourceTag/DeploymentSession" = "ras-kubeadm-*" }
        }
      },
      {
        Sid      = "UseSessionManagerDocumentsAndOwnSessions"
        Effect   = "Allow"
        Action   = ["ssm:StartSession", "ssm:TerminateSession", "ssm:ResumeSession"]
        Resource = [
          "arn:aws:ssm:${var.aws_region}::document/AWS-StartInteractiveCommand",
          "arn:aws:ssm:${var.aws_region}::document/AWS-StartSession",
          "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:session/*"
        ]
      },
      {
        Sid      = "TransferAnsiblePayloadsToDedicatedBucket"
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
        Resource = "arn:aws:s3:::ras-kubeadm-ssm-109573999710-eu-west-3/*"
      },
      {
        Sid      = "ManageDedicatedKubeadmSsmTransferBucket"
        Effect   = "Allow"
        Action   = ["s3:CreateBucket", "s3:DeleteBucket", "s3:PutBucketPublicAccessBlock", "s3:PutBucketOwnershipControls", "s3:PutEncryptionConfiguration", "s3:PutBucketTagging", "s3:GetBucketLocation", "s3:GetBucketTagging", "s3:GetEncryptionConfiguration", "s3:GetBucketPublicAccessBlock", "s3:GetBucketOwnershipControls", "s3:ListBucket"]
        Resource = "arn:aws:s3:::ras-kubeadm-ssm-109573999710-eu-west-3"
      },
      {
        Sid      = "AllowLoadBalancerServiceLinkedRole"
        Effect   = "Allow"
        Action   = "iam:CreateServiceLinkedRole"
        Resource = "arn:aws:iam::*:role/aws-service-role/elasticloadbalancing.amazonaws.com/AWSServiceRoleForElasticLoadBalancing"
        Condition = { StringEquals = { "iam:AWSServiceName" = "elasticloadbalancing.amazonaws.com" } }
      }
    ]
  })
}
