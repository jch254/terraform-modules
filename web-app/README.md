# web-app

Static site hosting (SPA or multi-page) on S3 (private, BucketOwnerEnforced) fronted by a
CloudFront distribution that authenticates to S3 via Origin Access Control.

DNS is the caller's responsibility — the module exposes
`cloudfront_domain_name` so the caller can wire up Route 53, Cloudflare, or
any other DNS provider as a CNAME / alias.

When `dns_names` is non-empty, the caller must pass a us-east-1 ACM
certificate ARN covering all of those names. CloudFront will not accept
custom aliases without one.

## SPA vs multi-page sites

By default the module is in SPA mode: every 403/404 from S3 is answered with
`spa_fallback_path` (`/index.html`) and HTTP 200, so client-side routing works.

Multi-page static sites (Astro, Hugo, Eleventy and so on, with
`/path/index.html` files) need two things the S3 REST origin does not do on
its own:

- `directory_index_rewrite = true` attaches a viewer-request CloudFront
  Function (`functions/directory-index.js`). `/blog/` is rewritten to
  `/blog/index.html`, and an extensionless `/blog` is 301-redirected to
  `/blog/` with its query string kept. URIs whose last segment has a dot
  (`/rss.xml`, `/_astro/app.js`) pass through unchanged.
- `not_found_page_path = "/404.html"` (with `spa_fallback_path = ""`) serves
  that page with a real HTTP 404 for missing paths.

```hcl
module "site" {
  source = "github.com/jch254/terraform-modules//web-app?ref=<tag>"

  bucket_name = "example-site"
  dns_names   = ["example.com"]
  acm_arn     = aws_acm_certificate_validation.site.certificate_arn

  directory_index_rewrite = true
  spa_fallback_path       = ""
  not_found_page_path     = "/404.html"
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| bucket_name | Deployment S3 bucket name and CloudFront origin id. | string | n/a | yes |
| dns_names | CloudFront alias CNAMEs. | list(string) | `[]` | no |
| acm_arn | us-east-1 ACM certificate ARN. Required when `dns_names` is non-empty. | string | `null` | conditional |
| price_class | CloudFront price class. | string | `PriceClass_All` | no |
| default_root_object | Object served at the distribution root. | string | `index.html` | no |
| spa_fallback_path | Path returned with HTTP 200 for 403/404 responses (set empty to disable). | string | `/index.html` | no |
| directory_index_rewrite | Attach the directory index viewer-request CloudFront Function (multi-page sites). | bool | `false` | no |
| not_found_page_path | Path served with HTTP 404 for 403/404 responses. Mutually exclusive with `spa_fallback_path`. | string | `null` | no |
| not_found_error_caching_min_ttl | Seconds CloudFront caches 403/404 responses when `not_found_page_path` is set. | number | `10` | no |
| force_destroy | Force-destroy the S3 bucket on destroy. | bool | `true` | no |
| tags | Additional resource tags. | map(string) | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| s3_bucket_id | Deployment S3 bucket name. |
| s3_bucket_arn | Deployment S3 bucket ARN. |
| cloudfront_distribution_id | CloudFront distribution ID (use for invalidations). |
| cloudfront_distribution_arn | CloudFront distribution ARN. |
| cloudfront_domain_name | CloudFront distribution domain (CNAME target). |
| cloudfront_hosted_zone_id | CloudFront global hosted zone ID for Route 53 alias records. |
| directory_index_function_arn | Directory index CloudFront Function ARN, or `null` when disabled. |
