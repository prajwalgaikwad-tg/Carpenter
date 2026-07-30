################################################################################
# Discovered Infrastructure Outputs
################################################################################

output "cluster_name" {
  description = "EKS cluster name"
  value       = var.cluster_name
}

output "cluster_version" {
  description = "Discovered EKS cluster Kubernetes version"
  value       = module.discovery.cluster_version
}

output "vpc_id" {
  description = "Discovered VPC ID"
  value       = module.discovery.vpc_id
}

output "vpc_cidr" {
  description = "Discovered VPC CIDR block"
  value       = module.discovery.vpc_cidr
}

output "private_subnet_ids" {
  description = "Discovered private subnet IDs used for Karpenter nodes"
  value       = module.discovery.private_subnet_ids
}

output "node_security_group_ids" {
  description = "Discovered node security group IDs"
  value       = module.discovery.node_security_group_ids
}

################################################################################
# Karpenter Outputs
################################################################################

output "karpenter_controller_role_arn" {
  description = "IAM Role ARN for the Karpenter controller"
  value       = module.karpenter_iam.controller_role_arn
}

output "karpenter_node_role_arn" {
  description = "IAM Role ARN for Karpenter-provisioned nodes"
  value       = module.karpenter_iam.node_role_arn
}

output "karpenter_node_instance_profile" {
  description = "Instance profile for Karpenter-provisioned nodes"
  value       = module.karpenter_iam.node_instance_profile_name
}

output "karpenter_interruption_queue" {
  description = "SQS queue name for spot interruption handling"
  value       = module.karpenter_iam.interruption_queue_name
}

output "karpenter_version" {
  description = "Installed Karpenter version"
  value       = var.karpenter_version
}
