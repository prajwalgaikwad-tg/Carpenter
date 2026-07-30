################################################################################
# Cluster Outputs
################################################################################

output "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = data.aws_eks_cluster.this.endpoint
}

output "cluster_ca" {
  description = "EKS cluster certificate authority data"
  value       = data.aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_version" {
  description = "EKS cluster Kubernetes version"
  value       = data.aws_eks_cluster.this.version
}

output "cluster_arn" {
  description = "EKS cluster ARN"
  value       = data.aws_eks_cluster.this.arn
}

output "cluster_token" {
  description = "EKS cluster authentication token"
  value       = data.aws_eks_cluster_auth.this.token
  sensitive   = true
}

################################################################################
# VPC and Networking Outputs
################################################################################

output "vpc_id" {
  description = "VPC ID of the EKS cluster"
  value       = data.aws_vpc.cluster.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = data.aws_vpc.cluster.cidr_block
}

output "private_subnet_ids" {
  description = "List of private subnet IDs for Karpenter nodes"
  value       = local.effective_private_subnet_ids
}

output "availability_zones" {
  description = "List of availability zones covered by private subnets"
  value       = local.availability_zones
}

################################################################################
# Security Group Outputs
################################################################################

output "cluster_security_group_id" {
  description = "EKS cluster primary security group ID"
  value       = data.aws_security_group.cluster.id
}

output "node_security_group_ids" {
  description = "All node security group IDs"
  value       = local.all_node_security_group_ids
}

################################################################################
# IAM/OIDC Outputs
################################################################################

output "oidc_provider_arn" {
  description = "ARN of the OIDC provider for the EKS cluster"
  value       = data.aws_iam_openid_connect_provider.cluster.arn
}

output "oidc_provider_url" {
  description = "URL of the OIDC provider (without https://)"
  value       = local.oidc_issuer_url
}

output "node_role_name" {
  description = "Name of the existing EKS node IAM role"
  value       = local.node_role_name
}

output "node_role_arn" {
  description = "ARN of the existing EKS node IAM role"
  value       = local.node_role_arn
}

################################################################################
# Partition/Account Outputs
################################################################################

output "partition" {
  description = "AWS partition (aws, aws-cn, aws-us-gov)"
  value       = data.aws_partition.current.partition
}

output "account_id" {
  description = "AWS account ID"
  value       = data.aws_caller_identity.current.account_id
}

################################################################################
# Discovery Summary (for debugging)
################################################################################

output "discovery_summary" {
  description = "Summary of discovered infrastructure"
  value = {
    cluster_name       = var.cluster_name
    cluster_version    = data.aws_eks_cluster.this.version
    vpc_id             = data.aws_vpc.cluster.id
    vpc_cidr           = data.aws_vpc.cluster.cidr_block
    private_subnets    = local.effective_private_subnet_ids
    availability_zones = local.availability_zones
    security_groups    = local.all_node_security_group_ids
    oidc_provider      = local.oidc_issuer_url
    subnet_selection   = length(local.private_subnets_internal_elb) > 0 ? "internal-elb-tagged" : (length(local.private_subnets_karpenter) > 0 ? "karpenter-discovery-tagged" : "all-subnets-fallback")
  }
}
