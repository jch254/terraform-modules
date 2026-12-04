# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name               = "example-app"
  region             = "ap-southeast-2"
  dynamodb_table_arn = "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_iam_role.lambda.name == "example-app-lambda-role"
    error_message = "The role name must be <name>-lambda-role."
  }

  assert {
    condition     = jsondecode(aws_iam_role.lambda.assume_role_policy).Statement[0].Principal.Service == "lambda.amazonaws.com"
    error_message = "The role must trust lambda.amazonaws.com."
  }

  assert {
    condition     = jsondecode(aws_iam_role.lambda.assume_role_policy).Statement[0].Action == "sts:AssumeRole"
    error_message = "The trust policy must allow sts:AssumeRole."
  }

  assert {
    condition     = aws_iam_role.lambda.tags == tomap({ Name = "example-app-lambda-role", Environment = "prod" })
    error_message = "The role must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.basic_execution.role == "example-app-lambda-role"
    error_message = "The basic execution policy must be attached to the Lambda role."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.basic_execution.policy_arn == "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
    error_message = "The role must use the AWSLambdaBasicExecutionRole managed policy."
  }

  assert {
    condition     = length(aws_iam_role_policy.ssm) == 0
    error_message = "No SSM policy should be created when ssm_parameter_arns is empty."
  }

  assert {
    condition     = output.role_name == "example-app-lambda-role"
    error_message = "The role_name output must match the role name."
  }
}

run "dynamodb_policy_defaults" {
  command = plan

  assert {
    condition     = aws_iam_role_policy.dynamodb.name == "example-app-lambda-dynamodb"
    error_message = "The DynamoDB policy name must be <name>-lambda-dynamodb."
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.dynamodb.policy).Statement[0].Action == [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
      "dynamodb:BatchWriteItem",
      "dynamodb:Query",
      "dynamodb:DescribeTable",
    ]
    error_message = "The DynamoDB statement must grant the default action list."
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.dynamodb.policy).Statement[0].Resource == [
      "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app",
      "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app/index/*",
    ]
    error_message = "The DynamoDB statement must cover the table and its indexes."
  }
}

run "ssm_policy" {
  command = plan

  variables {
    ssm_parameter_arns = ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]
  }

  assert {
    condition     = length(aws_iam_role_policy.ssm) == 1
    error_message = "An SSM policy must be created when ssm_parameter_arns is set."
  }

  assert {
    condition     = aws_iam_role_policy.ssm[0].name == "example-app-lambda-ssm"
    error_message = "The SSM policy name must be <name>-lambda-ssm."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.ssm[0].policy).Statement) == 2
    error_message = "The SSM policy must contain exactly two statements."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ssm[0].policy).Statement[0].Action == ["ssm:GetParameters"]
    error_message = "The first statement must allow ssm:GetParameters only."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ssm[0].policy).Statement[0].Resource == ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]
    error_message = "The SSM statement must be scoped to var.ssm_parameter_arns."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ssm[0].policy).Statement[1].Action == ["kms:Decrypt"]
    error_message = "The second statement must allow kms:Decrypt only."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ssm[0].policy).Statement[1].Condition.StringEquals["kms:ViaService"] == "ssm.ap-southeast-2.amazonaws.com"
    error_message = "kms:Decrypt must be limited to use through SSM in var.region."
  }
}

run "overrides" {
  command = plan

  variables {
    environment      = "staging"
    dynamodb_actions = ["dynamodb:GetItem", "dynamodb:Query"]
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_iam_role.lambda.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default role tags."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.dynamodb.policy).Statement[0].Action == ["dynamodb:GetItem", "dynamodb:Query"]
    error_message = "The DynamoDB statement must follow var.dynamodb_actions."
  }
}
