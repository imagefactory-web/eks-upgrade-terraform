# Region and Environment
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-2"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "production"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "myapp"
}

# Cluster Configuration
variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "prod-eks-cluster-v1"
}

variable "cluster_version" {
  description = "Kubernetes version (1.34)"
  type        = string
  default     = "1.34"
}

variable "previous_cluster_version" {
  description = "Previous Kubernetes version for upgrade tracking"
  type        = string
  default     = "1.34"
}

# VPC Configuration
variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "Availability zones for ap-south-2"
  type        = list(string)
  default     = ["ap-south-2a", "ap-south-2b", "ap-south-2c"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
}

# Node Configuration
variable "node_instance_types" {
  description = "EC2 instance types for node groups"
  type        = list(string)
  default     = ["m5.large", "m5.xlarge", "c5.large"]
}

variable "min_node_count" {
  description = "Minimum number of nodes"
  type        = number
  default     = 3
}

variable "max_node_count" {
  description = "Maximum number of nodes"
  type        = number
  default     = 10
}

variable "desired_node_count" {
  description = "Desired number of nodes"
  type        = number
  default     = 3
}

variable "enable_spot_instances" {
  description = "Enable spot instances for cost optimization"
  type        = bool
  default     = false
}

variable "node_volume_size" {
  description = "Node root volume size in GB"
  type        = number
  default     = 100
}

variable "node_volume_type" {
  description = "Node root volume type"
  type        = string
  default     = "gp3"
}

# Addon Versions for EKS 1.35
variable "coredns_version" {
  description = "CoreDNS addon version for EKS 1.35"
  type        = string
  default     = "v1.11.3-eksbuild.3"
}

variable "kube_proxy_version" {
  description = "kube-proxy addon version for EKS 1.35"
  type        = string
  default     = "v1.31.0-eksbuild.2"
}

variable "vpc_cni_version" {
  description = "VPC CNI addon version for EKS 1.35"
  type        = string
  default     = "v1.18.3-eksbuild.3"
}

variable "ebs_csi_version" {
  description = "EBS CSI driver version for EKS 1.35"
  type        = string
  default     = "v1.31.0-eksbuild.1"
}

# Helm Chart Versions
variable "aws_lb_controller_version" {
  description = "AWS Load Balancer Controller version"
  type        = string
  default     = "1.8.1"
}

variable "metrics_server_version" {
  description = "Metrics Server version"
  type        = string
  default     = "3.12.0"
}

variable "cluster_autoscaler_version" {
  description = "Cluster Autoscaler version"
  type        = string
  default     = "9.35.0"
}

# Tags
variable "extra_tags" {
  description = "Extra tags to add to resources"
  type        = map(string)
  default     = {}
}