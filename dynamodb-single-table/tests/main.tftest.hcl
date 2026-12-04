# The AWS provider is mocked, so no credentials or real resources are needed.
# Runs use plan where values are known from configuration, and apply against
# the mock where a computed value is needed.

mock_provider "aws" {}

variables {
  name = "example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_dynamodb_table.main.name == "example-app"
    error_message = "The table name must come from var.name."
  }

  assert {
    condition     = aws_dynamodb_table.main.billing_mode == "PAY_PER_REQUEST"
    error_message = "Billing mode must default to PAY_PER_REQUEST."
  }

  assert {
    condition     = aws_dynamodb_table.main.hash_key == "PK"
    error_message = "The hash key must default to PK."
  }

  assert {
    condition     = aws_dynamodb_table.main.range_key == "SK"
    error_message = "The range key must default to SK."
  }

  assert {
    condition     = aws_dynamodb_table.main.deletion_protection_enabled == true
    error_message = "Deletion protection must be enabled by default."
  }

  assert {
    condition     = tomap({ for a in aws_dynamodb_table.main.attribute : a.name => a.type }) == tomap({ PK = "S", SK = "S" })
    error_message = "The default attributes must be string PK and SK."
  }

  assert {
    condition     = length(aws_dynamodb_table.main.global_secondary_index) == 0
    error_message = "No global secondary indexes should be created by default."
  }

  assert {
    condition     = aws_dynamodb_table.main.ttl[0].enabled == true
    error_message = "TTL must be enabled by default."
  }

  assert {
    condition     = aws_dynamodb_table.main.ttl[0].attribute_name == "ttl"
    error_message = "The TTL attribute must default to ttl."
  }

  assert {
    condition     = aws_dynamodb_table.main.point_in_time_recovery[0].enabled == true
    error_message = "Point-in-time recovery must be enabled by default."
  }

  assert {
    condition     = aws_dynamodb_table.main.tags == tomap({ Name = "example-app" })
    error_message = "The Name tag must default to var.name."
  }

  assert {
    condition     = output.table_name == "example-app"
    error_message = "The table_name output must be the table name."
  }

  assert {
    condition     = output.table_hash_key == "PK"
    error_message = "The table_hash_key output must be the hash key."
  }

  assert {
    condition     = output.table_range_key == "SK"
    error_message = "The table_range_key output must be the range key."
  }
}

run "overrides" {
  command = plan

  variables {
    hash_key  = "id"
    range_key = "createdAt"
    attributes = [
      { name = "id", type = "S" },
      { name = "createdAt", type = "N" },
    ]
    ttl_enabled                    = false
    ttl_attribute_name             = "expiresAt"
    point_in_time_recovery_enabled = false
    deletion_protection_enabled    = false
  }

  assert {
    condition     = aws_dynamodb_table.main.hash_key == "id"
    error_message = "The hash key must follow var.hash_key."
  }

  assert {
    condition     = aws_dynamodb_table.main.range_key == "createdAt"
    error_message = "The range key must follow var.range_key."
  }

  assert {
    condition     = tomap({ for a in aws_dynamodb_table.main.attribute : a.name => a.type }) == tomap({ id = "S", createdAt = "N" })
    error_message = "The attributes must follow var.attributes."
  }

  assert {
    condition     = aws_dynamodb_table.main.ttl[0].enabled == false
    error_message = "TTL must follow var.ttl_enabled."
  }

  assert {
    condition     = aws_dynamodb_table.main.ttl[0].attribute_name == "expiresAt"
    error_message = "The TTL attribute must follow var.ttl_attribute_name."
  }

  assert {
    condition     = aws_dynamodb_table.main.point_in_time_recovery[0].enabled == false
    error_message = "Point-in-time recovery must follow var.point_in_time_recovery_enabled."
  }

  assert {
    condition     = aws_dynamodb_table.main.deletion_protection_enabled == false
    error_message = "Deletion protection must follow var.deletion_protection_enabled."
  }

  assert {
    condition     = output.table_hash_key == "id"
    error_message = "The table_hash_key output must follow var.hash_key."
  }

  assert {
    condition     = output.table_range_key == "createdAt"
    error_message = "The table_range_key output must follow var.range_key."
  }
}

# Index blocks carry computed attributes, so the set is only known after apply.
run "global_secondary_indexes" {
  command = apply

  variables {
    attributes = [
      { name = "PK", type = "S" },
      { name = "SK", type = "S" },
      { name = "GSI1PK", type = "S" },
      { name = "GSI1SK", type = "S" },
      { name = "email", type = "S" },
    ]
    global_secondary_indexes = [
      {
        name      = "GSI1"
        hash_key  = "GSI1PK"
        range_key = "GSI1SK"
      },
      {
        name               = "by-email"
        hash_key           = "email"
        projection_type    = "INCLUDE"
        non_key_attributes = ["displayName"]
      },
    ]
  }

  assert {
    condition     = length(aws_dynamodb_table.main.global_secondary_index) == 2
    error_message = "One index must be created per entry in var.global_secondary_indexes."
  }

  assert {
    condition     = length(aws_dynamodb_table.main.attribute) == 5
    error_message = "Index key attributes must be declared on the table."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "GSI1"]).hash_key == "GSI1PK"
    error_message = "The index hash key must follow the supplied hash_key."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "GSI1"]).range_key == "GSI1SK"
    error_message = "The index range key must follow the supplied range_key."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "GSI1"]).projection_type == "ALL"
    error_message = "The index projection type must default to ALL."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "by-email"]).range_key == null
    error_message = "An index without a range_key must be hash-only."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "by-email"]).projection_type == "INCLUDE"
    error_message = "The index projection type must follow the supplied projection_type."
  }

  assert {
    condition     = one([for i in aws_dynamodb_table.main.global_secondary_index : i if i.name == "by-email"]).non_key_attributes == toset(["displayName"])
    error_message = "The index non-key attributes must follow the supplied non_key_attributes."
  }
}

run "tags_merge_over_default_name" {
  command = plan

  variables {
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_dynamodb_table.main.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }
}
