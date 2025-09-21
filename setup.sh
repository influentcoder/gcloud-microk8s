#!/usr/bin/env bash
set -euo pipefail

export TF_VAR_project_id="ghdev-472106"
export TF_VAR_region="asia-southeast1"
export TF_VAR_zone="asia-southeast1-a"

# Set this to your current public IP with /32, e.g. 198.51.100.7/32
export TF_VAR_your_public_ip_cidr="$(curl -s https://ifconfig.me)/32"

terraform init
terraform plan
terraform apply -auto-approve
