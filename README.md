# GSO Terraform foundation

This repository creates and manages the Google Cloud layer for the GSO class project.

## Implemented now

- A versioned, private GCS bucket for Terraform remote state.
- GitHub Actions OIDC federation with separate pull-request plan and protected deployment identities. No downloaded GitHub service-account key is used.

The diagram's local Airbyte to raw BigQuery path and manual-upload bucket are supported. SQL transformations, Firestore job state, Workflows/Scheduler orchestration, Cloud Run, Google OIDC sign-in, load balancing, DNS, and certificates are intentionally later phases.

## Important assumptions

- Bucket names are global. Pick names that no other GCS customer has taken.

## Prerequisites

- Terraform `>= 1.8, < 2.0` (the workflows use 1.8.5).
- Google Cloud CLI authenticated for application-default credentials: `gcloud auth application-default login`.
- A GitHub repository where you can create repository variables and a protected Environment.
- A billing account attached to the GCP project. Enabling APIs and creating resources commonly requires one, even where a free allowance may apply.

For the one-time bootstrap, the user running the module needs narrowly scoped administrative capability equivalent to Service Usage Admin, Storage Admin, Service Account Admin, Workload Identity Pool Admin, and Project IAM Admin in the target project. Bootstrap grants the GitHub deployer only non-primitive roles needed to manage this foundation; see the permissions table below.

## One-time bootstrap

1. One the first run with no pre-existing state comment out the contents of the `backend.tf` file. This allows terraform to create a fresh local statefile.

2. Make the state bucket and OIDC identities using local state for this one run.

   ```sh
   terraform -chdir=bootstrap init
   terraform -chdir=bootstrap fmt
   terraform -chdir=bootstrap validate
   terraform -chdir=bootstrap apply
   ```

3. Uncomment the contents of the `backend.tf` file. Move the bootstrap state into the new bucket. Copy the provided backend template locally, then migrate.

   ```sh
   terraform -chdir=bootstrap init -migrate-state \
     -backend-config="bucket=YOUR_STATE_BUCKET" \
     -backend-config="prefix=terraform/bootstrap"
   ```

4. Record the bootstrap outputs for the GitHub setup below.

   ```sh
   terraform -chdir=bootstrap output
   ```

Terraform state, local `.tfvars`, plans, and credential/key files are ignored. Do not add any of them to Git.

## GitHub Actions setup

Create these **repository variables** (they are identifiers, not secrets):

| Variable | Value |
| --- | --- |
| `GCP_PROJECT_ID` | Target GCP project ID |
| `GCP_REGION` | Normally `us-east1` |
| `GCP_UPLOADS_BUCKET` | The globally unique upload-bucket name from `infra/terraform.tfvars` |
| `TF_STATE_BUCKET` | `state_bucket_name` bootstrap output |
| `GCP_PLAN_WIF_PROVIDER` | `github_plan_workload_identity_provider` bootstrap output |
| `GCP_PLAN_SERVICE_ACCOUNT` | `github_plan_service_account` bootstrap output |
| `GCP_DEPLOY_WIF_PROVIDER` | `github_deploy_workload_identity_provider` bootstrap output |
| `GCP_DEPLOY_SERVICE_ACCOUNT` | `github_deployer_service_account` bootstrap output |

Pull requests from this repository run formatting, validation, and a credentialed but non-refreshing/non-locking plan using the read-only plan identity. Fork pull requests deliberately skip the job so untrusted code cannot receive an OIDC token that reads remote state. A protected, manually dispatched apply can run only from `main`, only after selecting `apply`, and only through the `production` Environment. The GCP deploy provider independently checks the repository, branch, and Environment claim.

The workflows do not use GitHub Secrets because none of these values are credentials. Authentication is short-lived OIDC federation.

## Permissions summary

| Identity | Access granted now | Why |
| --- | --- | --- |
| GitHub plan | Read state objects only | Produces a non-refreshing PR plan without the ability to write state or deploy. |
| GitHub deployer | State object administration plus BigQuery, Storage, Service Usage, Service Account, and Project IAM administration in this project | Creates and manages the small Terraform foundation. These are non-primitive roles but are intentionally powerful; use only in the protected workflow. |

No Owner, Editor, Viewer, public-storage, or long-lived service-account-key grant is created. The GitHub plan and deploy paths use separate workload identity pools, so a pull-request token cannot impersonate the deployment identity.

## Cost and teardown cautions

This is a low-usage design, not a promise of zero cost. No always-on compute, load balancer, scheduler, workflow, or Cloud Run service is created. BigQuery charges can arise from query processing and storage; Cloud Storage can charge for stored data, operations, retrieval, and network use. Current official references: [BigQuery pricing](https://cloud.google.com/bigquery/pricing), [Cloud Storage pricing](https://cloud.google.com/storage/pricing), and [Firestore pricing](https://cloud.google.com/firestore/pricing). Review the pricing calculator, billing account, locations, retention, and external-transfer pattern before each phase.
