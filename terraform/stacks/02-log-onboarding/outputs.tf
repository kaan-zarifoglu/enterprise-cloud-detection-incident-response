output "workspace_ids" {
  description = "Existing workspace ARM IDs for route comparison. Keep IDs out of public evidence."
  value       = local.workspaces
  sensitive   = true
}
