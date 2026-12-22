resource "google_firebase_project" "default" {
  provider = google-beta
  project  = var.project_id
}

resource "google_firebase_hosting_site" "website" {
  provider = google-beta
  project  = var.project_id
  site_id  = var.site_id

  depends_on = [google_firebase_project.default]
}

resource "google_firebase_hosting_custom_domain" "website" {
  count                 = var.custom_domain != "" ? 1 : 0
  provider              = google-beta
  project               = var.project_id
  site_id               = google_firebase_hosting_site.website.site_id
  custom_domain         = var.custom_domain
  wait_dns_verification = false
}
