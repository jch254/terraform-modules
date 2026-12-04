# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed. The caller identity and region data sources are given
# fixed values so that synthesised ARNs are predictable.
#
# The inline policy is JSON, so every assert decodes it first. Statements are
# picked out by an action that only one statement grants.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_region" {
    defaults = {
      name = "ap-southeast-2"
    }
  }
}

variables {
  name = "example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_iam_role.this.name == "example-app-codebuild"
    error_message = "The role name must default to <name>-codebuild."
  }

  assert {
    condition     = aws_iam_role_policy.this.name == "example-app-codebuild-policy"
    error_message = "The policy name must default to <name>-codebuild-policy."
  }

  assert {
    condition     = aws_iam_role.this.tags == tomap({ Name = "example-app-codebuild", Environment = "prod" })
    error_message = "The role must carry the default Name and Environment tags."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Principal.Service == ["codebuild.amazonaws.com"]
    error_message = "The role must trust codebuild.amazonaws.com by default."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Action == "sts:AssumeRole"
    error_message = "The trust policy must allow sts:AssumeRole."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Version == "2012-10-17"
    error_message = "The policy must use the 2012-10-17 policy language version."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 2
    error_message = "Only the CloudWatch Logs and STS statements should be present by default."
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.this.policy).Statement[0].Action == [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DeleteLogGroup",
      "logs:PutRetentionPolicy",
      "logs:ListTagsForResource",
      "logs:TagResource",
      "logs:UntagResource",
    ]
    error_message = "The first statement must grant the default CloudWatch Logs actions."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[0].Resource == ["*"]
    error_message = "The CloudWatch Logs statement must apply to all resources."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[1].Action == ["sts:GetCallerIdentity"]
    error_message = "The second statement must grant sts:GetCallerIdentity."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[1].Resource == ["*"]
    error_message = "The STS statement must apply to all resources."
  }

  assert {
    condition     = alltrue([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Effect == "Allow"])
    error_message = "Every generated statement must be an Allow statement."
  }

  assert {
    condition     = output.role_name == "example-app-codebuild"
    error_message = "The role_name output must match the role name."
  }

  assert {
    condition     = output.policy_name == "example-app-codebuild-policy"
    error_message = "The policy_name output must match the policy name."
  }
}

run "defaults_omit_optional_statements" {
  command = plan

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "s3:PutObject")]) == 0
    error_message = "No S3 statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ecr:GetAuthorizationToken")]) == 0
    error_message = "No ECR statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ecs:CreateCluster")]) == 0
    error_message = "No ECS statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ec2:DescribeVpcs")]) == 0
    error_message = "No EC2 networking statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "apigateway:GET")]) == 0
    error_message = "No API Gateway statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "servicediscovery:GetNamespace")]) == 0
    error_message = "No Cloud Map statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "route53:GetHostedZone")]) == 0
    error_message = "No Route 53 statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "acm:RequestCertificate")]) == 0
    error_message = "No ACM statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "iam:CreateRole")]) == 0
    error_message = "No IAM role statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "codebuild:CreateProject")]) == 0
    error_message = "No CodeBuild statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ssm:GetParameter")]) == 0
    error_message = "No SSM statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "kms:Decrypt")]) == 0
    error_message = "No KMS statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "secretsmanager:GetSecretValue")]) == 0
    error_message = "No Secrets Manager statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "dynamodb:CreateTable")]) == 0
    error_message = "No DynamoDB statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ses:CreateReceiptRule")]) == 0
    error_message = "No SES statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "sns:CreateTopic")]) == 0
    error_message = "No SNS statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "events:PutRule")]) == 0
    error_message = "No EventBridge statement should be present by default."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "lambda:GetPolicy")]) == 0
    error_message = "No Lambda statement should be present by default."
  }
}

