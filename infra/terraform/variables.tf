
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
  description = "CIDRs allowed to reach the EKS API, Jenkins and SonarQube."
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

# Single worker node for temporary demonstration
variable "node_min_size" {
  type    = number
  default = 1
}

variable "node_max_size" {
  type    = number
  default = 1
}

variable "node_desired_size" {
  type    = number
  default = 1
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
  description = "Disabled for temporary demonstration environment."
  type        = bool
  default     = false
}

variable "db_deletion_protection" {
  description = "Disabled because temporary infrastructure will be destroyed."
  type        = bool
  default     = false
}

# ---- Secrets ----------------------------------------------------------------

variable "tmdb_api_key" {
  description = "TMDB v3 API key. Stored in AWS Secrets Manager, never in the image."
  type        = string
  sensitive   = true
}

# ---- Edge / DNS -------------------------------------------------------------

variable "domain_name" {
  description = "Public hostname for the app. Empty uses the ALB hostname."
  type        = string
  default     = ""
}

variable "route53_zone_id" {
  description = "Hosted zone ID. Empty disables ExternalDNS."
  type        = string
  default     = ""
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN. Empty uses HTTP."
  type        = string
  default     = ""
}

# ---- Optional components ----------------------------------------------------

variable "enable_jenkins" {
  type    = bool
  default = true
}

variable "enable_waf" {
  description = "Disabled for temporary demonstration."
  type        = bool
  default     = false
}

variable "enable_cloudtrail" {
  description = "Disabled for temporary demonstration."
  type        = bool
  default     = false
}

variable "alert_email" {
  description = "Optional SNS alert subscription."
  type        = string
  default     = ""
}
