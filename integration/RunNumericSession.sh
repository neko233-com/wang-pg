#!/usr/bin/env bash
# Existing cached disposable PostgreSQL only. No persistent database touched.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
wangroot="$(cd "${WANG_ROOT:-../wang}" && pwd)"
scratch=$(mktemp -d /tmp/wang-pg-numeric.XXXXXX)
cid=""
cleanup() {
  if [[ -n "$cid" ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi
  rm -rf "$scratch"
}
trap cleanup EXIT HUP INT TERM
cp -c "$wangroot/target/debug/wang" "$scratch/wang"
"$scratch/wang" check integration/NumericSession.wang --ownership
"$scratch/wang" build-bin integration/NumericSession.wang --no-plugins -o "$scratch/native-numeric"
"$scratch/wang" check integration/BinarySession.wang --ownership
"$scratch/wang" build-bin integration/BinarySession.wang --no-plugins -o "$scratch/native-binary"
secret=$(openssl rand -hex 24)
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 256m --cpus 1 --pids-limit 128 \
  --label wang.fixture=pg-numeric --publish 127.0.0.1::5432 -e "POSTGRES_PASSWORD=$secret" -e POSTGRES_DB=wang -e POSTGRES_HOST_AUTH_METHOD=scram-sha-256 \
  postgres:16-alpine -c shared_buffers=16MB -c max_connections=12)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == pg-numeric ]]
ready=false
for _ in $(seq 1 120); do
  if docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -Atc 'select 1' 2>/dev/null | grep -qx 1; then ready=true; break; fi
  sleep 0.25
done
[[ "$ready" == true ]] || { echo 'disposable PostgreSQL failed readiness' >&2; exit 1; }
endpoint=$(docker --context kiri port "$cid" 5432/tcp)
[[ "$endpoint" =~ ^127\.0\.0\.1:([0-9]+)$ ]] || { echo 'unexpected fixture forwarding' >&2; exit 1; }
port="${BASH_REMATCH[1]}"
docker --context kiri exec "$cid" postgres --version
for mode in vm native; do
  nonces=()
  for _ in $(seq 1 6); do nonces+=("$(openssl rand -hex 24)"); done
  if [[ "$mode" == vm ]]; then "$scratch/wang" run integration/NumericSession.wang -- "$port" "$secret" "${nonces[@]}"; else "$scratch/native-numeric/wang-pg" "$port" "$secret" "${nonces[@]}"; fi
  nonces=()
  for _ in $(seq 1 7); do nonces+=("$(openssl rand -hex 24)"); done
  if [[ "$mode" == vm ]]; then "$scratch/wang" run integration/BinarySession.wang -- "$port" "$secret" "${nonces[@]}"; else "$scratch/native-binary/wang-pg" "$port" "$secret" "${nonces[@]}"; fi
done
shasum -a 256 "$scratch/wang"
docker --context kiri stop --time 3 "$cid" >/dev/null
if docker --context kiri inspect "$cid" >/dev/null 2>&1; then echo 'fixture cleanup not verified' >&2; exit 1; fi
cid=""
echo 'PostgreSQL disposable numeric fixture removed'
