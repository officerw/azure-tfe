# Configure the Azure provider
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.40.0"
    }
    azapi = {
      source = "Azure/azapi"
      version = "~> 2.6.0"
    }
  }

  required_version = ">= 1.1.0"
}

# authentication vars set through .env and command line
variable "tenant_id" {}
variable "subscription_id" {}
variable "client_secret" {}

provider "azurerm" {
  features {}

  client_id = "a3449ef6-52ca-42b1-8a61-96eefa608d03"
  client_secret = var.client_secret
  subscription_id = var.subscription_id
  tenant_id = var.tenant_id
}

provider "azapi" {
  client_id = "a3449ef6-52ca-42b1-8a61-96eefa608d03"
  client_secret = var.client_secret
  subscription_id = var.subscription_id
  tenant_id = var.tenant_id
}

resource "azurerm_resource_group" "ms_defender_rg" {
  name     = "ms_defender_rg"
  location = var.location
}

resource "azurerm_storage_account" "ms_defender_storage_acc" {
  name = "stmsdefender1289"
  resource_group_name = "ms_defender_rg"
  location = var.location
  account_tier = "Standard"
  account_replication_type = "LRS"
}

resource "azapi_resource_action" "enable_defender_for_storage" {
  type        = "Microsoft.Security/defenderForStorageSettings@2022-12-01-preview"
  resource_id = "${azurerm_storage_account.ms_defender_storage_acc.id}/providers/Microsoft.Security/defenderForStorageSettings/current"
  method      = "PUT"

  body = {
    properties = {
      isEnabled = true
      malwareScanning = {
        onUpload = {
          isEnabled     = true
          capGBPerMonth = 10000
        }

        scanResultsEventGridTopicResourceId = "/subscriptions/${var.subscription_id}/resourceGroups/${azurerm_resource_group.ms_defender_rg.name}/providers/Microsoft.EventGrid/topics/${azurerm_eventgrid_topic.ms_defender_storage_acc_eventgrid_topic.name}"
      }
      sensitiveDataDiscovery = {
        isEnabled = true
      }
      overrideSubscriptionLevelSettings = true
    }
  }
}

resource "azurerm_eventgrid_topic" "ms_defender_storage_acc_eventgrid_topic" {
  name = "ms-defender-eventgrid-topic"
  location = var.location
  resource_group_name = "ms_defender_rg"
}

resource "azurerm_service_plan" "ms_defender_app_service_plan" {
  name                = "ms_defender_app_service_plan"
  resource_group_name = azurerm_resource_group.ms_defender_rg.name
  location            = azurerm_resource_group.ms_defender_rg.location
  os_type             = "Linux"
  sku_name            = "Y1"
}

resource "azurerm_storage_account" "ms_defender_storage_acc_logs" {
  name = "stmsdefenderlogs1289"
  resource_group_name = "ms_defender_rg"
  location = var.location
  account_tier = "Standard"
  account_replication_type = "LRS"
}

resource "azurerm_function_app" "ms_defender_test_function_app12142" {
  name                       = "ms-defender-test-function-app12142"
  location                   = azurerm_resource_group.ms_defender_rg.location
  resource_group_name        = azurerm_resource_group.ms_defender_rg.name
  app_service_plan_id        = azurerm_service_plan.ms_defender_app_service_plan.id
  storage_account_name       = azurerm_storage_account.ms_defender_storage_acc_logs.name
  storage_account_access_key = azurerm_storage_account.ms_defender_storage_acc_logs.primary_access_key
}