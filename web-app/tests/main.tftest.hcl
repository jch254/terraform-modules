# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed. The bucket policy document depends on ARNs that are
# only known after apply, so its content is not asserted here.

mock_provider "aws" {}

variables {
  bucket_name = "example-app"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_s3_bucket.this.bucket == "example-app"
    error_message = "The bucket name must come from var.bucket_name."
  }

  assert {
    condition     = aws_s3_bucket.this.force_destroy == true
    error_message = "force_destroy must default to true."
  }

  assert {
    condition     = aws_s3_bucket.this.tags == tomap({ Name = "example-app" })
    error_message = "The bucket Name tag must default to var.bucket_name."
  }

  assert {
    condition     = aws_s3_bucket_ownership_controls.this.rule[0].object_ownership == "BucketOwnerEnforced"
    error_message = "Bucket object ownership must be BucketOwnerEnforced."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_acls == true
    error_message = "Public ACLs must be blocked."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.block_public_policy == true
    error_message = "Public bucket policies must be blocked."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.ignore_public_acls == true
    error_message = "Public ACLs must be ignored."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.this.restrict_public_buckets == true
    error_message = "Public bucket access must be restricted."
  }

  assert {
    condition     = aws_cloudfront_origin_access_control.this.name == "example-app-oac"
    error_message = "The origin access control name must be var.bucket_name with the oac suffix."
  }

  assert {
    condition     = aws_cloudfront_origin_access_control.this.origin_access_control_origin_type == "s3"
    error_message = "The origin access control must be for an S3 origin."
  }

  assert {
    condition     = aws_cloudfront_origin_access_control.this.signing_behavior == "always"
    error_message = "The origin access control must always sign requests."
  }

  assert {
    condition     = aws_cloudfront_origin_access_control.this.signing_protocol == "sigv4"
    error_message = "The origin access control must sign with sigv4."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.enabled == true
    error_message = "The distribution must be enabled."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.is_ipv6_enabled == true
    error_message = "The distribution must have IPv6 enabled."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.comment == "example-app"
    error_message = "The distribution comment must be var.bucket_name."
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.aliases) == 0
    error_message = "The distribution must have no aliases by default."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_root_object == "index.html"
    error_message = "The default root object must default to index.html."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.price_class == "PriceClass_All"
    error_message = "The price class must default to PriceClass_All."
  }

  assert {
    condition     = one(aws_cloudfront_distribution.this.origin).origin_id == "s3-example-app"
    error_message = "The origin id must be var.bucket_name with the s3 prefix."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].target_origin_id == "s3-example-app"
    error_message = "The default cache behaviour must target the S3 origin."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].viewer_protocol_policy == "redirect-to-https"
    error_message = "Viewers must be redirected to HTTPS."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].allowed_methods == toset(["GET", "HEAD", "OPTIONS"])
    error_message = "Only GET, HEAD and OPTIONS must be allowed."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].cached_methods == toset(["GET", "HEAD"])
    error_message = "Only GET and HEAD must be cached."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].compress == true
    error_message = "Compression must be enabled."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_cache_behavior[0].cache_policy_id == "658327ea-f89d-4fab-a63d-7e88639e58f6"
    error_message = "The AWS managed CachingOptimized cache policy must be used."
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.default_cache_behavior[0].function_association) == 0
    error_message = "No CloudFront Function should be associated by default."
  }

  assert {
    condition     = length(aws_cloudfront_function.directory_index) == 0
    error_message = "The directory index function must not be created by default."
  }

  assert {
    condition     = toset([for response in aws_cloudfront_distribution.this.custom_error_response : response.error_code]) == toset([403, 404])
    error_message = "Both 403 and 404 must be mapped to the SPA fallback by default."
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.response_code == 200])
    error_message = "The SPA fallback must respond with HTTP 200."
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.response_page_path == "/index.html"])
    error_message = "The SPA fallback path must default to /index.html."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate == true
    error_message = "The default CloudFront certificate must be used when no ACM certificate is supplied."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].acm_certificate_arn == null
    error_message = "No ACM certificate should be set by default."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.restrictions[0].geo_restriction[0].restriction_type == "none"
    error_message = "There must be no geo restriction."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.tags == tomap({ Name = "example-app" })
    error_message = "The distribution Name tag must default to var.bucket_name."
  }

  assert {
    condition     = output.directory_index_function_arn == null
    error_message = "The directory_index_function_arn output must be null when the rewrite is disabled."
  }
}

run "overrides" {
  command = plan

  variables {
    price_class         = "PriceClass_100"
    default_root_object = "home.html"
    force_destroy       = false
    tags = {
      Name    = "ignored"
      Project = "example"
    }
  }

  assert {
    condition     = aws_cloudfront_distribution.this.price_class == "PriceClass_100"
    error_message = "The price class must follow var.price_class."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.default_root_object == "home.html"
    error_message = "The default root object must follow var.default_root_object."
  }

  assert {
    condition     = aws_s3_bucket.this.force_destroy == false
    error_message = "force_destroy must follow var.force_destroy."
  }

  assert {
    condition     = aws_s3_bucket.this.tags == tomap({ Name = "example-app", Project = "example" })
    error_message = "Caller tags must be merged on the bucket, with the Name tag fixed to var.bucket_name."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.tags == tomap({ Name = "example-app", Project = "example" })
    error_message = "Caller tags must be merged on the distribution, with the Name tag fixed to var.bucket_name."
  }
}

