# Jenkins + SonarQube on one EC2 instance (docker compose). Jenkins only builds,
# scans and pushes images; deployment is pulled by Argo CD, so Jenkins has no
# cluster credentials at all.

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "jenkins" {
  count       = var.enable_jenkins ? 1 : 0
  name_prefix = "${var.name}-jenkins-"
  description = "Jenkins (8080) and SonarQube (9000) from admin CIDRs"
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

# Push images to ECR only (no admin rights).
resource "aws_iam_role_policy_attachment" "jenkins_ecr" {
  count      = var.enable_jenkins ? 1 : 0
  role       = aws_iam_role.jenkins[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

# Shell access via SSM Session Manager instead of an open SSH port.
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

resource "aws_instance" "jenkins" {
  count = var.enable_jenkins ? 1 : 0

  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = "t3.large"
  subnet_id              = module.vpc.public_subnets[0]
  vpc_security_group_ids = [aws_security_group.jenkins[0].id]
  iam_instance_profile   = aws_iam_instance_profile.jenkins[0].name
  monitoring             = true

  associate_public_ip_address = true

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2 # containers must reach the instance role
  }

  root_block_device {
    volume_size = 50
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = templatefile("${path.module}/templates/jenkins-user-data.sh.tpl", {
    compose_yml        = file("${path.module}/../../jenkins/docker-compose.yml")
    jenkins_dockerfile = file("${path.module}/../../jenkins/Dockerfile")
    region             = var.region
  })
  user_data_replace_on_change = true

  tags = { Name = "${var.name}-jenkins" }
}
