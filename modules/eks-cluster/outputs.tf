output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}

output "cluster_version" {
  value = aws_eks_cluster.this.version
}

output "cluster_status" {
  value = aws_eks_cluster.this.status
}

output "cluster_certificate_authority_data" {
  value = aws_eks_cluster.this.certificate_authority[0].data
}

output "cluster_security_group_id" {
  value = aws_security_group.cluster.id
}

output "cluster_oidc_issuer_url" {
  value = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

output "cluster_addon_versions" {
  value = {
    coredns    = aws_eks_addon.coredns.addon_version
    kube_proxy = aws_eks_addon.kube_proxy.addon_version
    vpc_cni    = aws_eks_addon.vpc_cni.addon_version
  }
}