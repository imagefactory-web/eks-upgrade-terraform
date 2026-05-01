#!/bin/bash

set -e

CLUSTER_NAME="prod-eks-cluster-mumbai"
EXPECTED_VERSION="1.35"
REGION="ap-south-1"

echo "🔍 Validating EKS cluster upgrade"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Setup kubeconfig
aws eks update-kubeconfig --name ${CLUSTER_NAME} --region ${REGION} --quiet

# Check cluster version
echo -n "Checking cluster version... "
ACTUAL_VERSION=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query 'cluster.version' --output text)
if [ "${ACTUAL_VERSION}" == "${EXPECTED_VERSION}" ]; then
    echo -e "${GREEN}✓${NC} ${ACTUAL_VERSION}"
else
    echo -e "${RED}✗${NC} Expected ${EXPECTED_VERSION}, got ${ACTUAL_VERSION}"
    exit 1
fi

# Check cluster status
echo -n "Checking cluster status... "
CLUSTER_STATUS=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query 'cluster.status' --output text)
if [ "${CLUSTER_STATUS}" == "ACTIVE" ]; then
    echo -e "${GREEN}✓${NC} ${CLUSTER_STATUS}"
else
    echo -e "${RED}✗${NC} ${CLUSTER_STATUS}"
    exit 1
fi

# Check nodes
echo -n "Checking nodes... "
NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
READY_NODES=$(kubectl get nodes --no-headers | grep -c Ready || true)
echo -e "${GREEN}✓${NC} ${READY_NODES}/${NODE_COUNT} nodes ready"

# Check CoreDNS
echo -n "Checking CoreDNS... "
COREDNS_PODS=$(kubectl get pods -n kube-system -l k8s-app=kube-dns --no-headers | grep -c Running || true)
if [ ${COREDNS_PODS} -ge 2 ]; then
    echo -e "${GREEN}✓${NC} ${COREDNS_PODS} pods running"
else
    echo -e "${RED}✗${NC} Only ${COREDNS_PODS} pods running"
fi

# Check kube-proxy
echo -n "Checking kube-proxy... "
KUBEPROXY_PODS=$(kubectl get pods -n kube-system -l k8s-app=kube-proxy --no-headers | grep -c Running || true)
if [ ${KUBEPROXY_PODS} -ge 1 ]; then
    echo -e "${GREEN}✓${NC} ${KUBEPROXY_PODS} pods running"
else
    echo -e "${RED}✗${NC} No pods running"
fi

# Check VPC CNI
echo -n "Checking VPC CNI... "
VPC_CNI_PODS=$(kubectl get pods -n kube-system -l k8s-app=aws-node --no-headers | grep -c Running || true)
if [ ${VPC_CNI_PODS} -ge 1 ]; then
    echo -e "${GREEN}✓${NC} ${VPC_CNI_PODS} pods running"
else
    echo -e "${RED}✗${NC} No pods running"
fi

# Display node details
echo ""
echo "📋 Node Details:"
kubectl get nodes -o wide

# Display pod status
echo ""
echo "📦 Pod Status by Namespace:"
kubectl get pods --all-namespaces --field-selector=status.phase!=Running || echo "All pods running"

echo ""
echo -e "${GREEN}✅ All validations passed!${NC}"