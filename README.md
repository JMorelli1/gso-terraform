# GSO Terraform

Terraform configuration for the GSO project's Google Cloud data infrastructure. See [architecture](context/README.md) for resources, identities, and state layout.

## Repository structure

- `bootstrap/`: Terraform state bucket, GitHub authentication, and plan/deployment permissions.
- `infra/`: Cloud Storage buckets, BigQuery datasets, Dataform, service accounts, and resource permissions. Dataform needs one-time manual setup: see [Dataform setup](context/dataform.md).
- `airbyte/`: Local and managed Airbyte platform configurations.
- `modules/service_accounts/`: reusable [service-account module](modules/service_accounts/README.md).
- `.github/`: Terraform plan/deployment workflows and shared input generation.

## Bootstrap

Bootstrap is managed separately from routine infrastructure deployments. It creates the state bucket and uses OpenID Connect (OIDC) federation to let GitHub Actions authenticate without service-account keys.

For initial setup, create `bootstrap/terraform.tfvars` with `project_id`, `state_bucket_name`, and `github_repository` (`OWNER/REPOSITORY`). The optional `region` defaults to `us-east1`. The operator needs permissions to enable APIs and manage storage, service accounts, federation, custom roles, and project IAM.

The first run requires local state with the backend block temporarily disabled; after creating the bucket, restore the block and migrate state into it. For an existing installation, use its existing backend bucket and prefix.

For bootstrap updates, initialize that backend, then run:

```sh
terraform -chdir=bootstrap plan -var-file=roles.tfvars -out=bootstrap.tfplan
# Review the plan before applying.
terraform -chdir=bootstrap apply bootstrap.tfplan
terraform -chdir=bootstrap output
```

Always include `roles.tfvars` when planning bootstrap; it supplies the deployment identity's project roles.

## GitHub configuration

Set these Actions configuration variables at repository level, with environment overrides where needed:

| Variable | Value |
| --- | --- |
| `GCP_PROJECT_ID` | Google Cloud project ID |
| `GCP_REGION` | Optional; defaults to `us-east1` |
| `SHARED_RESOURCES_ENVIRONMENT` | Optional; `dev` (default) or `prod`. Which environment's state owns once-per-project resources (Dataform repository and token secret, Dataform WIF pool). Set to `prod` for a prod-only deployment |
| `DATAFORM_GIT_REPOSITORY_URL` | Optional; HTTPS `.git` URL for the Dataform repository. Defaults to `https://github.com/Radioactive-Link/gso-data-platform.git` |
| `GCP_INGESTION_BUCKET` | Ingestion bucket base name |
| `GCP_UPLOADS_BUCKET` | Manual-upload bucket base name |
| `TF_STATE_BUCKET` | Bootstrap output `state_bucket_name` |
| `GCP_PLAN_WIF_PROVIDER` | Bootstrap output `github_plan_workload_identity_provider` |
| `GCP_PLAN_SERVICE_ACCOUNT` | Bootstrap output `github_plan_service_account` |
| `GCP_DEPLOY_WIF_PROVIDER` | Bootstrap output `github_deploy_workload_identity_provider` |
| `GCP_DEPLOY_SERVICE_ACCOUNT` | Bootstrap output `github_deployer_service_account` |
| `WORKER_SCHEDULE_ENABLED` | Optional environment-level variable. Set to `true` to enable the daily worker schedule. Omit it or set it to `false` to disable the schedule. |

Data-bucket names receive a `-dev` or `-prod` suffix; supply base names without it. `TF_STATE_BUCKET` is the full state-bucket name.

Create GitHub environments `development` and `production` without required reviewers. Their branch policies must allow PR refs for plans and the matching deployment branch below.

## Cloud Run OAuth setup

Terraform attaches your existing OAuth client to each environment's Cloud Run service using `google_iap_settings.frontend_oauth`. Settings are scoped to the service so development and production can share a project without managing the same settings resource. IAP remains enabled and the existing IAM user allowlist in `infra/service_accounts.tf` controls access.

1. In Google Auth Platform, confirm the OAuth client is a **Web application** and the audience is **External** for Gmail users. Add this authorized redirect URI, replacing `CLIENT_ID` with the full client ID:

   ```text
   https://iap.googleapis.com/v1/oauth/clientIds/CLIENT_ID:handleRedirect
   ```

2. In GitHub **Settings → Environments**, set these secrets in each environment you deploy (`development` and/or `production`):

   | Secret | Value |
   | --- | --- |
   | `IAP_OAUTH_CLIENT_ID` | Full OAuth client ID ending in `.apps.googleusercontent.com` |
   | `IAP_OAUTH_CLIENT_SECRET` | Corresponding OAuth client secret |
   | `WORKER_AIRBYTE_CLIENT_ID` | Airbyte Application client ID used by the worker job |
   | `WORKER_AIRBYTE_CLIENT_SECRET` | Corresponding Airbyte client secret |

   Both plan and deployment workflows pass these directly as `TF_VAR_` environment variables. They are not written into the generated tfvars file. The same client may be used for both environments, or each may use its own client.

