# Cluster Outputs
output "cluster_endpoint" {
  description = "EKS cluster endpoint"
  value       = module.eks_cluster.cluster_endpoint
  sensitive   = true
}

output "cluster_name" {
  description = "EKS cluster name"
  value       = module.eks_cluster.cluster_name
}

output "cluster_version" {
  description = "EKS cluster version"
  value       = module.eks_cluster.cluster_version
}

output "cluster_status" {
  description = "EKS cluster status"
  value       = module.eks_cluster.cluster_status
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks_cluster.cluster_security_group_id
}

# Node Group Outputs
output "node_group_ids" {
  description = "EKS node group IDs"
  value       = module.node_groups.node_group_ids
}

output "node_group_arns" {
  description = "EKS node group ARNs"
  value       = module.node_groups.node_group_arns
}

output "node_security_group_id" {
  description = "Security group ID attached to the EKS nodes"
  value       = module.node_groups.node_security_group_id
}

# Addon Outputs
output "addon_versions" {
  description = "Installed addon versions"
  value       = module.addons.addon_versions
}

# VPC Outputs
output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnets
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnets
}

# IAM Outputs
output "cluster_iam_role_arn" {
  description = "Cluster IAM role ARN"
  value       = aws_iam_role.cluster_role.arn
}

output "node_iam_role_arn" {
  description = "Node IAM role ARN"
  value       = aws_iam_role.node_role.arn
}

# Utility Outputs
output "configure_kubectl" {
  description = "Configure kubectl command"
  value       = "aws eks --region ${var.aws_region} update-kubeconfig --name ${module.eks_cluster.cluster_name}"
}

output "get_nodes_command" {
  description = "Command to get nodes"
  value       = "kubectl get nodes -o wide"
}

output "kubeconfig_command" {
  description = "Command to generate kubeconfig"
  value       = "aws eks update-kubeconfig --name ${module.eks_cluster.cluster_name} --region ${var.aws_region}"
}

output "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL for the cluster"
  value       = module.eks_cluster.cluster_oidc_issuer_url
}