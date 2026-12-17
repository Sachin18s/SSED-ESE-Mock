#!/bin/bash
set -euo pipefail
source env.sh
tf() { terraform -chdir=terraform "$@" -no-color; }
tf init
terraform -chdir=terraform fmt -check
tf validate
tf plan
tf apply -auto-approve
terraform -chdir=terraform state list
tf output
curl --retry 8 --retry-all-errors -fsS http://127.0.0.1:8180/health
tf plan -detailed-exitcode
sed -i 's/^TF_EXPECT_DESTROYED=.*/TF_EXPECT_DESTROYED=false/' verify.env
bash verify.sh -c verify.env --suite lab3 --strict -v | tee evidence/live-infra.txt
tf plan -var=revision=two
tf apply -var=revision=two -auto-approve
tf destroy -var=revision=two -auto-approve | tee terraform/destroy.log
sed -i 's/^TF_EXPECT_DESTROYED=.*/TF_EXPECT_DESTROYED=true/' verify.env
