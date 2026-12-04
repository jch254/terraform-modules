# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name = "example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_cloudwatch_log_group.main.name == "/ecs/example-app"
    error_message = "The log group name must default to /ecs/<name>."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.retention_in_days == 7
    error_message = "Retention must default to 7 days."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.tags == tomap({ Name = "example-app-logs", Environment = "prod" })
    error_message = "The default tags must be Name = <name>-logs and Environment = prod."
  }

  assert {
    condition     = output.name == "/ecs/example-app"
    error_message = "The name output must be the log group name."
  }
}

run "custom_log_group_name" {
  command = plan

  variables {
    log_group_name = "/custom/example-app"
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.name == "/custom/example-app"
    error_message = "var.log_group_name must override the derived name."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.tags["Name"] == "example-app-logs"
    error_message = "The Name tag must still derive from var.name when the log group name is overridden."
  }

  assert {
    condition     = output.name == "/custom/example-app"
    error_message = "The name output must follow var.log_group_name."
  }
}

run "overrides" {
  command = plan

  variables {
    environment       = "staging"
    retention_in_days = 30
    tags = {
      Project = "example"
    }
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.retention_in_days == 30
    error_message = "Retention must follow var.retention_in_days."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.tags == tomap({ Name = "example-app-logs", Environment = "staging", Project = "example" })
    error_message = "The Environment tag must follow var.environment and extra tags must be added."
  }
}

run "tags_merge_over_defaults" {
  command = plan

  variables {
    tags = {
      Name        = "custom-name"
      Environment = "custom-env"
    }
  }

  assert {
    condition     = aws_cloudwatch_log_group.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must merge over the default Name and Environment tags."
  }
}
