# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  name = "example-app-rules"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ses_receipt_rule_set.main.rule_set_name == "example-app-rules"
    error_message = "The rule set name must come from var.name."
  }

  assert {
    condition     = length(aws_ses_active_receipt_rule_set.main) == 0
    error_message = "The rule set must not be activated by default."
  }

  assert {
    condition     = output.name == "example-app-rules"
    error_message = "The name output must be the rule set name."
  }

  assert {
    condition     = output.active_rule_set_name == null
    error_message = "The active_rule_set_name output must be null when the rule set is not activated."
  }
}

run "activate" {
  command = plan

  variables {
    activate = true
  }

  assert {
    condition     = length(aws_ses_active_receipt_rule_set.main) == 1
    error_message = "The rule set must be activated when var.activate is true."
  }

  assert {
    condition     = aws_ses_active_receipt_rule_set.main[0].rule_set_name == "example-app-rules"
    error_message = "The active rule set must be the rule set created by this module."
  }

  assert {
    condition     = output.active_rule_set_name == "example-app-rules"
    error_message = "The active_rule_set_name output must be the rule set name when activated."
  }
}

run "id_output" {
  command = apply

  assert {
    condition     = output.id == aws_ses_receipt_rule_set.main.id
    error_message = "The id output must be the rule set ID."
  }
}
