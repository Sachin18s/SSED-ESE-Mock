#!/bin/bash
# Run in Ubuntu WSL with KVM access. Only forwards on a loopback address.
set -euo pipefail
source env.sh
base="$HOME/ese-tools"
key="$base/ese-key"
vm=127.0.0.2
if [[ ! -e "$key" ]]; then ssh-keygen -q -t ed25519 -N '' -f "$key"; fi
if [[ ! -e "$base/disk.qcow2" ]]; then
  (cd "$base"
   url=https://cloud-images.ubuntu.com/noble/current
   curl -fsSL "$url/SHA256SUMS" -o sums
   hash=$(awk '/[ *]noble-server-cloudimg-amd64.img$/{print $1}' sums)
   echo "$hash  noble.img" | sha256sum -c -
   printf '#cloud-config\nssh_authorized_keys:\n  - %s\n' "$(cat "$key.pub")" > user-data
   cloud-localds seed.img user-data
   qemu-img create -f qcow2 -F qcow2 -b "$base/noble.img" disk.qcow2 10G)
fi
if ! timeout 2 bash -c "echo >/dev/tcp/$vm/22" 2>/dev/null; then
  sudo qemu-system-x86_64 -enable-kvm -cpu host -smp 2 -m 1536 -display none -daemonize \
    -runas "$USER" -serial file:"$base/serial.log" \
    -drive file="$base/disk.qcow2",if=virtio,format=qcow2 \
    -drive file="$base/seed.img",if=virtio,format=raw,readonly=on \
    -nic user,model=virtio-net-pci,hostfwd=tcp:$vm:22-:22,hostfwd=tcp:$vm:80-:80
fi
remote=(ssh -i "$key" -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5 -o BatchMode=yes "ubuntu@$vm")
for i in {1..60}; do if "${remote[@]}" true 2>/dev/null; then break; fi; sleep 3; done
"${remote[@]}" 'cloud-init status --wait; sudo apt-get update && sudo DEBIAN_FRONTEND=noninteractive apt-get install -y docker.io docker-compose-v2 ufw && sudo usermod -aG docker ubuntu && sudo ufw default deny incoming && sudo ufw allow 22/tcp && sudo ufw allow 80/tcp && sudo ufw --force enable && sudo ufw status'
# Send only runtime configuration and schema. The SSH tunnel carries registry traffic.
sed 's/127.0.0.1:80:80/80:80/; /    build:/d' docker-compose.yml > "$base/vm.yml"
tar -cf - .env backend/db/init.sql frontend/compose.conf -C "$base" vm.yml | "${remote[@]}" 'mkdir -p ese && cd ese && tar xf - && chmod 600 .env'
ssh -i "$key" -o ExitOnForwardFailure=yes -R 5000:127.0.0.1:5000 "ubuntu@$vm" 'cd ese && docker compose -f vm.yml pull && docker compose -f vm.yml up -d'
sed -i 's/^VM_PUBLIC_IP=.*/VM_PUBLIC_IP="127.0.0.2"/;s|^VM_SSH_KEY=.*|VM_SSH_KEY="$HOME/ese-tools/ese-key"|' verify.env
curl --retry 10 --retry-all-errors -fsS http://127.0.0.2/health
bash verify.sh -c verify.env --suite lab2 -v
