locals {
  project_role_grants = {
    for grant in flatten([
      for account_key, account in var.accounts : [
        for role in account.project_roles : {
          account_key = account_key
          role        = role
        }
      ]
    ]) : jsonencode([grant.account_key, grant.role]) => grant
  }
}

resource "google_service_account" "accounts" {
  for_each = var.accounts

  project      = var.project_id
  account_id   = "${each.value.account_id}-${var.environment}"
  display_name = "${coalesce(each.value.display_name, each.value.account_id)}-${var.environment}"
  description  = each.value.description
}

# Add individual memberships without taking ownership of the project's IAM policy.
resource "google_project_iam_member" "project_roles" {
  for_each = local.project_role_grants

  project = var.project_id
  role    = each.value.role
  member  = google_service_account.accounts[each.value.account_key].member
}
