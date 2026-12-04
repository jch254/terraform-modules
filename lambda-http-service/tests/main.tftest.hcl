# The AWS provider is mocked, so no credentials or real resources are needed.
# Most runs are plan-only. One run applies against the mock so that values
# derived from computed attributes can be checked.

mock_provider "aws" {
  mock_resource "aws_apigatewayv2_api" {
    defaults = {
      id            = "abc123defg"
      execution_arn = "arn:aws:execute-api:ap-southeast-2:123456789012:abc123defg"
    }
  }

  mock_resource "aws_apigatewayv2_integration" {
    defaults = {
      id = "int1234"
    }
  }

  mock_resource "aws_lambda_function" {
    defaults = {
      arn        = "arn:aws:lambda:ap-southeast-2:123456789012:function:example-app"
      invoke_arn = "arn:aws:apigateway:ap-southeast-2:lambda:path/2015-03-31/functions/arn:aws:lambda:ap-southeast-2:123456789012:function:example-app/invocations"
    }
  }
}

variables {
  name     = "example-app"
  image    = "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/example-app:latest"
  role_arn = "arn:aws:iam::123456789012:role/example-app-lambda-role"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_cloudwatch_log_group.lambda.name == "/aws/lambda/example-app"
    error_message = "The log group name must be /aws/lambda/<name>."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.retention_in_days == 7
    error_message = "Log retention must default to 7 days."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.tags == tomap({ Name = "example-app", Environment = "prod" })
    error_message = "The log group must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_lambda_function.main.function_name == "example-app"
    error_message = "The function name must come from var.name."
  }

  assert {
    condition     = aws_lambda_function.main.package_type == "Image"
    error_message = "The function must be a container-image Lambda."
  }

  assert {
    condition     = aws_lambda_function.main.image_uri == "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/example-app:latest"
    error_message = "The image URI must come from var.image."
  }

  assert {
    condition     = aws_lambda_function.main.role == "arn:aws:iam::123456789012:role/example-app-lambda-role"
    error_message = "The execution role must come from var.role_arn."
  }

  assert {
    condition     = aws_lambda_function.main.memory_size == 512
    error_message = "Memory size must default to 512 MB."
  }

  assert {
    condition     = aws_lambda_function.main.timeout == 30
    error_message = "Timeout must default to 30 seconds."
  }

  assert {
    condition     = aws_lambda_function.main.architectures == tolist(["x86_64"])
    error_message = "Architecture must default to x86_64."
  }

  assert {
    condition     = length(aws_lambda_function.main.environment) == 0
    error_message = "No environment block should be created when environment_variables is empty."
  }

  assert {
    condition     = aws_lambda_function.main.tags == tomap({ Name = "example-app", Environment = "prod" })
    error_message = "The function must carry the default Name and Environment tags."
  }

  assert {
    condition     = output.function_name == "example-app"
    error_message = "The function_name output must match the function name."
  }

  assert {
    condition     = output.log_group_name == "/aws/lambda/example-app"
    error_message = "The log_group_name output must match the log group name."
  }
}

run "api_defaults" {
  command = plan

  assert {
    condition     = aws_apigatewayv2_api.main.name == "example-app-api"
    error_message = "The API name must be <name>-api."
  }

  assert {
    condition     = aws_apigatewayv2_api.main.protocol_type == "HTTP"
    error_message = "The API must be an HTTP API."
  }

  assert {
    condition     = aws_apigatewayv2_api.main.tags == tomap({ Name = "example-app-api", Environment = "prod" })
    error_message = "The API must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_type == "AWS_PROXY"
    error_message = "The integration must be a Lambda proxy integration."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.payload_format_version == "2.0"
    error_message = "The payload format version must default to 2.0."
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
    error_message = "Auto deploy must default to true."
  }

  assert {
    condition     = length(aws_apigatewayv2_stage.main.access_log_settings) == 0
    error_message = "No access log settings should be created unless a destination ARN is supplied."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.tags == tomap({ Name = "example-app-api-stage", Environment = "prod" })
    error_message = "The stage must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_lambda_permission.apigw.statement_id == "AllowAPIGatewayInvoke"
    error_message = "The permission statement id must be AllowAPIGatewayInvoke."
  }

  assert {
    condition     = aws_lambda_permission.apigw.action == "lambda:InvokeFunction"
    error_message = "The permission must allow lambda:InvokeFunction."
  }

  assert {
    condition     = aws_lambda_permission.apigw.principal == "apigateway.amazonaws.com"
    error_message = "The permission principal must be apigateway.amazonaws.com."
  }

  assert {
    condition     = aws_lambda_permission.apigw.function_name == "example-app"
    error_message = "The permission must target the Lambda function."
  }
}

