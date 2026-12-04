# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name                        = "example-app"
  subnet_ids                  = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  vpc_link_security_group_ids = ["sg-0123456789abcdef0"]
  cloudmap_service_arn        = "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_apigatewayv2_api.main.name == "example-app-api"
    error_message = "The API name must be <name>-api."
  }

  assert {
    condition     = aws_apigatewayv2_api.main.protocol_type == "HTTP"
    error_message = "The API protocol type must be HTTP."
  }

  assert {
    condition     = aws_apigatewayv2_api.main.tags == tomap({ Name = "example-app-api", Environment = "prod" })
    error_message = "The API must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.name == "example-app-vpc-link"
    error_message = "The VPC Link name must be <name>-vpc-link."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.subnet_ids == toset(["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"])
    error_message = "The VPC Link must use var.subnet_ids."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.security_group_ids == toset(["sg-0123456789abcdef0"])
    error_message = "The VPC Link must use var.vpc_link_security_group_ids."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.tags == tomap({ Name = "example-app-vpc-link", Environment = "prod" })
    error_message = "The VPC Link must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_type == "HTTP_PROXY"
    error_message = "The integration type must be HTTP_PROXY."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.connection_type == "VPC_LINK"
    error_message = "The integration must connect through the VPC Link."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_uri == "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
    error_message = "The integration URI must be the Cloud Map service ARN."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_method == "ANY"
    error_message = "The integration method must default to ANY."
  }

  assert {
    condition     = aws_apigatewayv2_route.main.route_key == "$default"
    error_message = "The route key must default to $default."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.name == "$default"
    error_message = "The stage name must default to $default."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.auto_deploy == true
    error_message = "auto_deploy must default to true."
  }

  assert {
    condition     = length(aws_apigatewayv2_stage.main.access_log_settings) == 0
    error_message = "Access logging must not be configured unless a destination ARN is supplied."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.tags == tomap({ Name = "example-app-api-stage", Environment = "prod" })
    error_message = "The stage must carry the default Name and Environment tags."
  }
}

run "routing_overrides" {
  command = plan

  variables {
    route_key          = "GET /api/{proxy+}"
    stage_name         = "v1"
    auto_deploy        = false
    integration_method = "GET"
  }

  assert {
    condition     = aws_apigatewayv2_route.main.route_key == "GET /api/{proxy+}"
    error_message = "The route key must follow var.route_key."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.name == "v1"
    error_message = "The stage name must follow var.stage_name."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.auto_deploy == false
    error_message = "auto_deploy must follow var.auto_deploy."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_method == "GET"
    error_message = "The integration method must follow var.integration_method."
  }
}

run "access_logging" {
  command = plan

  variables {
    access_log_destination_arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/apigateway/example-app"
    access_log_format          = "{\"requestId\":\"$context.requestId\",\"status\":\"$context.status\"}"
  }

  assert {
    condition     = length(aws_apigatewayv2_stage.main.access_log_settings) == 1
    error_message = "Access logging must be configured when a destination ARN is supplied."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.access_log_settings[0].destination_arn == "arn:aws:logs:ap-southeast-2:123456789012:log-group:/apigateway/example-app"
    error_message = "The access log destination must follow var.access_log_destination_arn."
  }

  assert {
    condition     = jsondecode(aws_apigatewayv2_stage.main.access_log_settings[0].format).requestId == "$context.requestId"
    error_message = "The access log format must be passed through unchanged."
  }
}

run "access_log_format_ignored_without_destination" {
  command = plan

  variables {
    access_log_format = "$context.requestId"
  }

  assert {
    condition     = length(aws_apigatewayv2_stage.main.access_log_settings) == 0
    error_message = "A log format alone must not enable access logging."
  }
}

run "environment_and_tags" {
  command = plan

  variables {
    environment = "staging"
    tags = {
      Project = "example"
    }
  }

  assert {
    condition     = aws_apigatewayv2_api.main.tags == tomap({ Name = "example-app-api", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the API defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.tags == tomap({ Name = "example-app-vpc-link", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the VPC Link defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.tags == tomap({ Name = "example-app-api-stage", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the stage defaults, and Environment must follow var.environment."
  }
}

run "tags_override_defaults" {
  command = plan

  variables {
    tags = {
      Name        = "custom-name"
      Environment = "custom-env"
    }
  }

  assert {
    condition     = aws_apigatewayv2_api.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default API tags."
  }

  assert {
    condition     = aws_apigatewayv2_vpc_link.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default VPC Link tags."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default stage tags."
  }
}

# The route target and the output ids are computed, so they are only known
# after a (mocked) apply.
run "wiring_after_apply" {
  command = apply

  assert {
    condition     = aws_apigatewayv2_integration.main.api_id == aws_apigatewayv2_api.main.id
    error_message = "The integration must belong to the module's API."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.connection_id == aws_apigatewayv2_vpc_link.main.id
    error_message = "The integration must use the module's VPC Link."
  }

  assert {
    condition     = aws_apigatewayv2_route.main.api_id == aws_apigatewayv2_api.main.id
    error_message = "The route must belong to the module's API."
  }

  assert {
    condition     = aws_apigatewayv2_route.main.target == "integrations/${aws_apigatewayv2_integration.main.id}"
    error_message = "The route must target the module's integration."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.api_id == aws_apigatewayv2_api.main.id
    error_message = "The stage must belong to the module's API."
  }

  assert {
    condition     = output.api_id == aws_apigatewayv2_api.main.id
    error_message = "The api_id output must be the API id."
  }

  assert {
    condition     = output.api_arn == aws_apigatewayv2_api.main.arn
    error_message = "The api_arn output must be the API ARN."
  }

  assert {
    condition     = output.api_endpoint == aws_apigatewayv2_api.main.api_endpoint
    error_message = "The api_endpoint output must be the API endpoint."
  }

  assert {
    condition     = output.vpc_link_id == aws_apigatewayv2_vpc_link.main.id
    error_message = "The vpc_link_id output must be the VPC Link id."
  }

  assert {
    condition     = output.integration_id == aws_apigatewayv2_integration.main.id
    error_message = "The integration_id output must be the integration id."
  }

  assert {
    condition     = output.route_id == aws_apigatewayv2_route.main.id
    error_message = "The route_id output must be the route id."
  }

  assert {
    condition     = output.stage_id == aws_apigatewayv2_stage.main.id
    error_message = "The stage_id output must be the stage id."
  }
}
