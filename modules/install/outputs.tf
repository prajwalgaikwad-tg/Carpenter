output "helm_release_name" {
  description = "Name of the Karpenter Helm release"
  value       = helm_release.karpenter.name
}

output "helm_release_version" {
  description = "Version of the Karpenter Helm chart installed"
  value       = helm_release.karpenter.version
}

output "helm_release_status" {
  description = "Status of the Helm release"
  value       = helm_release.karpenter.status
}

output "namespace" {
  description = "Namespace where Karpenter is installed"
  value       = helm_release.karpenter.namespace
}
