variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  type        = string
}

variable "karpenter_namespace" {
  description = "Kubernetes namespace for Karpenter"
  type        = string
}

variable "karpenter_version" {
  description = "Karpenter Helm chart version"
  type        = string
}

variable "karpenter_replicas" {
  description = "Number of Karpenter controller replicas"
  type        = number
}

variable "controller_role_arn" {
  description = "IAM role ARN for the Karpenter controller (IRSA)"
  type        = string
}

variable "queue_name" {
  description = "SQS queue name for interruption handling"
  type        = string
}

variable "tags" {
  description = "Additional tags"
  type        = map(string)
  default     = {}
}
