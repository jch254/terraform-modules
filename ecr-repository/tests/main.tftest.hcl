# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed.

mock_provider "aws" {}

variables {
  name = "example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_ecr_repository.main.name == "example-app"
    error_message = "The repository name must come from var.name."
  }

  assert {
    condition     = aws_ecr_repository.main.image_tag_mutability == "MUTABLE"
    error_message = "Tag mutability must default to MUTABLE."
  }

  assert {
    condition     = aws_ecr_repository.main.force_delete == false
    error_message = "force_delete must default to false."
  }

  assert {
    condition     = aws_ecr_repository.main.image_scanning_configuration[0].scan_on_push == true
    error_message = "Scan on push must default to true."
  }

  assert {
    condition     = aws_ecr_repository.main.tags == tomap({ Name = "example-app" })
    error_message = "The Name tag must default to var.name."
  }

  assert {
    condition     = length(aws_ecr_lifecycle_policy.main) == 0
    error_message = "No lifecycle policy should be created unless one is supplied."
  }
}

run "overrides" {
  command = plan

  variables {
    image_tag_mutability = "IMMUTABLE"
    scan_on_push         = false
    force_delete         = true
    tags = {
      Name    = "custom-name"
      Project = "example"
    }
  }

  assert {
    condition     = aws_ecr_repository.main.image_tag_mutability == "IMMUTABLE"
    error_message = "Tag mutability must follow var.image_tag_mutability."
  }

  assert {
    condition     = aws_ecr_repository.main.image_scanning_configuration[0].scan_on_push == false
    error_message = "Scan on push must follow var.scan_on_push."
  }

  assert {
    condition     = aws_ecr_repository.main.force_delete == true
    error_message = "force_delete must follow var.force_delete."
  }

  assert {
    condition     = aws_ecr_repository.main.tags == tomap({ Name = "custom-name", Project = "example" })
    error_message = "Caller tags must merge over the default Name tag."
  }
}

run "lifecycle_policy" {
  command = plan

  variables {
    lifecycle_policy_json = jsonencode({
      rules = [{
        rulePriority = 1
        description  = "Keep the last 3 images"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = 3
        }
        action = { type = "expire" }
      }]
    })
  }

  assert {
    condition     = length(aws_ecr_lifecycle_policy.main) == 1
    error_message = "A lifecycle policy must be created when lifecycle_policy_json is set."
  }

  assert {
    condition     = jsondecode(aws_ecr_lifecycle_policy.main[0].policy).rules[0].selection.countNumber == 3
    error_message = "The lifecycle policy must be passed through unchanged."
  }
}
