# Mostly plan-only tests. The AWS provider is mocked, so no credentials or
# real resources are needed. A few runs use a mocked apply to check values
# that are only known after apply.

mock_provider "aws" {}

variables {
  name                 = "example-app"
  image                = "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/example-app:1.0.0"
  execution_role_arn   = "arn:aws:iam::123456789012:role/example-app-execution"
  task_role_arn        = "arn:aws:iam::123456789012:role/example-app-task"
  log_region           = "ap-southeast-2"
  subnet_ids           = ["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"]
  security_group_id    = "sg-0123456789abcdef0"
  cloudmap_service_arn = "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
}

run "defaults" {
  command = plan

  # Cluster
  assert {
    condition     = aws_ecs_cluster.main.name == "example-app-cluster"
    error_message = "The cluster name must default to <name>-cluster."
  }

  assert {
    condition     = one(aws_ecs_cluster.main.setting).name == "containerInsights"
    error_message = "The cluster must configure the containerInsights setting."
  }

  assert {
    condition     = one(aws_ecs_cluster.main.setting).value == "disabled"
    error_message = "Container Insights must default to disabled."
  }

  assert {
    condition     = aws_ecs_cluster.main.tags == tomap({ Name = "example-app-cluster", Environment = "prod" })
    error_message = "The cluster must carry the default Name and Environment tags."
  }

  # Task definition
  assert {
    condition     = aws_ecs_task_definition.main.family == "example-app"
    error_message = "The task family must default to var.name."
  }

  assert {
    condition     = aws_ecs_task_definition.main.network_mode == "awsvpc"
    error_message = "The task definition must use awsvpc networking."
  }

  assert {
    condition     = aws_ecs_task_definition.main.requires_compatibilities == toset(["FARGATE"])
    error_message = "The task definition must require Fargate compatibility."
  }

  assert {
    condition     = aws_ecs_task_definition.main.cpu == "256"
    error_message = "Task CPU must default to 256."
  }

  assert {
    condition     = aws_ecs_task_definition.main.memory == "512"
    error_message = "Task memory must default to 512."
  }

  assert {
    condition     = aws_ecs_task_definition.main.execution_role_arn == "arn:aws:iam::123456789012:role/example-app-execution"
    error_message = "The execution role must follow var.execution_role_arn."
  }

  assert {
    condition     = aws_ecs_task_definition.main.task_role_arn == "arn:aws:iam::123456789012:role/example-app-task"
    error_message = "The task role must follow var.task_role_arn."
  }

  assert {
    condition     = aws_ecs_task_definition.main.runtime_platform[0].operating_system_family == "LINUX"
    error_message = "The operating system family must default to LINUX."
  }

  assert {
    condition     = aws_ecs_task_definition.main.runtime_platform[0].cpu_architecture == "X86_64"
    error_message = "The CPU architecture must default to X86_64."
  }

  assert {
    condition     = aws_ecs_task_definition.main.tags == tomap({ Name = "example-app", Environment = "prod" })
    error_message = "The task definition must carry the default Name and Environment tags."
  }

  # Container definition
  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.main.container_definitions)) == 1
    error_message = "The task definition must contain exactly one container."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].name == "example-app"
    error_message = "The container name must default to var.name."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].image == "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/example-app:1.0.0"
    error_message = "The container image must follow var.image."
  }

  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings) == 1
    error_message = "The container must have exactly one port mapping."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].containerPort == 3000
    error_message = "The container port must default to 3000."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].hostPort == 3000
    error_message = "The host port must default to the container port."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.logDriver == "awslogs"
    error_message = "The container must log through the awslogs driver."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-group"] == "/ecs/example-app"
    error_message = "The log group must default to /ecs/<name>."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-region"] == "ap-southeast-2"
    error_message = "The log region must follow var.log_region."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-stream-prefix"] == "ecs"
    error_message = "The log stream prefix must default to ecs."
  }

  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.main.container_definitions)[0].environment) == 0
    error_message = "No environment variables should be set by default."
  }

  assert {
    condition     = length(jsondecode(aws_ecs_task_definition.main.container_definitions)[0].secrets) == 0
    error_message = "No secrets should be set by default."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].essential == true
    error_message = "The container must be essential by default."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.command[0] == "CMD-SHELL"
    error_message = "The default health check must run as a shell command."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.interval == 15
    error_message = "The default health check interval must be 15 seconds."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.timeout == 5
    error_message = "The default health check timeout must be 5 seconds."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.retries == 3
    error_message = "The default health check must retry 3 times."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.startPeriod == 60
    error_message = "The default health check start period must be 60 seconds."
  }

  # Service
  assert {
    condition     = aws_ecs_service.main.name == "example-app-service"
    error_message = "The service name must default to <name>-service."
  }

  assert {
    condition     = aws_ecs_service.main.desired_count == 1
    error_message = "The desired count must default to 1."
  }

  assert {
    condition     = aws_ecs_service.main.launch_type == "FARGATE"
    error_message = "The service must use the FARGATE launch type when no capacity provider strategy is set."
  }

  assert {
    condition     = aws_ecs_service.main.force_new_deployment == false
    error_message = "A new deployment must not be forced when no capacity provider strategy is set."
  }

  assert {
    condition     = length(aws_ecs_service.main.capacity_provider_strategy) == 0
    error_message = "The service must have no capacity provider strategy by default."
  }

  assert {
    condition     = length(aws_ecs_cluster_capacity_providers.main) == 0
    error_message = "Capacity providers must not be associated with the cluster by default."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_minimum_healthy_percent == 100
    error_message = "The minimum healthy percent must default to 100."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_maximum_percent == 200
    error_message = "The maximum percent must default to 200."
  }

  assert {
    condition     = aws_ecs_service.main.health_check_grace_period_seconds == 60
    error_message = "The health check grace period must default to 60 seconds."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_circuit_breaker[0].enable == true
    error_message = "The deployment circuit breaker must be enabled by default."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_circuit_breaker[0].rollback == true
    error_message = "Circuit breaker rollback must be enabled by default."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].security_groups == toset(["sg-0123456789abcdef0"])
    error_message = "The service must use only var.security_group_id."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].subnets == toset(["subnet-0123456789abcdef0", "subnet-0123456789abcdef1"])
    error_message = "The service must run in var.subnet_ids."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].assign_public_ip == true
    error_message = "Tasks must receive a public IP by default."
  }

  assert {
    condition     = aws_ecs_service.main.service_registries[0].registry_arn == "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-example"
    error_message = "The service registry must be the Cloud Map service ARN."
  }

  assert {
    condition     = aws_ecs_service.main.service_registries[0].port == 3000
    error_message = "The service registry port must default to the container port."
  }

  assert {
    condition     = aws_ecs_service.main.tags == tomap({ Name = "example-app-service", Environment = "prod" })
    error_message = "The service must carry the default Name and Environment tags."
  }

  # Log group
  assert {
    condition     = length(aws_cloudwatch_log_group.main) == 0
    error_message = "No log group should be created unless create_log_group is true."
  }

  # Outputs
  assert {
    condition     = output.cluster_name == "example-app-cluster"
    error_message = "The cluster_name output must match the cluster name."
  }

  assert {
    condition     = output.service_name == "example-app-service"
    error_message = "The service_name output must match the service name."
  }

  assert {
    condition     = output.task_definition_family == "example-app"
    error_message = "The task_definition_family output must match the task family."
  }

  assert {
    condition     = output.log_group_name == "/ecs/example-app"
    error_message = "The log_group_name output must default to /ecs/<name>."
  }

  assert {
    condition     = output.log_group_arn == null
    error_message = "The log_group_arn output must be null when the log group is not managed."
  }
}

