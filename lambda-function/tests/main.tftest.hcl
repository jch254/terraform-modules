# The AWS and archive providers are mocked, so no credentials or real
# resources are needed and no zip file is written. Most runs are plan-only.
# One run applies against the mocks so that values derived from computed
# attributes can be checked.
#
# tests/fixtures/function/index.js is a placeholder artifact. It exists
# because the module calls filemd5() on var.artifact_path, which needs a real
# file. Paths are relative to the module directory, where terraform test runs.

mock_provider "aws" {
  mock_resource "aws_lambda_function" {
    defaults = {
      arn = "arn:aws:lambda:ap-southeast-2:123456789012:function:example-function"
    }
  }

  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:ap-southeast-2:123456789012:rule/example-function"
    }
  }

  mock_resource "aws_s3_bucket" {
    defaults = {
      id = "example-function-deployment-generated"
    }
  }

  mock_resource "aws_s3_bucket_object" {
    defaults = {
      id = "example-function"
    }
  }
}

mock_provider "archive" {
  mock_data "archive_file" {
    defaults = {
      output_md5          = "0123456789abcdef0123456789abcdef"
      output_base64sha256 = "ZXhhbXBsZS1hcmNoaXZlLWhhc2g="
    }
  }
}

variables {
  name                  = "example-function"
  runtime               = "nodejs20.x"
  handler               = "index.handler"
  role_arn              = "arn:aws:iam::123456789012:role/example-function-role"
  artifact_path         = "tests/fixtures/function/index.js"
  artifact_base64sha256 = "ZXhhbXBsZS1hcnRpZmFjdC1oYXNo"
  deployment_s3_bucket  = "example-deployment-bucket"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_lambda_function.function.function_name == "example-function"
    error_message = "The function name must come from var.name."
  }

  assert {
    condition     = aws_lambda_function.function.runtime == "nodejs20.x"
    error_message = "The runtime must come from var.runtime."
  }

  assert {
    condition     = aws_lambda_function.function.handler == "index.handler"
    error_message = "The handler must come from var.handler."
  }

  assert {
    condition     = aws_lambda_function.function.role == "arn:aws:iam::123456789012:role/example-function-role"
    error_message = "The execution role must come from var.role_arn."
  }

  assert {
    condition     = aws_lambda_function.function.memory_size == 128
    error_message = "Memory size must default to 128 MB."
  }

  assert {
    condition     = aws_lambda_function.function.timeout == 60
    error_message = "Timeout must default to 60 seconds."
  }

  assert {
    condition     = length(aws_lambda_function.function.environment) == 0
    error_message = "No environment block should be created when environment_variables is empty."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda_lg.name == "/aws/lambda/example-function"
    error_message = "The log group name must be /aws/lambda/<name>."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda_lg.retention_in_days == 7
    error_message = "Log retention must default to 7 days."
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.event_rule) == 0
    error_message = "No schedule rule should be created unless schedule_expression is set."
  }

  assert {
    condition     = length(aws_lambda_permission.lambda_permission) == 0
    error_message = "No invoke permission should be created unless schedule_expression is set."
  }

  assert {
    condition     = length(aws_cloudwatch_event_target.event_target) == 0
    error_message = "No schedule target should be created unless schedule_expression is set."
  }
}

