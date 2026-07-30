variable "cluster_name" {
  description = "Name of the existing EKS cluster"
  type        = string
}

variable "aws_region" {
  description = "AWS region where the EKS cluster is running"
  type        = string
}
