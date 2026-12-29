output "resource_group_name" {
  description = "Existing resource group"
  value       = data.azurerm_resource_group.printdesk.name
}

output "vm_name" {
  description = "PrintDesk virtual machine name"
  value       = azurerm_linux_virtual_machine.printdesk_vm.name
}

output "vm_public_ip" {
  description = "PrintDesk VM public IP"
  value       = azurerm_public_ip.printdesk_ip.ip_address
}

output "vm_private_ip" {
  description = "PrintDesk VM private IP"
  value       = azurerm_network_interface.printdesk_nic.private_ip_address
}

output "ssh_command" {
  description = "Command to connect to the VM"

  value = "ssh -i ~/.ssh/printdesk_azure ${var.admin_username}@${azurerm_public_ip.printdesk_ip.ip_address}"
}

output "storage_account_name" {
  description = "Storage account for application releases"
  value       = azurerm_storage_account.printdesk_storage.name
}

output "storage_container_name" {
  description = "Private deployment artifact container"
  value       = azurerm_storage_container.printdesk_releases.name
}

output "managed_identity_id" {
  description = "Managed identity attached to the VM"
  value       = var.managed_identity_id
}