run "single_artifact_in_existing_bucket" {
  command = plan

  assert {
    condition     = length(aws_s3_bucket.deployment) == 0
    error_message = "No deployment bucket should be created when deployment_s3_bucket is supplied."
  }

  assert {
    condition     = length(aws_s3_bucket_object.artifact) == 1
    error_message = "The artifact must be uploaded when artifact_path is set."
  }

  assert {
    condition     = length(aws_s3_bucket_object.zipped_artifacts) == 0
    error_message = "No zipped artifact should be uploaded when artifacts_dir is empty."
  }

  assert {
    condition     = length(data.archive_file.artifacts) == 0
    error_message = "No archive should be built when artifacts_dir is empty."
  }

  assert {
    condition     = aws_s3_bucket_object.artifact[0].bucket == "example-deployment-bucket"
    error_message = "The artifact must be uploaded to the supplied deployment bucket."
  }

  assert {
    condition     = aws_s3_bucket_object.artifact[0].key == "example-function"
    error_message = "The artifact key must be the function name."
  }

  assert {
    condition     = aws_s3_bucket_object.artifact[0].source == "tests/fixtures/function/index.js"
    error_message = "The artifact source must come from var.artifact_path."
  }

  assert {
    condition     = aws_s3_bucket_object.artifact[0].etag == filemd5("tests/fixtures/function/index.js")
    error_message = "The artifact etag must be the MD5 of the artifact file."
  }

  assert {
    condition     = aws_lambda_function.function.s3_bucket == "example-deployment-bucket"
    error_message = "The function must deploy from the supplied deployment bucket."
  }

  assert {
    condition     = aws_lambda_function.function.source_code_hash == "ZXhhbXBsZS1hcnRpZmFjdC1oYXNo"
    error_message = "The source code hash must come from var.artifact_base64sha256."
  }
}

run "created_deployment_bucket" {
  command = plan

  variables {
    deployment_s3_bucket = ""
  }

  assert {
    condition     = length(aws_s3_bucket.deployment) == 1
    error_message = "A deployment bucket must be created when deployment_s3_bucket is empty."
  }

  assert {
    condition     = aws_s3_bucket.deployment[0].bucket_prefix == "example-function-deployment"
    error_message = "The bucket prefix must be <name>-deployment."
  }

  assert {
    condition     = aws_s3_bucket.deployment[0].acl == "private"
    error_message = "The deployment bucket must be private."
  }
}

run "zipped_artifacts_dir" {
  command = plan

  variables {
    artifact_path         = ""
    artifact_base64sha256 = ""
    artifacts_dir         = "tests/fixtures/function"
  }

  assert {
    condition     = length(data.archive_file.artifacts) == 1
    error_message = "An archive must be built when artifacts_dir is set."
  }

  assert {
    condition     = data.archive_file.artifacts[0].type == "zip"
    error_message = "The archive must be a zip file."
  }

  assert {
    condition     = data.archive_file.artifacts[0].source_dir == "tests/fixtures/function"
    error_message = "The archive source must come from var.artifacts_dir."
  }

  assert {
    condition     = data.archive_file.artifacts[0].output_path == "tests/fixtures/function/../artifacts.zip"
    error_message = "The archive must be written beside the artifacts directory as artifacts.zip."
  }

  assert {
    condition     = length(aws_s3_bucket_object.artifact) == 0
    error_message = "No single artifact should be uploaded when artifact_path is empty."
  }

  assert {
    condition     = length(aws_s3_bucket_object.zipped_artifacts) == 1
    error_message = "The zipped artifacts must be uploaded when artifacts_dir is set."
  }

  assert {
    condition     = aws_s3_bucket_object.zipped_artifacts[0].bucket == "example-deployment-bucket"
    error_message = "The zipped artifacts must be uploaded to the supplied deployment bucket."
  }

  assert {
    condition     = aws_s3_bucket_object.zipped_artifacts[0].key == "example-function"
    error_message = "The zipped artifact key must be the function name."
  }

  assert {
    condition     = aws_s3_bucket_object.zipped_artifacts[0].source == "tests/fixtures/function/../artifacts.zip"
    error_message = "The zipped artifact source must be the archive output path."
  }

  assert {
    condition     = aws_s3_bucket_object.zipped_artifacts[0].etag == "0123456789abcdef0123456789abcdef"
    error_message = "The zipped artifact etag must be the archive MD5."
  }

  assert {
    condition     = aws_lambda_function.function.source_code_hash == "ZXhhbXBsZS1hcmNoaXZlLWhhc2g="
    error_message = "The source code hash must come from the archive when artifact_base64sha256 is empty."
  }
}

run "overrides" {
  command = plan

  variables {
    description   = "Example function"
    memory_size   = 512
    timeout       = 10
    log_retention = 30
  }

  assert {
    condition     = aws_lambda_function.function.description == "Example function"
    error_message = "The description must follow var.description."
  }

  assert {
    condition     = aws_lambda_function.function.memory_size == 512
    error_message = "Memory size must follow var.memory_size."
  }

  assert {
    condition     = aws_lambda_function.function.timeout == 10
    error_message = "Timeout must follow var.timeout."
  }

  assert {
    condition     = aws_cloudwatch_log_group.lambda_lg.retention_in_days == 30
    error_message = "Log retention must follow var.log_retention."
  }
}

