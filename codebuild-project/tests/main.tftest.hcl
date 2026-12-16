# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed. The mock also covers the nested
# build-notifier-project-subscription module.

mock_provider "aws" {}

variables {
  name               = "example-app"
  codebuild_role_arn = "arn:aws:iam::123456789012:role/example-app-codebuild"
  build_docker_image = "example/build-image"
  build_docker_tag   = "1.0.0"
  source_type        = "GITHUB"
  buildspec          = "buildspec.yml"
  source_location    = "https://github.com/example/example-app.git"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_codebuild_project.codebuild_project.name == "example-app"
    error_message = "The project name must come from var.name."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.description == "Builds, tests and deploys example-app"
    error_message = "The project description must default to the legacy description including var.name."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.service_role == "arn:aws:iam::123456789012:role/example-app-codebuild"
    error_message = "The service role must come from var.codebuild_role_arn."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.badge_enabled == true
    error_message = "The build badge must be enabled by default."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.artifacts[0].type == "NO_ARTIFACTS"
    error_message = "The artifacts type must be NO_ARTIFACTS."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].compute_type == "BUILD_GENERAL1_SMALL"
    error_message = "The compute type must default to BUILD_GENERAL1_SMALL."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].image == "example/build-image:1.0.0"
    error_message = "The build image must be the Docker image and tag joined with a colon."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].type == "LINUX_CONTAINER"
    error_message = "The build environment type must be LINUX_CONTAINER."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].privileged_mode == false
    error_message = "Privileged mode must default to false."
  }

  assert {
    condition     = length(aws_codebuild_project.codebuild_project.environment[0].environment_variable) == 0
    error_message = "No environment variables should be set by default."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].type == "GITHUB"
    error_message = "The source type must come from var.source_type."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].buildspec == "buildspec.yml"
    error_message = "The buildspec must come from var.buildspec."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].location == "https://github.com/example/example-app.git"
    error_message = "The source location must come from var.source_location."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "NO_CACHE"
    error_message = "The cache type must be NO_CACHE when no cache bucket or cache modes are supplied."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.tags == tomap({ Name = "example-app" })
    error_message = "The Name tag must default to var.name."
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.codebuild_lg) == 1
    error_message = "The log group must be created by default."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg[0].name == "/aws/codebuild/example-app"
    error_message = "The log group name must be /aws/codebuild/ followed by var.name."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg[0].retention_in_days == 7
    error_message = "Log retention must default to 7 days."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg[0].tags == tomap({ Name = "example-app" })
    error_message = "The log group must carry the module tags."
  }

  assert {
    condition     = length(aws_codebuild_webhook.codebuild_webhook) == 0
    error_message = "No webhook should be created by default."
  }

  assert {
    condition     = length(module.build_notifier_subscription) == 0
    error_message = "No build notifier subscription should be created by default."
  }

  assert {
    condition     = output.project_name == "example-app"
    error_message = "The project_name output must be the project name."
  }

  assert {
    condition     = output.build_notification_event_rule_arn == ""
    error_message = "The build_notification_event_rule_arn output must be empty without a subscription."
  }

  assert {
    condition     = output.build_notification_event_rule_name == ""
    error_message = "The build_notification_event_rule_name output must be empty without a subscription."
  }
}

run "project_overrides" {
  command = plan

  variables {
    description                 = "Example build project"
    build_compute_type          = "BUILD_GENERAL1_MEDIUM"
    privileged_mode             = true
    image_pull_credentials_type = "SERVICE_ROLE"
    git_clone_depth             = 1
    badge_enabled               = false
    log_retention               = 30
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.description == "Example build project"
    error_message = "The project description must follow var.description."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].compute_type == "BUILD_GENERAL1_MEDIUM"
    error_message = "The compute type must follow var.build_compute_type."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].privileged_mode == true
    error_message = "Privileged mode must follow var.privileged_mode."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].image_pull_credentials_type == "SERVICE_ROLE"
    error_message = "The image pull credentials type must follow var.image_pull_credentials_type."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].git_clone_depth == 1
    error_message = "The git clone depth must follow var.git_clone_depth."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.badge_enabled == false
    error_message = "The build badge must follow var.badge_enabled."
  }

  assert {
    condition     = output.badge_url == ""
    error_message = "The badge_url output must be empty when the badge is disabled."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg[0].retention_in_days == 30
    error_message = "Log retention must follow var.log_retention."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg[0].tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "The log group must carry the merged tags."
  }
}

