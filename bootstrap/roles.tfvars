terraform_deployer_roles = [
  "roles/artifactregistry.admin",
  "roles/bigquery.admin",
  "roles/iap.admin",
  "roles/run.admin",
  "roles/iam.serviceAccountAdmin",
  "roles/resourcemanager.projectIamAdmin",
  "roles/serviceusage.serviceUsageAdmin",
  "roles/storage.admin",
]

terraform_plan_roles = [
  "artifactregistry.repositories.get",
  "bigquery.datasets.get",
  "bigquery.datasets.getIamPolicy",
  "iap.webServices.getIamPolicy",
  "run.services.get",
  "run.services.getIamPolicy",
  "iam.serviceAccounts.get",
  "iam.serviceAccounts.getIamPolicy",
  "resourcemanager.projects.get",
  "resourcemanager.projects.getIamPolicy",
  "serviceusage.services.get",
  "serviceusage.services.list",
  "storage.buckets.get",
  "storage.buckets.getIamPolicy",
]