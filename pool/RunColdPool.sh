#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; root="$PWD"; compiler="${WANG_GATE_COMPILER:-wang}";pin="${1:-}"
[[ "$pin" =~ ^[a-f0-9]{40}$ ]] || { echo 'usage: RunColdPool.sh <reviewed exact PG root+pool commit>' >&2;exit 2; }
scratch=$(mktemp -d /tmp/wang-pg-pool-cold.XXXXXX);trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM
mkdir -p "$scratch/app/tests/nested";cd "$scratch/app";export WANG_HOME="$scratch/home"
git -C "$root" show "$pin:pool/tests/Pool.test.wang" | sed 's@import "../src/Lib.wang" as PgPool;@import PgPool;@' > tests/nested/Pool.test.wang
cat > wang.toml <<'MANIFEST'
[package]
name = "wang-pg-pool-cold"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
Pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }
PgPool = { git_package = { origin = "https://github.com/neko233-com/wang-pg", branch = "main", subdir = "pool" } }
MANIFEST
cat > Main.wang <<'WANG'
import Pg;
import PgPool;
fn main() {
    const p=PgPool.NewLocalScramPool("127.0.0.1:1","user","db","secret","invalid",1,10,0);
    Assert(p.Stats().Closed);p.Close();
}
WANG
"$compiler" get . --install Pg --commit "$pin" --install PgPool --commit "$pin" --reachable
python3 -B -c 'import sys,tomllib; x=tomllib.load(open("wang.lock","rb"));r={i["name"]:i for i in x["packages"]};assert x["version"]==3 and set(r)=={"Pg","PgPool"} and len(x["packages"])==2;assert all(i["git"]=="https://github.com/neko233-com/wang-pg" and i["commit"]==sys.argv[1] for i in r.values());assert r["PgPool"]["subdir"]=="pool" and not r["Pg"].get("subdir");print("exact two-row same-source v3")' "$pin"
before=$(shasum -a256 wang.lock|cut -d' ' -f1);export GIT_ALLOW_PROTOCOL=none
"$compiler" check . --ownership
"$compiler" test tests/nested --list --json
"$compiler" test tests/nested --strict -j 1
"$compiler" test tests/nested/Pool.test.wang --strict --native -j 1
after=$(shasum -a256 wang.lock|cut -d' ' -f1);[[ "$before" == "$after" ]];echo "OFFLINE_POOL_LOCK_SHA256 $after"
