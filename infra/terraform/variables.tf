
variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  description = "Prefix for all resources."
  type        = string
  default     = "netflix"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "admin_cidrs" {
  description = "CIDRs allowed to reach the EKS API, Jenkins and SonarQube (e.g. [\"203.0.113.10/32\"]). No default on purpose."
  type        = list(string)
}

# ---- EKS --------------------------------------------------------------------
variable "eks_version" {
  type    = string
  default = "1.33"
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.large"]
}

variable "node_min_size" {
  type    = number
  default = 2
}

variable "node_max_size" {
  type    = number
  default = 5
}

variable "node_desired_size" {
  type    = number
  default = 2
}

# ---- Database ---------------------------------------------------------------
variable "db_instance_class" {
  type    = string
  default = "db.t4g.micro"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_multi_az" {
  description = "Phase 2: set true for a high-availability database."
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  type    = bool
  default = true
}

# ---- Secrets ----------------------------------------------------------------
variable "tmdb_api_key" {
  description = "TMDB v3 API key. Stored in AWS Secrets Manager, never in the image."
  type        = string
  sensitive   = true
}

# ---- Edge / DNS -------------------------------------------------------------
variable "domain_name" {
  description = "Public hostname for the app (e.g. netflix.example.com). Empty = use the raw ALB hostname over HTTP."
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  description = "Hosted zone ID. If set, ExternalDNS creates the record for domain_name."
  type        = string
  default     = ""
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN (same region) for HTTPS on the ALB. Empty = HTTP only."
  type        = string
  default     = ""
}

# ---- Optional components (diagram: Phase 1 core / Phase 2 enhancements) ------
variable "enable_jenkins" {
  type    = bool
  default = true
}

variable "enable_waf" {
  description = "Phase 2: AWS WAF on the ALB."
  type        = bool
  default     = false
}

variable "enable_cloudtrail" {
  description = "Phase 2: account audit trail to S3."
  type        = bool
  default     = false
}

variable "alert_email" {
  description = "Phase 2: email subscribed to the SNS alerts topic. Empty = no subscription."
  type        = string
  default     = ""
}
