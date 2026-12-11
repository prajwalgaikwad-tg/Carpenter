# Dynamic Karpenter Installation for EKS

This Terraform project **dynamically discovers** your existing EKS cluster and VPC infrastructure, then installs and configures [Karpenter](https://karpenter.sh/) based on what it finds.

## Validated Setup

This configuration has been tested and validated on:
- **Cluster:** EKS with Kubernetes 1.32
- **Karpenter:** v1.2.1
- **Region:** us-east-1
- **Terraform:** >= 1.5.0
- **Provider versions:** AWS >= 5.0, Helm >= 2.12, kubectl (alekc) >= 2.0

## How It Works

Instead of requiring you to manually specify VPC IDs, subnet IDs, security groups, and OIDC providers, this project uses AWS data sources to automatically detect:

| Discovery | Method |
|-----------|--------|
| **VPC** | Extracted from EKS cluster configuration |
| **Private Subnets** | Priority: `kubernetes.io/role/internal-elb` tag → `karpenter.sh/discovery` tag → all VPC subnets |
| **Security Groups** | Cluster primary SG + any SGs tagged with `kubernetes.io/cluster/<name>` |
| **OIDC Provider** | Extracted from EKS cluster identity |
| **Node Role** | Detected from the first existing managed node group |
| **Availability Zones** | Derived from discovered subnets |

## Prerequisites

- An existing EKS cluster with at least one managed node group
- OIDC provider enabled on the cluster
- AWS CLI configured with appropriate credentials
- Terraform >= 1.5.0
- `kubectl` access to the cluster

## Project Structure

```
.
├── main.tf                         # Root module - providers, module calls
├── variables.tf                    # Input variables
├── outputs.tf                      # Output values
├── versions.tf                     # Provider version constraints
├── terraform.tfvars.example        # Example variable values
└── modules/
    ├── discovery/                   # Discovers existing infrastructure
    │   ├── main.tf                 # Data sources for EKS, VPC, subnets, SGs
    │   ├── variables.tf
    │   └── outputs.tf
    ├── iam/                         # Karpenter IAM resources
    │   ├── main.tf                 # Controller role, node role, SQS, EventBridge
    │   ├── variables.tf
    │   └── outputs.tf
    ├── install/                     # Karpenter Helm installation
    │   ├── main.tf                 # Helm release with IRSA
    │   ├── variables.tf
    │   └── outputs.tf
    └── nodepool/                    # NodePool & EC2NodeClass
        ├── main.tf                 # Kubernetes CRD resources
        ├── variables.tf
        ├── versions.tf
        └── outputs.tf
```

## Quick Start

1. **Copy the example variables file:**

   ```bash
   cp terraform.tfvars.example terraform.tfvars
   ```

2. **Edit `terraform.tfvars` with your cluster details:**

   ```hcl
   cluster_name = "your-eks-cluster-name"
   aws_region   = "us-east-1"
   ```

3. **Initialize and apply:**

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

4. **Verify the installation:**

   ```bash
   kubectl get pods -n kube-system -l app.kubernetes.io/name=karpenter
   kubectl get nodepools
   kubectl get ec2nodeclasses
   ```

## What Gets Created

### IAM Resources (8 resources)
- **Karpenter Controller Role** — IRSA role with scoped EC2/IAM/SSM/Pricing permissions
- **Karpenter Node Role** — EC2 role with EKS worker, CNI, ECR, and SSM policies
- **Instance Profile** — For Karpenter-provisioned EC2 instances
- **EKS Access Entry** — Allows Karpenter nodes to join the cluster

### Interruption Handling (9 resources)
- **SQS Queue** — Receives spot interruption and instance state events
- **EventBridge Rules** — Routes EC2 spot interruption, rebalance recommendation, instance state change, and AWS health events to the queue

### Kubernetes Resources (3 resources)
- **Helm Release** — Karpenter controller with HA configuration (2 replicas)
- **EC2NodeClass** — Infrastructure spec (AMI, subnets, security groups, volumes)
- **NodePool** — Scheduling constraints and scaling limits

**Total: 25 resources**

## Security Features

- **IMDSv2 enforced** — Instance metadata service requires tokens (httpTokens: required)
- **Encrypted volumes** — Root EBS volumes are encrypted by default
- **Scoped IAM policies** — Controller permissions are limited to cluster-tagged resources
- **Least privilege** — Node role uses only AWS managed policies required for EKS
- **HA deployment** — 2 replicas with topology spread across AZs
- **Anti-affinity** — Controller pods only schedule on non-Karpenter nodes

## Compatibility Matrix

| Kubernetes Version | Minimum Karpenter Version |
|-------------------|--------------------------|
| 1.30 | >= 0.37 |
| 1.31 | >= 1.0.5 |
| 1.32 | >= 1.2 |
| 1.33 | >= 1.5 |
| 1.34 | >= 1.6 |

Source: [Karpenter Compatibility](https://karpenter.sh/docs/upgrading/compatibility/)

## Customization

### Multiple NodePools

Create additional NodePool configurations by calling the `nodepool` module multiple times:

```hcl
module "karpenter_nodepool_gpu" {
  source = "./modules/nodepool"

  cluster_name       = var.cluster_name
  node_pool_name     = "gpu"
  node_role_name     = module.karpenter_iam.node_role_name
  instance_families  = ["p4d", "g5"]
  instance_sizes     = ["xlarge", "2xlarge", "4xlarge"]
  capacity_types     = ["on-demand"]
  architecture       = ["amd64"]
  # ... other variables
}
```

### Spot-Only Pool

```hcl
capacity_types    = ["spot"]
instance_families = ["c5", "c5a", "c6i", "m5", "m5a", "m6i"]
```

### ARM64 Graviton Instances

```hcl
architecture       = ["arm64"]
instance_families  = ["c7g", "m7g", "r7g"]
ami_selector_alias = "al2023@latest"
```

## Validation

After deployment, validate the full autoscaling lifecycle:

**Terminal 1 — Live logs:**
```bash
kubectl logs -n kube-system -l app.kubernetes.io/name=karpenter -f --tail=50
```

**Terminal 2 — Trigger scale-up:**
```bash
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: inflate
spec:
  replicas: 5
  selector:
    matchLabels:
      app: inflate
  template:
    metadata:
      labels:
        app: inflate
    spec:
      containers:
      - name: inflate
        image: public.ecr.aws/eks-distro/kubernetes/pause:3.7
        resources:
          requests:
            cpu: "1"
            memory: 1Gi
EOF
```

**Expected log flow:**
```
found provisionable pod(s)     → detects pending pods
created nodeclaim              → selects optimal instance type
launched nodeclaim             → provisions EC2 (spot/on-demand)
registered nodeclaim           → node joins cluster (~20s)
```

**Cleanup test workload:**
```bash
kubectl delete deployment inflate
```

Karpenter will consolidate the empty node within ~30 seconds.

## Subnet Discovery Priority

The discovery module uses this priority to find private subnets:

1. Subnets tagged with `kubernetes.io/role/internal-elb = 1` (EKS standard)
2. Subnets tagged with `karpenter.sh/discovery = <cluster-name>`
3. All subnets in the VPC (fallback)

If your subnets aren't being detected correctly, add one of these tags to your private subnets.

## Troubleshooting

### Discovery fails — no node groups found

The discovery module needs at least one existing managed node group to detect the node IAM role pattern. Ensure your cluster has at least one node group before running this.

### Subnets not detected

Check your subnet tags:
```bash
aws ec2 describe-subnets --filters "Name=vpc-id,Values=<vpc-id>" \
  --query "Subnets[].{ID:SubnetId, AZ:AvailabilityZone, Tags:Tags}"
```

### Karpenter pods not starting

Ensure existing nodes have capacity. Karpenter is configured with anti-affinity to avoid scheduling on its own nodes. It must run on pre-existing managed node group instances.

### Nodes not joining cluster

Verify the EKS access entry was created:
```bash
aws eks list-access-entries --cluster-name <cluster-name>
```

### Karpenter version incompatibility

If pods crash with `karpenter version is not compatible with K8s version`, update the `karpenter_version` variable to match the compatibility matrix above.

## Cleanup

```bash
# Remove Karpenter-managed nodes first
kubectl delete nodepools --all
kubectl delete ec2nodeclasses --all

# Wait for nodes to terminate, then destroy infrastructure
terraform destroy
```

## License

MIT


Maintained by Ashish Sakhare.
