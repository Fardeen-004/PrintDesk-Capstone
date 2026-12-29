# -----------------------------------------
# Existing Resource Group
# -----------------------------------------

data "azurerm_resource_group" "printdesk" {
  name = var.resource_group_name
}


# -----------------------------------------
# Virtual Network
# -----------------------------------------

resource "azurerm_virtual_network" "printdesk_vnet" {
  name                = "${var.project_name}-vnet"
  address_space       = ["10.20.0.0/16"]
  location            = var.location
  resource_group_name = data.azurerm_resource_group.printdesk.name

  tags = var.tags
}


# -----------------------------------------
# Subnet
# -----------------------------------------

resource "azurerm_subnet" "printdesk_subnet" {
  name                 = "${var.project_name}-subnet"
  resource_group_name  = data.azurerm_resource_group.printdesk.name
  virtual_network_name = azurerm_virtual_network.printdesk_vnet.name

  address_prefixes = ["10.20.1.0/24"]
}


# -----------------------------------------
# Network Security Group
# -----------------------------------------

resource "azurerm_network_security_group" "printdesk_nsg" {
  name                = "${var.project_name}-nsg"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.printdesk.name

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.allowed_ssh_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-HTTP"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "Internet"
    destination_address_prefix = "*"
  }

  tags = var.tags
}


# -----------------------------------------
# Associate NSG With Subnet
# -----------------------------------------

resource "azurerm_subnet_network_security_group_association" "printdesk_association" {
  subnet_id                 = azurerm_subnet.printdesk_subnet.id
  network_security_group_id = azurerm_network_security_group.printdesk_nsg.id
}


# -----------------------------------------
# Static Standard Public IP
# -----------------------------------------

resource "azurerm_public_ip" "printdesk_ip" {
  name                = "${var.project_name}-public-ip"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.printdesk.name

  allocation_method = "Static"
  sku               = "Standard"

  tags = var.tags
}


# -----------------------------------------
# Network Interface
# -----------------------------------------

resource "azurerm_network_interface" "printdesk_nic" {
  name                = "${var.project_name}-nic"
  location            = var.location
  resource_group_name = data.azurerm_resource_group.printdesk.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.printdesk_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.printdesk_ip.id
  }

  tags = var.tags

  depends_on = [
    azurerm_subnet_network_security_group_association.printdesk_association
  ]
}


# -----------------------------------------
# Ubuntu Linux Virtual Machine
# -----------------------------------------

resource "azurerm_linux_virtual_machine" "printdesk_vm" {
  name                = "${var.project_name}-vm"
  resource_group_name = data.azurerm_resource_group.printdesk.name
  location            = var.location

  size           = var.vm_size
  admin_username = var.admin_username

  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.printdesk_nic.id
  ]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  identity {
    type = "UserAssigned"

    identity_ids = [
      var.managed_identity_id
    ]
  }

  tags = var.tags
}


# -----------------------------------------
# Unique Storage Account Name
# -----------------------------------------

resource "random_string" "storage_suffix" {
  length  = 8
  upper   = false
  special = false
  numeric = true
}


# -----------------------------------------
# Storage Account for Release Artifacts
# -----------------------------------------

resource "azurerm_storage_account" "printdesk_storage" {
  name = "printdesk${random_string.storage_suffix.result}"

  resource_group_name = data.azurerm_resource_group.printdesk.name
  location            = var.location

  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  min_tls_version                 = "TLS1_2"
  https_traffic_only_enabled      = true
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false

  tags = var.tags
}


# -----------------------------------------
# Private Blob Container
# -----------------------------------------

resource "azurerm_storage_container" "printdesk_releases" {
  name                  = "releases"
  storage_account_id    = azurerm_storage_account.printdesk_storage.id
  container_access_type = "private"
}