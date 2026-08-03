#!/usr/bin/env bash
# Run this on a second EC2 instance to join it as a K3s worker node.
# Usage: ./ec2-k3s-worker-join.sh <MASTER_PRIVATE_IP> <NODE_TOKEN>
set -euo pipefail

MASTER_IP="${1:?Usage: $0 <MASTER_PRIVATE_IP> <NODE_TOKEN>}"
NODE_TOKEN="${2:?Usage: $0 <MASTER_PRIVATE_IP> <NODE_TOKEN>}"

curl -sfL https://get.k3s.io | K3S_URL="https://${MASTER_IP}:6443" K3S_TOKEN="${NODE_TOKEN}" sh -

echo "==> Worker joined. Verify from the master with: kubectl get nodes"