run "custom_domain" {
  command = plan

  variables {
    dns_names = ["app.example.com", "www.example.com"]
    acm_arn   = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
  }

  assert {
    condition     = aws_cloudfront_distribution.this.aliases == toset(["app.example.com", "www.example.com"])
    error_message = "The distribution aliases must come from var.dns_names."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].acm_certificate_arn == "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
    error_message = "The viewer certificate must use var.acm_arn."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].ssl_support_method == "sni-only"
    error_message = "The ACM certificate must be served with SNI only."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].minimum_protocol_version == "TLSv1.2_2021"
    error_message = "The minimum protocol version must be TLSv1.2_2021 with an ACM certificate."
  }

  assert {
    condition     = aws_cloudfront_distribution.this.viewer_certificate[0].cloudfront_default_certificate == null
    error_message = "The default CloudFront certificate must not be used with an ACM certificate."
  }
}

run "aliases_without_certificate_rejected" {
  command = plan

  variables {
    dns_names = ["app.example.com"]
  }

  expect_failures = [aws_cloudfront_distribution.this]
}

run "aliases_with_empty_certificate_rejected" {
  command = plan

  variables {
    dns_names = ["app.example.com"]
    acm_arn   = ""
  }

  expect_failures = [aws_cloudfront_distribution.this]
}

run "spa_fallback_and_not_found_page_rejected" {
  command = plan

  variables {
    not_found_page_path = "/404.html"
  }

  expect_failures = [aws_cloudfront_distribution.this]
}

run "spa_fallback_disabled" {
  command = plan

  variables {
    spa_fallback_path = ""
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.custom_error_response) == 0
    error_message = "No custom error responses should be set when both fallback modes are disabled."
  }
}

run "custom_spa_fallback_path" {
  command = plan

  variables {
    spa_fallback_path = "/app.html"
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.response_page_path == "/app.html"])
    error_message = "The SPA fallback path must follow var.spa_fallback_path."
  }
}

run "not_found_page" {
  command = plan

  variables {
    spa_fallback_path   = ""
    not_found_page_path = "/404.html"
  }

  assert {
    condition     = toset([for response in aws_cloudfront_distribution.this.custom_error_response : response.error_code]) == toset([403, 404])
    error_message = "Both 403 and 404 must be mapped to the not found page."
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.response_code == 404])
    error_message = "The not found page must respond with HTTP 404."
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.response_page_path == "/404.html"])
    error_message = "The not found page path must follow var.not_found_page_path."
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.error_caching_min_ttl == 10])
    error_message = "The error caching TTL must default to 10 seconds."
  }
}

run "not_found_page_caching_ttl" {
  command = plan

  variables {
    spa_fallback_path               = ""
    not_found_page_path             = "/404.html"
    not_found_error_caching_min_ttl = 300
  }

  assert {
    condition     = alltrue([for response in aws_cloudfront_distribution.this.custom_error_response : response.error_caching_min_ttl == 300])
    error_message = "The error caching TTL must follow var.not_found_error_caching_min_ttl."
  }
}

run "directory_index_rewrite" {
  command = plan

  variables {
    bucket_name             = "www.example.com"
    directory_index_rewrite = true
  }

  assert {
    condition     = length(aws_cloudfront_function.directory_index) == 1
    error_message = "The directory index function must be created when directory_index_rewrite is true."
  }

  assert {
    condition     = aws_cloudfront_function.directory_index[0].name == "www-example-com-directory-index"
    error_message = "Characters that are not valid in a function name must be replaced with hyphens."
  }

  assert {
    condition     = aws_cloudfront_function.directory_index[0].runtime == "cloudfront-js-2.0"
    error_message = "The function runtime must be cloudfront-js-2.0."
  }

  assert {
    condition     = aws_cloudfront_function.directory_index[0].publish == true
    error_message = "The function must be published."
  }

  assert {
    condition     = aws_cloudfront_function.directory_index[0].comment == "Directory index rewrite for www.example.com"
    error_message = "The function comment must include var.bucket_name."
  }

  assert {
    condition     = strcontains(aws_cloudfront_function.directory_index[0].code, "function handler(event)")
    error_message = "The function code must be loaded from functions/directory-index.js."
  }

  assert {
    condition     = length(aws_cloudfront_distribution.this.default_cache_behavior[0].function_association) == 1
    error_message = "The function must be associated with the default cache behaviour."
  }

  assert {
    condition     = one(aws_cloudfront_distribution.this.default_cache_behavior[0].function_association).event_type == "viewer-request"
    error_message = "The function must run on viewer-request events."
  }
}

# A 60 character bucket name is the longest the module accepts, because the
# origin access control name (bucket name plus "-oac") is limited to 64.
run "directory_index_function_name_truncated" {
  command = plan

  variables {
    bucket_name             = "example-app-with-a-long-bucket-name-for-static-site-hosting0"
    directory_index_rewrite = true
  }

  assert {
    condition     = length(aws_cloudfront_function.directory_index[0].name) == 64
    error_message = "The function name must be truncated to 64 characters."
  }

  assert {
    condition     = aws_cloudfront_function.directory_index[0].name == "example-app-with-a-long-bucket-name-for-static-site-hosting0-dir"
    error_message = "The truncated function name must keep the first 64 characters of the full name."
  }
}
