################################################################################
# Discover EKS Cluster
################################################################################

data "aws_partition" "current" {}
data "aws_caller_identity" "current" {}

data "aws_eks_cluster" "this" {
  name = var.cluster_name
}

data "aws_eks_cluster_auth" "this" {
  name = var.cluster_name
}

################################################################################
# Discover VPC and Networking
################################################################################

# Get VPC details from the cluster's VPC
data "aws_vpc" "cluster" {
  id = data.aws_eks_cluster.this.vpc_config[0].vpc_id
}

# Discover all subnets in the cluster VPC
data "aws_subnets" "all" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.cluster.id]
  }
}

# Discover private subnets tagged for Kubernetes internal ELB (standard tagging)
data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.cluster.id]
  }

  # Private subnets are typically tagged with this key for internal LBs
  tags = {
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# Fallback: if no subnets found with internal-elb tag, look for karpenter discovery tag
data "aws_subnets" "karpenter_discovery" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.cluster.id]
  }

  tags = {
    "karpenter.sh/discovery" = var.cluster_name
  }
}

# Get detailed info for each discovered private subnet
data "aws_subnet" "private_details" {
  for_each = toset(local.effective_private_subnet_ids)
  id       = each.value
}

################################################################################
# Discover Security Groups
################################################################################

# Cluster security group (auto-created by EKS)
data "aws_security_group" "cluster" {
  id = data.aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

# Discover any additional node security groups tagged for this cluster
data "aws_security_groups" "node" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.cluster.id]
  }

  filter {
    name   = "tag:kubernetes.io/cluster/${var.cluster_name}"
    values = ["owned", "shared"]
  }
}

################################################################################
# Discover OIDC Provider
################################################################################

# Extract OIDC issuer URL from cluster
locals {
  oidc_issuer_url = replace(data.aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
}

data "aws_iam_openid_connect_provider" "cluster" {
  url = data.aws_eks_cluster.this.identity[0].oidc[0].issuer
}

################################################################################
# Discover Existing Node Role
# Used to determine the pattern and attach Karpenter-managed node policies
################################################################################

data "aws_eks_node_groups" "all" {
  cluster_name = var.cluster_name
}

data "aws_eks_node_group" "first" {
  cluster_name    = var.cluster_name
  node_group_name = tolist(data.aws_eks_node_groups.all.names)[0]
}

################################################################################
# Locals - Intelligent Subnet Selection
################################################################################

locals {
  # Use private subnets with internal-elb tag first, fall back to karpenter discovery tag,
  # then fall back to all subnets minus those tagged as public
  private_subnets_internal_elb = data.aws_subnets.private.ids
  private_subnets_karpenter    = data.aws_subnets.karpenter_discovery.ids

  effective_private_subnet_ids = (
    length(local.private_subnets_internal_elb) > 0
    ? local.private_subnets_internal_elb
    : (
      length(local.private_subnets_karpenter) > 0
      ? local.private_subnets_karpenter
      : data.aws_subnets.all.ids
    )
  )

  # Determine AZs from discovered subnets
  availability_zones = distinct([
    for s in data.aws_subnet.private_details : s.availability_zone
  ])

  # Node security groups: combine cluster SG + any tagged node SGs
  all_node_security_group_ids = distinct(concat(
    [data.aws_security_group.cluster.id],
    data.aws_security_groups.node.ids
  ))

  # Extract node role name from the first node group
  node_role_arn  = data.aws_eks_node_group.first.node_role_arn
  node_role_name = split("/", local.node_role_arn)[length(split("/", local.node_role_arn)) - 1]
}
