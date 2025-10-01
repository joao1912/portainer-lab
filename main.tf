terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.2.0"
}

provider "aws" {
  region = var.aws_region
}

data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_key_pair" "default" {
  key_name   = var.key_name
  public_key = file("key.pub")
}

resource "aws_security_group" "ec2_sg" {
  name        = "ec2_allow_web_and_ssh"
  description = "Allow SSH, HTTP, HTTPS and 9001 inbound traffic"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Custom 9001"
    from_port   = 9001
    to_port     = 9001
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Swarm manager to worker"
    from_port   = 2377
    to_port     = 2377
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Swarm internal TCP"
    from_port   = 7946
    to_port     = 7946
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Swarm internal UDP"
    from_port   = 7946
    to_port     = 7946
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Overlay network"
    from_port   = 4789
    to_port     = 4789
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Access UI Portainer https"
    from_port   = 9443
    to_port     = 9443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Access UI Portainer http"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "ec2-sg-web-ssh-9001"
  }
}

resource "aws_iam_role" "ec2_ssm_role" {
  name = "ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_full_access" {
  role       = aws_iam_role.ec2_ssm_role.name
  policy_arn = var.policy_arn_ssm
}

resource "aws_iam_instance_profile" "ec2_profile" {
  name = "ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm_role.name
}

resource "aws_instance" "manager" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.default.key_name
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.id

  tags = {
    Name    = "tf-manager"
    Project = "Portainer-Lab"
  }

  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y docker
    systemctl enable docker
    systemctl start docker
    sleep 10
    
    usermod -a -G docker ec2-user
    
    docker swarm init
    
    TOKEN=$(docker swarm join-token -q worker)
    aws ssm put-parameter \
      --name "swarm-worker-token" \
      --type "SecureString" \
      --value "$TOKEN" \
      --overwrite \
      --region us-east-1 || true
    
    docker network create --driver overlay portainer-net
    
    docker service create \
      --name portainer-agent \
      --network portainer-net \
      --mode global \
      --mount type=bind,src=/var/run/docker.sock,dst=/var/run/docker.sock \
      --mount type=bind,src=/var/lib/docker/volumes,dst=/var/lib/docker/volumes \
      portainer/agent:lts
    
    docker service create \
      --name portainer \
      --network portainer-net \
      --publish published=9443,target=9443,mode=host \
      --publish published=9000,target=9000,mode=host \
      --publish published=8000,target=8000,mode=host \
      --constraint 'node.role == manager' \
      --mount type=volume,src=portainer_data,dst=/data \
      portainer/portainer-ce:lts \
      -H tcp://portainer-agent:9001 --tlsskipverify
    
    echo "Portainer rodando!"
  EOF
}


resource "aws_instance" "worker" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.default.key_name
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  depends_on             = [aws_instance.manager]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.id

  tags = {
    Name    = "tf-worker"
    Project = "Portainer-Lab"
  }

  user_data = <<-EOF
              #!/bin/bash
              yum update -y
              yum install -y docker aws-cli
              systemctl enable docker
              systemctl start docker
              usermod -a -G docker ec2-user

              # Recupera token worker do SSM
              TOKEN=$(aws ssm get-parameter \
                --name "swarm-worker-token" \
                --with-decryption \
                --query "Parameter.Value" \
                --output text \
                --region us-east-1)

              # IP privado do manager via Terraform
              MANAGER_IP=${aws_instance.manager.private_ip}

              docker swarm join --token $TOKEN $MANAGER_IP:2377

              EOF
}