run "name_and_tag_overrides" {
  command = plan

  variables {
    role_name            = "custom-role"
    policy_name          = "custom-policy"
    environment          = "staging"
    assume_role_services = ["codebuild.amazonaws.com", "codepipeline.amazonaws.com"]
    tags = {
      Environment = "test"
      Project     = "example"
    }
  }

  assert {
    condition     = aws_iam_role.this.name == "custom-role"
    error_message = "The role name must follow var.role_name."
  }

  assert {
    condition     = aws_iam_role_policy.this.name == "custom-policy"
    error_message = "The policy name must follow var.policy_name."
  }

  assert {
    condition     = aws_iam_role.this.tags == tomap({ Name = "custom-role", Environment = "test", Project = "example" })
    error_message = "The Name tag must follow the role name and caller tags must merge over the defaults."
  }

  assert {
    condition     = jsondecode(aws_iam_role.this.assume_role_policy).Statement[0].Principal.Service == ["codebuild.amazonaws.com", "codepipeline.amazonaws.com"]
    error_message = "The trusted services must follow var.assume_role_services."
  }

  assert {
    condition     = output.role_name == "custom-role"
    error_message = "The role_name output must follow var.role_name."
  }

  assert {
    condition     = output.policy_name == "custom-policy"
    error_message = "The policy_name output must follow var.policy_name."
  }
}

run "environment_tag" {
  command = plan

  variables {
    environment = "staging"
  }

  assert {
    condition     = aws_iam_role.this.tags == tomap({ Name = "example-app-codebuild", Environment = "staging" })
    error_message = "The Environment tag must follow var.environment."
  }
}

run "cloudwatch_logs_disabled" {
  command = plan

  variables {
    cloudwatch_logs_actions = []
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 1
    error_message = "Only the STS statement should remain when cloudwatch_logs_actions is empty."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[0].Action == ["sts:GetCallerIdentity"]
    error_message = "The STS statement must always be present."
  }
}

run "cloudwatch_logs_custom_actions" {
  command = plan

  variables {
    cloudwatch_logs_actions = ["logs:CreateLogStream", "logs:PutLogEvents"]
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[0].Action == ["logs:CreateLogStream", "logs:PutLogEvents"]
    error_message = "The CloudWatch Logs statement must follow var.cloudwatch_logs_actions."
  }
}

