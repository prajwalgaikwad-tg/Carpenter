################################################################################
# Provider Configuration
################################################################################

provider "aws" {
  region = var.aws_region
}

provider "helm" {
  kubernetes = {
    host                   = local.cluster_endpoint
    cluster_ca_certificate = base64decode(local.cluster_ca)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.aws_region]
    }
  }
}


provider "kubectl" {
  host                   = local.cluster_endpoint
  cluster_ca_certificate = base64decode(local.cluster_ca)
  load_config_file       = false
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.aws_region]
  }
}

################################################################################
# Discover Existing Infrastructure
################################################################################

module "discovery" {
  source       = "./modules/discovery"
  cluster_name = var.cluster_name
  aws_region   = var.aws_region
}

################################################################################
# Karpenter IAM
################################################################################

module "karpenter_iam" {
  source = "./modules/iam"

  cluster_name       = var.cluster_name
  cluster_arn        = module.discovery.cluster_arn
  oidc_provider_arn  = module.discovery.oidc_provider_arn
  oidc_provider_url  = module.discovery.oidc_provider_url
  node_role_name     = module.discovery.node_role_name
  partition          = module.discovery.partition
  karpenter_namespace = var.karpenter_namespace
  tags               = var.tags
}

################################################################################
# Karpenter Helm Installation
################################################################################

module "karpenter_install" {
  source = "./modules/install"

  cluster_name        = var.cluster_name
  cluster_endpoint    = local.cluster_endpoint
  karpenter_namespace = var.karpenter_namespace
  karpenter_version   = var.karpenter_version
  karpenter_replicas  = var.karpenter_replicas
  controller_role_arn = module.karpenter_iam.controller_role_arn
  queue_name          = module.karpenter_iam.interruption_queue_name
  tags                = var.tags

  depends_on = [module.karpenter_iam]
}

################################################################################
# Karpenter NodePool & EC2NodeClass
################################################################################

module "karpenter_nodepool" {
  source = "./modules/nodepool"

  cluster_name          = var.cluster_name
  node_pool_name        = var.node_pool_name
  node_role_name        = module.karpenter_iam.node_role_name
  instance_families     = var.instance_families
  instance_sizes        = var.instance_sizes
  capacity_types        = var.capacity_types
  architecture          = var.architecture
  node_pool_cpu_limit   = var.node_pool_cpu_limit
  node_pool_memory_limit = var.node_pool_memory_limit
  consolidation_policy  = var.consolidation_policy
  consolidation_after   = var.consolidation_after
  expire_after          = var.expire_after
  ami_selector_alias    = var.ami_selector_alias
  volume_size           = var.volume_size
  volume_type           = var.volume_type
  subnet_ids            = module.discovery.private_subnet_ids
  security_group_ids    = module.discovery.node_security_group_ids
  tags                  = var.tags

  depends_on = [module.karpenter_install]
}

################################################################################
# Locals
################################################################################

locals {
  cluster_endpoint = module.discovery.cluster_endpoint
  cluster_ca       = module.discovery.cluster_ca
}
