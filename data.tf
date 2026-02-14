data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    # This pattern matches the Amazon Linux 2023 AMI series
    values = ["al2023-ami-2023*-x86_64"] 
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}