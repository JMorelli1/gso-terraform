# Keep resource refresh read-only. Extend this list when infra adds resource types.
resource "google_project_iam_custom_role" "terraform_plan_reader" {
  project     = var.project_id
  role_id     = "gsoTerraformPlanReader"
  title       = "GSO Terraform plan reader"
  description = "Read infrastructure metadata and IAM policies for refreshed Terraform plans."

  permissions = [
    "bigquery.datasets.get",
    "bigquery.datasets.getIamPolicy",
    "iam.serviceAccounts.get",
    "resourcemanager.projects.get",
    "resourcemanager.projects.getIamPolicy",
    "serviceusage.services.get",
    "serviceusage.services.list",
    "storage.buckets.get",
    "storage.buckets.getIamPolicy",
  ]

  depends_on = [google_project_service.required]
}

resource "google_project_iam_member" "terraform_plan_reader" {
  project = var.project_id
  role    = google_project_iam_custom_role.terraform_plan_reader.name
  member  = "serviceAccount:${google_service_account.terraform_plan.email}"
}

# A plan must create and delete a lock object, but must not write the state itself.
resource "google_project_iam_custom_role" "terraform_state_locker" {
  project     = var.project_id
  role_id     = "gsoTerraformStateLocker"
  title       = "GSO Terraform state locker"
  description = "Create, inspect, and delete Terraform backend lock objects."

  permissions = [
    "storage.objects.create",
    "storage.objects.delete",
    "storage.objects.get",
  ]

  depends_on = [google_project_service.required]
}

resource "google_storage_bucket_iam_member" "plan_state_locker" {
  bucket = google_storage_bucket.terraform_state.name
  role   = google_project_iam_custom_role.terraform_state_locker.name
  member = "serviceAccount:${google_service_account.terraform_plan.email}"

  condition {
    title       = "infrastructure-state-locks-only"
    description = "Allow lock operations for development and production, never state writes."
    expression  = "resource.name == 'projects/_/buckets/${google_storage_bucket.terraform_state.name}/objects/infra/dev/default.tflock' || resource.name == 'projects/_/buckets/${google_storage_bucket.terraform_state.name}/objects/infra/prod/default.tflock'"
  }
}
