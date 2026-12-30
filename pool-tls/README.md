# wang-pg-pool-tls

Optional verified native Linux x64 TLS1.3 SCRAM PostgreSQL pool, sharing the
same lease/reset/transaction engine with `pool` (which stays TLS-free).
Returns the existing operation-only `PgPool.Pool`; no raw Session, connector,
engine, credentials, trust bytes or lease identity are exported. Private
wrapper owns an independent DER snapshot before the first admission.

```wang
import PgPoolTls;
import Pg;
const p=PgPoolTls.NewTlsScramPool("127.0.0.1:5432","db.example.com",caDer,
    user,database,password,identitySeed,4,2000,30000);
const lease=p.Acquire(nonce);
if(lease.Ok){
    const result=p.ExecuteBinary(lease,"SELECT price FROM items WHERE id=$1",
        [Pg.Int64Parameter(7)],4,4,65536);
    if(result.Ok){ /* read typed rows */ }
    p.Release(lease);
}
p.Close();
```

Use independently generated caller CSPRNG seed (32 bytes lowercase hex) per
pool and fresh 24-byte hex nonce per acquisition. Explicitly check
`Crypto.SecureRandomBytes` Result where available; don't log/replay secrets.
One literal numeric IPv4 endpoint, explicit trusted DNS/IP name and one DER
CA ≤16KiB, mandatory TLS1.3, exact SSLRequest S, verified name/CA before
startup or SCRAM. No plaintext fallback, DNS lookup, system roots, TLS1.2,
client certs, SCRAM-PLUS/channel binding or guaranteed credential zeroization.
Private password and trust references dropped on Close.

1–64 slots; no waiting, background thread or automatic retries; one
connection attempt on empty acquisition. 1–60000ms absolute driver
operation deadline and 0–600000ms idle bound, 0 disables reuse. Only exact
successful DISCARD ALL in synchronized idle UTF8 state permits reuse.
Stale/foreign leases fail before dispatch; active/failed transaction or
unknown transport outcome drops session, never replay or emulate rollback.
Single-owner, trusted SQL/typed parameters, no multi-thread or HA claim.

Install an exact application v3 snapshot with four same-repo rows: root
`pg`, `pool` member `pool`, `pg_tls` member `tls`, and `pool_tls` member
`pool-tls`. `wang get . --install PgPoolTls --commit <reviewed pin> --reachable`
with all four declarations (see `scripts/RunNativeGate.sh`). Root and other
children are not dependent on this package. Native x86_64-linux-musl only,
explicit compatible `WANG_TLS_STATIC_ARCHIVE` and `WANG_TLS_UNWIND_ARCHIVE`;
no Mac/Win/VM/WBC TLS implementation or external production claim.

## Exact scoped proof

Wang1.0.10 private-field compiler SHA256
`2dcb5f22773f6d4a134db167619eaa9b3b5f58f4fabc22b122f50b03136f3882`,
existing raw TLS archive `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`,
local-source native Linux x64 ELF `9f99318c6ed76c65ffe1b36dea9446b34f08d375b51302a0c37126d583e2308d`,
strict8 modules/258 functions/41 structs. Actual cached disposable PG16.16
ARM64 1CPU/256MiB, x64 client1CPU/128MiB, private internal Kiri network.
Mandatory TLS1.3 independently queried via pg_stat_ssl; wrong CA/name/password
refused, local N/X SSLRequest observe no startup, mutable caller DER
zeroed after construction yet correct verified pool admission. Distinct
backend PIDs, full/foreign/stale refusal, idle expiry, exact same-backend
reset removes temp table/setting, active transaction close/rollback, infinity
unknown closes and next distinct backend, one explicit commit. Independent
psql one exact synthetic row and zero residual sessions; own network/container
removed. No external/user database. External checked engine field, hidden
concrete TLS type and Pool→TrustedPoolEngine cast rejected. Existing local
pool actual adjacent gate still VM/native both pass and independent psql
one row/lane, zero residual sessions.

Run `CWANG=0 WANG_GATE_COMPILER=wang bash scripts/RunNativeGate.sh <exact reviewed public commit>` from this child for current official bundled-provider cold acquisition with no external TLS/unwind archive or compiler/linker/SDK. Git-only offline PATH retains exact source custody. The earlier local/external archive gate is historical.
Never run against an existing database.

Exact public source `ba26c5c73d012407d95d88689b22c99431dbe0b2`, fresh isolated
four-row immutable v3 graph (pg, pool, pg_tls, pool_tls), same origin and
commit. With `GIT_ALLOW_PROTOCOL=none` after acquisition, strict8/258/41 and
native static link pass; lock `6cfd4f1e4f63bc8bf4565fdb8707eed3b3e1b4e7e407e9b37bea78419338997c`
unchanged; linked ELF SHA256 `d4cd59e525cc0f7be8541f0f7e95f3fe85188b9e1348a13df1915ebb225678ea`.
Set `WANG_GATE_COMPILE_ONLY=1` to stop after this gate without starting a DB.
The cold link-only receipt is separate from actual local-source Linux
execution and unchanged source; no repeated database workload.

## Current official bundled stock0 actual

Reviewed public same-origin root/pool/tls/pool-tls snapshot
`0549ad294472b391ab8e5a87fac5a2ba15b963ea`, fresh four-row v3 lock SHA256
`a012b257ca7ab7fc3b3a8db7c85727bd0c3ed90872beb60a165ffe5c0babcbb3` unchanged,
isolated clean HOME and Git-only PATH, Git network disabled after acquisition,
explicit `CWANG=0`, official compiler-shipped provider. Compiler SHA256
`afc6a807544132929773d7fa833d85f7eeda60d5c6c9f2a47e264657f1d12e8b`, strict
8 modules/258 functions/41 structs, Linux amd64 target static ELF
`ff578993bba51d8e39ad97c306ce3d685fbbac35e5ac4dee3f3bdf9590604177`. No
external TLS archive/toolchain or hosted fallback.

Actual cached PostgreSQL16.16 ARM64 exact image
`sha256:24fe5bafb6d4221d3e1f3cbce9e5f8059c401219a5b02eb2ac84307a1b2be967`
server256MiB/1CPU and Linux amd64 guest128MiB/1CPU on AArch64 Kiri, private
network-none loopback namespace, no host port. Independent plaintext
rejection; N/X SSLRequest peers no startup, wrong CA/name/password, TLS1.3
observed, two-slot lease/reset/rollback/stale/cross-owner/unknown-close with
independently confirmed exactly one committed row and zero residual
sessions, owned cleanup. No performance, general production, other-platform,
user DB or separate direct binary-query suite rerun claim. Current native
proof scripts reject unset/1/external archive before work; direct TLS script
policy/syntax checked but standalone actual intentionally not repeated.

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