run "custom_names" {
  command = plan

  variables {
    cluster_name   = "shared-cluster"
    service_name   = "api-service"
    task_family    = "api-task"
    container_name = "api"
  }

  assert {
    condition     = aws_ecs_cluster.main.name == "shared-cluster"
    error_message = "The cluster name must follow var.cluster_name when set."
  }

  assert {
    condition     = aws_ecs_service.main.name == "api-service"
    error_message = "The service name must follow var.service_name when set."
  }

  assert {
    condition     = aws_ecs_task_definition.main.family == "api-task"
    error_message = "The task family must follow var.task_family when set."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].name == "api"
    error_message = "The container name must follow var.container_name when set."
  }

  assert {
    condition     = output.cluster_name == "shared-cluster"
    error_message = "The cluster_name output must follow var.cluster_name."
  }

  assert {
    condition     = output.service_name == "api-service"
    error_message = "The service_name output must follow var.service_name."
  }

  assert {
    condition     = output.task_definition_family == "api-task"
    error_message = "The task_definition_family output must follow var.task_family."
  }

  assert {
    condition     = aws_ecs_cluster.main.tags["Name"] == "example-app-cluster"
    error_message = "The cluster Name tag must still be derived from var.name."
  }

  assert {
    condition     = aws_ecs_service.main.tags["Name"] == "example-app-service"
    error_message = "The service Name tag must still be derived from var.name."
  }

  assert {
    condition     = aws_ecs_task_definition.main.tags["Name"] == "example-app"
    error_message = "The task definition Name tag must still be derived from var.name."
  }
}

