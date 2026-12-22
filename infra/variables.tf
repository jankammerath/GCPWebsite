variable "project_id" {
  description = "The GCP project ID where Firebase Hosting will be provisioned."
  type        = string
}

variable "site_id" {
  description = "Globally unique Firebase Hosting site ID (max 30 chars, lowercase letters, digits, hyphens)."
  type        = string
}

variable "custom_domain" {
  description = "Optional custom domain to attach to Firebase Hosting with free managed SSL (e.g., example.com)."
  type        = string
  default     = ""
}
