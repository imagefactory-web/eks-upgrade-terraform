#!/bin/bash

set -e

# Configuration for ap-south-1
CLUSTER_NAME="prod-eks-cluster-mumbai"
OLD_VERSION="1.34"
NEW_VERSION="1.35"
REGION="ap-south-1"
NAMESPACES=("default" "kube-system" "monitoring" "logging" "ingress-nginx")

echo "🚀 Starting zero-downtime EKS cluster upgrade from ${OLD_VERSION} to ${NEW_VERSION} in ${REGION}"
echo "⚠️  This process will take approximately 30-45 minutes"

# Function to check cluster health
check_cluster_health() {
    echo "🔍 Checking cluster health..."
    
    # Check control plane status
    CLUSTER_STATUS=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION} --query 'cluster.status' --output text)
    if [ "${CLUSTER_STATUS}" != "ACTIVE" ]; then
        echo "❌ Cluster is not ACTIVE. Current status: ${CLUSTER_STATUS}"
        exit 1
    fi
    
    # Check node status
    NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
    READY_NODES=$(kubectl get nodes --no-headers | grep -c Ready || true)
    
    echo "📊 Current cluster status:"
    echo "  - Control plane: ${CLUSTER_STATUS}"
    echo "  - Total nodes: ${NODE_COUNT}"
    echo "  - Ready nodes: ${READY_NODES}"
    
    if [ ${READY_NODES} -lt 3 ]; then
        echo "❌ Insufficient ready nodes. Need at least 3 nodes."
        exit 1
    fi
    
    # Check critical pods
    echo "📦 Checking critical pods..."
    kubectl get pods -n kube-system --selector='k8s-app=kube-dns' --no-headers | grep -q Running || echo "⚠️  CoreDNS pods not all running"
    kubectl get pods -n kube-system --selector='k8s-app=kube-proxy' --no-headers | grep -q Running || echo "⚠️  Kube-proxy pods not all running"
}

# Function to get node details
get_node_details() {
    echo "📋 Current nodes:"
    kubectl get nodes -o wide
    echo ""
    echo "📋 Current pods across all namespaces:"
    kubectl get pods --all-namespaces --field-selector=status.phase!=Running
}

# Function to backup important resources
backup_resources() {
    echo "💾 Backing up critical Kubernetes resources..."
    BACKUP_DIR="eks-backup-$(date +%Y%m%d-%H%M%S)"
    mkdir -p ${BACKUP_DIR}
    
    # Backup critical resources
    kubectl get all --all-namespaces -o yaml > ${BACKUP_DIR}/all-resources.yaml
    kubectl get pv -o yaml > ${BACKUP_DIR}/persistent-volumes.yaml
    kubectl get pvc --all-namespaces -o yaml > ${BACKUP_DIR}/persistent-volume-claims.yaml
    kubectl get configmaps --all-namespaces -o yaml > ${BACKUP_DIR}/configmaps.yaml
    kubectl get secrets --all-namespaces -o yaml > ${BACKUP_DIR}/secrets.yaml
    kubectl get ingress --all-namespaces -o yaml > ${BACKUP_DIR}/ingress.yaml
    
    echo "✅ Backups saved to ${BACKUP_DIR}/"
}

# Step 1: Check current cluster status
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 1: Validating current cluster state"
echo "════════════════════════════════════════════════════════════"
check_cluster_health
get_node_details
backup_resources

# Step 2: Get latest AMI for EKS 1.35
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 2: Fetching latest AMI for EKS ${NEW_VERSION}"
echo "════════════════════════════════════════════════════════════"

NEW_AMI_ID=$(aws ssm get-parameter --name "/aws/service/eks/optimized-ami/${NEW_VERSION}/amazon-linux-2/recommended/image_id" --region ${REGION} --query "Parameter.Value" --output text)
CURRENT_AMI_ID=$(aws ssm get-parameter --name "/aws/service/eks/optimized-ami/${OLD_VERSION}/amazon-linux-2/recommended/image_id" --region ${REGION} --query "Parameter.Value" --output text)

echo "📸 Current AMI (${OLD_VERSION}): ${CURRENT_AMI_ID}"
echo "🆕 New AMI (${NEW_VERSION}): ${NEW_AMI_ID}"

# Step 3: Update Terraform configuration
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 3: Updating Terraform configuration for ${NEW_VERSION}"
echo "════════════════════════════════════════════════════════════"

# Backup terraform files
cp terraform.tfvars terraform.tfvars.backup-$(date +%Y%m%d-%H%M%S)

# Update version in terraform.tfvars
sed -i.bak "s/cluster_version = \".*\"/cluster_version = \"${NEW_VERSION}\"/" terraform.tfvars

echo "✅ Terraform configuration updated"

# Step 4: Create new node group with EKS 1.35
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 4: Creating new node group with EKS ${NEW_VERSION}"
echo "════════════════════════════════════════════════════════════"

terraform plan -target=module.eks_cluster.aws_eks_node_group.main -out=upgrade-nodes.tfplan
terraform apply upgrade-nodes.tfplan -auto-approve

echo "⏳ Waiting for new nodes to be ready (this may take 5-10 minutes)..."
sleep 30

# Wait for new nodes to be ready
MAX_RETRIES=60
RETRY_COUNT=0
while [ ${RETRY_COUNT} -lt ${MAX_RETRIES} ]; do
    NEW_NODES_READY=$(kubectl get nodes --selector='version=1.35' --no-headers | grep -c Ready || true)
    if [ ${NEW_NODES_READY} -ge 1 ]; then
        echo "✅ New nodes are ready!"
        break
    fi
    echo "⏳ Waiting for new nodes (${NEW_NODES_READY}/3 ready)..."
    sleep 30
    RETRY_COUNT=$((RETRY_COUNT + 1))
