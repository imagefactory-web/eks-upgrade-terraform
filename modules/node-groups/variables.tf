variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version"
  type        = string
}

variable "node_role_arn" {
  description = "IAM role ARN for nodes"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs"
  type        = list(string)
}

variable "cluster_security_group_id" {
  description = "Cluster security group ID"
  type        = string
}

variable "additional_sg_id" {
  description = "Additional security group ID"
  type        = string
}

variable "node_instance_types" {
  description = "EC2 instance types for nodes"
  type        = list(string)
}

variable "min_node_count" {
  description = "Minimum number of nodes"
  type        = number
}

variable "max_node_count" {
  description = "Maximum number of nodes"
  type        = number
}

variable "desired_node_count" {
  description = "Desired number of nodes"
  type        = number
}

variable "enable_spot_instances" {
  description = "Enable spot instances"
  type        = bool
  default     = false
}

variable "node_volume_size" {
  description = "Node root volume size"
  type        = number
  default     = 100
}

variable "node_volume_type" {
  description = "Node root volume type"
  type        = string
  default     = "gp3"
}

variable "environment" {
  description = "Environment name"
  type        = string
}