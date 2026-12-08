
output "region" {
  value = var.region
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}

output "ecr_repository_urls" {
  value = {
    for k, r in aws_ecr_repository.app : k => r.repository_url
  }
}

output "app_secret_name" {
  value = aws_secretsmanager_secret.app.name
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.address
}

output "waf_acl_arn" {
  value = try(
    var.enable_waf ? aws_wafv2_web_acl.alb[0].arn : "",
    ""
  )
}

output "jenkins_url" {
  value = try(
    var.enable_jenkins ? "http://${aws_instance.jenkins[0].public_ip}:8080" : "",
    ""
  )
}

output "sonarqube_url" {
  value = try(
    var.enable_jenkins ? "http://${aws_instance.jenkins[0].public_ip}:9000" : "",
    ""
  )
}

output "grafana_admin_password" {
  value     = random_password.grafana.result
  sensitive = true
}

output "argocd_admin_password_command" {
  value = "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
}

output "alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}
