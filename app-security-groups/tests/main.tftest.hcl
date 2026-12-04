# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  name   = "example-app"
  vpc_id = "vpc-0123456789abcdef0"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_security_group.vpc_link.name == "example-app-vpc-link-sg"
    error_message = "The VPC Link security group name must be <name>-vpc-link-sg."
  }

  assert {
    condition     = aws_security_group.ecs.name == "example-app-ecs-sg"
    error_message = "The ECS security group name must be <name>-ecs-sg."
  }

  assert {
    condition     = aws_security_group.vpc_link.vpc_id == "vpc-0123456789abcdef0"
    error_message = "The VPC Link security group must be created in var.vpc_id."
  }

  assert {
    condition     = aws_security_group.ecs.vpc_id == "vpc-0123456789abcdef0"
    error_message = "The ECS security group must be created in var.vpc_id."
  }

  assert {
    condition     = aws_security_group.vpc_link.tags == tomap({ Name = "example-app-vpc-link-sg", Environment = "prod" })
    error_message = "The VPC Link security group must have the default Name and Environment tags."
  }

  assert {
    condition     = aws_security_group.ecs.tags == tomap({ Name = "example-app-ecs-sg", Environment = "prod" })
    error_message = "The ECS security group must have the default Name and Environment tags."
  }

  assert {
    condition     = length(aws_security_group.vpc_link.egress) == 1
    error_message = "The VPC Link security group must have exactly one egress rule."
  }

  assert {
    condition     = one(aws_security_group.vpc_link.egress).protocol == "-1"
    error_message = "The VPC Link security group must allow egress on all protocols."
  }

  assert {
    condition     = one(aws_security_group.vpc_link.egress).cidr_blocks == tolist(["0.0.0.0/0"])
    error_message = "The VPC Link security group must allow egress to anywhere."
  }

  assert {
    condition     = output.vpc_link_security_group_name == "example-app-vpc-link-sg"
    error_message = "The vpc_link_security_group_name output must be the VPC Link security group name."
  }

  assert {
    condition     = output.ecs_security_group_name == "example-app-ecs-sg"
    error_message = "The ecs_security_group_name output must be the ECS security group name."
  }
}

run "ecs_rules_default_port" {
  command = apply

  assert {
    condition     = length(aws_security_group.ecs.ingress) == 1
    error_message = "The ECS security group must have exactly one ingress rule."
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).from_port == 3000
    error_message = "The ECS ingress rule must start at the default container port 3000."
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).to_port == 3000
    error_message = "The ECS ingress rule must end at the default container port 3000."
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).protocol == "tcp"
    error_message = "The ECS ingress rule must be TCP."
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).security_groups == toset([aws_security_group.vpc_link.id])
    error_message = "ECS ingress must be allowed only from the VPC Link security group."
  }

  assert {
    condition     = length(coalesce(one(aws_security_group.ecs.ingress).cidr_blocks, [])) == 0
    error_message = "ECS ingress must not be open to any CIDR range."
  }

  assert {
    condition     = one(aws_security_group.ecs.egress).protocol == "-1"
    error_message = "The ECS security group must allow egress on all protocols."
  }

  assert {
    condition     = one(aws_security_group.ecs.egress).cidr_blocks == tolist(["0.0.0.0/0"])
    error_message = "The ECS security group must allow egress to anywhere."
  }

  assert {
    condition     = output.vpc_link_security_group_id == aws_security_group.vpc_link.id
    error_message = "The vpc_link_security_group_id output must be the VPC Link security group ID."
  }

  assert {
    condition     = output.ecs_security_group_id == aws_security_group.ecs.id
    error_message = "The ecs_security_group_id output must be the ECS security group ID."
  }
}

run "custom_container_port" {
  command = apply

  variables {
    container_port = 8080
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).from_port == 8080
    error_message = "The ECS ingress rule must start at var.container_port."
  }

  assert {
    condition     = one(aws_security_group.ecs.ingress).to_port == 8080
    error_message = "The ECS ingress rule must end at var.container_port."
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
    condition     = aws_security_group.vpc_link.tags == tomap({ Name = "example-app-vpc-link-sg", Environment = "staging", Project = "example" })
    error_message = "The VPC Link tags must follow var.environment and include extra tags."
  }

  assert {
    condition     = aws_security_group.ecs.tags == tomap({ Name = "example-app-ecs-sg", Environment = "staging", Project = "example" })
    error_message = "The ECS tags must follow var.environment and include extra tags."
  }
}

run "tags_merge_over_defaults" {
  command = plan

  variables {
    tags = {
      Name        = "custom-name"
      Environment = "custom-env"
    }
  }

  assert {
    condition     = aws_security_group.vpc_link.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must merge over the default VPC Link tags."
  }

  assert {
    condition     = aws_security_group.ecs.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must merge over the default ECS tags."
  }

  assert {
    condition     = aws_security_group.ecs.name == "example-app-ecs-sg"
    error_message = "A Name tag override must not change the security group name."
  }
}
