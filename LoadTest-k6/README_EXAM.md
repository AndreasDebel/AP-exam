# Exam live test: design to be disabled

Run from the repo root in PowerShell. Replace the `BASE_URL` port if the tunnel (`minikube service api -n booking --url`) gives a new one.

Grafana: http://localhost:3000 (admin / admin)

## 1. Start the load (2 minutes, 20 buys/s, no warm-up)

```powershell
k6 run -e MODE=writes -e WARMUP=no `
  -e START=20 -e STEP=0 -e STEPS=1 `
  -e BASE_URL=http://127.0.0.1:58751 `
  LoadTest-k6/script.js
```

Needs `duration: '2m'` in `LoadTest-k6/script.js` (set it back to `'1m'` before real measurements), and the Prometheus port-forward on localhost:9090.

## 2. Disable sections 101-110 (about 30 s in, second terminal)

```powershell
kubectl exec -n booking postgres-a-0 -- psql -U postgres -d booking -c "UPDATE section SET disabled=true WHERE id BETWEEN 101 AND 110;"
```

## 3. Re-enable (always, the flag stays in the database)

```powershell
kubectl exec -n booking postgres-a-0 -- psql -U postgres -d booking -c "UPDATE section SET disabled=false WHERE id BETWEEN 101 AND 110;"
```
