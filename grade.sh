#!/bin/bash
# Re-create only the mock Terraform resources for the live drift test.
set -euo pipefail
source env.sh
test "$(kubectl config current-context)" = kind-ese
curl -fsS http://localhost/health
curl -fsS http://192.168.247.2/health
curl -fsS http://localhost:9090/-/ready
curl -fsS http://localhost:3300/api/health
terraform -chdir=terraform init
terraform -chdir=terraform plan
terraform -chdir=terraform apply -auto-approve
sed -i 's/^TF_EXPECT_DESTROYED=.*/TF_EXPECT_DESTROYED=false/' verify.env
bash verify.sh -c verify.env --suite all --allow-destructive --strict -v --json report.json --junit junit.xml | tee evidence/recheck.txt
terraform -chdir=terraform destroy -auto-approve -no-color | tee terraform/destroy.log
sed -i 's/^TF_EXPECT_DESTROYED=.*/TF_EXPECT_DESTROYED=true/' verify.env
