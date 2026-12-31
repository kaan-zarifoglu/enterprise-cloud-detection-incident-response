# State bootstrap

The bootstrap state is now remote. For a fresh checkout, use the ignored backend.hcl with terraform init -lockfile=readonly -backend-config=backend.hcl. Initial bootstrap procedure for a new environment: Keep a restricted backup outside the checkout. Use the existing ignored terraform.tfvars and verify tenant, subscription and storage account privately. The lock file selects AzureRM 5.0.0.

1. Author azurerm_storage_container.detection_state in main.tf. Name it tfstate-detection, reference local.state_storage_account_id, require private access and protect against destruction.
2. Author azurerm_role_assignment.detection_state_writer in rbac.tf. Azure uses a generated GUID for the assignment name. Grant Storage Blob Data Contributor to the approved bootstrap principal using the new container's ARM resource ID as scope. Verify the current principal and inherited grants.
3. Run terraform fmt, terraform init -lockfile=readonly and terraform validate. Save a private plan with terraform plan -out=bootstrap.tfplan. Review exactly two additions, the principal and scope, and zero updates or deletes. Obtain owner approval before applying the reviewed plan.
4. Verify privacy and RBAC, then run terraform plan -detailed-exitcode. Expect exit 0. Record sanitized results in T-00.
5. Keep local state until backup and container access are verified. For an approved migration, declare an empty azurerm backend in backend.tf, authenticate with Entra ID and run terraform init -migrate-state -backend-config=backend.hcl. Confirm the new blob and compare state addresses with the backup, then repeat the no-change plan. Each operational root has its own key.
