# VPC Module
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.cluster_name}-vpc"
  cidr = var.vpc_cidr

  azs             = var.availability_zones
  private_subnets = var.private_subnet_cidrs
  public_subnets  = var.public_subnet_cidrs

  enable_nat_gateway     = true
  enable_vpn_gateway     = false
  single_nat_gateway     = true
  enable_dns_hostnames   = true
  enable_dns_support     = true
  
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
    "Environment"            = var.environment
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
    "Environment"                     = var.environment
  }

  tags = {
    Name                                        = "${var.cluster_name}-vpc"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# Security Groups
resource "aws_security_group" "additional_sg" {
  name_prefix = "${var.cluster_name}-additional-"
  description = "Additional security group for EKS cluster"
  vpc_id      = module.vpc.vpc_id

  ingress {
    description = "Allow all internal traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description = "Allow SSH from VPC CIDR"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "${var.cluster_name}-additional-sg"
    Environment = var.environment
  }
}

# IAM Roles
resource "aws_iam_role" "cluster_role" {
  name = "${var.cluster_name}-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "${var.cluster_name}-cluster-role"
    Environment = var.environment
  }
}

resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSClusterPolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role       = aws_iam_role.cluster_role.name
}

resource "aws_iam_role_policy_attachment" "cluster_AmazonEKSVPCResourceController" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSVPCResourceController"
  role       = aws_iam_role.cluster_role.name
}

resource "aws_iam_role" "node_role" {
  name = "${var.cluster_name}-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name        = "${var.cluster_name}-node-role"
    Environment = var.environment
  }
}

resource "aws_iam_role_policy_attachment" "node_AmazonEKSWorkerNodePolicy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
  role       = aws_iam_role.node_role.name
}

resource "aws_iam_role_policy_attachment" "node_AmazonEKS_CNI_Policy" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
  role       = aws_iam_role.node_role.name
}

resource "aws_iam_role_policy_attachment" "node_AmazonEC2ContainerRegistryReadOnly" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  role       = aws_iam_role.node_role.name
}

resource "aws_iam_role_policy_attachment" "node_AmazonSSMManagedInstanceCore" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  role       = aws_iam_role.node_role.name
}

# EKS Cluster Module
module "eks_cluster" {
  source = "./modules/eks-cluster"

  cluster_name           = var.cluster_name
  cluster_version        = var.cluster_version
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnets
  cluster_role_arn       = aws_iam_role.cluster_role.arn
  additional_sg_id       = aws_security_group.additional_sg.id
  
  environment            = var.environment
  project_name           = var.project_name
  
  coredns_version        = var.coredns_version
  kube_proxy_version     = var.kube_proxy_version
  vpc_cni_version        = var.vpc_cni_version
}

# Node Groups Module
module "node_groups" {
  source = "./modules/node-groups"

  cluster_name           = module.eks_cluster.cluster_name
  cluster_version        = var.cluster_version
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids     = module.vpc.private_subnets
  node_role_arn          = aws_iam_role.node_role.arn
  additional_sg_id       = aws_security_group.additional_sg.id
  cluster_security_group_id = module.eks_cluster.cluster_security_group_id
  
  node_instance_types    = var.node_instance_types
  min_node_count         = var.min_node_count
  max_node_count         = var.max_node_count
  desired_node_count     = var.desired_node_count
  enable_spot_instances  = var.enable_spot_instances
  node_volume_size       = var.node_volume_size
  node_volume_type       = var.node_volume_type
  
  environment            = var.environment
}

# Addons Module
module "addons" {
  source = "./modules/addons"

  cluster_name           = module.eks_cluster.cluster_name
  cluster_endpoint       = module.eks_cluster.cluster_endpoint
  cluster_certificate_authority = module.eks_cluster.cluster_certificate_authority_data
  cluster_oidc_issuer_url = module.eks_cluster.cluster_oidc_issuer_url
  vpc_id                 = module.vpc.vpc_id
  
  coredns_version        = var.coredns_version
  kube_proxy_version     = var.kube_proxy_version
  vpc_cni_version        = var.vpc_cni_version
  ebs_csi_version        = var.ebs_csi_version
  
  aws_lb_controller_version = var.aws_lb_controller_version
  metrics_server_version    = var.metrics_server_version
  cluster_autoscaler_version = var.cluster_autoscaler_version
  
  aws_region             = var.aws_region
  environment            = var.environment
}