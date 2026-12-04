# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed. The module does not pin a provider version, so the
# tests run against whichever hashicorp/aws version init resolves.

mock_provider "aws" {}

variables {
  name                    = "example-app"
  codebuild_role_arn      = "arn:aws:iam::123456789012:role/example-app-codebuild"
  codepipeline_role_arn   = "arn:aws:iam::123456789012:role/example-app-codepipeline"
  build_docker_image      = "example/build-image"
  build_docker_tag        = "1.0.0"
  buildspec               = "buildspec.yml"
  github_oauth_token      = "example-token"
  github_repository_owner = "example"
  github_repository_name  = "example-app"
  github_branch_name      = "main"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg.name == "/aws/codebuild/example-app"
    error_message = "The log group name must be /aws/codebuild/ followed by var.name."
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg.retention_in_days == 90
    error_message = "Log retention must default to 90 days."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.name == "example-app"
    error_message = "The CodeBuild project name must come from var.name."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.description == "Builds, tests and deploys example-app"
    error_message = "The CodeBuild project description must include var.name."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.service_role == "arn:aws:iam::123456789012:role/example-app-codebuild"
    error_message = "The CodeBuild service role must come from var.codebuild_role_arn."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.artifacts[0].type == "CODEPIPELINE"
    error_message = "The CodeBuild artifacts type must be CODEPIPELINE."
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
    condition     = aws_codebuild_project.codebuild_project.source[0].type == "CODEPIPELINE"
    error_message = "The CodeBuild source type must be CODEPIPELINE."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.source[0].buildspec == "buildspec.yml"
    error_message = "The buildspec must come from var.buildspec."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "NO_CACHE"
    error_message = "The cache type must be NO_CACHE when no cache bucket is supplied."
  }

  assert {
    condition     = length(aws_s3_bucket.artifacts) == 1
    error_message = "An artifacts bucket must be created when artifact_store_s3_bucket is not supplied."
  }

  assert {
    condition     = aws_s3_bucket.artifacts[0].bucket == "example-app-artifacts"
    error_message = "The artifacts bucket name must be var.name with the artifacts suffix."
  }

  assert {
    condition     = aws_s3_bucket.artifacts[0].force_destroy == true
    error_message = "The artifacts bucket must allow force destroy."
  }

  assert {
    condition     = length(aws_codepipeline.codepipeline) == 1
    error_message = "The pipeline without approval must be created by default."
  }

  assert {
    condition     = length(aws_codepipeline.codepipeline_with_approval) == 0
    error_message = "The pipeline with approval must not be created by default."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].name == "example-app"
    error_message = "The pipeline name must come from var.name."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].role_arn == "arn:aws:iam::123456789012:role/example-app-codepipeline"
    error_message = "The pipeline role must come from var.codepipeline_role_arn."
  }

  assert {
    condition     = [for stage in aws_codepipeline.codepipeline[0].stage : stage.name] == ["Source", "CodeBuild"]
    error_message = "The pipeline must have a Source stage followed by a CodeBuild stage."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].provider == "GitHub"
    error_message = "The source action must use the GitHub provider."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].output_artifacts == tolist(["source"])
    error_message = "The source action must emit the source artifact."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].configuration["Owner"] == "example"
    error_message = "The source action owner must come from var.github_repository_owner."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].configuration["Repo"] == "example-app"
    error_message = "The source action repository must come from var.github_repository_name."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].configuration["Branch"] == "main"
    error_message = "The source action branch must come from var.github_branch_name."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[0].action[0].configuration["OAuthToken"] == "example-token"
    error_message = "The source action token must come from var.github_oauth_token."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[1].action[0].provider == "CodeBuild"
    error_message = "The build action must use the CodeBuild provider."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[1].action[0].input_artifacts == tolist(["source"])
    error_message = "The build action must consume the source artifact."
  }

  assert {
    condition     = aws_codepipeline.codepipeline[0].stage[1].action[0].configuration["ProjectName"] == "example-app"
    error_message = "The build action must run the module's CodeBuild project."
  }
}

