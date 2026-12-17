#!/bin/bash
set -eu
source env.sh
test "$(kubectl config current-context)" = kind-ese
chart=helm/ssed-makeup
helm lint --strict "$chart"
show_version() {
  helm history ssed-release -n practice
  kubectl -n practice exec deploy/ssed-frontend -- grep title /usr/share/nginx/html/index.html
}
helm install ssed-release "$chart" -n practice --create-namespace --wait
show_version
helm upgrade ssed-release "$chart" -n practice --set image.tag=2.0.0 --wait
show_version
helm rollback ssed-release 1 -n practice --wait
show_version
helm uninstall ssed-release -n practice --wait
kubectl get deploy,pods,svc -n practice
