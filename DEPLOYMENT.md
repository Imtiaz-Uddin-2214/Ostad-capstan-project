# Deployment Guide - URL Shortener on AWS EC2 + K3s

This extends the original app (see `README.md`) with a full Kubernetes deployment,
CI/CD, monitoring, and load testing setup for the Gadgetaloy Tech Solutions assignment.

## Prerequisites

- 1-2 AWS EC2 instances (Ubuntu 22.04, t3.medium+), Security Group open on
  22, 80, 443, 6443, 9090, 32000 (see docs/ARCHITECTURE.md)
- A Docker Hub account
- (Optional) A SonarCloud account, or run local SonarQube via `monitoring/sonarqube-docker-compose.yml`

## Step-by-step

### 1. Provision the cluster
```bash
scp -r . ubuntu@<EC2_IP>:~/project
ssh ubuntu@<EC2_IP>
cd project/scripts
chmod +x *.sh
./ec2-k3s-setup.sh
```
(Optional second node: `./ec2-k3s-worker-join.sh <MASTER_PRIVATE_IP> <TOKEN>` on the worker.)

### 1b. Known issue: missing go.sum
The upstream repo doesn't ship a `go.sum` file, but `go-service/Dockerfile` does
`COPY go.mod go.sum ./`, which fails the build. Fix it once before building:
```bash
cd go-service
go mod tidy   # generates go.sum (requires Go installed locally, or run inside a golang:1.24-alpine container)
cd ..
```
If you don't have Go installed locally, generate it in a throwaway container:
```bash
docker run --rm -v "$PWD/go-service":/app -w /app golang:1.24-alpine go mod tidy
```

### 2. Build and push images
```bash
docker login
docker build -t <dockerhub_user>/urlshortener-go:latest ./go-service
docker build -t <dockerhub_user>/urlshortener-node:latest ./node-service
docker build -t <dockerhub_user>/urlshortener-python:latest ./python-service
docker push <dockerhub_user>/urlshortener-go:latest
docker push <dockerhub_user>/urlshortener-node:latest
docker push <dockerhub_user>/urlshortener-python:latest
```
Update the `image:` fields in `k8s/04-go-service.yaml`, `05-node-service.yaml`,
`06-python-service.yaml` if you're using a different Docker Hub username.

### 3. Deploy the app
```bash
cd k8s
kubectl apply -f 00-namespace.yaml
kubectl apply -f 01-configmap.yaml
chmod +x 02-create-secret.sh && ./02-create-secret.sh
kubectl apply -f 03-redis.yaml
kubectl apply -f 04-go-service.yaml
kubectl apply -f 05-node-service.yaml
kubectl apply -f 06-python-service.yaml
kubectl apply -f 07-hpa.yaml
```

### 4. Install Ingress + expose the app
```bash
cd ../scripts
./install-ingress-nginx.sh
kubectl apply -f ../k8s/08-ingress.yaml
```
Visit `http://<EC2_PUBLIC_IP>/` for the dashboard.

### 5. Install monitoring
```bash
./install-monitoring.sh
```
Grafana: `http://<EC2_PUBLIC_IP>:32000` (admin / ChangeMe123)
Prometheus: `http://<EC2_PUBLIC_IP>:30090`

### 6. Set up CI/CD
In your GitHub repo, add these secrets (Settings -> Secrets and variables -> Actions):
- `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`
- `SONAR_TOKEN`, `SONAR_HOST_URL` (SonarCloud or your local SonarQube URL)
- `KUBE_CONFIG_BASE64` — run `cat ~/.kube/config | base64 -w0` on the EC2 master and paste the output

Push to `main` and the `.github/workflows/deploy.yml` pipeline handles the rest.

### 7. Run the load test
See `load-testing/README.md`.

## Verifying everything works
```bash
kubectl get pods -n urlshortener
kubectl get hpa -n urlshortener
kubectl get ingress -n urlshortener
kubectl get pods -n monitoring
```