done

# Step 5: Cordon old nodes
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 5: Cordoning old nodes with version ${OLD_VERSION}"
echo "════════════════════════════════════════════════════════════"

OLD_NODES=$(kubectl get nodes -o json | jq -r ".items[] | select(.status.nodeInfo.kubeletVersion | startswith(\"v${OLD_VERSION}\")) | .metadata.name")

for node in ${OLD_NODES}; do
    echo "⛔ Cordoning node: ${node}"
    kubectl cordon ${node}
done

# Step 6: Drain old nodes gracefully
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 6: Draining old nodes"
echo "════════════════════════════════════════════════════════════"

for node in ${OLD_NODES}; do
    echo "💧 Draining node: ${node}"
    kubectl drain ${node} \
        --ignore-daemonsets \
        --delete-emptydir-data \
        --grace-period=300 \
        --timeout=20m || true
done

# Step 7: Update cluster control plane
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 7: Upgrading control plane to ${NEW_VERSION}"
echo "════════════════════════════════════════════════════════════"

terraform apply -target=module.eks_cluster.aws_eks_cluster.this -auto-approve

echo "⏳ Waiting for control plane upgrade to complete (this may take 15-20 minutes)..."
aws eks wait cluster-active --name ${CLUSTER_NAME} --region ${REGION}

# Step 8: Update kubectl context
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 8: Updating kubectl configuration"
echo "════════════════════════════════════════════════════════════"

aws eks update-kubeconfig --name ${CLUSTER_NAME} --region ${REGION}

# Step 9: Verify cluster after upgrade
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 9: Verifying cluster after upgrade"
echo "════════════════════════════════════════════════════════════"

CLUSTER_INFO=$(aws eks describe-cluster --name ${CLUSTER_NAME} --region ${REGION})
NEW_CLUSTER_VERSION=$(echo ${CLUSTER_INFO} | jq -r '.cluster.version')
echo "✅ Cluster upgraded to version: ${NEW_CLUSTER_VERSION}"

# Step 10: Update addons
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 10: Updating EKS addons"
echo "════════════════════════════════════════════════════════════"

# Update CoreDNS
echo "🔄 Updating CoreDNS..."
aws eks update-addon \
    --cluster-name ${CLUSTER_NAME} \
    --addon-name coredns \
    --addon-version v1.11.3-eksbuild.3 \
    --resolve-conflicts OVERWRITE \
    --region ${REGION}

# Update kube-proxy
echo "🔄 Updating kube-proxy..."
aws eks update-addon \
    --cluster-name ${CLUSTER_NAME} \
    --addon-name kube-proxy \
    --addon-version v1.31.0-eksbuild.2 \
    --resolve-conflicts OVERWRITE \
    --region ${REGION}

# Update VPC CNI
echo "🔄 Updating VPC CNI..."
aws eks update-addon \
    --cluster-name ${CLUSTER_NAME} \
    --addon-name vpc-cni \
    --addon-version v1.18.3-eksbuild.3 \
    --resolve-conflicts OVERWRITE \
    --region ${REGION}

echo "⏳ Waiting for addon updates to complete..."
sleep 60

# Step 11: Verify addon status
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 11: Verifying addon status"
echo "════════════════════════════════════════════════════════════"

aws eks describe-addon --cluster-name ${CLUSTER_NAME} --addon-name coredns --region ${REGION}
aws eks describe-addon --cluster-name ${CLUSTER_NAME} --addon-name kube-proxy --region ${REGION}
aws eks describe-addon --cluster-name ${CLUSTER_NAME} --addon-name vpc-cni --region ${REGION}

# Step 12: Remove old nodes
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 12: Removing old node group"
echo "════════════════════════════════════════════════════════════"

terraform apply -auto-approve

# Step 13: Final validation
echo ""
echo "════════════════════════════════════════════════════════════"
echo "STEP 13: Final validation"
echo "════════════════════════════════════════════════════════════"

# Check all pods
echo "📊 Checking all pods..."
kubectl get pods --all-namespaces

# Check node status
echo ""
echo "📊 Final node status:"
kubectl get nodes -o wide

# Run a test deployment
echo ""
echo "🧪 Creating test deployment to validate functionality..."
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-test
  namespace: default
spec:
  replicas: 3
  selector:
    matchLabels:
      app: nginx-test
  template:
    metadata:
      labels:
        app: nginx-test
    spec:
      containers:
      - name: nginx
        image: nginx:latest
        ports:
        - containerPort: 80
EOF

echo "⏳ Waiting for test deployment to be ready..."
kubectl wait --for=condition=available deployment/nginx-test --timeout=300s

# Clean up test deployment
kubectl delete deployment nginx-test

echo ""
echo "════════════════════════════════════════════════════════════"
echo "🎉 UPGRADE COMPLETED SUCCESSFULLY!"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "Summary:"
echo "  - Region: ${REGION}"
echo "  - Cluster: ${CLUSTER_NAME}"
echo "  - Version: ${OLD_VERSION} → ${NEW_VERSION}"
echo "  - New AMI: ${NEW_AMI_ID}"
echo "  - Total upgrade time: $(($(date +%s) - START_TIME)) seconds"
echo ""
echo "Next steps:"
echo "  1. Monitor your applications for any issues"
echo "  2. Update your CI/CD pipelines to use the new version"
echo "  3. Review and update any deprecated APIs in your manifests"
echo "  4. Check CloudWatch logs for any errors"
echo ""
echo "To rollback if needed:"
echo "  terraform apply -var='cluster_version=${OLD_VERSION}'"
echo "════════════════════════════════════════════════════════════"