run "without_log_group" {
  command = plan

  variables {
    create_log_group = false
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.codebuild_lg) == 0
    error_message = "No log group should be created when create_log_group is false."
  }
}

run "environment_variables" {
  command = plan

  variables {
    environment_variables = [
      {
        name  = "NODE_ENV"
        value = "production"
      },
      {
        name  = "API_TOKEN"
        value = "/example-app/api-token"
        type  = "PARAMETER_STORE"
      },
    ]
  }

  assert {
    condition     = length(aws_codebuild_project.codebuild_project.environment[0].environment_variable) == 2
    error_message = "One environment variable must be set per entry in var.environment_variables."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].environment_variable[0].name == "NODE_ENV"
    error_message = "The environment variable name must be passed through."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].environment_variable[0].value == "production"
    error_message = "The environment variable value must be passed through."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].environment_variable[0].type == "PLAINTEXT"
    error_message = "The environment variable type must default to PLAINTEXT."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].environment_variable[1].type == "PARAMETER_STORE"
    error_message = "The environment variable type must follow the caller's value."
  }
}

run "s3_cache" {
  command = plan

  variables {
    cache_bucket = "example-cache-bucket/example-app"
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "S3"
    error_message = "The cache type must be S3 when only a cache bucket is supplied."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].location == "example-cache-bucket/example-app"
    error_message = "The cache location must come from var.cache_bucket."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].modes == null
    error_message = "No local cache modes should be set for an S3 cache."
  }
}

run "local_cache" {
  command = plan

  variables {
    cache_modes = ["LOCAL_DOCKER_LAYER_CACHE", "LOCAL_SOURCE_CACHE"]
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "LOCAL"
    error_message = "The cache type must be LOCAL when cache modes are supplied."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].modes == tolist(["LOCAL_DOCKER_LAYER_CACHE", "LOCAL_SOURCE_CACHE"])
    error_message = "The cache modes must come from var.cache_modes."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].location == null
    error_message = "No cache location should be set for a LOCAL cache."
  }
}

run "local_cache_wins_over_s3" {
  command = plan

  variables {
    cache_bucket = "example-cache-bucket/example-app"
    cache_modes  = ["LOCAL_CUSTOM_CACHE"]
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "LOCAL"
    error_message = "LOCAL must take precedence when both cache modes and a cache bucket are supplied."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].location == null
    error_message = "The cache bucket must be ignored when LOCAL cache modes are supplied."
  }
}

run "default_source_credential" {
  command = plan

  assert {
    condition     = length(aws_codebuild_project.codebuild_project.source[0].auth) == 0
    error_message = "No source auth should be set by default, so the account's default source credential is used."
  }
}

run "source_auth_connection" {
  command = plan

  variables {
    source_auth = {
      type     = "CODECONNECTIONS"
      resource = "arn:aws:codeconnections:ap-southeast-2:123456789012:connection/00000000-0000-0000-0000-000000000000"
    }
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].auth[0].type == "CODECONNECTIONS"
    error_message = "The source auth type must come from var.source_auth.type."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].auth[0].resource == "arn:aws:codeconnections:ap-southeast-2:123456789012:connection/00000000-0000-0000-0000-000000000000"
    error_message = "The source auth resource must come from var.source_auth.resource."
  }
}

