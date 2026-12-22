variable "project_id" {
  description = "The GCP project ID where the static website resources will be created."
  type        = string
}

variable "region" {
  description = "The GCP region/location for the Cloud Storage bucket (e.g., europe-west3, EU, US)."
  type        = string
  default     = "europe-west3"
}

variable "bucket_name" {
  description = "Globally unique name for the Cloud Storage bucket. Defaults to '<project_id>-hello-world-site' if left empty."
  type        = string
  default     = ""
}
