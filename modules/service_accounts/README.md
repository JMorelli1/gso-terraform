# Service accounts

Creates Google Cloud service accounts and optional project-role memberships. The caller manages API enablement, provider configuration, and bucket/dataset permissions.

## Usage

Example from `infra/`:

```hcl
module "service_accounts" {
  source      = "../modules/service_accounts"
  project_id  = var.project_id
  environment = var.environment

  accounts = {
    app_runtime = {
      account_id    = "gso-app-runtime"
      description   = "Runs application queries and handles manual uploads."
      project_roles = ["roles/bigquery.jobUser"]
    }
  }

  depends_on = [google_project_service.required]
}
```

With `environment = "dev"`, this creates `gso-app-runtime-dev`. The module appends `-<environment>` to account IDs and display names; supply base values without the suffix. Enable the IAM API before creating accounts.

## Inputs

| Input | Purpose |
| --- | --- |
| `project_id` | Required existing Google Cloud project ID. |
| `environment` | Required environment suffix. |
| `accounts` | Map keyed by stable logical names; defaults to an empty map. |
| `accounts[*].account_id` | Required base account ID. The resulting ID, including the suffix, must fit Google's 30-character limit. |
| `accounts[*].description` | Required nonempty purpose description. |
| `accounts[*].display_name` | Optional base display name; defaults to the base account ID. |
| `accounts[*].project_roles` | Optional set of existing project roles; defaults to no grants. |

## Outputs

All outputs are maps keyed by the logical names in `accounts`:

- `emails`: service-account email addresses.
- `names`: fully qualified service-account resource names.
- `members`: `serviceAccount:EMAIL` identifiers for IAM grants.

Use `module.service_accounts.members["app_runtime"]` for resource-specific permissions in the calling root.

## Maintenance

Account keys and role identifiers determine Terraform resource addresses. Preserve them when refactoring, or provide appropriate `moved` blocks. Changing an account ID or environment changes the account's name and requires replacement.

Project-role grants use additive `google_project_iam_member` resources. Avoid managing the same memberships elsewhere or using authoritative bindings for the same roles.

Requires Terraform `>= 1.8, < 2.0` and the Google provider 6.x. Validate from the repository root:

```sh
terraform fmt -check -recursive modules/service_accounts
terraform -chdir=modules/service_accounts init -backend=false
terraform -chdir=modules/service_accounts validate
```
