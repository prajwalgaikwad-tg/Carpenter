variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "node_pool_name" {
  description = "Name of the Karpenter NodePool"
  type        = string
}

variable "node_role_name" {
  description = "Name of the Karpenter node IAM role"
  type        = string
}

variable "instance_families" {
  description = "EC2 instance families allowed"
  type        = list(string)
}

variable "instance_sizes" {
  description = "EC2 instance sizes allowed"
  type        = list(string)
}

variable "capacity_types" {
  description = "Capacity types (on-demand, spot)"
  type        = list(string)
}

variable "architecture" {
  description = "CPU architectures (amd64, arm64)"
  type        = list(string)
}

variable "node_pool_cpu_limit" {
  description = "Maximum total vCPUs Karpenter can provision"
  type        = number
}

variable "node_pool_memory_limit" {
  description = "Maximum total memory Karpenter can provision"
  type        = string
}

variable "consolidation_policy" {
  description = "Consolidation policy: WhenEmpty or WhenUnderutilized"
  type        = string
}

variable "consolidation_after" {
  description = "Duration after which nodes are consolidated"
  type        = string
}

variable "expire_after" {
  description = "Maximum lifetime of a node"
  type        = string
}

variable "ami_selector_alias" {
  description = "AMI selector alias (e.g., al2023@latest)"
  type        = string
}

variable "volume_size" {
  description = "Root volume size"
  type        = string
}

variable "volume_type" {
  description = "Root volume type"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs for Karpenter nodes (discovered from VPC)"
  type        = list(string)
}

variable "security_group_ids" {
  description = "Security group IDs for Karpenter nodes (discovered from cluster)"
  type        = list(string)
}

variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
