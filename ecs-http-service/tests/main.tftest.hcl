# Mostly plan-only tests. The AWS provider is mocked, so no credentials or
# real resources are needed. A few runs use a mocked apply to check values
# that are only known after apply.
#
# This module only composes sibling modules. Test assertions can read a child
# module's outputs but not its resources, so these tests cover the wiring that
# is visible through outputs. The behaviour of each child module is covered by
# that module's own tests.

# The ECS service validates its Cloud Map registry ARN, so the mocked Cloud Map
# service and log group return well-formed ARNs instead of random strings.
mock_provider "aws" {
  mock_resource "aws_service_discovery_service" {
    defaults = {
      arn = "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
    }
  }

  mock_resource "aws_cloudwatch_log_group" {
    defaults = {
      arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/example-app"
    }
  }
}

variables {
  name               = "example-app"
  vpc_id             = "vpc-0123456789abcdef0"
  subnet_ids         = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  image              = "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/example-app:1.0.0"
  execution_role_arn = "arn:aws:iam::123456789012:role/example-app-execution"
  task_role_arn      = "arn:aws:iam::123456789012:role/example-app-task"
  log_region         = "ap-southeast-2"
}

run "defaults" {
  command = plan

  # Security groups child module
  assert {
    condition     = module.app_security_groups.vpc_link_security_group_name == "example-app-vpc-link-sg"
    error_message = "var.name must be passed to the security groups module for the VPC Link group."
  }

  assert {
    condition     = module.app_security_groups.ecs_security_group_name == "example-app-ecs-sg"
    error_message = "var.name must be passed to the security groups module for the ECS group."
  }

  # Cloud Map child module
  assert {
    condition     = module.cloudmap_private_service.namespace_name == "example-app.local"
    error_message = "The Cloud Map namespace must default to <name>.local."
  }

  assert {
    condition     = module.cloudmap_private_service.service_name == "example-app-service"
    error_message = "The Cloud Map service must default to <name>-service."
  }

  # ECS child module
  assert {
    condition     = module.ecs_fargate_service.cluster_name == "example-app-cluster"
    error_message = "The ECS cluster must default to <name>-cluster."
  }

  assert {
    condition     = module.ecs_fargate_service.service_name == "example-app-service"
    error_message = "The ECS service must default to <name>-service."
  }

  assert {
    condition     = module.ecs_fargate_service.task_definition_family == "example-app"
    error_message = "The task family must default to var.name."
  }

  assert {
    condition     = module.ecs_fargate_service.log_group_name == "/ecs/example-app"
    error_message = "The log group name must default to /ecs/<name>."
  }

  # Module outputs
  assert {
    condition     = output.vpc_link_security_group_name == "example-app-vpc-link-sg"
    error_message = "The vpc_link_security_group_name output must come from the security groups module."
  }

  assert {
    condition     = output.ecs_security_group_name == "example-app-ecs-sg"
    error_message = "The ecs_security_group_name output must come from the security groups module."
  }

  assert {
    condition     = output.cloudmap_namespace_name == "example-app.local"
    error_message = "The cloudmap_namespace_name output must come from the Cloud Map module."
  }

  assert {
    condition     = output.cloudmap_service_name == "example-app-service"
    error_message = "The cloudmap_service_name output must come from the Cloud Map module."
  }

  assert {
    condition     = output.cluster_name == "example-app-cluster"
    error_message = "The cluster_name output must come from the ECS module."
  }

  assert {
    condition     = output.service_name == "example-app-service"
    error_message = "The service_name output must come from the ECS module."
  }

  assert {
    condition     = output.log_group_name == "/ecs/example-app"
    error_message = "The log_group_name output must come from the ECS module."
  }
}

# Unlike ecs-fargate-service, this module manages the log group by default.
run "log_group_managed_by_default" {
  command = apply

  assert {
    condition     = module.ecs_fargate_service.log_group_arn == "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/example-app"
    error_message = "The ECS module must create the log group by default."
  }

  assert {
    condition     = output.log_group_arn == "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/example-app"
    error_message = "The log_group_arn output must be the managed log group ARN."
  }
}

