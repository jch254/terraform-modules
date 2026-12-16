locals {
  environment = coalesce(var.environment, lookup(var.tags, "Environment", "prod"))

  tags = merge(
    {
      Name = var.name
    },
    var.tags,
  )

  default_webhook_filter_groups = [[
    {
      type    = "EVENT"
      pattern = "PUSH"
    },
    {
      type    = "HEAD_REF"
      pattern = "refs/heads/main"
    },
  ]]

  webhook_filter_groups = length(var.webhook_filter_groups) > 0 ? var.webhook_filter_groups : local.default_webhook_filter_groups

  # LOCAL wins when local cache modes are set; otherwise S3 when a bucket is
  # given, else no cache. A project holds one cache type at a time.
  cache_type = length(var.cache_modes) > 0 ? "LOCAL" : (var.cache_bucket == "" ? "NO_CACHE" : "S3")
}

resource "aws_cloudwatch_log_group" "codebuild_lg" {
  count = var.create_log_group ? 1 : 0

  name              = "/aws/codebuild/${var.name}"
  retention_in_days = var.log_retention
  tags              = local.tags
}

resource "aws_codebuild_project" "codebuild_project" {
  name          = var.name
  description   = var.description != "" ? var.description : "Builds, tests and deploys ${var.name}"
  service_role  = var.codebuild_role_arn
  badge_enabled = var.badge_enabled

  artifacts {
    type = "NO_ARTIFACTS"
  }

  environment {
    compute_type                = var.build_compute_type
    image                       = "${var.build_docker_image}:${var.build_docker_tag}"
    type                        = "LINUX_CONTAINER"
    image_pull_credentials_type = var.image_pull_credentials_type != "" ? var.image_pull_credentials_type : null
    privileged_mode             = var.privileged_mode

    dynamic "environment_variable" {
      for_each = var.environment_variables

      content {
        name  = environment_variable.value.name
        value = environment_variable.value.value
        type  = lookup(environment_variable.value, "type", "PLAINTEXT")
      }
    }
  }

  source {
    type            = var.source_type
    buildspec       = var.buildspec
    location        = var.source_location
    git_clone_depth = var.git_clone_depth

    dynamic "auth" {
      for_each = var.source_auth == null ? [] : [var.source_auth]

      content {
        type     = auth.value.type
        resource = auth.value.resource
      }
    }
  }

  cache {
    type     = local.cache_type
    location = local.cache_type == "S3" ? var.cache_bucket : null
    modes    = local.cache_type == "LOCAL" ? var.cache_modes : null
  }

  tags = local.tags
}

resource "aws_codebuild_webhook" "codebuild_webhook" {
  count = var.webhook_enabled ? 1 : 0

  project_name = aws_codebuild_project.codebuild_project.name
  build_type   = var.webhook_build_type

  lifecycle {
    # AWS/CodeBuild can keep reporting the webhook as present after GitHub
    # invalidates it during a repository rename. Recreate it with source changes.
    replace_triggered_by = [
      aws_codebuild_project.codebuild_project.source[0].location,
    ]
  }

  dynamic "filter_group" {
    for_each = local.webhook_filter_groups

    content {
      dynamic "filter" {
        for_each = filter_group.value

        content {
          type                    = filter.value.type
          pattern                 = filter.value.pattern
          exclude_matched_pattern = lookup(filter.value, "exclude_matched_pattern", null)
        }
      }
    }
  }
}

module "build_notifier_subscription" {
  count  = var.build_notifier_lambda_function_arn != "" ? 1 : 0
  source = "../build-notifier-project-subscription"

  name                = var.name
  environment         = local.environment
  lambda_function_arn = var.build_notifier_lambda_function_arn
  app_url             = var.build_notifier_app_url
  github_repo_url     = var.build_notifier_github_repo_url

  codebuild_project_names = [aws_codebuild_project.codebuild_project.name]
}
