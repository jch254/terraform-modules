# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name                = "example-app-inbound"
  rule_set_name       = "example-app-rules"
  recipients          = ["parse.example.com"]
  s3_bucket_name      = "example-app-inbound-mail"
  lambda_function_arn = "arn:aws:lambda:us-east-1:123456789012:function:example-app-inbound"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ses_receipt_rule.main.name == "example-app-inbound"
    error_message = "The rule name must come from var.name."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.rule_set_name == "example-app-rules"
    error_message = "The rule must belong to var.rule_set_name."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.recipients == toset(["parse.example.com"])
    error_message = "The recipients must come from var.recipients."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.enabled == true
    error_message = "The rule must be enabled by default."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.scan_enabled == true
    error_message = "Spam and virus scanning must be enabled by default."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.tls_policy == "Optional"
    error_message = "The TLS policy must default to Optional."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.after == null
    error_message = "The rule must not be placed after another rule by default."
  }

  assert {
    condition     = length(aws_ses_receipt_rule.main.s3_action) == 1
    error_message = "The rule must have exactly one S3 action."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.s3_action).bucket_name == "example-app-inbound-mail"
    error_message = "The S3 action must store mail in var.s3_bucket_name."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.s3_action).object_key_prefix == null
    error_message = "The S3 key prefix must be unset when var.s3_object_key_prefix is empty."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.s3_action).position == 1
    error_message = "The S3 action must run first by default."
  }

  assert {
    condition     = length(aws_ses_receipt_rule.main.lambda_action) == 1
    error_message = "The rule must have exactly one Lambda action."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.lambda_action).function_arn == var.lambda_function_arn
    error_message = "The Lambda action must invoke var.lambda_function_arn."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.lambda_action).invocation_type == "Event"
    error_message = "The Lambda invocation type must default to Event."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.lambda_action).position == 2
    error_message = "The Lambda action must run second by default."
  }

  assert {
    condition     = output.name == "example-app-inbound"
    error_message = "The name output must be the rule name."
  }

  assert {
    condition     = output.rule_set_name == "example-app-rules"
    error_message = "The rule_set_name output must be the owning rule set name."
  }
}

run "overrides" {
  command = plan

  variables {
    recipients             = ["parse.example.com", "inbound@example.com"]
    enabled                = false
    scan_enabled           = false
    tls_policy             = "Require"
    after                  = "example-app-first-rule"
    lambda_invocation_type = "RequestResponse"
  }

  assert {
    condition     = aws_ses_receipt_rule.main.recipients == toset(["parse.example.com", "inbound@example.com"])
    error_message = "All supplied recipients must be set on the rule."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.enabled == false
    error_message = "enabled must follow var.enabled."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.scan_enabled == false
    error_message = "scan_enabled must follow var.scan_enabled."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.tls_policy == "Require"
    error_message = "The TLS policy must follow var.tls_policy."
  }

  assert {
    condition     = aws_ses_receipt_rule.main.after == "example-app-first-rule"
    error_message = "The rule placement must follow var.after."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.lambda_action).invocation_type == "RequestResponse"
    error_message = "The Lambda invocation type must follow var.lambda_invocation_type."
  }
}

run "s3_object_key_prefix" {
  command = plan

  variables {
    s3_object_key_prefix = "inbound/"
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.s3_action).object_key_prefix == "inbound/"
    error_message = "The S3 key prefix must follow var.s3_object_key_prefix when it is set."
  }
}

run "action_positions" {
  command = plan

  variables {
    s3_position     = 2
    lambda_position = 1
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.s3_action).position == 2
    error_message = "The S3 action position must follow var.s3_position."
  }

  assert {
    condition     = one(aws_ses_receipt_rule.main.lambda_action).position == 1
    error_message = "The Lambda action position must follow var.lambda_position."
  }
}

run "rejects_invalid_tls_policy" {
  command = plan

  variables {
    tls_policy = "Required"
  }

  expect_failures = [var.tls_policy]
}

run "rejects_invalid_lambda_invocation_type" {
  command = plan

  variables {
    lambda_invocation_type = "Async"
  }

  expect_failures = [var.lambda_invocation_type]
}
