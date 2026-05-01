output "addon_versions" {
  value = {
    ebs_csi        = aws_eks_addon.ebs_csi.addon_version
    aws_lb_controller = helm_release.aws_lb_controller.version
    metrics_server    = helm_release.metrics_server.version
    cluster_autoscaler = helm_release.cluster_autoscaler.version
  }
}

output "oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.cluster.arn
}

output "ebs_csi_role_arn" {
  value = aws_iam_role.ebs_csi.arn
}