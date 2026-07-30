################################################################################
# Karpenter Helm Release
################################################################################

resource "helm_release" "karpenter" {
  name             = "karpenter"
  namespace        = var.karpenter_namespace
  create_namespace = true
  repository       = "oci://public.ecr.aws/karpenter"
  chart            = "karpenter"
  version          = var.karpenter_version
  wait             = true
  timeout          = 600

  set = [
    # Service account with IRSA
    {
      name  = "serviceAccount.annotations.eks\\.amazonaws\\.com/role-arn"
      value = var.controller_role_arn
    },
    # Cluster configuration
    {
      name  = "settings.clusterName"
      value = var.cluster_name
    },
    {
      name  = "settings.clusterEndpoint"
      value = var.cluster_endpoint
    },
    {
      name  = "settings.interruptionQueue"
      value = var.queue_name
    },
    # Replicas for high availability
    {
      name  = "replicas"
      value = tostring(var.karpenter_replicas)
    },
    # Schedule controller on system/existing nodes (not on Karpenter-managed nodes)
    {
      name  = "affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].key"
      value = "karpenter.sh/nodepool"
    },
    {
      name  = "affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].operator"
      value = "DoesNotExist"
    },
    # Topology spread for HA across zones
    {
      name  = "topologySpreadConstraints[0].maxSkew"
      value = "1"
    },
    {
      name  = "topologySpreadConstraints[0].topologyKey"
      value = "topology.kubernetes.io/zone"
    },
    {
      name  = "topologySpreadConstraints[0].whenUnsatisfiable"
      value = "ScheduleAnyway"
    },
    {
      name  = "topologySpreadConstraints[0].labelSelector.matchLabels.app\\.kubernetes\\.io/name"
      value = "karpenter"
    },
    # Resource requests
    {
      name  = "controller.resources.requests.cpu"
      value = "200m"
    },
    {
      name  = "controller.resources.requests.memory"
      value = "256Mi"
    },
    {
      name  = "controller.resources.limits.memory"
      value = "512Mi"
    },
    # Enable webhook for validation
    {
      name  = "webhook.enabled"
      value = "true"
    },
    # Log level
    {
      name  = "logLevel"
      value = "info"
    }
  ]
}