run "task_sizing_and_platform" {
  command = plan

  variables {
    cpu                     = 1024
    memory                  = 2048
    operating_system_family = "WINDOWS_SERVER_2022_CORE"
    cpu_architecture        = "ARM64"
    container_insights      = "enabled"
  }

  assert {
    condition     = aws_ecs_task_definition.main.cpu == "1024"
    error_message = "Task CPU must follow var.cpu."
  }

  assert {
    condition     = aws_ecs_task_definition.main.memory == "2048"
    error_message = "Task memory must follow var.memory."
  }

  assert {
    condition     = aws_ecs_task_definition.main.runtime_platform[0].operating_system_family == "WINDOWS_SERVER_2022_CORE"
    error_message = "The operating system family must follow var.operating_system_family."
  }

  assert {
    condition     = aws_ecs_task_definition.main.runtime_platform[0].cpu_architecture == "ARM64"
    error_message = "The CPU architecture must follow var.cpu_architecture."
  }

  assert {
    condition     = one(aws_ecs_cluster.main.setting).value == "enabled"
    error_message = "Container Insights must follow var.container_insights."
  }
}

run "container_port_only" {
  command = plan

  variables {
    container_port = 8080
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].containerPort == 8080
    error_message = "The container port must follow var.container_port."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].hostPort == 8080
    error_message = "The host port must follow the container port when host_port is not set."
  }

  assert {
    condition     = aws_ecs_service.main.service_registries[0].port == 8080
    error_message = "The service registry port must follow var.container_port."
  }
}

run "explicit_host_port" {
  command = plan

  variables {
    container_port = 8080
    host_port      = 9090
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].containerPort == 8080
    error_message = "The container port must follow var.container_port."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].portMappings[0].hostPort == 9090
    error_message = "The host port must follow var.host_port when set."
  }

  assert {
    condition     = aws_ecs_service.main.service_registries[0].port == 8080
    error_message = "The service registry port must stay on the container port."
  }
}