3. Apply the bootstrap update with `roles.tfvars` before planning infrastructure. It adds `iap.webServices.getSettings` to the plan identity. The existing deployment role `roles/iap.admin` permits updating settings. Through Actions, run **Terraform bootstrap** from `main`, review the plan, then run with operation `apply`.
4. Run **Terraform deployment** for the matching branch/environment. After deployment, open the service URL and sign in as a user listed in `application_users` in `infra/service_accounts.tf`.

For local runs, export `TF_VAR_iap_oauth_client_id`, `TF_VAR_iap_oauth_client_secret`, `TF_VAR_worker_airbyte_client_id`, and `TF_VAR_worker_airbyte_client_secret` using your secure local secret mechanism before planning. Terraform validates missing or empty inputs. Do not put credentials in committed files or paste the secret into chat.

The pinned Google provider stores the OAuth secret in Terraform state and saved plans. Restrict access to the state bucket and plan files; `sensitive = true` only hides display output. Deployment removes its saved plan after completion. The client itself remains managed in Google Auth Platform; rotate its secret there and update the GitHub secret before deploying again.

See Google's [Cloud Run OAuth setup](https://docs.cloud.google.com/run/docs/securing/identity-aware-proxy-cloud-run#configure_a_custom_oauth_client) and the [provider's IAP settings documentation](https://registry.terraform.io/providers/hashicorp/google/7.21.0/docs/resources/iap_settings).

## Plan and deploy

| Environment | Deployment branch | Terraform environment | State prefix |
| --- | --- | --- | --- |
| `development` | `dev` | `dev` | `infra/dev` |
| `production` | `main` | `prod` | `infra/prod` |

[Terraform plan](.github/workflows/tf-plan.yml) checks formatting and validates both roots for PRs matching its path filters. Same-repository PRs also run an infrastructure plan: a base branch of `main` selects production; all others select development. Manual plans use the selected branch. Fork PRs receive formatting and validation only.

To deploy, open **Actions → Terraform deployment**, select the matching branch and environment, and run the workflow. It creates and displays a saved plan using the plan identity, switches to the deployment identity, and immediately applies that plan without an approval step.

Plans refresh live resources and use state locking. Deployment runs are serialized per environment. If a saved plan becomes stale, rerun the deployment.

## Daily worker schedule

Cloud Scheduler runs `report_airbyte` on the environment's Cloud Run worker every day at **01:00 EST (UTC−05:00)**. The worker records Airbyte syncs and refreshes Dataform alongside the existing production Dataform schedules. Scheduler retries are disabled. Cloud Scheduler can still deliver a trigger more than once.

1. Run **Terraform bootstrap** from `main` to apply the Scheduler deployment and plan permissions in `bootstrap/roles.tfvars`.
2. Before enabling an environment, confirm that its Cloud Run job uses the deployed worker image, that its Airbyte connection IDs and credentials are configured, and that its Dataform workflow can run. Check the deployed Airbyte schedules and recent completion times to confirm the syncs finish before the worker runs throughout the year. Keep the schedule disabled if the prerequisites are unmet.
3. Set `WORKER_SCHEDULE_ENABLED=true` in the `development` GitHub environment and run **Terraform deployment** from `dev`. After the first scheduled run, check Scheduler logs for dispatch, Cloud Run for a successful `report_airbyte` execution, and the ODS `job` table for the expected Airbyte records and a successful Dataform validation record.
4. After development passes, repeat the prerequisite checks, enablement, and first-run verification in the `production` environment using `main`.

To roll back, set `WORKER_SCHEDULE_ENABLED=false` in the affected GitHub environment and rerun **Terraform deployment**. Terraform removes that environment's schedule, its dedicated service account, and its IAM bindings.

## Local use

Use Terraform `>= 1.8, < 2.0` (workflows use `1.8.5`) and the Google Cloud CLI. Copy `infra/terraform.tfvars.example` to `infra/terraform.tfvars` and set the project, environment, and bucket base names.

For development:

```sh
gcloud auth application-default login
terraform fmt -check -recursive
terraform -chdir=infra init \
  -backend-config="bucket=YOUR_STATE_BUCKET" \
  -backend-config="prefix=infra/dev"
terraform -chdir=infra validate
terraform -chdir=infra plan -out=infra.tfplan
# Review the plan before applying.
terraform -chdir=infra apply infra.tfplan
```

For production, use `environment = "prod"` and prefix `infra/prod`. Keep inputs and backend state aligned. Remove any locally generated `infra/github.auto.tfvars.json` before using `terraform.tfvars`, because the generated file takes precedence.

Do not commit state, saved plans, local variable files, or credentials.

## Add an infrastructure input

1. Declare the input and any default in [infra/variables.tf](infra/variables.tf).
2. Add its GitHub mapping in [generate_tfvars.py](.github/actions/terraform-vars/generate_tfvars.py) and configure the corresponding Actions variable.
3. Update [terraform.tfvars.example](infra/terraform.tfvars.example) as needed.

Both workflows use the same generator. Convert non-string inputs to the appropriate Python types before JSON serialization.
