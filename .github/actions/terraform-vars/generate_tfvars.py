"""Generate Terraform inputs from repository and selected environment variables."""

import json
import os
from pathlib import Path


# ADD VARIABLES HERE after declaring them in infra/variables.tf and GitHub Settings.
# Each entry maps a Terraform input name (left) to a GitHub variable name (right).
# These mappings handle string inputs. Parse numbers, booleans, lists, and maps
# into their corresponding Python types before writing them to the JSON file.

# Required inputs: fail early when a GitHub variable is missing or empty.
REQUIRED_VARIABLES = {
    "project_id": "GCP_PROJECT_ID",
    "ingestion_bucket_name": "GCP_INGESTION_BUCKET",
    "uploads_bucket_name": "GCP_UPLOADS_BUCKET",
    "data_github_repository_id": "DATA_GITHUB_REPOSITORY_ID",
}

# Optional overrides: omit unset values so defaults in infra/variables.tf apply.
# Keep default values in Terraform rather than duplicating them here.
OPTIONAL_VARIABLES = {
    "region": "GCP_REGION",
    "dataform_git_repository_url": "DATAFORM_GIT_REPOSITORY_URL",
    "shared_resources_environment": "SHARED_RESOURCES_ENVIRONMENT",
    "worker_airbyte_connection_ids": "WORKER_AIRBYTE_CONNECTION_IDS",
}


def main():
    github_variables = json.loads(os.environ["GITHUB_CONFIG_VARIABLES"])
    environment = os.environ["TERRAFORM_ENVIRONMENT"]

    if environment not in ("dev", "prod"):
        raise SystemExit("Terraform environment must be 'dev' or 'prod'.")

    missing_variables = [
        github_name
        for github_name in REQUIRED_VARIABLES.values()
        if not github_variables.get(github_name)
    ]
    if missing_variables:
        raise SystemExit(
            "Missing required GitHub variables: " + ", ".join(missing_variables)
        )

    # The environment comes from the workflow input rather than GitHub variables.
    terraform_variables = {"environment": environment}
    for terraform_name, github_name in REQUIRED_VARIABLES.items():
        terraform_variables[terraform_name] = github_variables[github_name]

    for terraform_name, github_name in OPTIONAL_VARIABLES.items():
        value = github_variables.get(github_name)
        if value:
            terraform_variables[terraform_name] = value

    worker_schedule_enabled = github_variables.get("WORKER_SCHEDULE_ENABLED", "")
    if worker_schedule_enabled:
        if worker_schedule_enabled not in ("true", "false"):
            raise SystemExit("WORKER_SCHEDULE_ENABLED must be 'true' or 'false'.")
        terraform_variables["worker_schedule_enabled"] = worker_schedule_enabled == "true"

    # Terraform automatically loads this file when run with -chdir=infra.
    destination = Path(os.environ["GITHUB_WORKSPACE"]) / "infra/github.auto.tfvars.json"
    destination.write_text(
        json.dumps(terraform_variables, indent=2) + "\n", encoding="utf-8"
    )
    # Report the filename without logging configuration values.
    print(f"Created {destination}")


if __name__ == "__main__":
    main()
