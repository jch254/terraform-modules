variable "bucket_name" {
  description = "Name of deployment S3 bucket. Used as both the bucket name and CloudFront origin id."
  type        = string
}

variable "dns_names" {
  description = "List of CNAME aliases for the CloudFront distribution. When non-empty, acm_arn must be set to a us-east-1 ACM certificate covering all names."
  type        = list(string)
  default     = []
}

variable "acm_arn" {
  description = "ARN of an ACM certificate in us-east-1 used by CloudFront. Required when dns_names is non-empty."
  type        = string
  default     = null
}

variable "price_class" {
  description = "CloudFront price class."
  type        = string
  default     = "PriceClass_All"
}

variable "default_root_object" {
  description = "Object that CloudFront returns for requests to the distribution root."
  type        = string
  default     = "index.html"
}

variable "spa_fallback_path" {
  description = "Path returned with HTTP 200 in place of 4xx responses to support SPA client-side routing. Set to empty string to disable."
  type        = string
  default     = "/index.html"
}

variable "directory_index_rewrite" {
  description = "Attach a viewer-request CloudFront Function for multi-page static sites: URIs ending in / are rewritten to <uri>index.html, and extensionless URIs are 301-redirected to <uri>/. Needed because S3 REST origins do not resolve directory indexes."
  type        = bool
  default     = false
}

variable "not_found_page_path" {
  description = "Path served with HTTP 404 in place of 403/404 responses (e.g. /404.html) for multi-page static sites. Mutually exclusive with spa_fallback_path; set spa_fallback_path = \"\" to use it. Null or empty disables."
  type        = string
  default     = null
}

variable "not_found_error_caching_min_ttl" {
  description = "Seconds CloudFront caches 403/404 responses when not_found_page_path is set."
  type        = number
  default     = 10
}

variable "force_destroy" {
  description = "Whether to force-destroy the S3 bucket on terraform destroy (deletes all objects)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags applied to module-managed resources."
  type        = map(string)
  default     = {}
}
