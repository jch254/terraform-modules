# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name   = "example-app"
  vpc_id = "vpc-0123456789abcdef0"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_service_discovery_private_dns_namespace.main.name == "example-app.local"
    error_message = "The namespace name must default to <name>.local."
  }

  assert {
    condition     = aws_service_discovery_private_dns_namespace.main.vpc == "vpc-0123456789abcdef0"
    error_message = "The namespace must be associated with var.vpc_id."
  }

  assert {
    condition     = aws_service_discovery_private_dns_namespace.main.tags == tomap({ Name = "example-app-namespace", Environment = "prod" })
    error_message = "The namespace must carry the default Name and Environment tags."
  }

  assert {
    condition     = aws_service_discovery_service.main.name == "example-app-service"
    error_message = "The service name must default to <name>-service."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].routing_policy == "MULTIVALUE"
    error_message = "The routing policy must default to MULTIVALUE."
  }

  assert {
    condition     = length(aws_service_discovery_service.main.dns_config[0].dns_records) == 1
    error_message = "Exactly one DNS record must be configured."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].dns_records[0].type == "SRV"
    error_message = "The DNS record type must default to SRV."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].dns_records[0].ttl == 1
    error_message = "The DNS record TTL must default to 1 second."
  }

  assert {
    condition     = aws_service_discovery_service.main.health_check_custom_config[0].failure_threshold == 1
    error_message = "The custom health check failure threshold must default to 1."
  }

  assert {
    condition     = aws_service_discovery_service.main.tags == tomap({ Name = "example-app-discovery-service", Environment = "prod" })
    error_message = "The service must carry the default Name and Environment tags."
  }

  assert {
    condition     = output.namespace_name == "example-app.local"
    error_message = "The namespace_name output must match the namespace name."
  }

  assert {
    condition     = output.service_name == "example-app-service"
    error_message = "The service_name output must match the service name."
  }
}

run "custom_names" {
  command = plan

  variables {
    namespace_name = "internal.example.com"
    service_name   = "api"
  }

  assert {
    condition     = aws_service_discovery_private_dns_namespace.main.name == "internal.example.com"
    error_message = "The namespace name must follow var.namespace_name when set."
  }

  assert {
    condition     = aws_service_discovery_service.main.name == "api"
    error_message = "The service name must follow var.service_name when set."
  }

  assert {
    condition     = output.namespace_name == "internal.example.com"
    error_message = "The namespace_name output must follow var.namespace_name."
  }

  assert {
    condition     = output.service_name == "api"
    error_message = "The service_name output must follow var.service_name."
  }

  assert {
    condition     = aws_service_discovery_private_dns_namespace.main.tags["Name"] == "example-app-namespace"
    error_message = "The namespace Name tag must still be derived from var.name."
  }

  assert {
    condition     = aws_service_discovery_service.main.tags["Name"] == "example-app-discovery-service"
    error_message = "The service Name tag must still be derived from var.name."
  }
}

run "dns_and_health_overrides" {
  command = plan

  variables {
    dns_record_type   = "A"
    dns_record_ttl    = 60
    routing_policy    = "WEIGHTED"
    failure_threshold = 3
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].dns_records[0].type == "A"
    error_message = "The DNS record type must follow var.dns_record_type."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].dns_records[0].ttl == 60
    error_message = "The DNS record TTL must follow var.dns_record_ttl."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].routing_policy == "WEIGHTED"
    error_message = "The routing policy must follow var.routing_policy."
  }

  assert {
    condition     = aws_service_discovery_service.main.health_check_custom_config[0].failure_threshold == 3
    error_message = "The failure threshold must follow var.failure_threshold."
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
    condition     = aws_service_discovery_private_dns_namespace.main.tags == tomap({ Name = "example-app-namespace", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the namespace defaults, and Environment must follow var.environment."
  }

  assert {
    condition     = aws_service_discovery_service.main.tags == tomap({ Name = "example-app-discovery-service", Environment = "staging", Project = "example" })
    error_message = "Caller tags must merge with the service defaults, and Environment must follow var.environment."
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
    condition     = aws_service_discovery_private_dns_namespace.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default namespace tags."
  }

  assert {
    condition     = aws_service_discovery_service.main.tags == tomap({ Name = "custom-name", Environment = "custom-env" })
    error_message = "Caller tags must take precedence over the default service tags."
  }
}

# Ids and ARNs are computed, so the wiring between the namespace and the
# service is only known after a (mocked) apply.
run "wiring_after_apply" {
  command = apply

  assert {
    condition     = aws_service_discovery_service.main.namespace_id == aws_service_discovery_private_dns_namespace.main.id
    error_message = "The service must be registered in the module's namespace."
  }

  assert {
    condition     = aws_service_discovery_service.main.dns_config[0].namespace_id == aws_service_discovery_private_dns_namespace.main.id
    error_message = "The DNS configuration must point at the module's namespace."
  }

  assert {
    condition     = output.namespace_id == aws_service_discovery_private_dns_namespace.main.id
    error_message = "The namespace_id output must be the namespace id."
  }

  assert {
    condition     = output.namespace_arn == aws_service_discovery_private_dns_namespace.main.arn
    error_message = "The namespace_arn output must be the namespace ARN."
  }

  assert {
    condition     = output.service_id == aws_service_discovery_service.main.id
    error_message = "The service_id output must be the service id."
  }

  assert {
    condition     = output.service_arn == aws_service_discovery_service.main.arn
    error_message = "The service_arn output must be the service ARN."
  }
}
