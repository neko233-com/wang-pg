#!/usr/bin/env bash
# Existing cached disposable PG16 only. Never point at user DB or run against competing CI.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; compiler="${WANG_GATE_COMPILER:-wang}"; scratch=$(mktemp -d /tmp/wang-pg-temporal.XXXXXX); cid=""
cleanup(){ if [[ -n "$cid" ]] && [[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid" 2>/dev/null || true) == pg-temporal ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi; rm -rf -- "$scratch"; }
trap cleanup EXIT HUP INT TERM
"$compiler" check integration/TemporalSession.wang --ownership
"$compiler" build-bin integration/TemporalSession.wang --no-plugins -o "$scratch/native"
secret=$(openssl rand -hex 24)
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 256m --cpus 1 --pids-limit 128 --label wang.fixture=pg-temporal --publish 127.0.0.1::5432 -e "POSTGRES_PASSWORD=$secret" -e POSTGRES_DB=wang -e POSTGRES_HOST_AUTH_METHOD=scram-sha-256 postgres:16-alpine -c shared_buffers=16MB -c max_connections=12)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == pg-temporal ]]
ready=false; for _ in $(seq 1 120); do if docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -Atc 'select 1' 2>/dev/null |grep -qx 1; then ready=true; break; fi; sleep .25; done
[[ "$ready" == true ]]; endpoint=$(docker --context kiri port "$cid" 5432/tcp); [[ "$endpoint" =~ ^127\.0\.0\.1:([0-9]+)$ ]]; port="${BASH_REMATCH[1]}"
docker --context kiri exec "$cid" postgres --version
for lane in vm native; do nonces=(); for _ in $(seq 1 5); do nonces+=("$(openssl rand -hex 24)"); done; if [[ "$lane" == vm ]]; then "$compiler" run integration/TemporalSession.wang -- "$port" "$secret" "$lane" "${nonces[@]}"; else "$scratch/native/wang-pg" "$port" "$secret" "$lane" "${nonces[@]}"; fi; done
actual=$(docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -qAtc "SET TIME ZONE 'UTC'; SELECT lane,naive::text,utc::text,id::text,nil_id IS NULL FROM temporal_fixture ORDER BY lane;")
expected=$'native|1999-12-31 23:59:59.999999|1999-12-31 23:59:59.999999+00|00112233-4455-6677-8899-aabbccddeeff|t\nvm|1999-12-31 23:59:59.999999|1999-12-31 23:59:59.999999+00|00112233-4455-6677-8899-aabbccddeeff|t'; [[ "$actual" == "$expected" ]]; printf '%s\n' "$actual"
shasum -a256 "$compiler"; docker --context kiri stop --time 3 "$cid" >/dev/null; if docker --context kiri inspect "$cid" >/dev/null 2>&1; then echo 'owned container cleanup not verified' >&2; exit 1; fi; cid=""; echo 'Actual PG16 temporal binary typed rows independently verified, owned fixture removed'