run "log_group_not_managed" {
  command = plan

  variables {
    create_log_group = false
    log_group_name   = "/shared/example-app"
  }

  assert {
    condition     = module.ecs_fargate_service.log_group_arn == null
    error_message = "create_log_group = false must be passed to the ECS module."
  }

  assert {
    condition     = output.log_group_arn == null
    error_message = "The log_group_arn output must be null when the log group is not managed."
  }

  assert {
    condition     = module.ecs_fargate_service.log_group_name == "/shared/example-app"
    error_message = "var.log_group_name must be passed to the ECS module."
  }

  assert {
    condition     = output.log_group_name == "/shared/example-app"
    error_message = "The log_group_name output must follow var.log_group_name."
  }
}

run "custom_ecs_names" {
  command = plan

  variables {
    cluster_name     = "shared-cluster"
    ecs_service_name = "api-service"
    task_family      = "api-task"
  }

  assert {
    condition     = module.ecs_fargate_service.cluster_name == "shared-cluster"
    error_message = "var.cluster_name must be passed to the ECS module."
  }

  assert {
    condition     = module.ecs_fargate_service.service_name == "api-service"
    error_message = "var.ecs_service_name must be passed to the ECS module as service_name."
  }

  assert {
    condition     = module.ecs_fargate_service.task_definition_family == "api-task"
    error_message = "var.task_family must be passed to the ECS module."
  }

  assert {
    condition     = module.cloudmap_private_service.service_name == "example-app-service"
    error_message = "var.ecs_service_name must not change the Cloud Map service name."
  }

  assert {
    condition     = output.cluster_name == "shared-cluster"
    error_message = "The cluster_name output must follow var.cluster_name."
  }

  assert {
    condition     = output.service_name == "api-service"
    error_message = "The service_name output must follow var.ecs_service_name."
  }
}

run "custom_cloudmap_names" {
  command = plan

  variables {
    cloudmap_namespace_name = "internal.example.com"
    cloudmap_service_name   = "api"
  }

  assert {
    condition     = module.cloudmap_private_service.namespace_name == "internal.example.com"
    error_message = "var.cloudmap_namespace_name must be passed to the Cloud Map module."
  }

  assert {
    condition     = module.cloudmap_private_service.service_name == "api"
    error_message = "var.cloudmap_service_name must be passed to the Cloud Map module."
  }

  assert {
    condition     = module.ecs_fargate_service.service_name == "example-app-service"
    error_message = "var.cloudmap_service_name must not change the ECS service name."
  }

  assert {
    condition     = output.cloudmap_namespace_name == "internal.example.com"
    error_message = "The cloudmap_namespace_name output must follow var.cloudmap_namespace_name."
  }

  assert {
    condition     = output.cloudmap_service_name == "api"
    error_message = "The cloudmap_service_name output must follow var.cloudmap_service_name."
  }
}

run "name_drives_all_children" {
  command = plan

  variables {
    name = "other-app"
  }

  assert {
    condition     = module.app_security_groups.vpc_link_security_group_name == "other-app-vpc-link-sg"
    error_message = "The VPC Link security group name must follow var.name."
  }

  assert {
    condition     = module.app_security_groups.ecs_security_group_name == "other-app-ecs-sg"
    error_message = "The ECS security group name must follow var.name."
  }

  assert {
    condition     = module.cloudmap_private_service.namespace_name == "other-app.local"
    error_message = "The Cloud Map namespace must follow var.name."
  }

  assert {
    condition     = module.cloudmap_private_service.service_name == "other-app-service"
    error_message = "The Cloud Map service must follow var.name."
  }

  assert {
    condition     = module.ecs_fargate_service.cluster_name == "other-app-cluster"
    error_message = "The ECS cluster must follow var.name."
  }

  assert {
    condition     = module.ecs_fargate_service.task_definition_family == "other-app"
    error_message = "The task family must follow var.name."
  }

  assert {
    condition     = module.ecs_fargate_service.log_group_name == "/ecs/other-app"
    error_message = "The log group name must follow var.name."
  }
}

