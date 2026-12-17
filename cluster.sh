#!/bin/bash
set -euo pipefail
source env.sh
if ! kind get clusters | grep -qx ese; then
  kind create cluster --name ese --image kindest/node:v1.34.0 --wait 150s
fi
kind export kubeconfig --name ese
test "$(kubectl config current-context)" = kind-ese
# Docker 29 stores multi-platform indexes but only downloads the local layers.
docker save --platform linux/amd64 postgres:16-alpine redis:7-alpine localhost:5000/ssed-backend:1.0.0 localhost:5000/ssed-frontend:{1,2}.0.0 |
  docker exec -i ese-control-plane ctr -n k8s.io images import --platform linux/amd64 -
kubectl create secret generic taskflow --from-env-file=.env --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -f k8s
kubectl rollout status deployment --timeout=180s
kubectl get pods,svc
bash verify.sh -c verify.env --suite lab4 --allow-destructive -v