run "container_settings" {
  command = plan

  variables {
    essential = false
    environment_variables = [
      { name = "NODE_ENV", value = "production" },
      { name = "PORT", value = "3000" },
    ]
    secrets = [
      { name = "API_KEY", valueFrom = "arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/api-key" },
    ]
    health_check = {
      command     = ["CMD", "/bin/healthcheck"]
      interval    = 30
      timeout     = 10
      retries     = 5
      startPeriod = 120
    }
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].essential == false
    error_message = "The essential flag must follow var.essential."
  }

  assert {
    condition = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].environment == [
      { name = "NODE_ENV", value = "production" },
      { name = "PORT", value = "3000" },
    ]
    error_message = "Environment variables must be passed through in order."
  }

  assert {
    condition = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].secrets == [
      { name = "API_KEY", valueFrom = "arn:aws:ssm:ap-southeast-2:123456789012:parameter/example-app/api-key" },
    ]
    error_message = "Secrets must be passed through unchanged."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.command == ["CMD", "/bin/healthcheck"]
    error_message = "The health check command must follow var.health_check."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.interval == 30
    error_message = "The health check interval must follow var.health_check."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.timeout == 10
    error_message = "The health check timeout must follow var.health_check."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.retries == 5
    error_message = "The health check retries must follow var.health_check."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].healthCheck.startPeriod == 120
    error_message = "The health check start period must follow var.health_check."
  }
}

run "logging_overrides_without_managed_group" {
  command = plan

  variables {
    log_group_name    = "/custom/example-app"
    log_region        = "us-east-1"
    log_stream_prefix = "app"
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-group"] == "/custom/example-app"
    error_message = "The container log group must follow var.log_group_name."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-region"] == "us-east-1"
    error_message = "The container log region must follow var.log_region."
  }

  assert {
    condition     = jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-stream-prefix"] == "app"
    error_message = "The container log stream prefix must follow var.log_stream_prefix."
  }

  assert {
    condition     = output.log_group_name == "/custom/example-app"
    error_message = "The log_group_name output must follow var.log_group_name."
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.main) == 0
    error_message = "Naming a log group must not create it."
  }
}

run "managed_log_group_defaults" {
  command = plan

  variables {
    create_log_group = true
  }

  assert {
    condition     = length(aws_cloudwatch_log_group.main) == 1
    error_message = "A log group must be created when create_log_group is true."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].name == "/ecs/example-app"
    error_message = "The managed log group name must default to /ecs/<name>."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].retention_in_days == 7
    error_message = "Log retention must default to 7 days."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].tags == tomap({ Name = "example-app-logs", Environment = "prod" })
    error_message = "The log group must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].name == jsondecode(aws_ecs_task_definition.main.container_definitions)[0].logConfiguration.options["awslogs-group"]
    error_message = "The container must log to the managed log group."
  }
}

run "managed_log_group_overrides" {
  command = plan

  variables {
    create_log_group      = true
    log_group_name        = "/custom/example-app"
    log_retention_in_days = 30
    tags = {
      Project = "example"
      Owner   = "platform"
    }
    log_group_tags = {
      Owner     = "observability"
      Retention = "short"
    }
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].name == "/custom/example-app"
    error_message = "The managed log group name must follow var.log_group_name."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].retention_in_days == 30
    error_message = "Log retention must follow var.log_retention_in_days."
  }

  assert {
    condition = aws_cloudwatch_log_group.main[0].tags == tomap({
      Name        = "example-app-logs"
      Environment = "prod"
      Project     = "example"
      Owner       = "observability"
      Retention   = "short"
    })
    error_message = "Log group tags must merge defaults, var.tags and var.log_group_tags, with log_group_tags taking precedence."
  }

  assert {
    condition     = aws_ecs_service.main.tags == tomap({ Name = "example-app-service", Environment = "prod", Project = "example", Owner = "platform" })
    error_message = "log_group_tags must not leak onto the service."
  }
}

run "managed_log_group_arn_output" {
  command = apply

  variables {
    create_log_group = true
  }

  override_resource {
    target = aws_cloudwatch_log_group.main
    values = {
      arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/example-app"
    }
  }

  assert {
    condition     = output.log_group_arn == "arn:aws:logs:ap-southeast-2:123456789012:log-group:/ecs/example-app"
    error_message = "The log_group_arn output must be the managed log group ARN."
  }
}

