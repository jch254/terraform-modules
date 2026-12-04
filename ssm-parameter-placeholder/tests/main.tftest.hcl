# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name = "/example-app/cookie-secret"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ssm_parameter.main.name == "/example-app/cookie-secret"
    error_message = "The parameter name must come from var.name."
  }

  assert {
    condition     = aws_ssm_parameter.main.type == "SecureString"
    error_message = "The parameter type must default to SecureString."
  }

  assert {
    condition     = nonsensitive(aws_ssm_parameter.main.value) == "placeholder"
    error_message = "The initial value must default to the literal placeholder."
  }

  assert {
    condition     = aws_ssm_parameter.main.description == null
    error_message = "The description must be unset by default."
  }

  assert {
    condition     = aws_ssm_parameter.main.tags == tomap({ Name = "example-app-cookie-secret" })
    error_message = "The Name tag must be the parameter name without the leading slash and with slashes replaced by hyphens."
  }

  assert {
    condition     = output.name == "/example-app/cookie-secret"
    error_message = "The name output must be the parameter name."
  }
}

run "name_tag_without_leading_slash" {
  command = plan

  variables {
    name = "example-app/nested/api-key"
  }

  assert {
    condition     = aws_ssm_parameter.main.tags == tomap({ Name = "example-app-nested-api-key" })
    error_message = "Every slash in the parameter name must become a hyphen in the Name tag."
  }
}

run "overrides" {
  command = plan

  variables {
    description       = "Example cookie secret"
    type              = "String"
    placeholder_value = "change-me"
    tier              = "Advanced"
    key_id            = "alias/example-app"
  }

  assert {
    condition     = aws_ssm_parameter.main.description == "Example cookie secret"
    error_message = "The description must follow var.description."
  }

  assert {
    condition     = aws_ssm_parameter.main.type == "String"
    error_message = "The parameter type must follow var.type."
  }

  assert {
    condition     = nonsensitive(aws_ssm_parameter.main.value) == "change-me"
    error_message = "The initial value must follow var.placeholder_value."
  }

  assert {
    condition     = aws_ssm_parameter.main.tier == "Advanced"
    error_message = "The tier must follow var.tier."
  }

  assert {
    condition     = aws_ssm_parameter.main.key_id == "alias/example-app"
    error_message = "The KMS key must follow var.key_id."
  }
}

run "tags_merge_over_default_name" {
  command = plan

  variables {
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_ssm_parameter.main.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }
}
