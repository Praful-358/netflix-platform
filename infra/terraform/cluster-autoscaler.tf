
# ------------------------------------------------------------
# EKS CLUSTER AUTOSCALER
# ------------------------------------------------------------

# 1. IAM Policy for Cluster Autoscaler

data "aws_iam_policy_document" "cluster_autoscaler" {

  # Read-only permissions
  statement {
    effect = "Allow"

    actions = [
      "autoscaling:DescribeAutoScalingGroups",
      "autoscaling:DescribeAutoScalingInstances",
      "autoscaling:DescribeLaunchConfigurations",
      "autoscaling:DescribeScalingActivities",
      "autoscaling:DescribeTags",
      "ec2:DescribeImages",
      "ec2:DescribeInstanceTypes",
      "ec2:DescribeLaunchTemplateVersions",
      "ec2:GetInstanceTypesFromInstanceRequirements",
      "eks:DescribeNodegroup"
    ]

    resources = ["*"]
  }

  # Scaling permissions restricted to this EKS cluster's ASGs
  statement {
    effect = "Allow"

    actions = [
      "autoscaling:SetDesiredCapacity",
      "autoscaling:TerminateInstanceInAutoScalingGroup"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/k8s.io/cluster-autoscaler/enabled"
      values   = ["true"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/k8s.io/cluster-autoscaler/${var.name}"
      values   = ["owned"]
    }
  }
}

# 2. Create IAM Policy

resource "aws_iam_policy" "cluster_autoscaler" {

  name        = "${var.name}-cluster-autoscaler"
  description = "IAM permissions for EKS Cluster Autoscaler"

  policy = data.aws_iam_policy_document.cluster_autoscaler.json
}

# 3. Create IAM Role using EKS Pod Identity

resource "aws_iam_role" "cluster_autoscaler" {

  name = "${var.name}-cluster-autoscaler"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "pods.eks.amazonaws.com"
        }

        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })

  tags = {
    Name        = "${var.name}-cluster-autoscaler"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# 4. Attach IAM Policy to IAM Role

resource "aws_iam_role_policy_attachment" "cluster_autoscaler" {

  role       = aws_iam_role.cluster_autoscaler.name
  policy_arn = aws_iam_policy.cluster_autoscaler.arn
}

# 5. Associate IAM Role with EKS Pod Identity

resource "aws_eks_pod_identity_association" "cluster_autoscaler" {

  cluster_name    = module.eks.cluster_name
  namespace       = "kube-system"
  service_account = "cluster-autoscaler"

  role_arn = aws_iam_role.cluster_autoscaler.arn
}
