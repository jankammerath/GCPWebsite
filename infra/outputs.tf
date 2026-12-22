output "site_id" {
  description = "The Firebase Hosting site ID."
  value       = google_firebase_hosting_site.website.site_id
}

output "website_url" {
  description = "Default HTTPS URL for the Firebase Hosting site."
  value       = google_firebase_hosting_site.website.default_url
}

output "custom_domain_url" {
  description = "Custom domain HTTPS URL (if custom_domain is configured)."
  value       = var.custom_domain != "" ? "https://${var.custom_domain}" : ""
}

output "required_dns_updates" {
  description = "DNS records to add at your registrar to verify the custom domain and provision SSL."
  value       = length(google_firebase_hosting_custom_domain.website) > 0 ? google_firebase_hosting_custom_domain.website[0].required_dns_updates : null
}
