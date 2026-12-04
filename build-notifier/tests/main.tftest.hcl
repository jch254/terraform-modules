# The AWS and archive providers are mocked, so no credentials or real
# resources are needed and no zip file is written. Most runs are plan-only.
# The runs that check values derived from the SNS topic ARN use apply, because
# the ARN is only known after the (mocked) topic has been created.

mock_provider "aws" {
  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:us-east-1:123456789012:example-app-build-notifications"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/example-app-build-notification-lambda"
    }
  }

  mock_resource "aws_lambda_function" {
    defaults = {
      arn = "arn:aws:lambda:us-east-1:123456789012:function:example-app-build-notification-formatter"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:us-east-1:123456789012:rule/example-app-build-notifications"
    }
  }
}

mock_provider "archive" {}

variables {
  name               = "example-app"
  environment        = "test"
  notification_email = "builds@example.com"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_sns_topic.this.name == "example-app-build-notifications"
    error_message = "The SNS topic name must be var.name with the build-notifications suffix."
  }

  assert {
    condition     = aws_sns_topic.this.tags == tomap({ Name = "example-app-build-notifications", Environment = "test" })
    error_message = "The SNS topic must carry the Name and Environment tags."
  }

  assert {
    condition     = aws_sns_topic_subscription.email.protocol == "email"
    error_message = "The SNS subscription must use the email protocol."
  }

  assert {
    condition     = aws_sns_topic_subscription.email.endpoint == "builds@example.com"
    error_message = "The SNS subscription endpoint must come from var.notification_email."
  }

  assert {
    condition     = aws_iam_role.lambda.name == "example-app-build-notification-lambda"
    error_message = "The IAM role name must be var.name with the build-notification-lambda suffix."
  }

  assert {
    condition     = jsondecode(aws_iam_role.lambda.assume_role_policy).Statement[0].Principal.Service == "lambda.amazonaws.com"
    error_message = "The IAM role must be assumable by the Lambda service."
  }

  assert {
    condition     = jsondecode(aws_iam_role.lambda.assume_role_policy).Statement[0].Action == "sts:AssumeRole"
    error_message = "The trust policy must allow sts:AssumeRole."
  }

  assert {
    condition     = aws_iam_role.lambda.tags == tomap({ Name = "example-app-build-notification-lambda", Environment = "test" })
    error_message = "The IAM role must carry the Name and Environment tags."
  }

  assert {
    condition     = aws_iam_role_policy.lambda.name == "example-app-build-notification-lambda"
    error_message = "The inline policy name must match the IAM role name."
  }

  assert {
    condition     = aws_lambda_function.formatter.function_name == "example-app-build-notification-formatter"
    error_message = "The function name must be var.name with the build-notification-formatter suffix."
  }

  assert {
    condition     = aws_lambda_function.formatter.handler == "index.handler"
    error_message = "The function handler must be index.handler."
  }

  assert {
    condition     = aws_lambda_function.formatter.runtime == "nodejs22.x"
    error_message = "The function runtime must default to nodejs22.x."
  }

  assert {
    condition     = aws_lambda_function.formatter.tags == tomap({ Name = "example-app-build-notification-formatter", Environment = "test" })
    error_message = "The function must carry the Name and Environment tags."
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.this) == 0
    error_message = "No EventBridge rule should be created when codebuild_project_names is empty."
  }

  assert {
    condition     = length(aws_lambda_permission.eventbridge) == 0
    error_message = "No Lambda permission should be created when codebuild_project_names is empty."
  }

  assert {
    condition     = length(aws_cloudwatch_event_target.lambda) == 0
    error_message = "No EventBridge target should be created when codebuild_project_names is empty."
  }

  assert {
    condition     = output.lambda_function_name == "example-app-build-notification-formatter"
    error_message = "The lambda_function_name output must be the formatter function name."
  }

  assert {
    condition     = output.event_rule_arn == null
    error_message = "The event_rule_arn output must be null when no rule is created."
  }
}

run "lambda_overrides" {
  command = plan

  variables {
    lambda_runtime = "nodejs20.x"
    lambda_timeout = 30
  }

  assert {
    condition     = aws_lambda_function.formatter.runtime == "nodejs20.x"
    error_message = "The function runtime must follow var.lambda_runtime."
  }

  assert {
    condition     = aws_lambda_function.formatter.timeout == 30
    error_message = "The function timeout must follow var.lambda_timeout."
  }
}

