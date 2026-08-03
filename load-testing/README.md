# Load Testing - 12PM Traffic Spike Simulation

## Install k6 (on the EC2 instance or your local machine)

```bash
sudo gpg -k
sudo gpg --no-default-keyring --keyring /usr/share/keyrings/k6-archive-keyring.gpg --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys C5AD17C747E3415A3642D57D77C6C491D6AC1D69
echo "deb [signed-by=/usr/share/keyrings/k6-archive-keyring.gpg] https://dl.k6.io/deb stable main" | sudo tee /etc/apt/sources.list.d/k6.list
sudo apt-get update
sudo apt-get install k6
```

## Run the test

```bash
k6 run --env BASE_URL=http://<EC2_PUBLIC_IP> k6-spike-test.js
```

## While the test runs, capture evidence for your report

In separate terminals:

```bash
# Watch HPA scaling in real time
kubectl get hpa -n urlshortener -w

# Watch pod counts change
kubectl get pods -n urlshortener -w

# Watch resource usage
kubectl top pods -n urlshortener
```

Take screenshots of:
- `kubectl get hpa -n urlshortener` before, during, and after the spike (replica count changing)
- The k6 terminal summary output (response times, request rate, failure rate)
- Grafana's Kubernetes pod dashboard during the spike
- `kubectl get pods -n urlshortener` showing new pods being created (Pending -> Running)

## What to put in the Load Testing Report deliverable

1. **Traffic simulation**: describe the stage profile above (baseline -> spike -> sustained -> recede)
2. **Pod auto-scaling behavior**: table/graph of replica count over time vs. request rate
3. **Response time comparison**: p95 latency during baseline vs. during the spike, before vs. after HPA scaled up
4. **Bottlenecks observed**: e.g. SQLite write contention, Redis pub/sub lag, cold-start delay on new pods
5. **Improvements**: e.g. tuning `stabilizationWindowSeconds`, raising `minReplicas`, adding Redis caching
