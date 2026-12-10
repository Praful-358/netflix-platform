
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 20.24"

  create                        = true
  putin_khuylo                  = true
  create_cluster_security_group = true
  create_node_security_group    = true

  # Current AWS identity becomes KMS key administrator.
  kms_key_administrators = [
    data.aws_caller_identity.current.arn
  ]

  cluster_name    = var.name
  cluster_version = var.eks_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Restricted public API access.
  cluster_endpoint_public_access       = true
  cluster_endpoint_public_access_cidrs = var.admin_cidrs

  enable_cluster_creator_admin_permissions = true

  # Essential EKS add-ons.
  cluster_addons = {
    coredns                = {}
    kube-proxy             = {}
    vpc-cni                = {}
    eks-pod-identity-agent = {}
    aws-ebs-csi-driver     = {}
  }

  # Single worker node for temporary demonstration.
  eks_managed_node_groups = {
    default = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.node_instance_types

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      iam_role_additional_policies = {
        ebs_csi = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
      }

      # Enforce IMDSv2.
      metadata_options = {
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
      }

      # Cluster Autoscaler discovery tags.
      tags = {
        "k8s.io/cluster-autoscaler/enabled"     = "true"
        "k8s.io/cluster-autoscaler/${var.name}" = "owned"
      }
    }
  }
}
