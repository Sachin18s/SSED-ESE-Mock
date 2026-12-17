# TaskFlow practical • Sachin18s

## Start here

Open Ubuntu WSL. Use its Docker Engine for this mock. PowerShell's Docker Desktop points to a separate engine with older projects. Keep this checkout as your worked solution. For a timed attempt, clone the original into a new folder and reconstruct the files from memory.

```bash
cd "/mnt/c/Users/sachi/Desktop/ese Demo/reference"
source env.sh
docker ps
docker compose up -d
curl -fsS http://localhost/health
bash verify.sh -c verify.env --suite lab1 --strict -v
```

Always include `-c verify.env`. Without it the grader uses built-in defaults. This machine already had ports 3000 and 8081 occupied. Open [TaskFlow](http://localhost), [Prometheus](http://localhost:9090/targets) and [Grafana](http://localhost:3300/d/taskflow/local) (local lab login admin / admin, skip the password change or update verify.env). Keep these services local.

## First five minutes on a different paper

1. Read the grading file and environment before coding. Write down expected names, ports, tags, paths, readiness checks and point allocations. Search the verifier for `run_tc`.
2. Read package.json, Docker ignore files, database initialization SQL, environment variables, API routes and frontend fetch paths. Look for a lockfile before choosing npm ci. Inspect the output directory of the frontend build.
3. Draw the request path. Here a browser sends relative requests to Nginx on port 80. Nginx serves Vite's dist files and proxies /api/ and /health. Express authenticates with JWT, checks Redis for cached task lists and uses PostgreSQL for durable data. Writes invalidate the cache. A browser cannot resolve Docker's service names.
4. Start slow downloads early. Test each layer separately. Save a screenshot, commit the lab, then move on. Never commit .env, private keys, Terraform state or saved plan files.

## Rehearsal and viva answers

### 1 · Build and isolate

Read both Dockerfiles, docker-compose.yml and frontend/compose.conf. Run these steps in order.

```bash
docker compose config -q
docker compose up -d --build
docker compose ps
docker compose exec frontend nginx -t
docker compose exec frontend nginx -s reload
curl -i http://localhost/api/tasks
bash smoke.sh
```

An unauthenticated tasks request should reach Express and return 401. Bare /api/ has no handler and can return 404. The smoke test creates a disposable local account and deletes its task. Look for postgres on the first list and redis-cache on the next.

A user-defined bridge gives service-name DNS and limits communication to attached containers. Only Nginx publishes a port. Compose overrides PORT to 3100 and mounts compose.conf. The unmodified image configuration for Terraform and Kubernetes uses backend:3000. The proxy preserves Host for routing, X-Real-IP for the direct client address, X-Forwarded-For for the proxy chain and X-Forwarded-Proto for the original scheme. Applications should trust these only from known proxies. PostgreSQL runs init.sql only when initializing an empty data directory.

### 2 · Publish and deploy

```bash
bash publish.sh
curl localhost:5000/v2/_catalog
bash vm.sh
curl http://192.168.247.2/health
bash verify.sh -c verify.env --suite lab2 -v
```

Build, tag with registry/repository:version, push, provision Ubuntu, install Docker and Compose, allow SSH and HTTP, transfer runtime settings, pull, start detached, inspect logs and test from the host. Only publish HTTP. Docker may bypass UFW for published ports.

This Windows Home rehearsal uses QEMU/KVM under WSL with an Ubuntu 24.04 guest. The verifier connects directly over a private TAP link at 192.168.247.2. SSH and HTTP also forward through 127.0.0.2 inside WSL for setup. Windows services bind on all loopback addresses, so testing database isolation on loopback would give a false alarm. Check `sudo ufw status` inside the guest. SSH -R forwards guest loopback port 5000 to the host registry during image pulls. Otherwise guest localhost would point to the guest itself. On a paper requiring Multipass or VirtualBox, use that VM's private IP and SSH key instead.

### 3 · Terraform

Read terraform/main.tf and infra.sh. The script creates an independent stack on port 8180, checks health and drift, changes a frontend label, applies it and destroys only this stack. For manual rehearsal, use the following commands instead of running the script.

```bash
cd terraform
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
terraform output
terraform state list
terraform plan -detailed-exitcode
echo $?
terraform plan -var=revision=two
terraform apply -var=revision=two
terraform destroy -var=revision=two -no-color 2>&1 | tee destroy.log
cd ..
```

HCL declares desired resources. The Docker provider translates resource operations into API calls. State links Terraform addresses to real IDs and can contain secrets. Init installs providers and initializes the backend. Plan compares desired and actual resources. Apply performs planned operations. Destroy removes managed resources. Exit 0 means no drift, 2 means a change, 1 means error. Use TF_EXPECT_DESTROYED=false while live and true after teardown. The grader skips the live drift check after teardown. See evidence/live-infra.txt for the live test.

### 4 · Kubernetes

```bash
bash cluster.sh
kubectl get deploy,svc,pods -o wide
kubectl get pods -w
# Ctrl+C stops watching. In another terminal source env.sh first.
kubectl port-forward svc/ssed-frontend-svc 18081:80
# In another terminal
bash smoke.sh http://127.0.0.1:18081
```

The script loads Linux amd64 images directly into Kind's containerd, creates the Secret from .env, applies manifests, waits for readiness and runs the deletion test. A Deployment manages ReplicaSets. A ReplicaSet replaces a deleted Pod with a new UID to restore the desired count. Stateless frontend replicas are interchangeable. This practice cluster uses temporary database storage. Replacing the database Pod loses its data.

| Field | Meaning |
|---|---|
| apiVersion | API group and version for the resource |
| kind | Resource type, such as Deployment or Service |
| metadata | Name, labels and optional namespace |
| spec | Desired configuration |
| replicas | Desired Pod count |
| selector | Matches Pod labels for management or routing |
| template | Blueprint for created Pods, including matching labels and containers |
| type | ClusterIP for internal access or NodePort to expose a node port |
| port | Service listening port |
| targetPort | Destination port in the selected Pod |

If the Service has no endpoints, compare selectors with Pod labels and check readiness. For ImagePullBackOff, compare the full image name and tag with `docker exec ese-control-plane crictl images`. For CrashLoopBackOff, inspect `kubectl logs <pod> --previous` and `kubectl describe pod <pod>`.

### 5 · Helm

```bash
helm lint --strict helm/ssed-makeup
helm template demo helm/ssed-makeup --set replicaCount=4 --set image.tag=2.0.0 | grep -E 'replicas:|image:'
bash release.sh
```

Read release.sh before rehearsing. Install records revision 1. Upgrade changes image.tag and records revision 2. The changed browser tab title identifies the running version. Chart appVersion is static metadata. Rollback to 1 creates revision 3 using the original manifest. Uninstall removes release resources. Use a separate namespace so the chart and plain manifests can share Service names. The chart generates its own secrets and reuses them during upgrade.

### 6 · Observability

```bash
docker compose -f monitoring/compose.yaml up -d
docker compose -f monitoring/compose.yaml exec prometheus promtool check rules /etc/prometheus/alerts.yml
curl -s localhost:9090/api/v1/targets | jq '.data.activeTargets[] | [.labels.job,.health]'
bash incident.sh
bash verify.sh -c verify.env --suite lab6 -v
```

Prometheus scrapes, stores and queries time series and evaluates alert rules. Grafana queries Prometheus and visualizes the results. The incident script generates requests, stops the mock backend for 25 seconds, records the firing alert and starts it again. Watch the availability panel fall to zero and recover. A scrape failure can indicate a network problem as well as a stopped process. Correlate it with logs, CPU, memory, requests and 5xx errors. Alertmanager would route notifications in production. This lab records the alert locally.

Try `up{job="taskflow"}`, `sum(rate(http_requests_total[1m]))` and `histogram_quantile(0.95,sum by (le) (rate(http_request_duration_seconds_bucket[1m])))`. The last expression estimates the 95th percentile in seconds. The alert threshold is 0.5 seconds for 30 seconds. Generate traffic before interpreting an empty latency graph.

## Grade and clean up

For the full live score after Terraform cleanup, run `bash grade.sh`. It checks the app, VM, cluster context and monitoring before recreating the five mock resources. It runs the strict grader and tears down Terraform on success. On failure it leaves the stack available for diagnosis. The following is the equivalent grading command by itself.

```bash
source env.sh
kubectl config current-context   # must be kind-ese
bash verify.sh -c verify.env --suite all --allow-destructive --strict -v --json report.json --junit junit.xml
```

The opt-in test deletes one mock frontend Pod and exercises a disposable Helm release. Only use it against the practice cluster. To stop after studying, run these from the same directory. Deleting the Kind cluster discards its temporary data.

```bash
ssh -i ~/ese-tools/ese-key ubuntu@127.0.0.2 sudo poweroff
docker compose -f monitoring/compose.yaml down
docker compose down
docker stop ese-registry
kind delete cluster --name ese
sudo ip tuntap del dev ese-tap mode tap
```

For a quick restart after shutdown, source env.sh, run docker compose up -d, start ese-registry, then run vm.sh, cluster.sh and the monitoring up command again. The Compose database volume persists. Keep its matching .env.
