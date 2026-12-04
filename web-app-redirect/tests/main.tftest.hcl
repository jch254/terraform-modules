# Plan-only tests. The AWS provider is mocked, so no credentials or real
# resources are needed. The module does not pin a provider version, so the
# tests run against whichever hashicorp/aws version init resolves.

mock_provider "aws" {}

variables {
  source_dns_name      = "source.example.com"
  destination_dns_name = "example.com"
}

run "defaults" {
  command = plan

  assert {
    condition     = aws_s3_bucket.redirect_bucket.bucket == "source.example.com"
    error_message = "The bucket name must be var.source_dns_name."
  }

  assert {
    condition     = aws_s3_bucket.redirect_bucket.acl == "public-read"
    error_message = "The bucket ACL must be public-read."
  }

  assert {
    condition     = aws_s3_bucket.redirect_bucket.force_destroy == true
    error_message = "The bucket must allow force destroy."
  }

  assert {
    condition     = aws_s3_bucket.redirect_bucket.website[0].redirect_all_requests_to == "example.com"
    error_message = "The bucket must redirect all requests to var.destination_dns_name."
  }

  assert {
    condition     = jsondecode(aws_s3_bucket.redirect_bucket.policy).Statement[0].Effect == "Allow"
    error_message = "The bucket policy statement must be an Allow."
  }

  assert {
    condition     = jsondecode(aws_s3_bucket.redirect_bucket.policy).Statement[0].Principal == "*"
    error_message = "The bucket policy must apply to all principals."
  }

  assert {
    condition     = jsondecode(aws_s3_bucket.redirect_bucket.policy).Statement[0].Action == "s3:GetObject"
    error_message = "The bucket policy must allow only s3:GetObject."
  }

  assert {
    condition     = jsondecode(aws_s3_bucket.redirect_bucket.policy).Statement[0].Resource == ["arn:aws:s3:::source.example.com/*"]
    error_message = "The bucket policy must cover the objects of the redirect bucket."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.enabled == true
    error_message = "The distribution must be enabled."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.aliases == toset(["source.example.com"])
    error_message = "The distribution alias must be var.source_dns_name."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.price_class == "PriceClass_All"
    error_message = "The price class must be PriceClass_All."
  }

  assert {
    condition     = one(aws_cloudfront_distribution.cdn.origin).origin_id == "redirect_bucket_origin"
    error_message = "The origin id must be redirect_bucket_origin."
  }

  assert {
    condition     = one(aws_cloudfront_distribution.cdn.origin).custom_origin_config[0].origin_protocol_policy == "http-only"
    error_message = "The S3 website origin must be reached over HTTP only."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].target_origin_id == "redirect_bucket_origin"
    error_message = "The default cache behaviour must target the redirect bucket origin."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].viewer_protocol_policy == "redirect-to-https"
    error_message = "Viewers must be redirected to HTTPS."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].compress == true
    error_message = "Compression must be enabled."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].default_ttl == 3600
    error_message = "The default TTL must be 3600 seconds."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].max_ttl == 86400
    error_message = "The maximum TTL must be 86400 seconds."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].forwarded_values[0].query_string == true
    error_message = "Query strings must be forwarded to the origin."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.default_cache_behavior[0].forwarded_values[0].cookies[0].forward == "all"
    error_message = "All cookies must be forwarded to the origin."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].cloudfront_default_certificate == true
    error_message = "The default CloudFront certificate must be used when no ACM certificate is supplied."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].acm_certificate_arn == null
    error_message = "No ACM certificate should be set by default."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.restrictions[0].geo_restriction[0].restriction_type == "none"
    error_message = "There must be no geo restriction."
  }

  assert {
    condition     = length(aws_route53_record.redirect_route53_record) == 0
    error_message = "No Route 53 record should be created when route53_zone_id is not supplied."
  }
}

run "with_acm_certificate" {
  command = plan

  variables {
    acm_arn = "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].acm_certificate_arn == "arn:aws:acm:us-east-1:123456789012:certificate/11111111-2222-3333-4444-555555555555"
    error_message = "The viewer certificate must use var.acm_arn."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].ssl_support_method == "sni-only"
    error_message = "The ACM certificate must be served with SNI only."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].cloudfront_default_certificate == false
    error_message = "The default CloudFront certificate must not be used with an ACM certificate."
  }
}

run "empty_acm_arn_uses_default_certificate" {
  command = plan

  variables {
    acm_arn = ""
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].cloudfront_default_certificate == true
    error_message = "An empty acm_arn must be treated the same as no certificate."
  }

  assert {
    condition     = aws_cloudfront_distribution.cdn.viewer_certificate[0].acm_certificate_arn == null
    error_message = "An empty acm_arn must not be passed to the distribution."
  }
}

run "with_route53_record" {
  command = plan

  variables {
    route53_zone_id = "Z0123456789EXAMPLE"
  }

  assert {
    condition     = length(aws_route53_record.redirect_route53_record) == 1
    error_message = "A Route 53 record must be created when route53_zone_id is supplied."
  }

  assert {
    condition     = aws_route53_record.redirect_route53_record[0].zone_id == "Z0123456789EXAMPLE"
    error_message = "The record must be created in var.route53_zone_id."
  }

  assert {
    condition     = aws_route53_record.redirect_route53_record[0].name == "source.example.com"
    error_message = "The record name must be var.source_dns_name."
  }

  assert {
    condition     = aws_route53_record.redirect_route53_record[0].type == "A"
    error_message = "The record must be an A record."
  }

  assert {
    condition     = aws_route53_record.redirect_route53_record[0].alias[0].evaluate_target_health == false
    error_message = "The alias must not evaluate target health."
  }
}

run "empty_route53_zone_id" {
  command = plan

  variables {
    route53_zone_id = ""
  }

  assert {
    condition     = length(aws_route53_record.redirect_route53_record) == 0
    error_message = "No Route 53 record should be created when route53_zone_id is empty."
  }
}
