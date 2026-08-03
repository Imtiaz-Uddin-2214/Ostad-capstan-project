#!/usr/bin/env bash
# Installs Prometheus + Grafana via the kube-prometheus-stack Helm chart.
set -euo pipefail

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring --create-namespace \
  -f ../monitoring/kube-prometheus-stack-values.yaml

echo "==> Waiting for Grafana pod"
kubectl wait --namespace monitoring \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/name=grafana \
  --timeout=180s

echo "==> Grafana: http://<EC2_PUBLIC_IP>:32000  (user: admin / pass: ChangeMe123)"
echo "==> Prometheus: http://<EC2_PUBLIC_IP>:30090"
echo "==> Remember to open ports 32000 and 30090 in your EC2 Security Group."
