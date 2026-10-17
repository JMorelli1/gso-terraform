# Service accounts

Creates Google Cloud service accounts with explicit IDs, purpose descriptions, and optional project-role memberships. Account definitions use stable logical keys, so adding an account or role does not change the addresses of existing entries.

The `infra/` root uses this module for its application and Airbyte service accounts and their project-role grants. Bucket and dataset permissions remain in the calling root.

## Usage

Example call from `infra/` for new, environment-specific accounts:

```hcl
module "service_accounts" {
  source     = "../modules/service_accounts"
  project_id = var.project_id

  accounts = {
    app_runtime = {
      account_id    = "gso-app-runtime-${var.environment}"
      display_name  = "GSO application runtime (${var.environment})"
      description   = "Runs application queries and handles manual uploads."
      project_roles = ["roles/bigquery.jobUser"]
    }
    airbyte_reader = {
      account_id  = "gso-airbyte-reader-${var.environment}"
      description = "Reads ingestion objects for Airbyte."
    }
  }

  depends_on = [google_project_service.required]
}

# Keep resource-specific access beside the resource that owns it.
resource "google_storage_bucket_iam_member" "airbyte_reader" {
  bucket = google_storage_bucket.manual_uploads.name
  role   = "roles/storage.objectViewer"
  member = module.service_accounts.members["airbyte_reader"]
}
```

The caller configures the Google provider, backend, API enablement, and any required dependencies. The caller must enable the IAM API before account creation. Federation, service-account impersonation grants, keys, and bucket/dataset permissions remain outside this module.

## Inputs and outputs

| Input | Contract |
| --- | --- |
| `project_id` | Required existing project ID; accounts and project-role memberships belong to this project. |
| `accounts` | Map keyed by stable logical names; defaults to an empty map. |
| `accounts[*].account_id` | Required unique ID, 6–30 characters. Starts with a lowercase letter, ends with a lowercase letter or digit, and otherwise allows lowercase letters, digits, and hyphens. |
| `accounts[*].description` | Required nonempty purpose description. Google limits this to 256 UTF-8 bytes. |
| `accounts[*].display_name` | Optional; defaults to the account ID when omitted or empty. |
| `accounts[*].project_roles` | Optional set of predefined or custom role identifiers; defaults to no grants. Roles must already exist and be valid for the target project. |

Outputs `emails`, `names`, and `members` are maps keyed by the same logical account names. `names` contains fully qualified resource names; `members` contains `serviceAccount:EMAIL` identifiers ready for IAM grants.

Project grants use additive `google_project_iam_member` resources. Avoid managing the same memberships elsewhere or combining them with authoritative IAM bindings for the same roles. Duplicate roles within an account are deduplicated by the input's set type. Grant only roles needed across the project; use resource-specific grants for narrower access.

## Ownership and migration

Account IDs are explicit: the module does not add prefixes or environment suffixes. Choose separate accounts for environments sharing a project, or manage shared accounts in exactly one state. Logical keys and role identifiers must be known at plan time because they determine resource addresses.

The `infra/service_accounts.tf` integration preserves the existing unsuffixed account IDs and includes `moved` blocks for all three accounts and both project-role grants. It also adds the required purpose description to the application account. Keep these moves until every existing deployment has migrated.

For other existing accounts, preserve their IDs during extraction and add `moved` blocks in the calling root. For example, if retaining the current application's account ID:

```hcl
moved {
  from = google_service_account.app_runtime
  to   = module.service_accounts.google_service_account.accounts["app_runtime"]
}
```

Move any existing IAM memberships separately if adopting the optional project-role grants. Their instance keys are `jsonencode([account_key, role])`. Review the migration plan for unintended replacements. Renaming a logical key requires a move; changing an account ID replaces the account. The usage example's environment-specific IDs are not a migration recipe for existing unsuffixed accounts.

## Validation

Requires Terraform 1.8 or later (below 2.0) and the Google provider 6.x. From the repository root:

```sh
terraform fmt -check -recursive modules/service_accounts
terraform -chdir=modules/service_accounts init -backend=false
terraform -chdir=modules/service_accounts validate
terraform -chdir=modules/service_accounts test
```

Tests use a mocked Google provider and do not require cloud credentials or create cloud resources. Initialization downloads the provider if it is not cached.

See the [Google service-account resource reference](https://registry.terraform.io/providers/hashicorp/google/6.50.0/docs/resources/google_service_account) and [Terraform module refactoring guidance](https://developer.hashicorp.com/terraform/language/modules/develop/refactoring).
