#!/usr/bin/env bash
# Generates the urlshortener-secret and applies it to the cluster.
# Run this instead of committing a static secret YAML.
set -euo pipefail

kubectl create namespace urlshortener --dry-run=client -o yaml | kubectl apply -f -

kubectl create secret generic urlshortener-secret \
  --namespace=urlshortener \
  --from-literal=REDIS_PASSWORD="${REDIS_PASSWORD:-ChangeMe123}" \
  --from-literal=SECRET_KEY="$(openssl rand -hex 16)" \
  --dry-run=client -o yaml | kubectl apply -f -

echo "==> Secret 'urlshortener-secret' created/updated in namespace urlshortener"
