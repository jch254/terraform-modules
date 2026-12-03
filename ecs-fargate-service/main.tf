locals {
  cluster_name   = coalesce(var.cluster_name, "${var.name}-cluster")
  service_name   = coalesce(var.service_name, "${var.name}-service")
  task_family    = coalesce(var.task_family, var.name)
  container_name = coalesce(var.container_name, var.name)
  host_port      = coalesce(var.host_port, var.container_port)
  log_group_name = coalesce(var.log_group_name, "/ecs/${var.name}")

  cluster_tags = merge(
    {
      Name        = "${var.name}-cluster"
      Environment = var.environment
    },
    var.tags,
  )

  task_definition_tags = merge(
    {
      Name        = var.name
      Environment = var.environment
    },
    var.tags,
  )

  service_tags = merge(
    {
      Name        = "${var.name}-service"
      Environment = var.environment
    },
    var.tags,
  )

  log_group_tags = merge(
    {
      Name        = "${var.name}-logs"
      Environment = var.environment
    },
    var.tags,
    var.log_group_tags,
  )
}

resource "aws_cloudwatch_log_group" "main" {
  count = var.create_log_group ? 1 : 0

  name              = local.log_group_name
  retention_in_days = var.log_retention_in_days
  tags              = local.log_group_tags
}

resource "aws_ecs_cluster" "main" {
  name = local.cluster_name

  setting {
    name  = "containerInsights"
    value = var.container_insights
  }

  tags = local.cluster_tags
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  count = length(var.capacity_provider_strategy) > 0 ? 1 : 0

  cluster_name       = aws_ecs_cluster.main.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]
}

resource "aws_ecs_task_definition" "main" {
  family                   = local.task_family
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = var.execution_role_arn
  task_role_arn            = var.task_role_arn

  runtime_platform {
    operating_system_family = var.operating_system_family
    cpu_architecture        = var.cpu_architecture
  }

  container_definitions = jsonencode([
    {
      name  = local.container_name
      image = var.image

      portMappings = [
        {
          containerPort = var.container_port
          hostPort      = local.host_port
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = local.log_group_name
          "awslogs-region"        = var.log_region
          "awslogs-stream-prefix" = var.log_stream_prefix
        }
      }

      environment = var.environment_variables
      secrets     = var.secrets
      healthCheck = var.health_check
      essential   = var.essential
    }
  ])

  tags = local.task_definition_tags
}

resource "aws_ecs_service" "main" {
  name            = local.service_name
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.main.arn
  desired_count   = var.desired_count
  launch_type     = length(var.capacity_provider_strategy) > 0 ? null : "FARGATE"

  # Switching between launch_type and a capacity provider strategy on an
  # existing service is an in-place update only with a forced deployment.
  force_new_deployment = length(var.capacity_provider_strategy) > 0

  dynamic "capacity_provider_strategy" {
    for_each = var.capacity_provider_strategy

    content {
      capacity_provider = capacity_provider_strategy.value.capacity_provider
      weight            = capacity_provider_strategy.value.weight
      base              = capacity_provider_strategy.value.base
    }
  }

  deployment_minimum_healthy_percent = var.deployment_minimum_healthy_percent
  deployment_maximum_percent         = var.deployment_maximum_percent
  health_check_grace_period_seconds  = var.health_check_grace_period_seconds

  deployment_circuit_breaker {
    enable   = var.deployment_circuit_breaker_enable
    rollback = var.deployment_circuit_breaker_rollback
  }

  network_configuration {
    security_groups  = [var.security_group_id]
    subnets          = var.subnet_ids
    assign_public_ip = var.assign_public_ip
  }

  service_registries {
    registry_arn = var.cloudmap_service_arn
    port         = var.container_port
  }

  tags = local.service_tags

  depends_on = [aws_ecs_cluster_capacity_providers.main]
}