run "service_overrides" {
  command = plan

  variables {
    desired_count                       = 3
    deployment_minimum_healthy_percent  = 50
    deployment_maximum_percent          = 150
    health_check_grace_period_seconds   = 120
    deployment_circuit_breaker_enable   = false
    deployment_circuit_breaker_rollback = false
    assign_public_ip                    = false
    subnet_ids                          = ["subnet-0aaaaaaaaaaaaaaaa"]
    security_group_id                   = "sg-0bbbbbbbbbbbbbbbb"
    cloudmap_service_arn                = "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-other"
  }

  assert {
    condition     = aws_ecs_service.main.desired_count == 3
    error_message = "The desired count must follow var.desired_count."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_minimum_healthy_percent == 50
    error_message = "The minimum healthy percent must follow var.deployment_minimum_healthy_percent."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_maximum_percent == 150
    error_message = "The maximum percent must follow var.deployment_maximum_percent."
  }

  assert {
    condition     = aws_ecs_service.main.health_check_grace_period_seconds == 120
    error_message = "The grace period must follow var.health_check_grace_period_seconds."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_circuit_breaker[0].enable == false
    error_message = "The circuit breaker must follow var.deployment_circuit_breaker_enable."
  }

  assert {
    condition     = aws_ecs_service.main.deployment_circuit_breaker[0].rollback == false
    error_message = "Circuit breaker rollback must follow var.deployment_circuit_breaker_rollback."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].assign_public_ip == false
    error_message = "Public IP assignment must follow var.assign_public_ip."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].subnets == toset(["subnet-0aaaaaaaaaaaaaaaa"])
    error_message = "The service subnets must follow var.subnet_ids."
  }

  assert {
    condition     = aws_ecs_service.main.network_configuration[0].security_groups == toset(["sg-0bbbbbbbbbbbbbbbb"])
    error_message = "The service security group must follow var.security_group_id."
  }

  assert {
    condition     = aws_ecs_service.main.service_registries[0].registry_arn == "arn:aws:servicediscovery:ap-southeast-2:123456789012:service/srv-other"
    error_message = "The service registry must follow var.cloudmap_service_arn."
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
    condition     = length(aws_ecs_cluster_capacity_providers.main) == 1
    error_message = "Capacity providers must be associated with the cluster when a strategy is set."
  }

  assert {
    condition     = aws_ecs_cluster_capacity_providers.main[0].cluster_name == "example-app-cluster"
    error_message = "The capacity providers must be associated with the module's cluster."
  }

  assert {
    condition     = aws_ecs_cluster_capacity_providers.main[0].capacity_providers == toset(["FARGATE", "FARGATE_SPOT"])
    error_message = "Both FARGATE and FARGATE_SPOT must be associated with the cluster."
  }

  assert {
    condition     = length(aws_ecs_service.main.capacity_provider_strategy) == 1
    error_message = "The service must have one capacity provider strategy entry."
  }

  assert {
    condition     = one(aws_ecs_service.main.capacity_provider_strategy).capacity_provider == "FARGATE_SPOT"
    error_message = "The service must run on FARGATE_SPOT."
  }

  assert {
    condition     = one(aws_ecs_service.main.capacity_provider_strategy).weight == 1
    error_message = "The strategy weight must default to 1."
  }

  assert {
    condition     = one(aws_ecs_service.main.capacity_provider_strategy).base == 0
    error_message = "The strategy base must default to 0."
  }

  assert {
    condition     = aws_ecs_service.main.force_new_deployment == true
    error_message = "A new deployment must be forced when a capacity provider strategy is set."
  }

  assert {
    condition     = aws_ecs_task_definition.main.requires_compatibilities == toset(["FARGATE"])
    error_message = "The task definition must still require Fargate compatibility."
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
    condition     = length(aws_ecs_service.main.capacity_provider_strategy) == 2
    error_message = "The service must have one strategy entry per supplied provider."
  }

  assert {
    condition     = one([for s in aws_ecs_service.main.capacity_provider_strategy : s if s.capacity_provider == "FARGATE"]).base == 1
    error_message = "The FARGATE base must follow the supplied value."
  }

  assert {
    condition     = one([for s in aws_ecs_service.main.capacity_provider_strategy : s if s.capacity_provider == "FARGATE"]).weight == 1
    error_message = "The FARGATE weight must follow the supplied value."
  }

  assert {
    condition     = one([for s in aws_ecs_service.main.capacity_provider_strategy : s if s.capacity_provider == "FARGATE_SPOT"]).weight == 4
    error_message = "The FARGATE_SPOT weight must follow the supplied value."
  }

  assert {
    condition     = one([for s in aws_ecs_service.main.capacity_provider_strategy : s if s.capacity_provider == "FARGATE_SPOT"]).base == 0
    error_message = "The FARGATE_SPOT base must default to 0."
  }

  assert {
    condition     = length(aws_ecs_cluster_capacity_providers.main) == 1
    error_message = "Capacity providers must be associated with the cluster once, whatever the number of strategy entries."
  }
}

