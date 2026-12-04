# The AWS provider is mocked, so no credentials or real resources are needed.
# Most runs are plan-only. One run uses apply, because the EventBridge rule ARN
# is only known after the (mocked) rule has been created.

mock_provider "aws" {
  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:us-east-1:123456789012:rule/example-app-build-notifications"
    }
  }
}

variables {
  name                    = "example-app"
  environment             = "test"
  lambda_function_arn     = "arn:aws:lambda:us-east-1:123456789012:function:shared-build-notification-formatter"
  codebuild_project_names = ["example-app"]
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_cloudwatch_event_rule.this.name == "example-app-build-notifications"
    error_message = "The EventBridge rule name must be var.name with the build-notifications suffix."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.this.description == "CodeBuild build success and failure events for example-app"
    error_message = "The EventBridge rule description must include var.name."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.this.tags == tomap({ Name = "example-app-build-notifications", Environment = "test" })
    error_message = "The EventBridge rule must carry the Name and Environment tags."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).source == ["aws.codebuild"]
    error_message = "The event pattern must match the aws.codebuild source."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail-type == ["CodeBuild Build State Change"]
    error_message = "The event pattern must match build state change events."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail.build-status == ["SUCCEEDED", "FAILED"]
    error_message = "The event pattern must match only SUCCEEDED and FAILED builds."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail.project-name == ["example-app"]
    error_message = "The event pattern must list the supplied CodeBuild project names."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge.statement_id == "Allow-example-app-BuildNotifications"
    error_message = "The Lambda permission statement id must include var.name."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge.action == "lambda:InvokeFunction"
    error_message = "The Lambda permission must allow lambda:InvokeFunction."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge.principal == "events.amazonaws.com"
    error_message = "The Lambda permission must be granted to EventBridge."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge.function_name == var.lambda_function_arn
    error_message = "The Lambda permission must target var.lambda_function_arn."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda.rule == "example-app-build-notifications"
    error_message = "The EventBridge target must be attached to the module's rule."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda.target_id == "example-app-build-notifications-lambda"
    error_message = "The EventBridge target id must be var.name with the build-notifications-lambda suffix."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda.arn == var.lambda_function_arn
    error_message = "The EventBridge target must invoke var.lambda_function_arn."
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"event\": <aws.events.event.json>")
    error_message = "The input template must pass the original event through under the event key."
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"appUrl\": \"\"")
    error_message = "The input template must carry an empty appUrl by default."
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"githubRepoUrl\": \"\"")
    error_message = "The input template must carry an empty githubRepoUrl by default."
  }

  assert {
    condition     = output.event_rule_name == "example-app-build-notifications"
    error_message = "The event_rule_name output must be the EventBridge rule name."
  }
}

run "multiple_projects" {
  command = plan

  variables {
    codebuild_project_names = ["example-app", "example-api"]
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this.event_pattern).detail.project-name == ["example-app", "example-api"]
    error_message = "The event pattern must list every supplied CodeBuild project name."
  }
}

run "app_and_repo_urls" {
  command = plan

  variables {
    app_url         = "https://app.example.com"
    github_repo_url = "https://github.com/example/example-app.git"
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"appUrl\": \"https://app.example.com\"")
    error_message = "The input template must carry var.app_url as appUrl."
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"githubRepoUrl\": \"https://github.com/example/example-app\"\n")
    error_message = "The input template must carry var.github_repo_url as githubRepoUrl with the trailing .git removed."
  }
}

run "repo_url_without_git_suffix" {
  command = plan

  variables {
    github_repo_url = "https://github.com/example/example-app"
  }

  assert {
    condition     = strcontains(aws_cloudwatch_event_target.lambda.input_transformer[0].input_template, "\"githubRepoUrl\": \"https://github.com/example/example-app\"\n")
    error_message = "A repo URL without a .git suffix must be passed through unchanged."
  }
}

run "wiring_after_apply" {
  command = apply

  assert {
    condition     = aws_lambda_permission.eventbridge.source_arn == aws_cloudwatch_event_rule.this.arn
    error_message = "The Lambda permission must be limited to the module's EventBridge rule."
  }

  assert {
    condition     = output.event_rule_arn == "arn:aws:events:us-east-1:123456789012:rule/example-app-build-notifications"
    error_message = "The event_rule_arn output must be the EventBridge rule ARN."
  }
}