run "source_auth_rejects_unknown_type" {
  command = plan

  variables {
    source_auth = {
      type     = "OAUTH"
      resource = "arn:aws:codebuild:ap-southeast-2:123456789012:token/github"
    }
  }

  expect_failures = [var.source_auth]
}

run "webhook_default_filters" {
  command = plan

  variables {
    webhook_enabled = true
  }

  assert {
    condition     = length(aws_codebuild_webhook.codebuild_webhook) == 1
    error_message = "A webhook must be created when webhook_enabled is true."
  }

  assert {
    condition     = aws_codebuild_webhook.codebuild_webhook[0].project_name == "example-app"
    error_message = "The webhook must be attached to the module's project."
  }

  assert {
    condition     = aws_codebuild_webhook.codebuild_webhook[0].build_type == "BUILD"
    error_message = "The webhook build type must default to BUILD."
  }

  assert {
    condition     = length(aws_codebuild_webhook.codebuild_webhook[0].filter_group) == 1
    error_message = "A single default filter group must be created."
  }

  assert {
    condition = [for filter in one(aws_codebuild_webhook.codebuild_webhook[0].filter_group).filter : "${filter.type}=${filter.pattern}"] == [
      "EVENT=PUSH",
      "HEAD_REF=refs/heads/main",
    ]
    error_message = "The default filter group must match pushes to refs/heads/main."
  }
}

run "webhook_custom_filters" {
  command = plan

  variables {
    webhook_enabled    = true
    webhook_build_type = "BUILD_BATCH"
    webhook_filter_groups = [
      [
        {
          type    = "EVENT"
          pattern = "PULL_REQUEST_CREATED"
        },
        {
          type                    = "BASE_REF"
          pattern                 = "refs/heads/release"
          exclude_matched_pattern = "true"
        },
      ],
      [
        {
          type    = "EVENT"
          pattern = "PUSH"
        },
      ],
    ]
  }

  assert {
    condition     = aws_codebuild_webhook.codebuild_webhook[0].build_type == "BUILD_BATCH"
    error_message = "The webhook build type must follow var.webhook_build_type."
  }

  assert {
    condition     = length(aws_codebuild_webhook.codebuild_webhook[0].filter_group) == 2
    error_message = "One filter group must be created per entry in var.webhook_filter_groups."
  }

  assert {
    condition = toset(flatten([
      for group in aws_codebuild_webhook.codebuild_webhook[0].filter_group : [
        for filter in group.filter : "${filter.type}=${filter.pattern}"
      ]
    ])) == toset(["EVENT=PULL_REQUEST_CREATED", "BASE_REF=refs/heads/release", "EVENT=PUSH"])
    error_message = "Custom filter groups must replace the default filters."
  }

  assert {
    condition = anytrue(flatten([
      for group in aws_codebuild_webhook.codebuild_webhook[0].filter_group : [
        for filter in group.filter : filter.type == "BASE_REF" && filter.exclude_matched_pattern == true
      ]
    ]))
    error_message = "exclude_matched_pattern must follow the caller's filter value."
  }
}

run "build_notifier_subscription" {
  command = plan

  variables {
    build_notifier_lambda_function_arn = "arn:aws:lambda:us-east-1:123456789012:function:shared-build-notification-formatter"
    build_notifier_app_url             = "https://app.example.com"
    build_notifier_github_repo_url     = "https://github.com/example/example-app.git"
  }

  assert {
    condition     = length(module.build_notifier_subscription) == 1
    error_message = "A build notifier subscription must be created when a formatter Lambda ARN is supplied."
  }

  assert {
    condition     = module.build_notifier_subscription[0].event_rule_name == "example-app-build-notifications"
    error_message = "The subscription rule name must be derived from var.name."
  }

  assert {
    condition     = output.build_notification_event_rule_name == "example-app-build-notifications"
    error_message = "The build_notification_event_rule_name output must be the subscription rule name."
  }
}
