# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  domain = "parse.example.com"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ses_domain_identity.main.domain == "parse.example.com"
    error_message = "The SES identity domain must come from var.domain."
  }

  assert {
    condition     = aws_ses_domain_dkim.main.domain == "parse.example.com"
    error_message = "DKIM must be configured for the same domain as the identity."
  }

  assert {
    condition     = output.domain == "parse.example.com"
    error_message = "The domain output must be the identity domain."
  }
}

run "tags_are_accepted_but_unused" {
  command = plan

  variables {
    tags = {
      Project = "example"
    }
  }

  assert {
    condition     = aws_ses_domain_identity.main.domain == "parse.example.com"
    error_message = "Supplying the reserved tags variable must not change the identity."
  }
}

run "outputs" {
  command = apply

  override_resource {
    target = aws_ses_domain_identity.main
    values = {
      arn                = "arn:aws:ses:us-east-1:123456789012:identity/parse.example.com"
      verification_token = "exampleverificationtoken"
    }
  }

  override_resource {
    target = aws_ses_domain_dkim.main
    values = {
      dkim_tokens = ["exampletoken1", "exampletoken2", "exampletoken3"]
    }
  }

  assert {
    condition     = output.verification_token == "exampleverificationtoken"
    error_message = "The verification_token output must come from the domain identity."
  }

  assert {
    condition     = output.dkim_tokens == tolist(["exampletoken1", "exampletoken2", "exampletoken3"])
    error_message = "The dkim_tokens output must come from the DKIM resource."
  }

  assert {
    condition     = output.identity_arn == "arn:aws:ses:us-east-1:123456789012:identity/parse.example.com"
    error_message = "The identity_arn output must be the domain identity ARN."
  }
}
