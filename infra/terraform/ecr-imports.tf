# Import existing ECR repositories

import {
  to = aws_ecr_repository.app["frontend"]
  id = "netflix-frontend"
}

import {
  to = aws_ecr_repository.app["backend"]
  id = "netflix-backend"
}

# Import existing ECR lifecycle policies

import {
  to = aws_ecr_lifecycle_policy.app["frontend"]
  id = "netflix-frontend"
}

import {
  to = aws_ecr_lifecycle_policy.app["backend"]
  id = "netflix-backend"
}