run "build_overrides" {
  command = plan

  variables {
    log_retention      = 14
    build_compute_type = "BUILD_GENERAL1_MEDIUM"
    privileged_mode    = "true"
  }

  assert {
    condition     = aws_cloudwatch_log_group.codebuild_lg.retention_in_days == 14
    error_message = "Log retention must follow var.log_retention."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].compute_type == "BUILD_GENERAL1_MEDIUM"
    error_message = "The compute type must follow var.build_compute_type."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.environment[0].privileged_mode == true
    error_message = "Privileged mode must follow var.privileged_mode."
  }
}

run "s3_cache" {
  command = plan

  variables {
    cache_bucket = "example-cache-bucket/example-app"
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].type == "S3"
    error_message = "The cache type must be S3 when a cache bucket is supplied."
  }

  assert {
    condition     = aws_codebuild_project.codebuild_project.cache[0].location == "example-cache-bucket/example-app"
    error_message = "The cache location must come from var.cache_bucket."
  }
}

run "existing_artifact_bucket" {
  command = plan

  variables {
    artifact_store_s3_bucket = "example-shared-artifacts"
  }

  assert {
    condition     = length(aws_s3_bucket.artifacts) == 0
    error_message = "No artifacts bucket should be created when artifact_store_s3_bucket is supplied."
  }

  assert {
    condition     = one(aws_codepipeline.codepipeline[0].artifact_store).location == "example-shared-artifacts"
    error_message = "The pipeline artifact store must use the supplied bucket."
  }

  assert {
    condition     = one(aws_codepipeline.codepipeline[0].artifact_store).type == "S3"
    error_message = "The pipeline artifact store type must be S3."
  }

  assert {
    condition     = output.artifacts_bucket_id == "example-shared-artifacts"
    error_message = "The artifacts_bucket_id output must be the supplied bucket."
  }
}

run "with_approval" {
  command = plan

  variables {
    require_approval         = "true"
    approval_sns_topic_arn   = "arn:aws:sns:us-east-1:123456789012:example-approvals"
    artifact_store_s3_bucket = "example-shared-artifacts"
  }

  assert {
    condition     = length(aws_codepipeline.codepipeline) == 0
    error_message = "The pipeline without approval must not be created when approval is required."
  }

  assert {
    condition     = length(aws_codepipeline.codepipeline_with_approval) == 1
    error_message = "The pipeline with approval must be created when approval is required."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].name == "example-app"
    error_message = "The pipeline name must come from var.name."
  }

  assert {
    condition     = [for stage in aws_codepipeline.codepipeline_with_approval[0].stage : stage.name] == ["Source", "Approval", "CodeBuild"]
    error_message = "The approval stage must sit between the Source and CodeBuild stages."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[1].action[0].category == "Approval"
    error_message = "The approval action category must be Approval."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[1].action[0].provider == "Manual"
    error_message = "The approval action must use the Manual provider."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[1].action[0].configuration["NotificationArn"] == "arn:aws:sns:us-east-1:123456789012:example-approvals"
    error_message = "Approval notifications must go to var.approval_sns_topic_arn."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[1].action[0].configuration["CustomData"] == "A production deploy has been requested."
    error_message = "The approval comment must default to the production deploy message."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[2].action[0].configuration["ProjectName"] == "example-app"
    error_message = "The build action must run the module's CodeBuild project."
  }

  assert {
    condition     = one(aws_codepipeline.codepipeline_with_approval[0].artifact_store).location == "example-shared-artifacts"
    error_message = "The pipeline artifact store must use the supplied bucket."
  }
}

run "custom_approval_comment" {
  command = plan

  variables {
    require_approval       = "true"
    approval_sns_topic_arn = "arn:aws:sns:us-east-1:123456789012:example-approvals"
    approval_comment       = "Please review the example-app release."
  }

  assert {
    condition     = aws_codepipeline.codepipeline_with_approval[0].stage[1].action[0].configuration["CustomData"] == "Please review the example-app release."
    error_message = "The approval comment must follow var.approval_comment."
  }
}