run "project_subscriptions" {
  command = plan

  variables {
    codebuild_project_names = ["example-app", "example-api"]
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.this) == 1
    error_message = "An EventBridge rule must be created when codebuild_project_names is set."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.this[0].name == "example-app-build-notifications"
    error_message = "The EventBridge rule name must be var.name with the build-notifications suffix."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this[0].event_pattern).source == ["aws.codebuild"]
    error_message = "The event pattern must match the aws.codebuild source."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this[0].event_pattern).detail-type == ["CodeBuild Build State Change"]
    error_message = "The event pattern must match build state change events."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this[0].event_pattern).detail.build-status == ["SUCCEEDED", "FAILED"]
    error_message = "The event pattern must match only SUCCEEDED and FAILED builds."
  }

  assert {
    condition     = jsondecode(aws_cloudwatch_event_rule.this[0].event_pattern).detail.project-name == ["example-app", "example-api"]
    error_message = "The event pattern must list the supplied CodeBuild project names."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.this[0].tags == tomap({ Name = "example-app-build-notifications", Environment = "test" })
    error_message = "The EventBridge rule must carry the Name and Environment tags."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge[0].statement_id == "AllowExecutionFromEventBridge"
    error_message = "The Lambda permission statement id must be AllowExecutionFromEventBridge."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge[0].action == "lambda:InvokeFunction"
    error_message = "The Lambda permission must allow lambda:InvokeFunction."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge[0].principal == "events.amazonaws.com"
    error_message = "The Lambda permission must be granted to EventBridge."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge[0].function_name == "example-app-build-notification-formatter"
    error_message = "The Lambda permission must target the formatter function."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda[0].rule == "example-app-build-notifications"
    error_message = "The EventBridge target must be attached to the module's rule."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda[0].target_id == "example-app-build-notifications-lambda"
    error_message = "The EventBridge target id must be var.name with the build-notifications-lambda suffix."
  }
}

run "wiring_after_apply" {
  command = apply

  variables {
    codebuild_project_names = ["example-app"]
    app_url                 = "https://app.example.com"
    github_repo_url         = "https://github.com/example/example-app"
  }

  assert {
    condition     = aws_sns_topic_subscription.email.topic_arn == aws_sns_topic.this.arn
    error_message = "The email subscription must be attached to the module's SNS topic."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.lambda.policy).Statement[0].Action == ["sns:Publish"]
    error_message = "The first policy statement must allow sns:Publish."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.lambda.policy).Statement[0].Resource == aws_sns_topic.this.arn
    error_message = "sns:Publish must be limited to the module's SNS topic."
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.lambda.policy).Statement[1].Action == ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
    error_message = "The second policy statement must allow writing CloudWatch logs."
  }

  assert {
    condition     = aws_lambda_function.formatter.role == aws_iam_role.lambda.arn
    error_message = "The function must run as the module's IAM role."
  }

  assert {
    condition = aws_lambda_function.formatter.environment[0].variables == tomap({
      SNS_TOPIC_ARN   = "arn:aws:sns:us-east-1:123456789012:example-app-build-notifications"
      APP_URL         = "https://app.example.com"
      GITHUB_REPO_URL = "https://github.com/example/example-app"
    })
    error_message = "The function environment must carry the topic ARN, app URL and GitHub repo URL."
  }

  assert {
    condition     = aws_lambda_permission.eventbridge[0].source_arn == aws_cloudwatch_event_rule.this[0].arn
    error_message = "The Lambda permission must be limited to the module's EventBridge rule."
  }

  assert {
    condition     = aws_cloudwatch_event_target.lambda[0].arn == aws_lambda_function.formatter.arn
    error_message = "The EventBridge target must invoke the formatter function."
  }

  assert {
    condition     = output.sns_topic_arn == "arn:aws:sns:us-east-1:123456789012:example-app-build-notifications"
    error_message = "The sns_topic_arn output must be the SNS topic ARN."
  }

  assert {
    condition     = output.lambda_function_arn == "arn:aws:lambda:us-east-1:123456789012:function:example-app-build-notification-formatter"
    error_message = "The lambda_function_arn output must be the formatter function ARN."
  }

  assert {
    condition     = output.event_rule_arn == "arn:aws:events:us-east-1:123456789012:rule/example-app-build-notifications"
    error_message = "The event_rule_arn output must be the EventBridge rule ARN when a rule is created."
  }
}
