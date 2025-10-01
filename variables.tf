variable "aws_region" {
  description = "AWS region to create resources in"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t2.micro"
}

variable "key_name" {
  description = "Name for the AWS key pair"
  type        = string
  default     = "key"
}

variable "my_ip_cidr" {
  description = "CIDR allowed to access SSH."
  type        = string
  default     = "0.0.0.0/0"
}

variable "policy_arn_ssm" {
  description = "ARN of the IAM policy for SSM access"
  type        = string
  default     = "arn:aws:iam::aws:policy/AmazonSSMFullAccess"
}