run "s3_read_write" {
  command = plan

  variables {
    s3_read_write_resource_arns = ["arn:aws:s3:::example-bucket", "arn:aws:s3:::example-bucket/*"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for s3_read_write_resource_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "s3:PutObject")] == [[
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject",
      "s3:GetBucketLocation",
      "s3:ListBucket",
    ]]
    error_message = "The S3 read/write statement must grant object and bucket actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "s3:PutObject")] == [["arn:aws:s3:::example-bucket", "arn:aws:s3:::example-bucket/*"]]
    error_message = "The S3 read/write statement must be scoped to var.s3_read_write_resource_arns."
  }
}

run "s3_bucket" {
  command = plan

  variables {
    s3_bucket_arns = ["arn:aws:s3:::example-bucket"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for s3_bucket_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "s3:ListBucket")] == [["s3:GetBucketLocation", "s3:ListBucket"]]
    error_message = "The S3 bucket statement must grant bucket-level actions only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "s3:ListBucket")] == [["arn:aws:s3:::example-bucket"]]
    error_message = "The S3 bucket statement must be scoped to var.s3_bucket_arns."
  }
}

run "s3_object" {
  command = plan

  variables {
    s3_object_arns = ["arn:aws:s3:::example-bucket/*"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for s3_object_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "s3:PutObject")] == [["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]]
    error_message = "The S3 object statement must grant object-level actions only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "s3:PutObject")] == [["arn:aws:s3:::example-bucket/*"]]
    error_message = "The S3 object statement must be scoped to var.s3_object_arns."
  }
}

run "ecr" {
  command = plan

  variables {
    ecr_repository_arns = ["arn:aws:ecr:ap-southeast-2:123456789012:repository/example-app"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 4
    error_message = "Exactly two statements must be added for ecr_repository_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ecr:GetAuthorizationToken")] == [["ecr:GetAuthorizationToken"]]
    error_message = "The ECR login statement must grant ecr:GetAuthorizationToken only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ecr:GetAuthorizationToken")] == [["*"]]
    error_message = "The ECR login statement must apply to all resources."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ecr:PutImage")] == [[
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:PutImage",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:CreateRepository",
      "ecr:DeleteRepository",
      "ecr:DescribeRepositories",
      "ecr:ListTagsForResource",
      "ecr:TagResource",
      "ecr:UntagResource",
      "ecr:PutImageScanningConfiguration",
      "ecr:PutImageTagMutability",
    ]]
    error_message = "The ECR repository statement must grant the push and manage actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ecr:PutImage")] == [["arn:aws:ecr:ap-southeast-2:123456789012:repository/example-app"]]
    error_message = "The ECR repository statement must be scoped to var.ecr_repository_arns."
  }
}

run "ecs" {
  command = plan

  variables {
    enable_ecs = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_ecs is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ecs:CreateCluster")] == [[
      "ecs:CreateCluster",
      "ecs:DeleteCluster",
      "ecs:DescribeClusters",
      "ecs:PutClusterCapacityProviders",
      "ecs:CreateService",
      "ecs:UpdateService",
      "ecs:DeleteService",
      "ecs:DescribeServices",
      "ecs:DescribeTaskDefinition",
      "ecs:RegisterTaskDefinition",
      "ecs:DeregisterTaskDefinition",
      "ecs:ListTagsForResource",
      "ecs:TagResource",
      "ecs:UntagResource",
    ]]
    error_message = "The ECS statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ecs:CreateCluster")] == [["*"]]
    error_message = "The ECS statement must apply to all resources."
  }
}

run "ec2_networking" {
  command = plan

  variables {
    enable_ec2_networking = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_ec2_networking is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ec2:DescribeVpcs")] == [[
      "ec2:DescribeVpcs",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeSubnets",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSecurityGroupRules",
      "ec2:DescribeNetworkInterfaces",
      "ec2:CreateSecurityGroup",
      "ec2:DeleteSecurityGroup",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:CreateTags",
      "ec2:DeleteTags",
    ]]
    error_message = "The EC2 networking statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ec2:DescribeVpcs")] == [["*"]]
    error_message = "The EC2 networking statement must apply to all resources."
  }
}

run "api_gateway" {
  command = plan

  variables {
    enable_api_gateway = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_api_gateway is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "apigateway:GET")] == [[
      "apigateway:GET",
      "apigateway:POST",
      "apigateway:PUT",
      "apigateway:PATCH",
      "apigateway:DELETE",
      "apigateway:TagResource",
      "apigateway:UntagResource",
    ]]
    error_message = "The API Gateway statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "apigateway:GET")] == [["*"]]
    error_message = "The API Gateway statement must default to all resources."
  }
}

run "api_gateway_scoped" {
  command = plan

  variables {
    enable_api_gateway        = true
    api_gateway_resource_arns = ["arn:aws:apigateway:ap-southeast-2::/apis/*"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "apigateway:GET")] == [["arn:aws:apigateway:ap-southeast-2::/apis/*"]]
    error_message = "The API Gateway statement must be scoped to var.api_gateway_resource_arns."
  }
}

run "api_gateway_arns_ignored_when_disabled" {
  command = plan

  variables {
    api_gateway_resource_arns = ["arn:aws:apigateway:ap-southeast-2::/apis/*"]
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "apigateway:GET")]) == 0
    error_message = "api_gateway_resource_arns must have no effect unless enable_api_gateway is true."
  }
}

run "service_discovery" {
  command = plan

  variables {
    enable_service_discovery = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_service_discovery is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "servicediscovery:GetNamespace")] == [[
      "servicediscovery:CreatePrivateDnsNamespace",
      "servicediscovery:DeleteNamespace",
      "servicediscovery:GetNamespace",
      "servicediscovery:ListNamespaces",
      "servicediscovery:CreateService",
      "servicediscovery:DeleteService",
      "servicediscovery:GetService",
      "servicediscovery:UpdateService",
      "servicediscovery:GetOperation",
      "servicediscovery:ListTagsForResource",
      "servicediscovery:TagResource",
      "servicediscovery:UntagResource",
    ]]
    error_message = "The Cloud Map statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "servicediscovery:GetNamespace")] == [["*"]]
    error_message = "The Cloud Map statement must apply to all resources."
  }
}

run "route53" {
  command = plan

  variables {
    enable_route53 = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_route53 is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "route53:GetHostedZone")] == [[
      "route53:CreateHostedZone",
      "route53:DeleteHostedZone",
      "route53:GetHostedZone",
      "route53:ListHostedZones",
      "route53:ChangeResourceRecordSets",
      "route53:ListResourceRecordSets",
      "route53:GetChange",
    ]]
    error_message = "The Route 53 statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "route53:GetHostedZone")] == [["*"]]
    error_message = "The Route 53 statement must apply to all resources."
  }
}

run "acm" {
  command = plan

  variables {
    enable_acm = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_acm is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "acm:RequestCertificate")] == [[
      "acm:RequestCertificate",
      "acm:DeleteCertificate",
      "acm:DescribeCertificate",
      "acm:GetCertificate",
      "acm:ListCertificates",
      "acm:RenewCertificate",
      "acm:AddTagsToCertificate",
      "acm:RemoveTagsFromCertificate",
      "acm:ListTagsForCertificate",
    ]]
    error_message = "The ACM statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "acm:RequestCertificate")] == [["*"]]
    error_message = "The ACM statement must default to all resources."
  }
}

run "acm_scoped" {
  command = plan

  variables {
    enable_acm        = true
    acm_resource_arns = ["arn:aws:acm:ap-southeast-2:123456789012:certificate/*"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "acm:RequestCertificate")] == [["arn:aws:acm:ap-southeast-2:123456789012:certificate/*"]]
    error_message = "The ACM statement must be scoped to var.acm_resource_arns."
  }
}

run "acm_arns_ignored_when_disabled" {
  command = plan

  variables {
    acm_resource_arns = ["arn:aws:acm:ap-southeast-2:123456789012:certificate/*"]
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "acm:RequestCertificate")]) == 0
    error_message = "acm_resource_arns must have no effect unless enable_acm is true."
  }
}

run "ses" {
  command = plan

  variables {
    enable_ses = true
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added when enable_ses is true."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ses:CreateReceiptRule")] == [[
      "ses:CreateReceiptRuleSet",
      "ses:DeleteReceiptRuleSet",
      "ses:DescribeReceiptRuleSet",
      "ses:ListReceiptRuleSets",
      "ses:DescribeActiveReceiptRuleSet",
      "ses:CreateReceiptRule",
      "ses:DeleteReceiptRule",
      "ses:DescribeReceiptRule",
      "ses:UpdateReceiptRule",
      "ses:VerifyDomainIdentity",
      "ses:GetIdentityVerificationAttributes",
      "ses:DeleteIdentity",
      "ses:VerifyDomainDkim",
      "ses:GetIdentityDkimAttributes",
      "ses:SetIdentityDkimEnabled",
    ]]
    error_message = "The SES statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ses:CreateReceiptRule")] == [["*"]]
    error_message = "The SES statement must default to all resources."
  }
}

run "ses_scoped" {
  command = plan

  variables {
    enable_ses        = true
    ses_resource_arns = ["arn:aws:ses:ap-southeast-2:123456789012:identity/example.com"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ses:CreateReceiptRule")] == [["arn:aws:ses:ap-southeast-2:123456789012:identity/example.com"]]
    error_message = "The SES statement must be scoped to var.ses_resource_arns."
  }
}

run "ses_arns_ignored_when_disabled" {
  command = plan

  variables {
    ses_resource_arns = ["arn:aws:ses:ap-southeast-2:123456789012:identity/example.com"]
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "ses:CreateReceiptRule")]) == 0
    error_message = "ses_resource_arns must have no effect unless enable_ses is true."
  }
}

run "iam_roles" {
  command = plan

  variables {
    iam_role_arns = ["arn:aws:iam::123456789012:role/example-app-task"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for iam_role_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "iam:CreateRole")] == [[
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:GetRole",
      "iam:UpdateRole",
      "iam:ListRolePolicies",
      "iam:ListAttachedRolePolicies",
      "iam:GetRolePolicy",
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy",
      "iam:PassRole",
      "iam:ListInstanceProfilesForRole",
      "iam:TagRole",
      "iam:UntagRole",
    ]]
    error_message = "The IAM role statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "iam:CreateRole")] == [["arn:aws:iam::123456789012:role/example-app-task"]]
    error_message = "The IAM role statement must be scoped to var.iam_role_arns."
  }
}

run "codebuild_projects" {
  command = plan

  variables {
    codebuild_project_arns = ["arn:aws:codebuild:ap-southeast-2:123456789012:project/example-app"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for codebuild_project_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "codebuild:CreateProject")] == [[
      "codebuild:CreateProject",
      "codebuild:DeleteProject",
      "codebuild:UpdateProject",
      "codebuild:BatchGetProjects",
      "codebuild:CreateWebhook",
      "codebuild:DeleteWebhook",
      "codebuild:UpdateWebhook",
    ]]
    error_message = "The CodeBuild statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "codebuild:CreateProject")] == [["arn:aws:codebuild:ap-southeast-2:123456789012:project/example-app"]]
    error_message = "The CodeBuild statement must be scoped to var.codebuild_project_arns."
  }
}

run "ssm_parameters" {
  command = plan

  variables {
    ssm_parameter_arns = ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/secret"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 5
    error_message = "Exactly three statements must be added for ssm_parameter_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ssm:DescribeParameters")] == [["ssm:DescribeParameters"]]
    error_message = "The SSM describe statement must grant ssm:DescribeParameters only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ssm:DescribeParameters")] == [["*"]]
    error_message = "The SSM describe statement must apply to all resources."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "ssm:GetParameter")] == [[
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:PutParameter",
      "ssm:DeleteParameter",
      "ssm:AddTagsToResource",
      "ssm:RemoveTagsFromResource",
      "ssm:ListTagsForResource",
    ]]
    error_message = "The SSM parameter statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ssm:GetParameter")] == [["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/secret"]]
    error_message = "The SSM parameter statement must be scoped to var.ssm_parameter_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "kms:Decrypt")] == [["kms:Decrypt"]]
    error_message = "The KMS statement must grant kms:Decrypt only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Condition.StringEquals["kms:ViaService"] if contains(s.Action, "kms:Decrypt")] == ["ssm.ap-southeast-2.amazonaws.com"]
    error_message = "kms:Decrypt must be limited to use through SSM in the current region."
  }
}

run "secretsmanager_secrets" {
  command = plan

  variables {
    secretsmanager_secret_arns = ["arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:example-app-AbCdEf"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for secretsmanager_secret_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "secretsmanager:GetSecretValue")] == [[
      "secretsmanager:GetSecretValue",
    ]]
    error_message = "The Secrets Manager statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "secretsmanager:GetSecretValue")] == [["arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:example-app-AbCdEf"]]
    error_message = "The Secrets Manager statement must be scoped to var.secretsmanager_secret_arns."
  }
}

run "dynamodb_tables" {
  command = plan

  variables {
    dynamodb_table_arns = ["arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for dynamodb_table_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "dynamodb:CreateTable")] == [[
      "dynamodb:CreateTable",
      "dynamodb:DeleteTable",
      "dynamodb:DescribeTable",
      "dynamodb:UpdateTable",
      "dynamodb:DescribeTimeToLive",
      "dynamodb:UpdateTimeToLive",
      "dynamodb:DescribeContinuousBackups",
      "dynamodb:UpdateContinuousBackups",
      "dynamodb:ListTagsOfResource",
      "dynamodb:TagResource",
      "dynamodb:UntagResource",
    ]]
    error_message = "The DynamoDB statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "dynamodb:CreateTable")] == [["arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app"]]
    error_message = "The DynamoDB statement must be scoped to var.dynamodb_table_arns."
  }
}

run "sns_topics" {
  command = plan

  variables {
    sns_topic_arns = ["arn:aws:sns:ap-southeast-2:123456789012:example-app-alerts"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for sns_topic_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "sns:CreateTopic")] == [[
      "sns:CreateTopic",
      "sns:DeleteTopic",
      "sns:GetTopicAttributes",
      "sns:SetTopicAttributes",
      "sns:Subscribe",
      "sns:Unsubscribe",
      "sns:GetSubscriptionAttributes",
      "sns:ListSubscriptionsByTopic",
      "sns:ListTagsForResource",
      "sns:TagResource",
      "sns:UntagResource",
    ]]
    error_message = "The SNS statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "sns:CreateTopic")] == [["arn:aws:sns:ap-southeast-2:123456789012:example-app-alerts"]]
    error_message = "The SNS statement must be scoped to var.sns_topic_arns."
  }
}

run "event_rules" {
  command = plan

  variables {
    event_rule_arns = ["arn:aws:events:ap-southeast-2:123456789012:rule/example-app-nightly"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for event_rule_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "events:PutRule")] == [[
      "events:PutRule",
      "events:DeleteRule",
      "events:DescribeRule",
      "events:PutTargets",
      "events:RemoveTargets",
      "events:ListTargetsByRule",
      "events:ListTagsForResource",
      "events:TagResource",
      "events:UntagResource",
    ]]
    error_message = "The EventBridge statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "events:PutRule")] == [["arn:aws:events:ap-southeast-2:123456789012:rule/example-app-nightly"]]
    error_message = "The EventBridge statement must be scoped to var.event_rule_arns."
  }
}

run "lambda_functions" {
  command = plan

  variables {
    lambda_function_arns = ["arn:aws:lambda:ap-southeast-2:123456789012:function:example-app-api"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for lambda_function_arns."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "lambda:CreateFunction")] == [[
      "lambda:CreateFunction",
      "lambda:DeleteFunction",
      "lambda:GetFunction",
      "lambda:GetFunctionCodeSigning",
      "lambda:GetFunctionCodeSigningConfig",
      "lambda:UpdateFunctionCode",
      "lambda:UpdateFunctionConfiguration",
      "lambda:GetFunctionConfiguration",
      "lambda:AddPermission",
      "lambda:RemovePermission",
      "lambda:GetPolicy",
      "lambda:ListVersionsByFunction",
      "lambda:TagResource",
      "lambda:UntagResource",
      "lambda:ListTags",
    ]]
    error_message = "The Lambda statement must grant the expected actions."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "lambda:CreateFunction")] == [["arn:aws:lambda:ap-southeast-2:123456789012:function:example-app-api"]]
    error_message = "The Lambda statement must be scoped to var.lambda_function_arns."
  }
}

run "lambda_permission_only" {
  command = plan

  variables {
    lambda_permission_function_arns = ["arn:aws:lambda:ap-southeast-2:123456789012:function:shared-worker"]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Exactly one statement must be added for lambda_permission_function_arns."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action if contains(s.Action, "lambda:AddPermission")] == [["lambda:AddPermission", "lambda:RemovePermission", "lambda:GetPolicy"]]
    error_message = "The Lambda permission statement must grant permission management actions only."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "lambda:AddPermission")] == [["arn:aws:lambda:ap-southeast-2:123456789012:function:shared-worker"]]
    error_message = "The Lambda permission statement must be scoped to var.lambda_permission_function_arns."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "lambda:CreateFunction")]) == 0
    error_message = "lambda_permission_function_arns must not grant full Lambda management."
  }
}

run "prefix_iam_role" {
  command = plan

  variables {
    prefix_managed_services = ["iam_role"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "iam:CreateRole")] == [["arn:aws:iam::123456789012:role/example-app-*"]]
    error_message = "The IAM role statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Only the IAM role statements should be added for the iam_role prefix."
  }
}

run "prefix_lambda_function" {
  command = plan

  variables {
    prefix_managed_services = ["lambda_function"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "lambda:CreateFunction")] == [["arn:aws:lambda:ap-southeast-2:123456789012:function:example-app-*"]]
    error_message = "The Lambda statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Only the Lambda statements should be added for the lambda_function prefix."
  }
}

run "prefix_dynamodb_table" {
  command = plan

  variables {
    prefix_managed_services = ["dynamodb_table"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "dynamodb:CreateTable")] == [["arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app-*"]]
    error_message = "The DynamoDB statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Only the DynamoDB statements should be added for the dynamodb_table prefix."
  }
}

run "prefix_sns_topic" {
  command = plan

  variables {
    prefix_managed_services = ["sns_topic"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "sns:CreateTopic")] == [["arn:aws:sns:ap-southeast-2:123456789012:example-app-*"]]
    error_message = "The SNS statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Only the SNS statements should be added for the sns_topic prefix."
  }
}

run "prefix_event_rule" {
  command = plan

  variables {
    prefix_managed_services = ["event_rule"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "events:PutRule")] == [["arn:aws:events:ap-southeast-2:123456789012:rule/example-app-*"]]
    error_message = "The EventBridge statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 3
    error_message = "Only the EventBridge statements should be added for the event_rule prefix."
  }
}

run "prefix_ssm_parameter" {
  command = plan

  variables {
    prefix_managed_services = ["ssm_parameter"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ssm:GetParameter")] == [["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]]
    error_message = "The SSM statement must be scoped to the wildcard ARN built from var.name."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 5
    error_message = "Only the SSM statements should be added for the ssm_parameter prefix."
  }

  assert {
    condition     = length([for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s if contains(s.Action, "kms:Decrypt")]) == 1
    error_message = "The KMS statement must be present when SSM parameters are prefix managed."
  }
}

run "prefix_all_services_with_name_prefix" {
  command = plan

  variables {
    name_prefix             = "platform"
    prefix_managed_services = ["iam_role", "lambda_function", "dynamodb_table", "sns_topic", "event_rule", "ssm_parameter"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "iam:CreateRole")] == [["arn:aws:iam::123456789012:role/platform-*"]]
    error_message = "The IAM role wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "lambda:CreateFunction")] == [["arn:aws:lambda:ap-southeast-2:123456789012:function:platform-*"]]
    error_message = "The Lambda wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "dynamodb:CreateTable")] == [["arn:aws:dynamodb:ap-southeast-2:123456789012:table/platform-*"]]
    error_message = "The DynamoDB wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "sns:CreateTopic")] == [["arn:aws:sns:ap-southeast-2:123456789012:platform-*"]]
    error_message = "The SNS wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "events:PutRule")] == [["arn:aws:events:ap-southeast-2:123456789012:rule/platform-*"]]
    error_message = "The EventBridge wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ssm:GetParameter")] == [["arn:aws:ssm:ap-southeast-2:123456789012:parameter/platform/*"]]
    error_message = "The SSM wildcard ARN must use var.name_prefix."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 10
    error_message = "Each prefix managed service must add its statements exactly once."
  }

  assert {
    condition     = aws_iam_role.this.name == "example-app-codebuild"
    error_message = "name_prefix must not change the role name."
  }
}

run "prefix_merges_with_explicit_arns" {
  command = plan

  variables {
    prefix_managed_services = ["iam_role", "lambda_function", "dynamodb_table", "sns_topic", "event_rule", "ssm_parameter"]
    iam_role_arns           = ["arn:aws:iam::123456789012:role/shared-role"]
    lambda_function_arns    = ["arn:aws:lambda:ap-southeast-2:123456789012:function:shared-worker"]
    dynamodb_table_arns     = ["arn:aws:dynamodb:ap-southeast-2:123456789012:table/shared-table"]
    sns_topic_arns          = ["arn:aws:sns:ap-southeast-2:123456789012:shared-alerts"]
    event_rule_arns         = ["arn:aws:events:ap-southeast-2:123456789012:rule/shared-nightly"]
    ssm_parameter_arns      = ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/shared/secret"]
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "iam:CreateRole")] == [["arn:aws:iam::123456789012:role/shared-role", "arn:aws:iam::123456789012:role/example-app-*"]]
    error_message = "The IAM role statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "lambda:CreateFunction")] == [["arn:aws:lambda:ap-southeast-2:123456789012:function:shared-worker", "arn:aws:lambda:ap-southeast-2:123456789012:function:example-app-*"]]
    error_message = "The Lambda statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "dynamodb:CreateTable")] == [["arn:aws:dynamodb:ap-southeast-2:123456789012:table/shared-table", "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app-*"]]
    error_message = "The DynamoDB statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "sns:CreateTopic")] == [["arn:aws:sns:ap-southeast-2:123456789012:shared-alerts", "arn:aws:sns:ap-southeast-2:123456789012:example-app-*"]]
    error_message = "The SNS statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "events:PutRule")] == [["arn:aws:events:ap-southeast-2:123456789012:rule/shared-nightly", "arn:aws:events:ap-southeast-2:123456789012:rule/example-app-*"]]
    error_message = "The EventBridge statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Resource if contains(s.Action, "ssm:GetParameter")] == [["arn:aws:ssm:ap-southeast-2:123456789012:parameter/shared/secret", "arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]]
    error_message = "The SSM statement must list explicit ARNs followed by the wildcard ARN."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 10
    error_message = "Explicit and prefix managed ARNs must share one statement per service."
  }
}

run "additional_policy_statements" {
  command = plan

  variables {
    additional_policy_statements = [
      {
        Effect   = "Allow"
        Action   = ["cloudfront:CreateInvalidation"]
        Resource = ["arn:aws:cloudfront::123456789012:distribution/EXAMPLE12345"]
      },
      {
        Effect   = "Deny"
        Action   = ["iam:CreateUser"]
        Resource = ["*"]
      },
    ]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 4
    error_message = "Each additional statement must be appended to the generated policy."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[2].Action == ["cloudfront:CreateInvalidation"]
    error_message = "Additional statements must follow the generated statements in order."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[2].Resource == ["arn:aws:cloudfront::123456789012:distribution/EXAMPLE12345"]
    error_message = "Additional statement resources must be passed through unchanged."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.this.policy).Statement[3].Effect == "Deny"
    error_message = "Additional statement effects must be passed through unchanged."
  }
}

run "everything_enabled" {
  command = plan

  variables {
    s3_read_write_resource_arns     = ["arn:aws:s3:::example-bucket-state", "arn:aws:s3:::example-bucket-state/*"]
    s3_bucket_arns                  = ["arn:aws:s3:::example-bucket"]
    s3_object_arns                  = ["arn:aws:s3:::example-bucket/*"]
    ecr_repository_arns             = ["arn:aws:ecr:ap-southeast-2:123456789012:repository/example-app"]
    enable_ecs                      = true
    enable_ec2_networking           = true
    enable_api_gateway              = true
    enable_service_discovery        = true
    enable_route53                  = true
    enable_acm                      = true
    iam_role_arns                   = ["arn:aws:iam::123456789012:role/example-app-task"]
    codebuild_project_arns          = ["arn:aws:codebuild:ap-southeast-2:123456789012:project/example-app"]
    ssm_parameter_arns              = ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/secret"]
    secretsmanager_secret_arns      = ["arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:example-app-AbCdEf"]
    dynamodb_table_arns             = ["arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app"]
    enable_ses                      = true
    sns_topic_arns                  = ["arn:aws:sns:ap-southeast-2:123456789012:example-app-alerts"]
    event_rule_arns                 = ["arn:aws:events:ap-southeast-2:123456789012:rule/example-app-nightly"]
    lambda_function_arns            = ["arn:aws:lambda:ap-southeast-2:123456789012:function:example-app-api"]
    lambda_permission_function_arns = ["arn:aws:lambda:ap-southeast-2:123456789012:function:shared-worker"]
    additional_policy_statements = [
      {
        Effect   = "Allow"
        Action   = ["cloudfront:CreateInvalidation"]
        Resource = ["*"]
      },
    ]
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.this.policy).Statement) == 26
    error_message = "Every statement group must appear exactly once when all inputs are set."
  }

  assert {
    condition = [for s in jsondecode(aws_iam_role_policy.this.policy).Statement : s.Action[0]] == [
      "logs:CreateLogGroup",
      "s3:GetObject",
      "s3:GetBucketLocation",
      "s3:GetObject",
      "ecr:GetAuthorizationToken",
      "ecr:BatchCheckLayerAvailability",
      "ecs:CreateCluster",
      "ec2:DescribeVpcs",
      "apigateway:GET",
      "servicediscovery:CreatePrivateDnsNamespace",
      "route53:CreateHostedZone",
      "acm:RequestCertificate",
      "iam:CreateRole",
      "sts:GetCallerIdentity",
      "codebuild:CreateProject",
      "ssm:DescribeParameters",
      "ssm:GetParameter",
      "kms:Decrypt",
      "secretsmanager:GetSecretValue",
      "dynamodb:CreateTable",
      "ses:CreateReceiptRuleSet",
      "sns:CreateTopic",
      "events:PutRule",
      "lambda:CreateFunction",
      "lambda:AddPermission",
      "cloudfront:CreateInvalidation",
    ]
    error_message = "Statements must appear in the documented order, with additional statements last."
  }
}

run "invalid_prefix_managed_service" {
  command = plan

  variables {
    prefix_managed_services = ["iam_role", "s3_bucket"]
  }

  expect_failures = [var.prefix_managed_services]
}
