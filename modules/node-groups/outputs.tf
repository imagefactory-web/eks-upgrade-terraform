output "node_group_ids" {
  value = [aws_eks_node_group.main.id]
}

output "node_group_arns" {
  value = [aws_eks_node_group.main.arn]
}

output "node_security_group_id" {
  value = aws_security_group.nodes.id
}

output "node_group_status" {
  value = aws_eks_node_group.main.status
}