
variable "location" {
  description = "Azure region"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for project resources"
  type        = string
}

variable "project_name" {
  description = "Short project name for naming"
  type        = string
}

variable "key_vault_name" {
  type = string
}

variable "key_vault_rg" {
  type = string
}

variable "dbx_secret_scope_name" {
  type    = string
  default = "kv-scope"
}

variable "eh_secret_name" {
  type    = string
  default = "ehns-conn-str"
}

variable "storage_account_name" { type = string }

variable "storage_account_rg" { type = string }

variable "data_container_name" { type = string }

variable "bronze_path" {
  type    = string
  default = "cdc1/bronze1"
}

variable "checkpoint_path" {
  type    = string
  default = "cdc1/checkpoints1"
}