# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  domain_name = "example.com"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_acm_certificate.main.domain_name == "example.com"
    error_message = "The certificate domain must come from var.domain_name."
  }

  assert {
    condition     = aws_acm_certificate.main.validation_method == "DNS"
    error_message = "The validation method must default to DNS."
  }

  assert {
    condition     = aws_acm_certificate.main.tags == tomap({ Name = "example.com" })
    error_message = "The Name tag must default to var.domain_name."
  }

  assert {
    condition     = output.domain_name == "example.com"
    error_message = "The domain_name output must match the certificate domain."
  }
}

run "subject_alternative_names_are_deduplicated" {
  command = plan

  variables {
    subject_alternative_names = ["www.example.com", "*.example.com", "www.example.com"]
  }

  assert {
    condition     = aws_acm_certificate.main.subject_alternative_names == toset(["*.example.com", "www.example.com"])
    error_message = "Duplicate subject alternative names must be removed."
  }

  assert {
    condition     = local.subject_alternative_names == tolist(["*.example.com", "www.example.com"])
    error_message = "Subject alternative names must be sorted for stable plans."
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
    condition     = aws_acm_certificate.main.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }
}

run "validation_records_are_deduplicated" {
  command = apply

  variables {
    subject_alternative_names = ["*.example.com", "api.example.com"]
  }

  # An apex and wildcard name share one validation record, so ACM returns the
  # same record twice.
  override_resource {
    target = aws_acm_certificate.main
    values = {
      arn = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
      domain_validation_options = [
        {
          domain_name           = "example.com"
          resource_record_name  = "_abc123.example.com."
          resource_record_type  = "CNAME"
          resource_record_value = "_def456.acm-validations.aws."
        },
        {
          domain_name           = "*.example.com"
          resource_record_name  = "_abc123.example.com."
          resource_record_type  = "CNAME"
          resource_record_value = "_def456.acm-validations.aws."
        },
        {
          domain_name           = "api.example.com"
          resource_record_name  = "_ghi789.api.example.com."
          resource_record_type  = "CNAME"
          resource_record_value = "_jkl012.acm-validations.aws."
        },
      ]
    }
  }

  assert {
    condition     = length(output.validation_records) == 2
    error_message = "Validation records sharing a record name must be collapsed into one entry."
  }

  assert {
    condition     = output.validation_records["_abc123.example.com."].name == "_abc123.example.com."
    error_message = "Each validation record must carry its record name."
  }

  assert {
    condition     = output.validation_records["_abc123.example.com."].type == "CNAME"
    error_message = "Each validation record must carry its record type."
  }

  assert {
    condition     = output.validation_records["_abc123.example.com."].value == "_def456.acm-validations.aws."
    error_message = "Each validation record must carry its record value."
  }

  assert {
    condition     = output.validation_records["_abc123.example.com."].domain_names == tolist(["*.example.com", "example.com"])
    error_message = "A shared validation record must list every domain it validates, sorted."
  }

  assert {
    condition     = output.validation_records["_ghi789.api.example.com."].domain_names == tolist(["api.example.com"])
    error_message = "A validation record for a single domain must list only that domain."
  }

  assert {
    condition     = length(output.domain_validation_options) == 3
    error_message = "The raw domain validation options must be passed through unchanged."
  }

  assert {
    condition     = output.arn == "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
    error_message = "The arn output must be the certificate ARN."
  }
}

run "rejects_email_validation" {
  command = plan

  variables {
    validation_method = "EMAIL"
  }

  expect_failures = [var.validation_method]
}
