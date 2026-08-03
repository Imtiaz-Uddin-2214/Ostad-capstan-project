# Architecture Overview

Use this as the basis for your submitted architecture diagram (draw.io / Excalidraw / Lucidchart).

## Components to include

**External layer**
- User browser -> EC2 Public IP -> NGINX Ingress Controller (NodePort/HostPort 80/443)

**Kubernetes cluster (K3s on EC2), namespace: urlshortener**
- Ingress routes:
  - `/` -> python-service (Flask dashboard, port 5000)
  - `/r/*` -> go-service (redirects, port 8000)
- Deployments + Services (ClusterIP):
  - go-service (2-10 replicas, HPA on CPU/Mem)
  - python-service (2-10 replicas, HPA on CPU/Mem)
  - node-service (2-8 replicas, HPA on CPU)
  - redis (1 replica, Pub/Sub + cache)
- ConfigMap: urlshortener-config (service URLs, Redis host)
- Secret: urlshortener-secret (Redis password, app secret key)

**Internal traffic flow**
1. python-service -> go-service (HTTP POST, create short URL)
2. python-service -> node-service (HTTP POST, fetch metadata)
3. go-service -> redis (cache short-code lookups)
4. go-service -> redis (publish click_events)
5. python-service -> redis (subscribe click_events)

**Monitoring namespace: monitoring**
- kube-prometheus-stack: Prometheus, Grafana, Alertmanager, kube-state-metrics, node-exporter
- Prometheus scrapes: kube-state-metrics, node-exporter, (app /metrics once added)
- Grafana dashboards visualize pod counts, CPU/memory, HPA replica trends

**CI/CD flow (GitHub Actions)**
1. Push to `main` -> triggers workflow
2. SonarQube scan + quality gate (fails pipeline on threshold breach)
3. Build & push Docker images (go/python/node) to Docker Hub, tagged `latest` + commit SHA
4. Deploy: `kubectl apply`/`kubectl set image` against the EC2 K3s cluster via stored kubeconfig secret
5. Rollout status check confirms successful deployment

**Load testing**
- k6 script simulates baseline -> 12PM spike -> sustained peak -> recede
- HPA reacts to increased CPU/memory, scaling pods 2 -> up to 10
- Metrics captured via `kubectl top`, `kubectl get hpa -w`, and Grafana

## Suggested diagram layout

```
[User] --> [EC2 Public IP :80] --> [NGINX Ingress]
                                        |
                    -------------------------------------
                    |                |                  |
             [python-service]  [go-service]      [node-service]
                    |                |                  |
                    -------> [redis] <-------------------
                    
[GitHub Actions] --> [SonarQube] --> [Docker Hub] --> [kubectl apply] --> [K3s cluster]

[Prometheus] <-- scrapes -- [kube-state-metrics / node-exporter / pods]
[Grafana] <-- queries -- [Prometheus]
```
