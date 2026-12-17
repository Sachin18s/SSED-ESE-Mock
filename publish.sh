#!/bin/bash
set -eu
source env.sh
docker start ese-registry || docker run -d --name ese-registry -p 127.0.0.1:5000:5000 registry:2
docker compose push
docker build --build-arg RELEASE=2.0.0 -t localhost:5000/ssed-frontend:2.0.0 frontend
docker push localhost:5000/ssed-frontend:2.0.0
curl -fsS localhost:5000/v2/ssed-frontend/tags/list
