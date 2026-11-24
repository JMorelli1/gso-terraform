# Architecture

This repository provisions Google Cloud storage, BigQuery datasets, service accounts, and the Terraform deployment foundation. Setup and deployment instructions are in the [main README](../README.md).

## Application context

![Planned GSO application architecture](architecture-diagram.png)

The diagram shows the broader planned application. This repository provisions its data foundation; Airbyte hosting and connectors, SQL transformations, application services, authentication, and orchestration are outside this Terraform configuration.

## Data infrastructure

The `infra/` root configures:

- Private, versioned ingestion and manual-upload buckets, named with `-dev` or `-prod` suffixes.
- BigQuery datasets `gso_bigquery_raw_<environment>`, `gso_bigquery_cleansed_<environment>`, and `gso_bigquery_reporting_<environment>`.
- Airbyte and application service accounts, with project roles and resource-specific permissions.
- The BigQuery, IAM, and Storage APIs.

The `region` input defaults to `us-east1` and sets bucket and dataset locations. `raw_table_expiration_days` defaults to 180 and applies to new tables in both raw and cleansed datasets; zero disables their default expiration. Reporting has no default table expiration.

## Identities and access

| Identity | Configured access |
| --- | --- |
| GitHub plan | Reads state, infrastructure metadata, and IAM policies; creates/deletes the development and production state locks. Cannot write state or change infrastructure. |
| GitHub deployer | Writes state and manages infrastructure using the roles in [deployer-roles.tfvars](../bootstrap/deployer-roles.tfvars). |
| Airbyte BigQuery writer | Creates BigQuery jobs and edits the raw dataset. |
| Airbyte bucket reader | Reads objects in both ingestion and manual-upload buckets. |
| Application runtime | Creates BigQuery jobs, reads reporting data, and creates/reads manual-upload objects. |
| Worker runtime | Runs the `gso-worker-<env>` Cloud Run job: creates BigQuery jobs, edits the raw and ODS datasets, reads manual-upload objects, compiles and invokes Dataform workflows as `gso-dataform-<env>`, and reads its Airbyte secrets. The Next.js runtime can start the job with args overrides. See `infra/worker_service.tf`. |

GitHub uses separate Workload Identity Federation pools and service accounts for planning and deployment. Deployment authentication requires the configured repository and either `dev` with `development` or `main` with `production`.

Application and Airbyte service-account IDs receive an environment suffix through the [service-account module](../modules/service_accounts/README.md). Dataset and bucket permissions are managed in `infra/service_accounts.tf`.

## Terraform state

`bootstrap/` owns state storage and GitHub identities. `infra/` owns the data infrastructure. Separate roots keep routine deployments independent of bootstrap administration.

Both roots use a Google Cloud Storage backend. The infrastructure workflows select these prefixes in `TF_STATE_BUCKET`:

| Environment | Prefix | Default-workspace state object |
| --- | --- | --- |
| Development | `infra/dev` | `infra/dev/default.tfstate` |
| Production | `infra/prod` | `infra/prod/default.tfstate` |

Bootstrap uses its separately configured prefix. Preserve the existing bucket and prefix when working with an established state.

Prefixes separate resource inventories. Plan-state read and deploy-state write permissions cover the state bucket; the plan identity's lock-write permissions are restricted to the two infrastructure lock objects.

## Workflow inputs

Both workflows pass GitHub configuration variables and the selected `dev` or `prod` environment to the shared [Terraform-variable action](../.github/actions/terraform-vars/action.yml). It writes mapped resource inputs to `infra/github.auto.tfvars.json`, which Terraform loads automatically. Unset optional inputs retain their Terraform defaults.

Backend and authentication variables are consumed directly by workflow steps. They are separate from resource inputs.