run "overrides" {
  command = plan

  variables {
    environment            = "staging"
    description            = "Example HTTP service"
    memory_size            = 1024
    timeout                = 15
    architecture           = "arm64"
    log_retention_in_days  = 30
    route_key              = "GET /health"
    stage_name             = "v1"
    auto_deploy            = false
    payload_format_version = "1.0"
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_lambda_function.main.description == "Example HTTP service"
    error_message = "The description must follow var.description."
  }

  assert {
    condition     = aws_lambda_function.main.memory_size == 1024
    error_message = "Memory size must follow var.memory_size."
  }

  assert {
    condition     = aws_lambda_function.main.timeout == 15
    error_message = "Timeout must follow var.timeout."
  }

  assert {
    condition     = aws_lambda_function.main.architectures == tolist(["arm64"])
    error_message = "Architecture must follow var.architecture."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.retention_in_days == 30
    error_message = "Log retention must follow var.log_retention_in_days."
  }

  assert {
    condition     = aws_apigatewayv2_route.main.route_key == "GET /health"
    error_message = "The route key must follow var.route_key."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.name == "v1"
    error_message = "The stage name must follow var.stage_name."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.auto_deploy == false
    error_message = "Auto deploy must follow var.auto_deploy."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.payload_format_version == "1.0"
    error_message = "The payload format version must follow var.payload_format_version."
  }

  assert {
    condition     = aws_lambda_function.main.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default function tags."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default log group tags."
  }

  assert {
    condition     = aws_apigatewayv2_api.main.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default API tags."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.tags == tomap({ Name = "custom-name", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge over the default stage tags."
  }
}

run "environment_variables" {
  command = plan

  variables {
    environment_variables = {
      LOG_LEVEL  = "info"
      TABLE_NAME = "example-app"
    }
  }

  assert {
    condition     = length(aws_lambda_function.main.environment) == 1
    error_message = "Exactly one environment block must be created when environment_variables is set."
  }

  assert {
    condition     = aws_lambda_function.main.environment[0].variables == tomap({ LOG_LEVEL = "info", TABLE_NAME = "example-app" })
    error_message = "The environment variables must be passed through unchanged."
  }
}

run "access_logs" {
  command = plan

  variables {
    access_log_destination_arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/aws/apigateway/example-app"
    access_log_format          = "$context.requestId $context.status"
  }

  assert {
    condition     = length(aws_apigatewayv2_stage.main.access_log_settings) == 1
    error_message = "Access log settings must be created when a destination ARN is supplied."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.access_log_settings[0].destination_arn == "arn:aws:logs:ap-southeast-2:123456789012:log-group:/aws/apigateway/example-app"
    error_message = "The access log destination must follow var.access_log_destination_arn."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.access_log_settings[0].format == "$context.requestId $context.status"
    error_message = "The access log format must follow var.access_log_format."
  }
}

run "wiring_after_apply" {
  command = apply

  assert {
    condition     = aws_apigatewayv2_integration.main.api_id == "abc123defg"
    error_message = "The integration must belong to the module's API."
  }

  assert {
    condition     = aws_apigatewayv2_integration.main.integration_uri == aws_lambda_function.main.invoke_arn
    error_message = "The integration must invoke the module's Lambda function."
  }

  assert {
    condition     = aws_apigatewayv2_route.main.target == "integrations/int1234"
    error_message = "The route target must be integrations/<integration id>."
  }

  assert {
    condition     = aws_apigatewayv2_stage.main.api_id == "abc123defg"
    error_message = "The stage must belong to the module's API."
  }

  assert {
    condition     = aws_lambda_permission.apigw.source_arn == "arn:aws:execute-api:ap-southeast-2:123456789012:abc123defg/*/*"
    error_message = "The permission must cover every stage and route of the module's API."
  }

  assert {
    condition     = output.function_arn == "arn:aws:lambda:ap-southeast-2:123456789012:function:example-app"
    error_message = "The function_arn output must be the Lambda function ARN."
  }

  assert {
    condition     = output.api_id == "abc123defg"
    error_message = "The api_id output must be the HTTP API id."
  }

  assert {
    condition     = output.integration_id == "int1234"
    error_message = "The integration_id output must be the integration id."
  }
}

run "invalid_architecture" {
  command = plan

  variables {
    architecture = "riscv64"
  }

  expect_failures = [var.architecture]
}
