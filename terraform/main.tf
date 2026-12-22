terraform {
  required_version = ">= 1.9"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 8.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "google-beta" {
  project               = var.project_id
  region                = var.region
  user_project_override = true
}

resource "google_project_service" "api" {
  for_each = toset([
    "artifactregistry", "cloudbuild", "cloudfunctions", "firebase", "firebasehosting",
    "firestore", "iam", "iamcredentials", "run", "sts",
  ])
  service            = "${each.key}.googleapis.com"
  disable_on_destroy = false
}

# Hosting and CDN
resource "google_firebase_project" "site" {
  provider   = google-beta
  project    = var.project_id
  depends_on = [google_project_service.api]
}

# Database
resource "google_firestore_database" "db" {
  name        = "(default)"
  location_id = var.region
  type        = "FIRESTORE_NATIVE"
  depends_on  = [google_project_service.api]
}

# Visitor counter
resource "google_service_account" "counter" {
  account_id   = "visit-counter"
  display_name = "Visit counter"
}

resource "google_project_iam_member" "counter_firestore" {
  project = var.project_id
  role    = "roles/datastore.user"
  member  = google_service_account.counter.member
}

data "archive_file" "counter" {
  type        = "zip"
  source_dir  = "${path.module}/../api"
  excludes    = ["test_main.py", "__pycache__"]
  output_path = "${path.module}/.build/api.zip"
}

resource "google_storage_bucket" "source" {
  name                        = "${var.project_id}-function-source"
  location                    = var.region
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
}

resource "google_storage_bucket_object" "counter" {
  name   = "visits-${data.archive_file.counter.output_sha256}.zip"
  bucket = google_storage_bucket.source.name
  source = data.archive_file.counter.output_path
}

resource "google_cloudfunctions2_function" "counter" {
  name     = "visits"
  location = var.region

  build_config {
    runtime     = "python313"
    entry_point = "visits"
    source {
      storage_source {
        bucket = google_storage_bucket.source.name
        object = google_storage_bucket_object.counter.name
      }
    }
  }

  service_config {
    available_memory      = "256M"
    timeout_seconds       = 10
    max_instance_count    = 2 # a limit on cost if someone floods it
    service_account_email = google_service_account.counter.email
  }

  depends_on = [google_project_service.api]
}

# The counter is public, like the page that calls it.
resource "google_cloud_run_service_iam_member" "public" {
  location = var.region
  service  = google_cloudfunctions2_function.counter.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
