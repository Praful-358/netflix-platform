
# Jenkins + SonarQube on one EC2 instance using Docker Compose.
# Jenkins builds, scans and pushes images to ECR.
# Argo CD handles Kubernetes deployment.

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "jenkins" {
  count       = var.enable_jenkins ? 1 : 0
  name_prefix = "${var.name}-jenkins-"
  description = "Jenkins and SonarQube access from admin CIDRs"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "Jenkins UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = var.admin_cidrs
  }

  ingress {
    description = "SonarQube UI"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = var.admin_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Jenkins EC2 IAM role
resource "aws_iam_role" "jenkins" {
  count = var.enable_jenkins ? 1 : 0
  name  = "${var.name}-jenkins"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# ECR access for Docker image push
resource "aws_iam_role_policy_attachment" "jenkins_ecr" {
  count      = var.enable_jenkins ? 1 : 0
  role       = aws_iam_role.jenkins[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

# SSM Session Manager access
resource "aws_iam_role_policy_attachment" "jenkins_ssm" {
  count      = var.enable_jenkins ? 1 : 0
  role       = aws_iam_role.jenkins[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "jenkins" {
  count = var.enable_jenkins ? 1 : 0
  name  = "${var.name}-jenkins"
  role  = aws_iam_role.jenkins[0].name
}

# Jenkins and SonarQube EC2 instance
resource "aws_instance" "jenkins" {
  count = var.enable_jenkins ? 1 : 0

  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = "t3.large"
  subnet_id              = module.vpc.public_subnets[0]
  vpc_security_group_ids = [aws_security_group.jenkins[0].id]
  iam_instance_profile   = aws_iam_instance_profile.jenkins[0].name

  # Disable detailed CloudWatch monitoring to reduce costs.
  monitoring = false

  associate_public_ip_address = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = templatefile("${path.module}/templates/jenkins-user-data.sh.tpl", {
    compose_yml        = file("${path.module}/../../jenkins/docker-compose.yml")
    jenkins_dockerfile = file("${path.module}/../../jenkins/Dockerfile")
    region             = var.region
  })

  user_data_replace_on_change = true

  tags = {
    Name = "${var.name}-jenkins"
  }

  # Prevent replacement when AWS publishes a newer AMI.
  lifecycle {
    ignore_changes = [ami]
  }
}
