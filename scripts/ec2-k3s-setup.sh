#!/usr/bin/env bash
# Run this on a fresh Ubuntu 22.04 EC2 instance to set up a K3s master node.
# Usage: chmod +x ec2-k3s-setup.sh && ./ec2-k3s-setup.sh
set -euo pipefail

echo "==> Updating system"
sudo apt update && sudo apt upgrade -y

echo "==> Installing K3s"
curl -sfL https://get.k3s.io | sh -s - --write-kubeconfig-mode 644

echo "==> Waiting for node to be ready"
sudo k3s kubectl wait --for=condition=Ready node --all --timeout=120s

echo "==> Configuring kubectl for current user"
mkdir -p "$HOME/.kube"
sudo cp /etc/rancher/k3s/k3s.yaml "$HOME/.kube/config"
sudo chown "$(id -u)":"$(id -g)" "$HOME/.kube/config"
export KUBECONFIG="$HOME/.kube/config"
grep -qxF 'export KUBECONFIG=$HOME/.kube/config' "$HOME/.bashrc" || \
  echo 'export KUBECONFIG=$HOME/.kube/config' >> "$HOME/.bashrc"

echo "==> Installing Docker"
sudo apt install -y docker.io
sudo usermod -aG docker "$USER"

echo "==> Installing Helm"
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

echo "==> Done. Log out/in (or run 'newgrp docker') to use Docker without sudo."
kubectl get nodes -o wide
