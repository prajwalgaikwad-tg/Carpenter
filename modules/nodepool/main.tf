################################################################################
# Karpenter EC2NodeClass
# Defines the infrastructure configuration for nodes (AMI, subnets, SGs, etc.)
################################################################################

resource "kubectl_manifest" "ec2_node_class" {
  yaml_body = yamlencode({
    apiVersion = "karpenter.k8s.aws/v1"
    kind       = "EC2NodeClass"
    metadata = {
      name = var.node_pool_name
    }
    spec = {
      # IAM role for the nodes
      role = var.node_role_name

      # AMI selection - uses the alias for automatic latest AMI resolution
      amiSelectorTerms = [
        {
          alias = var.ami_selector_alias
        }
      ]

      # Subnet selection - uses discovered subnet IDs
      subnetSelectorTerms = [
        for subnet_id in var.subnet_ids : {
          id = subnet_id
        }
      ]

      # Security group selection - uses discovered security group IDs
      securityGroupSelectorTerms = [
        for sg_id in var.security_group_ids : {
          id = sg_id
        }
      ]

      # Root volume configuration
      blockDeviceMappings = [
        {
          deviceName = "/dev/xvda"
          ebs = {
            volumeSize          = var.volume_size
            volumeType          = var.volume_type
            encrypted           = true
            deleteOnTermination = true
          }
        }
      ]

      # Metadata options (IMDSv2 enforced for security)
      metadataOptions = {
        httpEndpoint            = "enabled"
        httpProtocolIPv6        = "disabled"
        httpPutResponseHopLimit = 2
        httpTokens              = "required"
      }

      # Tags applied to EC2 instances
      tags = merge(var.tags, {
        "karpenter.sh/cluster" = var.cluster_name
      })
    }
  })
}

################################################################################
# Karpenter NodePool
# Defines scheduling constraints, instance types, and scaling limits
################################################################################

resource "kubectl_manifest" "node_pool" {
  yaml_body = yamlencode({
    apiVersion = "karpenter.sh/v1"
    kind       = "NodePool"
    metadata = {
      name = var.node_pool_name
    }
    spec = {
      # Template for nodes provisioned by this pool
      template = {
        metadata = {
          labels = {
            "managed-by" = "karpenter"
          }
        }
        spec = {
          # Reference to the EC2NodeClass
          nodeClassRef = {
            group = "karpenter.k8s.aws"
            kind  = "EC2NodeClass"
            name  = var.node_pool_name
          }

          # Instance type requirements
          requirements = [
            {
              key      = "kubernetes.io/arch"
              operator = "In"
              values   = var.architecture
            },
            {
              key      = "kubernetes.io/os"
              operator = "In"
              values   = ["linux"]
            },
            {
              key      = "karpenter.sh/capacity-type"
              operator = "In"
              values   = var.capacity_types
            },
            {
              key      = "karpenter.k8s.aws/instance-family"
              operator = "In"
              values   = var.instance_families
            },
            {
              key      = "karpenter.k8s.aws/instance-size"
              operator = "In"
              values   = var.instance_sizes
            }
          ]

          # Node expiry for automatic rotation
          expireAfter = var.expire_after
        }
      }

      # Resource limits - prevents unbounded scaling
      limits = {
        cpu    = tostring(var.node_pool_cpu_limit)
        memory = var.node_pool_memory_limit
      }

      # Disruption configuration
      disruption = {
        consolidationPolicy = var.consolidation_policy
        consolidateAfter    = var.consolidation_after
      }

      # Weight determines priority when multiple NodePools exist (higher = preferred)
      weight = 50
    }
  })

  depends_on = [kubectl_manifest.ec2_node_class]
}
