output "emails" {
  description = "Service-account emails keyed by the caller's logical account names."
  value       = { for key, account in google_service_account.accounts : key => account.email }
}

output "names" {
  description = "Fully qualified service-account resource names keyed by logical account names."
  value       = { for key, account in google_service_account.accounts : key => account.name }
}

output "members" {
  description = "IAM member identifiers (serviceAccount:EMAIL) for bucket, dataset, or other grants managed by the caller."
  value       = { for key, account in google_service_account.accounts : key => account.member }
}
