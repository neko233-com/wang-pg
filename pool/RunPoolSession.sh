#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; compiler="${WANG_GATE_COMPILER:-wang}"; scratch=$(mktemp -d /tmp/wang-pg-pool-live.XXXXXX); cid=""
cleanup(){ if [[ -n "$cid" ]] && [[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid" 2>/dev/null || true) == pg-pool-fixture ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi; rm -rf -- "$scratch"; }
trap cleanup EXIT HUP INT TERM
cp src/Lib.wang "$scratch/Pg.wang"
sed 's/^import Pg;/import "Pg.wang" as Pg;/' pool/src/Lib.wang > "$scratch/Pool.wang"
sed -e 's/^import Pg;/import "Pg.wang" as Pg;/' -e 's/^import PgPool;/import "Pool.wang" as PgPool;/' pool/integration/PoolSession.wang > "$scratch/Main.wang"
"$compiler" check "$scratch/Main.wang" --ownership
"$compiler" build-bin "$scratch/Main.wang" --no-plugins -o "$scratch/native"
secret=$(openssl rand -hex 24)
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 256m --cpus 1 --pids-limit 128 --label wang.fixture=pg-pool-fixture --publish 127.0.0.1::5432 -e "POSTGRES_PASSWORD=$secret" -e POSTGRES_DB=wang -e POSTGRES_HOST_AUTH_METHOD=scram-sha-256 postgres:16-alpine -c shared_buffers=16MB -c max_connections=12)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == pg-pool-fixture ]]
ready=false; for _ in $(seq 1 120); do if docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -Atc 'select 1' 2>/dev/null |grep -qx 1; then ready=true;break;fi;sleep .25;done
[[ "$ready" == true ]];endpoint=$(docker --context kiri port "$cid" 5432/tcp);[[ "$endpoint" =~ ^127\.0\.0\.1:([0-9]+)$ ]];port="${BASH_REMATCH[1]}"
docker --context kiri exec "$cid" postgres --version
for lane in vm native;do
  seed_a=$(openssl rand -hex 32);seed_b=$(openssl rand -hex 32);nonces=();for _ in $(seq 1 8);do nonces+=("$(openssl rand -hex 24)");done
  if [[ "$lane" == vm ]];then "$compiler" run "$scratch/Main.wang" -- "$port" "$secret" "$lane" "$seed_a" "$seed_b" "${nonces[@]}";else "$scratch/native/Main" "$port" "$secret" "$lane" "$seed_a" "$seed_b" "${nonces[@]}";fi
  actual=$(docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -qAtc "SELECT count(*) FROM pool_fixture WHERE lane='$lane';");[[ "$actual" == 1 ]]
  # Drop only the synthetic record before the next independent lane.
  docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -qAtc "DELETE FROM pool_fixture WHERE lane='$lane';" >/dev/null
done
# Verify both pools closed all fixture channels; psql itself is excluded.
actual=$(docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql -U postgres -d wang -h127.0.0.1 -qAtc "SELECT count(*) FROM pg_stat_activity WHERE datname='wang' AND pid<>pg_backend_pid();");[[ "$actual" == 0 ]];echo "Independent psql committed row per lane and 0 residual sessions"
shasum -a256 "$compiler";docker --context kiri stop --time 3 "$cid" >/dev/null;if docker --context kiri inspect "$cid" >/dev/null 2>&1;then exit 1;fi;cid="";echo "Owned disposable PG removed"
