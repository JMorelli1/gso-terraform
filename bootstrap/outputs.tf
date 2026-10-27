output "github_bootstrap_workload_identity_provider" {
  description = "Full provider resource name for the main-branch bootstrap workflow."
  value       = google_iam_workload_identity_pool_provider.github_bootstrap.name
}

output "github_bootstrap_service_account" {
  description = "Service account email used to plan and apply bootstrap updates in GitHub Actions."
  value       = google_service_account.terraform_bootstrap.email
}

output "state_bucket_name" {
  description = "Use this value as the GCS backend bucket in both Terraform roots and GitHub variables."
  value       = google_storage_bucket.terraform_state.name
}

output "github_plan_workload_identity_provider" {
  description = "Full provider resource name for pull-request and deployment plans."
  value       = google_iam_workload_identity_pool_provider.github_plan.name
}

output "github_deploy_workload_identity_provider" {
  description = "Full provider resource name for the protected apply workflow."
  value       = google_iam_workload_identity_pool_provider.github_deploy.name
}

output "github_plan_service_account" {
  description = "Service account email used for refreshed plans and state locking, without resource-write access."
  value       = google_service_account.terraform_plan.email
}

output "github_deployer_service_account" {
  description = "Service account email used only by protected deployment runs."
  value       = google_service_account.terraform_deployer.email
}
