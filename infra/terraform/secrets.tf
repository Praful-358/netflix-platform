
# One secret holds everything the backend needs. External Secrets syncs it
# into a Kubernetes Secret; nothing sensitive lives in Git or in images.

resource "aws_secretsmanager_secret" "app" {
  name                    = "${var.name}/app"
  description             = "Runtime configuration for the Netflix backend"
  recovery_window_in_days = 7
}
