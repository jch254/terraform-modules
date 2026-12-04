# Plan-only tests. The Cloudflare provider is mocked, so no credentials or
# real resources are needed.

mock_provider "cloudflare" {}

variables {
  zone_id = "0123456789abcdef0123456789abcdef"
  records = {
    www = {
      name    = "www.example.com"
      type    = "CNAME"
      content = "example.com"
    }
  }
}

run "defaults" {
  command = plan

  assert {
    condition     = length(cloudflare_dns_record.this) == 1
    error_message = "One DNS record must be created per entry in var.records."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].zone_id == "0123456789abcdef0123456789abcdef"
    error_message = "The record zone must come from var.zone_id."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].name == "www.example.com"
    error_message = "The record name must be passed through."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].type == "CNAME"
    error_message = "The record type must be passed through."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].content == "example.com"
    error_message = "The record content must be passed through."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].proxied == false
    error_message = "proxied must default to false."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].ttl == 1
    error_message = "ttl must default to 1 (automatic)."
  }

  assert {
    condition     = cloudflare_dns_record.this["www"].priority == null
    error_message = "priority must be unset by default."
  }

  assert {
    condition     = output.record_names["www"] == "www.example.com"
    error_message = "The record_names output must map each record key to its name."
  }
}

run "multiple_records_with_overrides" {
  command = plan

  variables {
    records = {
      apex = {
        name    = "example.com"
        type    = "A"
        content = "192.0.2.10"
        proxied = true
      }
      mail = {
        name     = "example.com"
        type     = "MX"
        content  = "mail.example.com"
        priority = 10
        ttl      = 3600
      }
    }
  }

  assert {
    condition     = toset(keys(cloudflare_dns_record.this)) == toset(["apex", "mail"])
    error_message = "Records must be keyed by the caller's record keys."
  }

  assert {
    condition     = cloudflare_dns_record.this["apex"].proxied == true
    error_message = "proxied must follow the record's proxied value."
  }

  assert {
    condition     = cloudflare_dns_record.this["mail"].priority == 10
    error_message = "priority must follow the record's priority value."
  }

  assert {
    condition     = cloudflare_dns_record.this["mail"].ttl == 3600
    error_message = "ttl must follow the record's ttl value."
  }

  assert {
    condition     = cloudflare_dns_record.this["mail"].proxied == false
    error_message = "proxied must stay false for a record that does not set it."
  }

  assert {
    condition     = toset(keys(output.record_names)) == toset(["apex", "mail"])
    error_message = "The record_names output must include every record key."
  }

  assert {
    condition     = output.records["mail"].type == "MX"
    error_message = "The records output must expose each record's type."
  }

  assert {
    condition     = output.records["mail"].content == "mail.example.com"
    error_message = "The records output must expose each record's content."
  }

  assert {
    condition     = output.records["mail"].priority == 10
    error_message = "The records output must expose each record's priority."
  }

  assert {
    condition     = output.records["apex"].proxied == true
    error_message = "The records output must expose each record's proxied value."
  }
}

run "no_records" {
  command = plan

  variables {
    records = {}
  }

  assert {
    condition     = length(cloudflare_dns_record.this) == 0
    error_message = "No DNS records should be created when var.records is empty."
  }

  assert {
    condition     = length(output.record_ids) == 0
    error_message = "The record_ids output must be empty when var.records is empty."
  }
}
