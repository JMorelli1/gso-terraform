variable "project_id" {
  description = "Existing Google Cloud project in which accounts and optional project-role grants are managed."
  type        = string
  nullable    = false

  validation {
    condition     = length(trimspace(var.project_id)) > 0 && var.project_id == trimspace(var.project_id)
    error_message = "project_id must be nonempty and have no surrounding whitespace."
  }
}

variable "environment" {
  description = "Environment name for this deployment. Used in resource names and labels."
  type        = string
  nullable    = false

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9._-]{1,220}[a-z0-9]$", var.environment))
    error_message = "environment must be a valid lowercase GCP resource name."
  }
}

variable "accounts" {
  description = "Accounts keyed by stable logical names. Supply explicit account IDs, including any desired environment suffix; project_roles grants access within project_id only."
  type = map(object({
    account_id    = string
    description   = string
    display_name  = optional(string)
    project_roles = optional(set(string), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for account in var.accounts : can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", account.account_id))
    ])
    error_message = "Each account_id must be 6–30 characters, start with a lowercase letter, end with a lowercase letter or digit, and contain only lowercase letters, digits, or hyphens."
  }

  validation {
    condition     = length(distinct([for account in var.accounts : account.account_id])) == length(var.accounts)
    error_message = "Account IDs must be unique within this module's project."
  }

  validation {
    condition = alltrue([
      for account in var.accounts : try(length(trimspace(account.description)) > 0, false)
    ])
    error_message = "Each account must have a nonempty description explaining its purpose."
  }

  validation {
    condition = alltrue(flatten([
      for account in var.accounts : [
        for role in account.project_roles : can(regex("^(roles/[a-zA-Z0-9_.]+|projects/[^/]+/roles/[a-zA-Z0-9_.]+|organizations/[0-9]+/roles/[a-zA-Z0-9_.]+)$", role))
      ]
    ]))
    error_message = "Project roles must use roles/ROLE, projects/PROJECT/roles/ROLE, or organizations/NUMBER/roles/ROLE identifiers."
  }
}