# Every optional input set at once. The values are not visible through child
# outputs, so this run checks that the full variable surface is accepted by
# the child modules and still plans.
run "all_optional_inputs_plan" {
  command = plan

  variables {
    environment    = "staging"
    container_port = 8080
    host_port      = 8080
    container_name = "api"
    cpu            = 1024
    memory         = 2048

    log_retention_in_days = 30
    log_group_tags        = { Retention = "short" }
    log_stream_prefix     = "app"

    environment_variables = [{ name = "NODE_ENV", value = "production" }]
    secrets               = [{ name = "API_KEY", valueFrom = "arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/api-key" }]
    health_check = {
      command     = ["CMD", "/bin/healthcheck"]
      interval    = 30
      timeout     = 10
      retries     = 5
      startPeriod = 120
    }
    essential = false

    assign_public_ip                    = false
    desired_count                       = 2
    deployment_minimum_healthy_percent  = 50
    deployment_maximum_percent          = 150
    health_check_grace_period_seconds   = 120
    deployment_circuit_breaker_enable   = false
    deployment_circuit_breaker_rollback = false
    container_insights                  = "enabled"
    operating_system_family             = "LINUX"
    cpu_architecture                    = "ARM64"

    cloudmap_dns_record_type   = "SRV"
    cloudmap_dns_record_ttl    = 60
    cloudmap_routing_policy    = "WEIGHTED"
    cloudmap_failure_threshold = 3

    route_key                  = "ANY /{proxy+}"
    stage_name                 = "v1"
    auto_deploy                = false
    access_log_destination_arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/apigateway/example-app"
    access_log_format          = "$context.requestId"
    integration_method         = "GET"

    tags = { Project = "example" }
  }

  assert {
    condition     = module.ecs_fargate_service.cluster_name == "example-app-cluster"
    error_message = "The ECS module must still plan with every optional input set."
  }

  assert {
    condition     = module.cloudmap_private_service.namespace_name == "example-app.local"
    error_message = "The Cloud Map module must still plan with every optional input set."
  }

  assert {
    condition     = module.app_security_groups.ecs_security_group_name == "example-app-ecs-sg"
    error_message = "The security groups module must still plan with every optional input set."
  }
}

run "fargate_spot_strategy" {
  command = plan

  variables {
    capacity_provider_strategy = [
      { capacity_provider = "FARGATE_SPOT" },
    ]
  }

  assert {
    condition     = module.ecs_fargate_service.service_name == "example-app-service"
    error_message = "A FARGATE_SPOT strategy must be accepted and passed to the ECS module."
  }
}

run "mixed_fargate_and_spot_strategy" {
  command = plan

  variables {
    capacity_provider_strategy = [
      { capacity_provider = "FARGATE", weight = 1, base = 1 },
      { capacity_provider = "FARGATE_SPOT", weight = 4 },
    ]
  }

  assert {
    condition     = module.ecs_fargate_service.service_name == "example-app-service"
    error_message = "A mixed FARGATE and FARGATE_SPOT strategy must be accepted and passed to the ECS module."
  }
}

run "invalid_capacity_provider" {
  command = plan

  variables {
    capacity_provider_strategy = [
      { capacity_provider = "EC2" },
    ]
  }

  expect_failures = [var.capacity_provider_strategy]
}

run "invalid_capacity_provider_among_valid" {
  command = plan

  variables {
    capacity_provider_strategy = [
      { capacity_provider = "FARGATE_SPOT" },
      { capacity_provider = "fargate" },
    ]
  }

  expect_failures = [var.capacity_provider_strategy]
}

