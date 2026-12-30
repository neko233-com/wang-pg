#!/usr/bin/env bash
# Tiny exact local source tests and negative opaque external access checks.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; compiler="${WANG_GATE_COMPILER:-wang}"; scratch=$(mktemp -d /tmp/wang-pg-pool.XXXXXX)
trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM
cp src/Lib.wang "$scratch/Pg.wang"
sed 's/^import Pg;/import "Pg.wang" as Pg;/' pool/src/Lib.wang > "$scratch/Pool.wang"
sed -e 's/^import Pg;/import "Pg.wang" as Pg;/' -e 's@"../src/Lib.wang"@"Pool.wang"@' pool/tests/Pool.test.wang > "$scratch/Pool.test.wang"
cat "$scratch/Pool.wang" pool/tests/InternalGeneration.append.txt > "$scratch/Internal.test.wang"
"$compiler" check "$scratch/Pool.test.wang" --ownership
for f in Pool Internal; do "$compiler" test "$scratch/$f.test.wang" --strict -j 1; "$compiler" test "$scratch/$f.test.wang" --strict --native -j 1; done
for mode in fields forge hidden; do
  case "$mode" in
    fields) printf '%s\n' 'import "Pool.wang" as PgPool; fn attempt(lease:PgPool.Lease)->string{return lease.identity;} fn main(){}' > "$scratch/Bad.wang";;
    forge) printf '%s\n' 'import "Pool.wang" as PgPool; fn main(){const a=new PgPool.Lease{Ok:true,Error:"",identity:"x",index:0,generation:1};Io.Println(a.Ok);}' > "$scratch/Bad.wang";;
    hidden) printf '%s\n' 'import "Pool.wang" as PgPool; fn attack(value:PgPool.Pool)->PgPool.poolState{return value as PgPool.poolState;} fn main(){}' > "$scratch/Bad.wang";;
  esac
  if "$compiler" check "$scratch/Bad.wang" --ownership > "$scratch/negative.txt" 2>&1; then echo "unexpected opaque negative success $mode" >&2; exit 1; fi
  grep -Ei 'private|unknown|not found|no such|cannot access' "$scratch/negative.txt" >/dev/null
  echo "checked external opaque denial $mode"
done
