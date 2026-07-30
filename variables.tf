################################################################################
# Required Variables
################################################################################

variable "cluster_name" {
  description = "Name of the existing EKS cluster where Karpenter will be installed"
  type        = string
}

variable "aws_region" {
  description = "AWS region where the EKS cluster is running"
  type        = string
}

################################################################################
# Optional Variables
################################################################################

variable "karpenter_namespace" {
  description = "Kubernetes namespace for Karpenter installation"
  type        = string
  default     = "kube-system"
}

variable "karpenter_version" {
  description = "Karpenter Helm chart version to install"
  type        = string
  default     = "1.2.1"
}

variable "karpenter_replicas" {
  description = "Number of Karpenter controller replicas"
  type        = number
  default     = 2
}

variable "node_pool_name" {
  description = "Name of the default Karpenter NodePool"
  type        = string
  default     = "default"
}

variable "instance_families" {
  description = "EC2 instance families allowed for Karpenter provisioning"
  type        = list(string)
  default     = ["c5", "m5", "r5", "c6i", "m6i", "r6i"]
}

variable "instance_sizes" {
  description = "EC2 instance sizes allowed for Karpenter provisioning"
  type        = list(string)
  default     = ["medium", "large", "xlarge", "2xlarge"]
}

variable "capacity_types" {
  description = "Capacity types allowed (on-demand, spot)"
  type        = list(string)
  default     = ["on-demand", "spot"]
}

variable "architecture" {
  description = "CPU architectures allowed (amd64, arm64)"
  type        = list(string)
  default     = ["amd64"]
}

variable "node_pool_cpu_limit" {
  description = "Maximum total vCPUs that Karpenter can provision"
  type        = number
  default     = 1000
}

variable "node_pool_memory_limit" {
  description = "Maximum total memory (Gi) that Karpenter can provision"
  type        = string
  default     = "1000Gi"
}

variable "consolidation_policy" {
  description = "Consolidation policy: WhenEmpty or WhenEmptyOrUnderutilized"
  type        = string
  default     = "WhenEmptyOrUnderutilized"
}

variable "consolidation_after" {
  description = "Duration after which empty/underutilized nodes are consolidated"
  type        = string
  default     = "30s"
}

variable "expire_after" {
  description = "Maximum lifetime of a node before it is recycled"
  type        = string
  default     = "720h"
}

variable "ami_selector_alias" {
  description = "AMI selector alias for Karpenter EC2NodeClass (e.g., al2023@latest)"
  type        = string
  default     = "al2023@latest"
}

variable "volume_size" {
  description = "Root volume size in Gi for Karpenter-provisioned nodes"
  type        = string
  default     = "100Gi"
}

variable "volume_type" {
  description = "Root volume type for Karpenter-provisioned nodes"
  type        = string
  default     = "gp3"
}

variable "tags" {
  description = "Additional tags to apply to all resources"
  type        = map(string)
  default     = {}
}
