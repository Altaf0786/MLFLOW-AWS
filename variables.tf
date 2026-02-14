variable "aws_region" {
  default = "ap-south-1"
}

variable "project_name" {
  default = "mlflow-production"
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "instance_type" {
  default = "t3.micro"
}