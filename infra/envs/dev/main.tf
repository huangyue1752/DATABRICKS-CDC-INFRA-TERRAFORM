data "azurerm_resource_group" "rg" {
  name = var.resource_group_name
}

resource "azurerm_databricks_workspace" "workspace" {
  name                = "dew-${var.project_name}-dev"
  resource_group_name = data.azurerm_resource_group.rg.name
  location            = data.azurerm_resource_group.rg.location
  sku                 = "premium"
}

data "azurerm_key_vault" "kv" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_rg
}

resource "databricks_secret_scope" "kv_scope" {
  name = var.dbx_secret_scope_name

  keyvault_metadata {
    resource_id = data.azurerm_key_vault.kv.id
    dns_name    = data.azurerm_key_vault.kv.vault_uri
  }
}

data "azurerm_storage_account" "sa" {
  name                = var.storage_account_name
  resource_group_name = var.storage_account_rg
}

resource "azurerm_storage_container" "data" {
  name                  = var.data_container_name
  storage_account_name  = data.azurerm_storage_account.sa.name
  container_access_type = "private"
}

resource "azurerm_databricks_access_connector" "ac" {
  name                = "dbx-ac-${var.project_name}-dev"
  resource_group_name = var.resource_group_name
  location            = data.azurerm_resource_group.rg.location

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_role_assignment" "ac_blob_contrib" {
  scope                = data.azurerm_storage_account.sa.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_databricks_access_connector.ac.identity[0].principal_id
}

resource "databricks_storage_credential" "cred" {
  name = "cred_${var.project_name}_dev"

  azure_managed_identity {
    access_connector_id = azurerm_databricks_access_connector.ac.id
  }
}

resource "databricks_external_location" "bronze_loc" {
  name            = "loc_${var.project_name}_bronze_dev"
  url             = "abfss://${azurerm_storage_container.data.name}@${data.azurerm_storage_account.sa.name}.dfs.core.windows.net/${var.bronze_path}"
  credential_name = databricks_storage_credential.cred.name
}

resource "databricks_external_location" "checkpoint_loc" {
  name            = "loc_${var.project_name}_chk_dev"
  url             = "abfss://${azurerm_storage_container.data.name}@${data.azurerm_storage_account.sa.name}.dfs.core.windows.net/${var.checkpoint_path}"
  credential_name = databricks_storage_credential.cred.name
}


resource "databricks_notebook" "eh_to_bronze" {
  path   = "/Shared/01_eventhub_to_bronze"
  source = "${path.module}/../../../databricks/notebooks/01_eventhub_to_bronze.py"
}

data "databricks_spark_version" "dbr_14_lts" {
  long_term_support = true
  ml                = false
  genomics          = false
  # match the LTS line you want (Spark 3.x)
  spark_version     = "3.5"
}

data "databricks_node_type" "smallest" {
  local_disk = true
}

resource "databricks_job" "eh_to_bronze_job" {
  name = "job_${var.project_name}_eh_to_bronze_dev"

  job_cluster {
    job_cluster_key = "bronze_cluster"

    new_cluster {
      spark_version           = "14.3.x-scala2.12"
      node_type_id            = data.databricks_node_type.smallest.id
      num_workers             = 1
    }
  }

  task {
    task_key        = "eh_to_bronze"
    job_cluster_key = "bronze_cluster"

    notebook_task {
      notebook_path = databricks_notebook.eh_to_bronze.path

      base_parameters = {
        eh_namespace      = "cdc-dev-ehns"
        eh_name           = "mysql-cdc-dev-eh"
        eh_consumer_group = "dbx-bronze-dev" # use this for now

        secret_scope = var.dbx_secret_scope_name
        secret_key   = "ehns-conn-str"

        bronze_path     = "abfss://${var.data_container_name}@${var.storage_account_name}.dfs.core.windows.net/${var.bronze_path}/mysql-cdc-dev-eh"
        checkpoint_path = "abfss://${var.data_container_name}@${var.storage_account_name}.dfs.core.windows.net/${var.checkpoint_path}/mysql-cdc-dev-eh"
      }
    }

    library {
      maven {
        coordinates = "com.microsoft.azure:azure-eventhubs-spark_2.12:2.3.22"
      }
    }
  }
}# test
