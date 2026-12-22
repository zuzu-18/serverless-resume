variable "project_id" {
  type        = string
  description = "Google Cloud project to use"
}

variable "region" {
  type        = string
  default     = "us-central1"
  description = "If you change this, change it in firebase.json too"
}

variable "github_repository" {
  type        = string
  default     = "zuzu-18/serverless-resume"
  description = "Repository allowed to publish the site"
}

output "github_variables" {
  description = "Add these as repository variables in GitHub"
  value = {
    GCP_PROJECT_ID  = var.project_id
    GCP_WIF         = google_iam_workload_identity_pool_provider.github.name
    GCP_DEPLOY_USER = google_service_account.deploy.email
  }
}

output "site" {
  value = "https://${var.project_id}.web.app"
}
