resource "aws_eks_node_group" "main" {
  cluster_name    = var.cluster_name
  node_group_name = "${var.cluster_name}-node-group-${replace(var.cluster_version, ".", "")}"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.private_subnet_ids

  capacity_type = var.enable_spot_instances ? "SPOT" : "ON_DEMAND"
  instance_types = var.node_instance_types

  scaling_config {
    desired_size = var.desired_node_count
    max_size     = var.max_node_count
    min_size     = var.min_node_count
  }

  update_config {
    max_unavailable_percentage = 33
  }

  disk_size = var.node_volume_size

  labels = {
    Environment = var.environment
    NodeGroup   = "main"
    Version     = var.cluster_version
    ManagedBy   = "terraform"
  }

  tags = {
    Name           = "${var.cluster_name}-node-group"
    Environment    = var.environment
    KubernetesVersion = var.cluster_version
  }
}

resource "aws_security_group" "nodes" {
  name_prefix = "${var.cluster_name}-nodes-"
  description = "Security group for EKS nodes"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.cluster_name}-nodes-sg"
  }
}

resource "aws_security_group_rule" "nodes_ingress_self" {
  security_group_id = aws_security_group.nodes.id
  type              = "ingress"
  from_port         = 0
  to_port           = 0
  protocol          = "-1"
  self              = true
}

resource "aws_security_group_rule" "nodes_ingress_cluster" {
  security_group_id             = aws_security_group.nodes.id
  type                          = "ingress"
  from_port                     = 1025
  to_port                       = 65535
  protocol                      = "tcp"
  source_security_group_id      = var.cluster_security_group_id
}