#############################################
# PROVIDER
#############################################
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "ap-south-1"
}

#############################################
# VPC with DNS Enabled (Important Fix)
#############################################
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "mahesh-vpc"
  }
}

#############################################
# PUBLIC SUBNETS
#############################################
resource "aws_subnet" "public_1a" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true
}

resource "aws_subnet" "public_1b" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true
}

#############################################
# INTERNET GATEWAY + ROUTES
#############################################
resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id
}

resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }
}

resource "aws_route_table_association" "assoc_1a" {
  subnet_id      = aws_subnet.public_1a.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "assoc_1b" {
  subnet_id      = aws_subnet.public_1b.id
  route_table_id = aws_route_table.public_rt.id
}

#############################################
# SSH KEY AUTO GENERATION
#############################################
resource "tls_private_key" "mahesh_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "mahesh_generated" {
  key_name   = "mahesh-auto-key"
  public_key = tls_private_key.mahesh_key.public_key_openssh
}

resource "local_file" "private_key" {
  filename        = "${path.module}/mahesh-key.pem"
  content         = tls_private_key.mahesh_key.private_key_pem
  file_permission = "0400"
}

#############################################
# VARIABLES
#############################################
variable "db_password" {
  default   = "mahesh05"
  sensitive = true
}

#############################################
# SECURITY GROUPS
#############################################
resource "aws_security_group" "ec2_sg" {
  name   = "ec2-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "rds_sg" {
  name   = "rds-sg"
  vpc_id = aws_vpc.main.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

#############################################
# SPRING BOOT APP SERVER
#############################################
resource "aws_instance" "app" {
  ami                    = "ami-0f58b397bc5c1f2e8"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_1a.id
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  key_name               = aws_key_pair.mahesh_generated.key_name

  user_data = <<-EOF
#!/bin/bash
apt-get update -y
apt-get install -y openjdk-17-jre-headless git wget unzip maven mysql-client
mkdir -p /opt/app
chown ubuntu:ubuntu /opt/app
EOF

  tags = {
    Name = "springboot-app"
  }
}

#############################################
# JENKINS SERVER
#############################################
resource "aws_instance" "jenkins" {
  ami                    = "ami-0f58b397bc5c1f2e8"
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_1a.id
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]
  key_name               = aws_key_pair.mahesh_generated.key_name

  user_data = <<-EOF
#!/bin/bash
sudo apt update -y
sudo apt install -y openjdk-17-jdk maven wget gnupg

sudo mkdir -p /etc/apt/keyrings
sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key

echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
| sudo tee /etc/apt/sources.list.d/jenkins.list > /dev/null

sudo apt update -y
sudo apt install -y jenkins
sudo systemctl enable jenkins
sudo systemctl start jenkins
EOF

  tags = {
    Name = "jenkins-server"
  }
}

#############################################
# RDS MYSQL DATABASE
#############################################
resource "aws_db_subnet_group" "db_subnet" {
  name       = "db-sub-group"
  subnet_ids = [
    aws_subnet.public_1a.id,
    aws_subnet.public_1b.id
  ]
}

resource "aws_db_instance" "appdb" {
  identifier              = "springboot-db"
  engine                  = "mysql"
  engine_version          = "8.0"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20

  db_name   = "appdb"
  username  = "appadmin"
  password  = var.db_password

  publicly_accessible     = true
  skip_final_snapshot     = true

  db_subnet_group_name   = aws_db_subnet_group.db_subnet.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
}

#############################################
# OUTPUTS
#############################################
output "app_ip" {
  value = aws_instance.app.public_ip
}

output "jenkins_ip" {
  value = aws_instance.jenkins.public_ip
}

output "rds_endpoint" {
  value = aws_db_instance.appdb.address
}

output "pem_file" {
  value = "mahesh-key.pem"
}