# Ids and ARNs are computed, so the pass-through from each child module to
# this module's outputs is only known after a (mocked) apply.
run "outputs_after_apply" {
  command = apply

  assert {
    condition     = output.vpc_link_security_group_id == module.app_security_groups.vpc_link_security_group_id
    error_message = "The vpc_link_security_group_id output must come from the security groups module."
  }

  assert {
    condition     = output.vpc_link_security_group_arn == module.app_security_groups.vpc_link_security_group_arn
    error_message = "The vpc_link_security_group_arn output must come from the security groups module."
  }

  assert {
    condition     = output.ecs_security_group_id == module.app_security_groups.ecs_security_group_id
    error_message = "The ecs_security_group_id output must come from the security groups module."
  }

  assert {
    condition     = output.ecs_security_group_arn == module.app_security_groups.ecs_security_group_arn
    error_message = "The ecs_security_group_arn output must come from the security groups module."
  }

  assert {
    condition     = output.ecs_security_group_id != output.vpc_link_security_group_id
    error_message = "The ECS and VPC Link security group outputs must refer to different groups."
  }

  assert {
    condition     = output.cloudmap_namespace_id == module.cloudmap_private_service.namespace_id
    error_message = "The cloudmap_namespace_id output must come from the Cloud Map module."
  }

  assert {
    condition     = output.cloudmap_namespace_arn == module.cloudmap_private_service.namespace_arn
    error_message = "The cloudmap_namespace_arn output must come from the Cloud Map module."
  }

  assert {
    condition     = output.cloudmap_service_id == module.cloudmap_private_service.service_id
    error_message = "The cloudmap_service_id output must come from the Cloud Map module."
  }

  assert {
    condition     = module.cloudmap_private_service.service_arn == "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
    error_message = "The Cloud Map module must expose the ARN of the service it creates."
  }

  assert {
    condition     = output.cloudmap_service_arn == module.cloudmap_private_service.service_arn
    error_message = "The cloudmap_service_arn output must come from the Cloud Map module."
  }

  assert {
    condition     = output.api_id == module.http_api_cloudmap_proxy.api_id
    error_message = "The api_id output must come from the HTTP API module."
  }

  assert {
    condition     = output.api_arn == module.http_api_cloudmap_proxy.api_arn
    error_message = "The api_arn output must come from the HTTP API module."
  }

  assert {
    condition     = output.api_endpoint == module.http_api_cloudmap_proxy.api_endpoint
    error_message = "The api_endpoint output must come from the HTTP API module."
  }

  assert {
    condition     = output.vpc_link_id == module.http_api_cloudmap_proxy.vpc_link_id
    error_message = "The vpc_link_id output must come from the HTTP API module."
  }

  assert {
    condition     = output.integration_id == module.http_api_cloudmap_proxy.integration_id
    error_message = "The integration_id output must come from the HTTP API module."
  }

  assert {
    condition     = output.route_id == module.http_api_cloudmap_proxy.route_id
    error_message = "The route_id output must come from the HTTP API module."
  }

  assert {
    condition     = output.stage_id == module.http_api_cloudmap_proxy.stage_id
    error_message = "The stage_id output must come from the HTTP API module."
  }

  assert {
    condition     = output.cluster_arn == module.ecs_fargate_service.cluster_arn
    error_message = "The cluster_arn output must come from the ECS module."
  }

  assert {
    condition     = output.cluster_id == module.ecs_fargate_service.cluster_id
    error_message = "The cluster_id output must come from the ECS module."
  }

  assert {
    condition     = output.service_id == module.ecs_fargate_service.service_id
    error_message = "The service_id output must come from the ECS module."
  }

  assert {
    condition     = output.service_arn == module.ecs_fargate_service.service_arn
    error_message = "The service_arn output must come from the ECS module."
  }

  assert {
    condition     = output.task_definition_arn == module.ecs_fargate_service.task_definition_arn
    error_message = "The task_definition_arn output must come from the ECS module."
  }
}