run "strategy_with_custom_cluster_name" {
  command = plan

  variables {
    cluster_name = "shared-cluster"
    capacity_provider_strategy = [
      { capacity_provider = "FARGATE_SPOT" },
    ]
  }

  assert {
    condition     = aws_ecs_cluster_capacity_providers.main[0].cluster_name == "shared-cluster"
    error_message = "The capacity providers must follow the overridden cluster name."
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

run "environment_and_tags" {
  command = plan

  variables {
    environment      = "staging"
    create_log_group = true
    tags = {
      Project = "example"
    }
  }

  assert {
    condition     = aws_ecs_cluster.main.tags == tomap({ Name = "example-app-cluster", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the cluster defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_ecs_task_definition.main.tags == tomap({ Name = "example-app", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the task definition defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_ecs_service.main.tags == tomap({ Name = "example-app-service", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the service defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_cloudwatch_log_group.main[0].tags == tomap({ Name = "example-app-logs", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the log group defaults, and Environment must follow var.environment."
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
    condition     = aws_ecs_cluster.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default cluster tags."
  }

  assert {
    condition     = aws_ecs_task_definition.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default task definition tags."
  }

  assert {
    condition     = aws_ecs_service.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default service tags."
  }
}

# Ids and ARNs are computed, so the wiring between the cluster, the task
# definition and the service is only known after a (mocked) apply.
run "wiring_after_apply" {
  command = apply

  assert {
    condition     = aws_ecs_service.main.cluster == aws_ecs_cluster.main.id
    error_message = "The service must run in the module's cluster."
  }

  assert {
    condition     = aws_ecs_service.main.task_definition == aws_ecs_task_definition.main.arn
    error_message = "The service must run the module's task definition."
  }

  assert {
    condition     = output.cluster_arn == aws_ecs_cluster.main.arn
    error_message = "The cluster_arn output must be the cluster ARN."
  }

  assert {
    condition     = output.cluster_id == aws_ecs_cluster.main.id
    error_message = "The cluster_id output must be the cluster id."
  }

  assert {
    condition     = output.task_definition_arn == aws_ecs_task_definition.main.arn
    error_message = "The task_definition_arn output must be the task definition ARN."
  }

  assert {
    condition     = output.service_id == aws_ecs_service.main.id
    error_message = "The service_id output must be the service id."
  }

  assert {
    condition     = output.service_arn == aws_ecs_service.main.id
    error_message = "The service_arn output must be the service id, which is the service ARN in the AWS provider."
  }

  assert {
    condition     = output.log_group_arn == null
    error_message = "The log_group_arn output must be null when the log group is not managed."
  }
}
