#!/usr/bin/env bash
set -euo pipefail

ip=$(terraform output -raw vm_public_ip)
domain=$(terraform output -raw domain)
test -n "$ip" && test -n "$domain" || exit 1

printf '[nextcloud]\n%s ansible_user=ubuntu nc_domain=%s\n' "$ip" "$domain" > inventory.ini
cat inventory.ini
