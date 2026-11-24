# Dataform setup

`infra/dataform.tf` creates one Dataform repository (`gso-data-platform`, `us-east1`) connected to
`Radioactive-Link/gso-data-platform` (override with the `dataform_git_repository_url` variable, or the
`DATAFORM_GIT_REPOSITORY_URL` GitHub variable in CI), plus one release configuration and one workflow configuration per environment.

| Environment | Release config | Git ref | Schema suffix | Release schedule | Workflow config | Workflow schedule | Runs as |
| --- | --- | --- | --- | --- | --- | --- | --- |
| dev | `dev` | `dev` | `dev` | none | `dataform-workflow-dev` | on demand | `gso-dataform-dev` |
| prod | `prod` | `main` | `prod` | 01:00 America/New_York | `dataform-workflow-prod` | 01:30 America/New_York | `gso-dataform-prod` |

Both releases set the compilation variables `environment=<env>` and `sourceSchema=gso_bigquery_raw_<env>`.
Both workflows run every action. BigQuery runs Dataform's queries at interactive (high) priority by default.
Provider 7.21 has no setting for query priority.

## State ownership

Dev and prod share the project but use separate Terraform states. Resources that exist only once are
created only by the state named in `shared_resources_environment` (GitHub variable
`SHARED_RESOURCES_ENVIRONMENT`):

- the Dataform repository
- the `gso-dataform-github-token` secret and its IAM binding
- the Dataform service agent
- the Dataform CI workload identity pool and provider (`infra/wif_provider.tf`)

| Setup | `shared_resources_environment` | Apply order |
| --- | --- | --- |
| dev and prod (default) | `dev` | dev, then prod |
| prod only (handoff) | `prod` | prod only |

The other state refers to these resources by name, so apply the owning environment first. Don't change
the value after both states exist: Terraform would destroy the resources in one state and recreate them in
the other, and the recreate would fail because the names are still in use. If you have to switch, move the
resources between states with `terraform state rm` and `terraform import`.

## One-time steps outside Terraform

### 1. Apply the bootstrap update

`bootstrap/roles.tfvars` gives the deployment identity `roles/dataform.admin` and `roles/secretmanager.admin`.
It also gives the plan identity read permissions for Dataform and Secret Manager. Run **Terraform bootstrap**
from `main` with operation `apply` (or apply locally with `-var-file=roles.tfvars`) before the infra deployment.

### 2. Deploy the owning environment

Run **Terraform deployment** for the environment named in `shared_resources_environment`: `development`
by default, or `production` for a prod-only deployment. This creates the repository, the empty token
secret, the service agent, and that environment's release and workflow configurations. Creating the repository does not check the
token, so the deployment succeeds while the secret is still empty.

### 3. Add a GitHub token

Dataform connects with a personal access token over HTTPS, not with a GitHub App, so nothing needs
approval on GitHub. The repository is private, so a token is required.

1. On GitHub, create a token that can read `Radioactive-Link/gso-data-platform` (us) or your repository:
   - **Fine-grained token** (only the repository owner can create one for this repository): limit it to
     that repository and grant **Contents: Read-only**. Choose **Read and write** only if people will
     commit from Dataform workspaces in the console.
   - **Classic token** (works for collaborators): the `repo` scope.
2. Add it as a secret version. The repository reads `versions/latest`, so rotating the token later only
   needs a new version:

   ```sh
   read -rs GH_TOKEN && printf '%s' "$GH_TOKEN" | \
     gcloud secrets versions add gso-dataform-github-token \
       --project=gso-analytics-platform --data-file=- && unset GH_TOKEN
   ```

3. Check the connection. `tokenStatus` should be `VALID`:

   ```sh
   curl -s -H "Authorization: Bearer $(gcloud auth print-access-token)" \
     https://dataform.googleapis.com/v1beta1/projects/gso-analytics-platform/locations/us-east1/repositories/gso-data-platform \
     | grep -i tokenStatus
   ```

Set a reminder for the token's expiry date. When the token expires, or its owner loses access to the
repository, compilations fail.

### 4. Deploy prod (dev and prod setup only)

Run **Terraform deployment** for `production` from `main`. Skip this step for a prod-only deployment,
because step 2 already deployed prod.

### 5. Do a first run (optional)

The first scheduled prod run happens at 01:00/01:30 the next night. To check prod sooner, or to run dev
at any time:

1. Compile the release. In the console, go to **BigQuery → Dataform → gso-data-platform → Releases &
   scheduling**, open the `dev` or `prod` release configuration, and start a new compilation.
2. Start the workflow. Use the console, or run:

   ```sh
   ENV=dev   # or prod
   curl -s -X POST -H "Authorization: Bearer $(gcloud auth print-access-token)" \
     -H "Content-Type: application/json" \
     -d "{\"workflowConfig\": \"projects/gso-analytics-platform/locations/us-east1/repositories/gso-data-platform/workflowConfigs/dataform-workflow-${ENV}\"}" \
     https://dataform.googleapis.com/v1beta1/projects/gso-analytics-platform/locations/us-east1/repositories/gso-data-platform/workflowInvocations
   ```

### 6. Give people who start dev runs access

Strict act-as mode applies. A person who starts a workflow that runs as `gso-dataform-dev` needs:

- `roles/iam.serviceAccountUser` on `gso-dataform-dev`
- a Dataform role that can create compilations and invocations, such as `roles/dataform.editor`

Terraform does not grant these to individual users.
