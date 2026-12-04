# Plan-only tests. The Cloudflare provider is mocked, so no credentials or
# real resources are needed.

mock_provider "cloudflare" {}

variables {
  zone_id = "0123456789abcdef0123456789abcdef"
}

run "defaults" {
  command = plan

  assert {
    condition     = cloudflare_ruleset.this.zone_id == "0123456789abcdef0123456789abcdef"
    error_message = "The ruleset zone must come from var.zone_id."
  }

  assert {
    condition     = cloudflare_ruleset.this.name == "default"
    error_message = "The ruleset name must default to default."
  }

  assert {
    condition     = cloudflare_ruleset.this.kind == "zone"
    error_message = "The ruleset kind must be zone."
  }

  assert {
    condition     = cloudflare_ruleset.this.phase == "http_response_headers_transform"
    error_message = "The ruleset must run in the response header transform phase."
  }

  assert {
    condition     = length(cloudflare_ruleset.this.rules) == 1
    error_message = "The ruleset must contain exactly one rule."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action == "rewrite"
    error_message = "The rule action must be rewrite."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].description == "Security Headers"
    error_message = "The rule description must default to Security Headers."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].expression == "true"
    error_message = "The rule expression must default to true so it applies to every response."
  }

  assert {
    condition = toset(keys(cloudflare_ruleset.this.rules[0].action_parameters.headers)) == toset([
      "Content-Security-Policy",
      "Permissions-Policy",
      "Referrer-Policy",
      "Strict-Transport-Security",
      "X-Content-Type-Options",
      "X-Frame-Options",
    ])
    error_message = "Only the six standard security headers should be set by default."
  }

  assert {
    condition     = alltrue([for header in values(cloudflare_ruleset.this.rules[0].action_parameters.headers) : header.operation == "set"])
    error_message = "Every standard header must use the set operation."
  }

  assert {
    condition     = startswith(cloudflare_ruleset.this.rules[0].action_parameters.headers["Content-Security-Policy"].value, "default-src 'self';")
    error_message = "The default Content-Security-Policy must start with default-src 'self'."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Permissions-Policy"].value == "camera=(), microphone=(), geolocation=(), payment=()"
    error_message = "Permissions-Policy must default to denying camera, microphone, geolocation and payment."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Referrer-Policy"].value == "strict-origin-when-cross-origin"
    error_message = "Referrer-Policy must default to strict-origin-when-cross-origin."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Strict-Transport-Security"].value == "max-age=31536000; includeSubDomains; preload"
    error_message = "Strict-Transport-Security must default to one year with includeSubDomains and preload."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Content-Type-Options"].value == "nosniff"
    error_message = "X-Content-Type-Options must default to nosniff."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Frame-Options"].value == "DENY"
    error_message = "X-Frame-Options must default to DENY."
  }

  assert {
    condition     = output.name == "default"
    error_message = "The name output must be the ruleset name."
  }

  assert {
    condition     = output.phase == "http_response_headers_transform"
    error_message = "The phase output must be the ruleset phase."
  }
}

run "rule_overrides" {
  command = plan

  variables {
    name        = "example-app-headers"
    description = "Example app headers"
    expression  = "(http.host eq \"app.example.com\")"
  }

  assert {
    condition     = cloudflare_ruleset.this.name == "example-app-headers"
    error_message = "The ruleset name must follow var.name."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].description == "Example app headers"
    error_message = "The rule description must follow var.description."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].expression == "(http.host eq \"app.example.com\")"
    error_message = "The rule expression must follow var.expression."
  }

  assert {
    condition     = output.name == "example-app-headers"
    error_message = "The name output must follow var.name."
  }
}

run "standard_header_overrides" {
  command = plan

  variables {
    content_security_policy   = "default-src 'none'"
    permissions_policy        = "camera=()"
    referrer_policy           = "no-referrer"
    strict_transport_security = "max-age=86400"
    x_content_type_options    = "example-value"
    x_frame_options           = "SAMEORIGIN"
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Content-Security-Policy"].value == "default-src 'none'"
    error_message = "Content-Security-Policy must follow var.content_security_policy."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Permissions-Policy"].value == "camera=()"
    error_message = "Permissions-Policy must follow var.permissions_policy."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Referrer-Policy"].value == "no-referrer"
    error_message = "Referrer-Policy must follow var.referrer_policy."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["Strict-Transport-Security"].value == "max-age=86400"
    error_message = "Strict-Transport-Security must follow var.strict_transport_security."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Content-Type-Options"].value == "example-value"
    error_message = "X-Content-Type-Options must follow var.x_content_type_options."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Frame-Options"].value == "SAMEORIGIN"
    error_message = "X-Frame-Options must follow var.x_frame_options."
  }
}

run "additional_headers" {
  command = plan

  variables {
    additional_headers = {
      "X-Example" = {
        value = "example"
      }
      # A remove operation takes no value. The value attribute is required by
      # the variable type, and the provider rejects an empty string, so null
      # is passed.
      "X-Powered-By" = {
        operation = "remove"
        value     = null
      }
      "X-Frame-Options" = {
        value = "SAMEORIGIN"
      }
    }
  }

  assert {
    condition     = length(cloudflare_ruleset.this.rules[0].action_parameters.headers) == 8
    error_message = "Additional headers must be merged with the six standard headers."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Example"].value == "example"
    error_message = "An additional header value must be passed through."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Example"].operation == "set"
    error_message = "An additional header operation must default to set."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Powered-By"].operation == "remove"
    error_message = "An additional header operation must follow the caller's value."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Frame-Options"].value == "SAMEORIGIN"
    error_message = "An additional header must take precedence over a standard header of the same name."
  }

  assert {
    condition     = cloudflare_ruleset.this.rules[0].action_parameters.headers["X-Content-Type-Options"].value == "nosniff"
    error_message = "Standard headers that are not overridden must keep their defaults."
  }
}