run "environment_variables" {
  command = plan

  variables {
    environment_variables = {
      LOG_LEVEL  = "info"
      TABLE_NAME = "example-table"
    }
  }

  assert {
    condition     = length(aws_lambda_function.function.environment) == 1
    error_message = "Exactly one environment block must be created, however many variables are set."
  }

  assert {
    condition     = aws_lambda_function.function.environment[0].variables == tomap({ LOG_LEVEL = "info", TABLE_NAME = "example-table" })
    error_message = "The environment variables must be passed through unchanged."
  }
}

run "schedule" {
  command = plan

  variables {
    schedule_expression = "rate(5 minutes)"
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.event_rule) == 1
    error_message = "A schedule rule must be created when schedule_expression is set."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.event_rule[0].name == "example-function"
    error_message = "The schedule rule name must be the function name."
  }

  assert {
    condition     = aws_cloudwatch_event_rule.event_rule[0].schedule_expression == "rate(5 minutes)"
    error_message = "The schedule expression must follow var.schedule_expression."
  }

  assert {
    condition     = length(aws_lambda_permission.lambda_permission) == 1
    error_message = "An invoke permission must be created when schedule_expression is set."
  }

  assert {
    condition     = aws_lambda_permission.lambda_permission[0].statement_id == "AllowExecutionFromCloudWatch"
    error_message = "The permission statement id must be AllowExecutionFromCloudWatch."
  }

  assert {
    condition     = aws_lambda_permission.lambda_permission[0].action == "lambda:InvokeFunction"
    error_message = "The permission must allow lambda:InvokeFunction."
  }

  assert {
    condition     = aws_lambda_permission.lambda_permission[0].principal == "events.amazonaws.com"
    error_message = "The permission principal must be events.amazonaws.com."
  }

  assert {
    condition     = length(aws_cloudwatch_event_target.event_target) == 1
    error_message = "A schedule target must be created when schedule_expression is set."
  }

  assert {
    condition     = aws_cloudwatch_event_target.event_target[0].target_id == "example-function"
    error_message = "The target id must be the function name."
  }

  assert {
    condition     = aws_cloudwatch_event_target.event_target[0].rule == "example-function"
    error_message = "The target must be attached to the schedule rule."
  }
}

run "wiring_after_apply" {
  command = apply

  variables {
    deployment_s3_bucket = ""
    schedule_expression  = "rate(5 minutes)"
  }

  assert {
    condition     = aws_s3_bucket_object.artifact[0].bucket == "example-function-deployment-generated"
    error_message = "The artifact must be uploaded to the created deployment bucket."
  }

  assert {
    condition     = aws_lambda_function.function.s3_bucket == "example-function-deployment-generated"
    error_message = "The function must deploy from the created deployment bucket."
  }

  assert {
    condition     = aws_lambda_function.function.s3_key == "example-function"
    error_message = "The function must deploy from the uploaded artifact object."
  }

  assert {
    condition     = aws_lambda_permission.lambda_permission[0].function_name == "arn:aws:lambda:ap-southeast-2:123456789012:function:example-function"
    error_message = "The permission must target the module's Lambda function."
  }

  assert {
    condition     = aws_lambda_permission.lambda_permission[0].source_arn == "arn:aws:events:ap-southeast-2:123456789012:rule/example-function"
    error_message = "The permission must be limited to the module's schedule rule."
  }

  assert {
    condition     = aws_cloudwatch_event_target.event_target[0].arn == "arn:aws:lambda:ap-southeast-2:123456789012:function:example-function"
    error_message = "The schedule target must be the module's Lambda function."
  }

  assert {
    condition     = output.function_arn == "arn:aws:lambda:ap-southeast-2:123456789012:function:example-function"
    error_message = "The function_arn output must be the Lambda function ARN."
  }
}
