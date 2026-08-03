#!/usr/bin/env bash
# Installs the NGINX Ingress Controller and ensures metrics-server is
# available so the HPA objects in k8s/07-hpa.yaml can read CPU/memory usage.
set -euo pipefail

echo "==> Adding ingress-nginx Helm repo"
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

echo "==> Installing ingress-nginx"
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=NodePort \
  --set controller.hostPort.enabled=true

echo "==> Checking for metrics-server (K3s ships one at /var/lib/rancher/k3s/server/manifests)"
if ! kubectl get deployment metrics-server -n kube-system >/dev/null 2>&1; then
  echo "==> metrics-server not found, installing manually"
  kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
  kubectl patch deployment metrics-server -n kube-system --type=json \
    -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--kubelet-insecure-tls"}]'
fi

echo "==> Waiting for ingress controller pods"
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=180s

echo "==> Ingress controller ready. Access the app on the EC2 instance's public IP (port 80)."
