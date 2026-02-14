provider "aws" {
  region = var.aws_region
}

# --- 1. SSH Key Pair ---
resource "aws_key_pair" "mlflow_auth" {
  key_name   = "mlflow-ssh-key"
  public_key = file("mlflow-key.pub")
}

# --- 2. Storage: S3 Bucket & Security ---
resource "aws_s3_bucket" "artifacts" {
  bucket_prefix = "${var.project_name}-"
  force_destroy = true
}

resource "aws_s3_bucket_public_access_block" "artifacts_block" {
  bucket                  = aws_s3_bucket.artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- 3. Networking: Security Groups ---
resource "aws_security_group" "ec2_sg" {
  name        = "mlflow-ec2-sg"
  description = "Security group for MLflow EC2 instance"

  ingress {
    from_port   = 5000
    to_port     = 5000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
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

resource "aws_security_group" "rds_sg" {
  name        = "mlflow-rds-sg"
  description = "Allow EC2 to reach RDS"

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2_sg.id]
  }

  # CRITICAL: Helps prevent the ENI dependency error during destroy
  lifecycle {
    create_before_destroy = true
  }
}

# --- 4. Database: RDS Postgres ---
resource "aws_db_instance" "db" {
  allocated_storage      = 20
  db_name                = "mlflowdb"
  engine                 = "postgres"
  instance_class         = "db.t4g.micro"
  username               = "mlflow_admin"
  password               = var.db_password
  skip_final_snapshot    = true
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  publicly_accessible    = false

  # Ensures the SG isn't deleted until RDS is fully detached
  depends_on = [aws_security_group.rds_sg]
}

# --- 5. IAM: Permissions ---
resource "aws_iam_role" "role" {
  name = "mlflow_ec2_role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Action = "sts:AssumeRole",
      Effect = "Allow",
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "s3" {
  role       = aws_iam_role.role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonS3FullAccess"
}

resource "aws_iam_instance_profile" "mlflow_prof" {
  name = "mlflow_prof"
  role = aws_iam_role.role.name
}

# --- 6. Compute: EC2 Server ---
resource "aws_instance" "mlflow_server" {
  ami                  = data.aws_ami.amazon_linux_2023.id
  instance_type        = var.instance_type
  key_name             = aws_key_pair.mlflow_auth.key_name
  iam_instance_profile = aws_iam_instance_profile.mlflow_prof.name
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]

  user_data = templatefile("setup.tftpl", {
    db_user     = "mlflow_admin"
    db_password = var.db_password
    db_endpoint = aws_db_instance.db.endpoint
    db_name     = "mlflowdb"
    s3_bucket   = aws_s3_bucket.artifacts.id
    aws_region  = var.aws_region
  })

  tags = { Name = "MLflow-Server" }

  # Ensures DB is ready before EC2 tries to connect
  depends_on = [aws_db_instance.db]
}

# --- 7. Outputs ---

# Your MLflow UI URL
output "tracking_url" {
  value = "http://${aws_instance.mlflow_server.public_ip}:5000"
}

# The SSH command for quick access
output "ssh_command" {
  value = "ssh -i mlflow-key ec2-user@${aws_instance.mlflow_server.public_ip}"
}

# RDS Endpoint (Host and Port)
output "rds_endpoint" {
  value = aws_db_instance.db.endpoint
  description = "The connection endpoint for the RDS Postgres database"
}

# S3 Bucket Domain Name
output "s3_bucket_endpoint" {
  value = aws_s3_bucket.artifacts.bucket_regional_domain_name
  description = "The regional domain name of the S3 artifacts bucket"
}

# S3 Bucket Name only (Useful for debugging)
output "s3_bucket_id" {
  value = aws_s3_bucket.artifacts.id
}