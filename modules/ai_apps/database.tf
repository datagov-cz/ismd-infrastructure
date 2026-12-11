resource "azurerm_postgresql_flexible_server_database" "ai" {
  name      = var.postgres_db_name
  server_id = var.postgres_server_id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
