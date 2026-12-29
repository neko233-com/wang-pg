#!/usr/bin/env bash
# Exact local source or public cold-lock plus actual isolated TLS-only PostgreSQL pool gate.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
package_root="$PWD"
pin="${1:-}"
[[ "$pin" == local || "$pin" =~ ^[0-9a-f]{40}$ ]] || { echo "usage: $0 local|<reviewed exact public source commit>" >&2; exit 2; }
wangroot="$(cd "${WANG_ROOT:-../../wang}" && pwd)"
tlsdir="$wangroot/crates/wang-tls-runtime"
scratch=$(mktemp -d /tmp/wang-pg-pool-tls-gate.XXXXXX)
net=""; cid=""; client_cid="$scratch/client.cid"
cleanup() {
 if [[ -s "$client_cid" ]]; then local c; c=$(cat "$client_cid"); docker --context kiri rm -f "$c" >/dev/null 2>&1 || true; fi
 if [[ -n "$cid" ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi
 if [[ -n "$net" ]]; then docker --context kiri network rm "$net" >/dev/null 2>&1 || true; fi
 rm -rf "$scratch"
}
trap cleanup EXIT HUP INT TERM
cp -c "${WANG_GATE_COMPILER:-$wangroot/target/debug/wang}" "$scratch/wang"
export WANG_HOME="$scratch/cache"
mkdir "$scratch/app" "$scratch/run" "$scratch/dbcert"
cp "$package_root/tests/NativeGate.wang" "$scratch/app/Main.wang"
if [[ "$pin" == local ]]; then
 cp "$package_root/../src/lib.wang" "$scratch/app/Pg.wang"
 sed 's/^import pg;/import "Pg.wang" as pg;/' "$package_root/../pool/src/Lib.wang" > "$scratch/app/Pool.wang"
 sed 's/^import pg;/import "Pg.wang" as pg;/' "$package_root/../tls/src/Lib.wang" > "$scratch/app/PgTls.wang"
 sed -e 's/^import pg;/import "Pg.wang" as pg;/' -e 's/^import pool;/import "Pool.wang" as pool;/' -e 's/^import pg_tls;/import "PgTls.wang" as pg_tls;/' "$package_root/src/Lib.wang" > "$scratch/app/PoolTls.wang"
 sed -e 's/^import pg;/import "Pg.wang" as pg;/' -e 's/^import pool;/import "Pool.wang" as pool;/' -e 's/^import pool_tls;/import "PoolTls.wang" as pool_tls;/' "$package_root/tests/NativeGate.wang" > "$scratch/app/Main.wang"
 cd "$scratch/app"
 "$scratch/wang" check Main.wang --ownership
else
cat > "$scratch/app/wang.toml" <<'MANIFEST'
[package]
name = "wang-pg-pool-tls-gate"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }
pg_tls = { git_package = { origin = "https://github.com/neko233-com/wang-pg", branch = "main", subdir = "tls" } }
pool = { git_package = { origin = "https://github.com/neko233-com/wang-pg", branch = "main", subdir = "pool" } }
pool_tls = { git_package = { origin = "https://github.com/neko233-com/wang-pg", branch = "main", subdir = "pool-tls" } }
MANIFEST
cd "$scratch/app"
"$scratch/wang" get . --install pool_tls --commit "$pin" --reachable
python3 -B -c 'import sys,tomllib; d=tomllib.load(open("wang.lock","rb")); rows={r["name"]:r for r in d["packages"]}; assert d["version"]==3 and set(rows)=={"pg","pg_tls","pool","pool_tls"} and rows["pg_tls"]["subdir"]=="tls" and rows["pool"]["subdir"]=="pool" and rows["pool_tls"]["subdir"]=="pool-tls" and all(r["commit"]==sys.argv[1] and r["git"]=="https://github.com/neko233-com/wang-pg" for r in rows.values()); print("exact cold same-snapshot pg+pool+tls+pool-tls v3 lock",sys.argv[1])' "$pin"
lock_before=$(shasum -a256 wang.lock | cut -d' ' -f1)
export GIT_ALLOW_PROTOCOL=none # permit local immutable cache verification, reject network Git
"$scratch/wang" check --ownership
fi
if [[ -z "${WANG_TLS_STATIC_ARCHIVE:-}" ]]; then
 CC_x86_64_unknown_linux_musl="$tlsdir/cc-musl" AR_x86_64_unknown_linux_musl="$tlsdir/ar-musl" \
 CARGO_TARGET_DIR="$scratch/target" cargo build --manifest-path "$tlsdir/Cargo.toml" --locked --offline --release --target x86_64-unknown-linux-musl -j2
 export WANG_TLS_STATIC_ARCHIVE="$scratch/target/x86_64-unknown-linux-musl/release/libwang_tls_static_proof.a"
fi
export WANG_TLS_UNWIND_ARCHIVE="${WANG_TLS_UNWIND_ARCHIVE:-$(rustc --print target-libdir --target x86_64-unknown-linux-musl)/self-contained/libunwind.a}"
if [[ "$pin" == local ]];then
 "$scratch/wang" build-bin Main.wang --backend native --no-plugins --target x86_64-unknown-linux-musl -o "$scratch/run"
 mv "$scratch/run/Main" "$scratch/run/wang-pg-pool-tls-gate"
else
 "$scratch/wang" build-bin . --backend native --no-plugins --target x86_64-unknown-linux-musl -o "$scratch/run"
 [[ $(shasum -a256 wang.lock|cut -d' ' -f1) == "$lock_before" ]]; echo "exact cold lock unchanged: $lock_before"
fi
file "$scratch/run/wang-pg-pool-tls-gate"
shasum -a 256 "$scratch/wang" "$WANG_TLS_STATIC_ARCHIVE" "$scratch/run/wang-pg-pool-tls-gate"
if [[ "${WANG_GATE_COMPILE_ONLY:-0}" == 1 ]];then echo "Cold/source strict and native link only; no database started";exit 0;fi
cd "$scratch"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral PostgreSQL TLS Gate CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out dbcert/ca.pem >/dev/null 2>&1
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj '/CN=localhost' -keyout dbcert/server.key -out server.csr >/dev/null 2>&1
printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n' > server.ext
openssl x509 -req -in server.csr -CA dbcert/ca.pem -CAkey ca.key -set_serial 1 -days 1 -sha256 -extfile server.ext -out dbcert/server.pem >/dev/null 2>&1
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Untrusted PostgreSQL TLS CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout bad.key -out bad.pem >/dev/null 2>&1
openssl x509 -in dbcert/ca.pem -outform DER -out run/ca.der
openssl x509 -in bad.pem -outform DER -out run/untrusted.der
rm ca.key bad.key bad.pem server.csr server.ext
cat > dbcert/pg_hba.conf <<'HBA'
local all all trust
hostssl all all 0.0.0.0/0 scram-sha-256
hostssl all all ::/0 scram-sha-256
hostnossl all all 0.0.0.0/0 reject
hostnossl all all ::/0 reject
HBA
# Copy ephemeral cert/key inside the disposable container's tmpfs as the
# postgres owner, preserving strict private-key permissions. Client only
# mounts public DER roots plus the executable, never server key/password files.
chmod 755 dbcert; chmod 644 dbcert/*
secret=$(openssl rand -hex 24)
net=$(docker --context kiri network create --internal --label wang.fixture=pg-pool-tls-fixture "wang-pg-pool-tls-$(openssl rand -hex 5)")
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 256m --cpus 1 --pids-limit 128 --network "$net" \
 --label wang.fixture=pg-pool-tls-fixture -e "POSTGRES_PASSWORD=$secret" -e POSTGRES_DB=wang -e POSTGRES_HOST_AUTH_METHOD=scram-sha-256 \
 --mount type=bind,src="$scratch/dbcert",dst=/cert,readonly --tmpfs /tls-work:rw,nosuid,nodev,noexec,size=1m \
 --user 0:0 --entrypoint sh postgres:16-alpine -c 'cp /cert/* /tls-work/; chown -R postgres:postgres /tls-work; chmod 700 /tls-work; chmod 600 /tls-work/server.key; exec docker-entrypoint.sh postgres -c shared_buffers=16MB -c max_connections=12 -c ssl=on -c ssl_cert_file=/tls-work/server.pem -c ssl_key_file=/tls-work/server.key -c ssl_min_protocol_version=TLSv1.3 -c ssl_max_protocol_version=TLSv1.3 -c hba_file=/tls-work/pg_hba.conf')
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == pg-pool-tls-fixture ]]
ready=false
for _ in $(seq 1 120); do
 if docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql "host=127.0.0.1 dbname=wang user=postgres sslmode=verify-full sslrootcert=/tls-work/ca.pem" -Atc 'select 1' 2>/dev/null | grep -qx 1; then ready=true; break; fi
 sleep .25
done
[[ "$ready" == true ]] || { echo 'disposable PostgreSQL TLS readiness failed' >&2; exit 1; }
if docker --context kiri exec -e PGPASSWORD="$secret" "$cid" psql "host=127.0.0.1 dbname=wang user=postgres sslmode=disable" -Atc 'select 1' >/dev/null 2>&1; then echo 'plaintext incorrectly accepted' >&2; exit 1; fi
ip=$(docker --context kiri inspect --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$cid")
[[ "$ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]
docker --context kiri exec "$cid" postgres --version
nonces=(); for _ in $(seq 1 12); do nonces+=("$(openssl rand -hex 24)"); done
seed_a=$(openssl rand -hex 32);seed_b=$(openssl rand -hex 32);seed_bad=$(openssl rand -hex 32)
docker --context kiri run --rm --pull never --cidfile "$client_cid" --platform linux/amd64 --memory 128m --cpus 1 --pids-limit 128 --network "$net" \
 --mount type=bind,src="$scratch/run",dst=/proof,readonly --workdir /proof --entrypoint /proof/wang-pg-pool-tls-gate blackengine-kiri-linux:local "$ip:5432" "$secret" ca.der "$seed_a" "$seed_b" "${nonces[@]:0:8}" untrusted.der "$seed_bad" "${nonces[@]:8:4}"
actual=$(docker --context kiri exec "$cid" psql -U postgres -d wang -Atc "SELECT lane FROM pool_fixture ORDER BY lane")
[[ "$actual" == tls ]]
remaining=$(docker --context kiri exec "$cid" psql -U postgres -d wang -Atc "SELECT count(*) FROM pg_stat_activity WHERE datname='wang' AND pid<>pg_backend_pid()")
[[ "$remaining" == 0 ]]; echo 'Independent psql one committed row and zero residual sessions'
docker --context kiri stop --time 3 "$cid" >/dev/null
if docker --context kiri inspect "$cid" >/dev/null 2>&1; then exit 1; fi
cid=""
docker --context kiri network rm "$net" >/dev/null
if docker --context kiri network inspect "$net" >/dev/null 2>&1; then exit 1; fi
net=""
echo 'Actual TLS-only PostgreSQL pool independently observed committed row and owned network/container cleanup verified'
