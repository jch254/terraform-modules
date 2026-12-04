# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  domain_name     = "api.example.com"
  certificate_arn = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
  api_id          = "abc123defg"
  stage           = "$default"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_apigatewayv2_domain_name.main.domain_name == "api.example.com"
    error_message = "The custom domain must come from var.domain_name."
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.domain_name_configuration[0].certificate_arn == var.certificate_arn
    error_message = "The certificate must come from var.certificate_arn."
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.domain_name_configuration[0].endpoint_type == "REGIONAL"
    error_message = "The endpoint type must default to REGIONAL."
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.domain_name_configuration[0].security_policy == "TLS_1_2"
    error_message = "The security policy must default to TLS_1_2."
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.tags == tomap({ Name = "api.example.com" })
    error_message = "The Name tag must default to var.domain_name."
  }

  assert {
    condition     = aws_apigatewayv2_api_mapping.main.api_id == "abc123defg"
    error_message = "The API mapping must use var.api_id."
  }

  assert {
    condition     = aws_apigatewayv2_api_mapping.main.stage == "$default"
    error_message = "The API mapping must use var.stage."
  }

  assert {
    condition     = output.domain_name == "api.example.com"
    error_message = "The domain_name output must match the custom domain."
  }
}

run "wildcard_domain_name_tag" {
  command = plan

  variables {
    domain_name = "*.example.com"
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.domain_name == "*.example.com"
    error_message = "A wildcard domain must be passed to the custom domain unchanged."
  }

  assert {
    condition     = aws_apigatewayv2_domain_name.main.tags == tomap({ Name = "wildcard.example.com" })
    error_message = "The asterisk in a wildcard domain must be replaced in the Name tag."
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
    condition     = aws_apigatewayv2_domain_name.main.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }
}

run "mapping_and_outputs" {
  command = apply

  override_resource {
    target = aws_apigatewayv2_domain_name.main
    values = {
      id = "api.example.com"
      domain_name_configuration = {
        target_domain_name = "d-abc123defg.execute-api.us-east-1.amazonaws.com"
        hosted_zone_id     = "Z1UJRXOUMOOFQ8"
      }
    }
  }

  assert {
    condition     = aws_apigatewayv2_api_mapping.main.domain_name == aws_apigatewayv2_domain_name.main.id
    error_message = "The API mapping must be attached to the custom domain created by this module."
  }

  assert {
    condition     = output.target_domain_name == "d-abc123defg.execute-api.us-east-1.amazonaws.com"
    error_message = "The target_domain_name output must come from the domain name configuration."
  }

  assert {
    condition     = output.hosted_zone_id == "Z1UJRXOUMOOFQ8"
    error_message = "The hosted_zone_id output must come from the domain name configuration."
  }

  assert {
    condition     = output.api_mapping_id == aws_apigatewayv2_api_mapping.main.id
    error_message = "The api_mapping_id output must be the API mapping ID."
  }
}
