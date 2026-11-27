# One secret holds everything the backend needs. External Secrets syncs it
# into a Kubernetes Secret; nothing sensitive lives in Git or in images.
resource "aws_secretsmanager_secret" "app" {
  name                    = "${var.name}/app"
  description             = "Runtime configuration for the Netflix backend"
  recovery_window_in_days = 7
}

resource "aws_secretsmanager_secret_version" "app" {
  secret_id = aws_secretsmanager_secret.app.id

  secret_string = jsonencode({
    DB_HOST      = aws_db_instance.postgres.address
    DB_PORT      = tostring(aws_db_instance.postgres.port)
    DB_NAME      = aws_db_instance.postgres.db_name
    DB_USER      = aws_db_instance.postgres.username
    DB_PASSWORD  = random_password.db.result
    TMDB_API_KEY = var.tmdb_api_key
  })
}
