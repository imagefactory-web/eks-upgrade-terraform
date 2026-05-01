variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
}

variable "cluster_endpoint" {
  description = "EKS cluster endpoint"
  type        = string
}

variable "cluster_certificate_authority" {
  description = "EKS cluster certificate authority"
  type        = string
}

variable "cluster_oidc_issuer_url" {
  description = "EKS cluster OIDC issuer URL"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "coredns_version" {
  description = "CoreDNS version"
  type        = string
}

variable "kube_proxy_version" {
  description = "kube-proxy version"
  type        = string
}

variable "vpc_cni_version" {
  description = "VPC CNI version"
  type        = string
}

variable "ebs_csi_version" {
  description = "EBS CSI driver version"
  type        = string
}

variable "aws_lb_controller_version" {
  description = "AWS Load Balancer Controller version"
  type        = string
}

variable "metrics_server_version" {
  description = "Metrics Server version"
  type        = string
}

variable "cluster_autoscaler_version" {
  description = "Cluster Autoscaler version"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}