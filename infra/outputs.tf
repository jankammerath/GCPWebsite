output "bucket_name" {
  description = "The name of the Cloud Storage bucket hosting the website."
  value       = google_storage_bucket.website.name
}

output "website_url" {
  description = "Direct HTTPS URL to the index.html page."
  value       = "https://storage.googleapis.com/${google_storage_bucket.website.name}/index.html"
}

output "bucket_url" {
  description = "Cloud Storage URI for the website bucket."
  value       = google_storage_bucket.website.url
}
