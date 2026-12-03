# ecs-fargate-service

Manages an ECS Fargate cluster, task definition, service, and optionally the CloudWatch log group used by the task.

This module accepts IAM roles, security groups, subnets, Cloud Map service, image, environment variables, and secrets as inputs so application-specific values remain in the consuming stack. Set `create_log_group = true` to let the module own `/ecs/<name>` or pass `log_group_name` for an externally managed log group.

## Example

```hcl
module "ecs_fargate_service" {
  source = "git::https://github.com/jch254/terraform-modules.git//ecs-fargate-service?ref=<version>"

  name        = var.name
  environment = var.environment

  image              = "${module.ecr_repository.repository_url}:${var.image_tag}"
  cpu                = var.container_cpu
  memory             = var.container_memory
  execution_role_arn = module.app_runtime_iam.execution_role_arn
  task_role_arn      = module.app_runtime_iam.task_role_arn

  create_log_group       = true
  log_retention_in_days  = 7
  log_region             = var.region

  subnet_ids         = data.aws_subnets.public.ids
  security_group_id  = module.app_security_groups.ecs_security_group_id
  cloudmap_service_arn = module.cloudmap_private_service.service_arn

  environment_variables = [
    { name = "PORT", value = "3000" },
    { name = "DYNAMODB_TABLE", value = module.dynamodb_single_table.table_name },
    { name = "AWS_REGION", value = var.region },
  ]

  secrets = [
    { name = "COOKIE_SECRET", valueFrom = aws_ssm_parameter.cookie_secret.arn },
  ]

  tags = {
    Environment = var.environment
  }

  depends_on = [module.app_runtime_iam]
}
```

Defaults preserve the current reference-architecture deployment posture: Fargate, `awsvpc`, public subnet support with `assign_public_ip = true`, desired count `1`, deployment minimum healthy percent `100`, maximum percent `200`, health check grace period `60`, deployment circuit breaker enabled with rollback, disabled container insights, Linux/X86_64 runtime, container port `3000`, and the existing health check command.

## Fargate Spot

Pass `capacity_provider_strategy` to run the service on capacity providers instead of `launch_type = "FARGATE"`. The module then associates `FARGATE` and `FARGATE_SPOT` with the cluster and sets `force_new_deployment` on the service.

```hcl
  cpu_architecture = "ARM64"

  capacity_provider_strategy = [
    { capacity_provider = "FARGATE_SPOT", weight = 1 },
  ]
```

AWS provider 5.x plans a service replacement when an existing service moves from `launch_type` to a capacity provider strategy. To keep the service in place, switch the live service first (`aws ecs put-cluster-capacity-providers`, then `aws ecs update-service --capacity-provider-strategy ... --force-new-deployment`), refresh the service into state, then apply.

## Migration Notes

Move the ECS cluster, task definition, and service into this module before applying. ECS service replacement is not acceptable. A task definition revision can be acceptable only when the consumer migration explicitly justifies it, typically due to normalized container definition JSON, image tag changes, or intentional app configuration changes.

Expected move targets:

```hcl
moved { from = aws_ecs_cluster.main to = module.ecs_fargate_service.aws_ecs_cluster.main }
moved { from = aws_ecs_task_definition.main to = module.ecs_fargate_service.aws_ecs_task_definition.main }
moved { from = aws_ecs_service.main to = module.ecs_fargate_service.aws_ecs_service.main }
moved { from = module.app_log_group.aws_cloudwatch_log_group.main to = module.ecs_fargate_service.aws_cloudwatch_log_group.main[0] }
```

During consumer migration, confirm subnet ordering, security group ID, service registry ARN, task family, service name, and deployment settings all remain unchanged.
