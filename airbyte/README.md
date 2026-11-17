# Airbyte Infrastructure

> [!IMPORTANT]
> Deploying Airbyte depends on the existing GCP resources from `infra/`

Configuration for the Airbyte service. Defines the sources, destinations, and connections for ingestion.

Note that GCP permissions, such as the creation of a service account Airbyte impersonates, are defined in `infra/`.

## Setup

[Create an app registration](https://docs.airbyte.com/platform/using-airbyte/configuring-api-access) so the Airbyte terraform provider can authenticate with your Airbyte instance. Take the credentials and set them as the `client_id` and `client_secret` variables. Also make sure to set the `workspace_id` which can be found in the URL from your Airbyte dashboard.

### Data Provider Credentials

Set each data source provider's credentials in the respective variables. These are Mailchimp, Facebook Pages, Facebook Marketing, Instagram, and GA4. Mailchimp and the Facebook / Instagram sources require API keys, while GA4 involves providing a service account access to the analytics account. Reference our API access instructions on how to set these up.

### GCP Credentials

To read from GA4 and write to BigQuery, Airbyte requires service accounts. We provision two in `infra/`: `gso-airbyte-ga4-reader` and `gso-airbyte-bq-writer`. Service account keys will have to be generated for both and put in your `.tfvars` file (see `example.tfvars`) for authentication.

## Running

```bash
# in this directory,
terraform plan -var-file=your.tfvars -out=infra.tfplan # review changes
terraform apply infra.tfplan
```
