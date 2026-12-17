#!/bin/bash
set -euo pipefail
api="${1:-http://127.0.0.1}/api"
payload=$(jq -nc --arg id "$(openssl rand -hex 12)" '{name:"Mock",email:($id+"@example.test"),password:("Test-"+$id)}')
post() { curl -fsS -H 'Content-Type: application/json' -d "$payload" "$api/auth/$1"; }
post register | jq -e '.user.id'
token=$(post login | jq -er .token)
tasks() { curl -fsS -H "Authorization: Bearer $token" -H 'Content-Type: application/json' "$api/tasks$1" "${@:2}"; }
id=$(tasks '' -d '{"title":"Rehearse lab"}' | jq -er .task.id)
tasks '' | jq -e '.source=="postgres"'
tasks '' | jq -e '.source=="redis-cache"'
tasks "/$id" -X PATCH -d '{"status":"Completed"}' | jq -e '.task.status=="Completed"'
tasks "/$id" -X DELETE
tasks '' | jq -e '.tasks==[]'
echo "PASS $api — register, login, create, database, cache, update, delete"
