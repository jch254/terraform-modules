# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name               = "example-app"
  region             = "ap-southeast-2"
  ssm_parameter_arns = ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]
  dynamodb_table_arn = "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_iam_role.ecs_execution_role.name == "example-app-ecs-execution-role"
    error_message = "The execution role name must be <name>-ecs-execution-role."
  }

  assert {
    condition     = aws_iam_role.ecs_task_role.name == "example-app-ecs-task-role"
    error_message = "The task role name must be <name>-ecs-task-role."
  }

  assert {
    condition     = jsondecode(aws_iam_role.ecs_execution_role.assume_role_policy).Statement[0].Principal.Service == "ecs-tasks.amazonaws.com"
    error_message = "The execution role must trust ecs-tasks.amazonaws.com."
  }

  assert {
    condition     = jsondecode(aws_iam_role.ecs_task_role.assume_role_policy).Statement[0].Principal.Service == "ecs-tasks.amazonaws.com"
    error_message = "The task role must trust ecs-tasks.amazonaws.com."
  }

  assert {
    condition     = jsondecode(aws_iam_role.ecs_task_role.assume_role_policy).Statement[0].Action == "sts:AssumeRole"
    error_message = "The trust policy must allow sts:AssumeRole."
  }

  assert {
    condition     = aws_iam_role.ecs_execution_role.tags == tomap({ Name = "example-app-ecs-execution-role", Environment = "prod" })
    error_message = "The execution role must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_iam_role.ecs_task_role.tags == tomap({ Name = "example-app-ecs-task-role", Environment = "prod" })
    error_message = "The task role must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.ecs_execution_role_policy.role == "example-app-ecs-execution-role"
    error_message = "The managed execution policy must be attached to the execution role."
  }

  assert {
    condition     = aws_iam_role_policy_attachment.ecs_execution_role_policy.policy_arn == "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
    error_message = "The execution role must use the AmazonECSTaskExecutionRolePolicy managed policy."
  }

  assert {
    condition     = output.execution_role_name == "example-app-ecs-execution-role"
    error_message = "The execution_role_name output must match the execution role name."
  }

  assert {
    condition     = output.task_role_name == "example-app-ecs-task-role"
    error_message = "The task_role_name output must match the task role name."
  }
}

run "execution_ssm_policy" {
  command = plan

  assert {
    condition     = aws_iam_role_policy.ecs_execution_ssm.name == "example-app-ecs-execution-ssm"
    error_message = "The SSM policy name must be <name>-ecs-execution-ssm."
  }

  assert {
    condition     = length(jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement) == 2
    error_message = "The SSM policy must contain exactly two statements."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement[0].Action == ["ssm:GetParameters"]
    error_message = "The first statement must allow ssm:GetParameters only."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement[0].Resource == ["arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/*"]
    error_message = "The SSM statement must be scoped to var.ssm_parameter_arns."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement[1].Action == ["kms:Decrypt"]
    error_message = "The second statement must allow kms:Decrypt only."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement[1].Condition.StringEquals["kms:ViaService"] == "ssm.ap-southeast-2.amazonaws.com"
    error_message = "kms:Decrypt must be limited to use through SSM in var.region."
  }
}

run "task_dynamodb_policy_defaults" {
  command = plan

  assert {
    condition     = aws_iam_role_policy.ecs_task_dynamodb.name == "example-app-ecs-task-dynamodb"
    error_message = "The DynamoDB policy name must be <name>-ecs-task-dynamodb."
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.ecs_task_dynamodb.policy).Statement[0].Action == [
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
    condition = jsondecode(aws_iam_role_policy.ecs_task_dynamodb.policy).Statement[0].Resource == [
      "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app",
      "arn:aws:dynamodb:ap-southeast-2:123456789012:table/example-app/index/*",
    ]
    error_message = "The DynamoDB statement must cover the table and its indexes."
  }
}

run "overrides" {
  command = plan

  variables {
    environment      = "staging"
    region           = "us-east-1"
    dynamodb_actions = ["dynamodb:GetItem", "dynamodb:Query"]
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_iam_role.ecs_execution_role.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default execution role tags."
  }

  assert {
    condition     = aws_iam_role.ecs_task_role.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default task role tags."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_task_dynamodb.policy).Statement[0].Action == ["dynamodb:GetItem", "dynamodb:Query"]
    error_message = "The DynamoDB statement must follow var.dynamodb_actions."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.ecs_execution_ssm.policy).Statement[1].Condition.StringEquals["kms:ViaService"] == "ssm.us-east-1.amazonaws.com"
    error_message = "The kms:ViaService condition must follow var.region."
  }
}
