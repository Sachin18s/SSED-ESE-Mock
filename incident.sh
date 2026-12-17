#!/bin/bash
set -eu
source env.sh
for i in {1..60}; do curl -fsS localhost/health >/dev/null; sleep .2; done
trap 'docker compose start backend' EXIT
docker compose stop backend
sleep 25
curl -fsS localhost:9090/api/v1/alerts | jq . | tee evidence/incident.json
jq -e '.data.alerts[] | select(.labels.alertname=="BackendDown" and .state=="firing")' evidence/incident.json
