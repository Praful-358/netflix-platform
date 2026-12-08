
# Cluster add-ons installed by Terraform. The application itself is delivered
# by Argo CD (GitOps) - see ../../argocd.

resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  namespace  = "kube-system"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = "3.12.1"

  depends_on = [module.eks]
}

resource "helm_release" "aws_lb_controller" {
  name       = "aws-load-balancer-controller"
  namespace  = "kube-system"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = "1.8.1"

  set {
    name  = "clusterName"
    value = module.eks.cluster_name
  }
  set {
    name  = "region"
    value = var.region
  }
  set {
    name  = "vpcId"
    value = module.vpc.vpc_id
  }
  set {
    name  = "serviceAccount.name"
    value = "aws-load-balancer-controller"
  }

  depends_on = [module.aws_lb_controller_identity, helm_release.metrics_server]
}

resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  namespace        = "external-secrets"
  create_namespace = true
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = "0.9.20"

  set {
    name  = "installCRDs"
    value = "true"
  }
  set {
    name  = "serviceAccount.name"
    value = "external-secrets"
  }

  depends_on = [module.external_secrets_identity, module.eks]
}

resource "helm_release" "external_dns" {
  count            = var.route53_zone_id != "" ? 1 : 0
  name             = "external-dns"
  namespace        = "external-dns"
  create_namespace = true
  repository       = "https://kubernetes-sigs.github.io/external-dns/"
  chart            = "external-dns"
  version          = "1.14.5"

  set {
    name  = "serviceAccount.name"
    value = "external-dns"
  }
  set {
    name  = "policy"
    value = "upsert-only"
  }
  set {
    name  = "domainFilters[0]"
    value = var.domain_name
  }

  depends_on = [module.external_dns_identity]
}

resource "helm_release" "argocd" {
  name             = "argocd"
  namespace        = "argocd"
  create_namespace = true
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = "7.4.4"

  # Reach the UI with: kubectl -n argocd port-forward svc/argocd-server 8443:443
  depends_on = [module.eks, helm_release.aws_lb_controller]
}

resource "random_password" "grafana" {
  length  = 24
  special = false
}

resource "helm_release" "kube_prometheus_stack" {
  name             = "monitoring"
  namespace        = "monitoring"
  create_namespace = true
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = "61.3.2"
  timeout          = 900

  values = [file("${path.module}/../../monitoring/kube-prometheus-values.yaml")]

  set_sensitive {
    name  = "grafana.adminPassword"
    value = random_password.grafana.result
  }

  depends_on = [kubernetes_storage_class_v1.gp3, module.eks]
}

# Container Insights + Fluent Bit logs -> CloudWatch.
resource "aws_eks_addon" "cloudwatch_observability" {
  cluster_name  = module.eks.cluster_name
  addon_name    = "amazon-cloudwatch-observability"
  addon_version = "v8.0.1-eksbuild.1"

  pod_identity_association {
    role_arn        = module.cloudwatch_observability_identity.iam_role_arn
    service_account = "cloudwatch-agent"
  }

  depends_on = [module.eks]
}
