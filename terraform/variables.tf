variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "resource_group_name" {
  description = "Existing Azure resource group"
  type        = string
  default     = "RG-Birlasoft07"
}

variable "location" {
  description = "Azure deployment region"
  type        = string
  default     = "centralindia"
}

variable "project_name" {
  description = "Project resource naming prefix"
  type        = string
  default     = "printdesk"
}

variable "vm_size" {
  description = "Approved Azure VM size"
  type        = string
}

variable "admin_username" {
  description = "Linux VM administrator username"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key"
  type        = string
  default     = "~/.ssh/printdesk_azure.pub"
}

variable "allowed_ssh_cidr" {
  description = "Approved public IP range for SSH access"
  type        = string

  validation {
    condition     = can(cidrhost(var.allowed_ssh_cidr, 0))
    error_message = "Enter a valid CIDR, such as 203.0.113.10/32."
  }
}

variable "managed_identity_id" {
  description = "Resource ID of an existing approved user-assigned managed identity"
  type        = string
}

variable "tags" {
  description = "Tags for PrintDesk resources"
  type        = map(string)

  default = {
    Project     = "PrintDesk"
    Environment = "Capstone"
    ManagedBy   = "Terraform"
  }
}