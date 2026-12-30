---
name: wang-pg-pool-tls
description: Use mandatory verified native TLS1.3 SCRAM PostgreSQL bounded single-owner pooling, exact same-snapshot dependencies and safe disposal.
---
# Wang PostgreSQL TLS pool

- Import `pool_tls`, `pool`, `pg`; `NewTlsScramPool(address,trustedName,caDer,user,database,password,identitySeed,capacity,timeoutMs,idleMs)` returns the operation-only `PgPool.Pool`. Independent DER copy, explicit name/endpoint trust, no fallback. Caller independently provides lowercase hex 32-byte unique pool identity and fresh unpredictable SCRAM nonce; use checked OS CSPRNG Result when available.
- `Acquire`, `IsActive`, `ReadyState`, `ExecuteBinary`, `Begin`, `Commit`, `Rollback`, `Release`, `Sweep`, `Stats`, `Close`. Always check results, explicitly release and close. Never retry uncertain mutation; active/failed/unknown drops connection. Only exact idle UTF8 DISCARD ALL synchronized reset permits reuse. No raw Session or engine exposure, single owner, 1–64 slots, no waiting or automatic retry, trusted SQL templates/bound parameters only.
- Root/pool/tls/pool-tls four rows must be same exact reviewed public commit in application's v3 lock. Official bundled stock0 native Linux amd64 musl actual, no external TLS/unwind archive, C compiler/linker/SDK or fallback; Git exact source custody allowed. No TLS VM/WBC/Mac/Windows/production, system CA bundle or plaintext downgrade.
- Focused disposable `CWANG=0 WANG_GATE_COMPILER=wang bash scripts/RunNativeGate.sh <exact public pin>` from child, no external archive. Actual cached PG16.16 TLS1.3 verified native lifecycle, wrong CA/name/password, N/X no startup, independent SQL one row and zero residual sessions. See README for immutable compiler/ELF and historical archive and exact gate boundaries; never run against real user database.
- Exact public source `ba26c5c73d012407d95d88689b22c99431dbe0b2`, fresh four-row v3 lock `6cfd4f1e4f63bc8bf4565fdb8707eed3b3e1b4e7e407e9b37bea78419338997c`, strict8/258/41 and Linux x64 native link with Git transport disabled, lock unchanged. `WANG_GATE_COMPILE_ONLY=1` stops before disposable DB start. Actual local-source native proof separate.

- Current exact0549ad2, compiler afc6a807 and ELF ff578993, four-row lock a012b257 unchanged Git-only offline, actual stock0 private TLS-only PG16.16 two-slot pool and independent psql one row/zero residual. No direct standalone TLS suite rerun; prior archive1 historical.

- Canonical exact source 96b3be1fa13fda1749f8262560411a26917636fb; current strict retirement compiler19f2689 CWANG=0 root ownership and 24/24 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
