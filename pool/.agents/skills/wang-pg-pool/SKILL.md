---
name: wang-pg-pool
description: Use a bounded single-owner optional PostgreSQL local SCRAM pool, private opaque lease tokens, verified reset and explicit unknown outcomes.
---
# wang-pg-pool

- Root remains driver only; this opt-in child requires checked module-local private fields. Read src/Lib.wang and README. Acquire root and pool member at the same exact public repository commit and retain application-owned v3 lock. No tracked self-referential lock.
- NewLocalScramPool receives exact literal 127.0.0.1:port, user/database/password, fresh caller unique 32-byte CSPRNG identity seed (64 lowercase hex), 1–64 capacity, 1–60000ms timeout and 0–600000ms idle lifetime. Distinct pools must never reuse the seed. No internal CSPRNG claim; supply fresh SCRAM nonce each Acquire.
- Acquire returns opaque immutable Lease, not raw Session. Use Pool.IsActive/ReadyState/ExecuteBinary/Begin/Commit/Rollback and Release with the exact token. No waiting/automatic replay. Always Release or Close explicitly. Stale tokens/private fields/cross-pool distinct seed rejected; never concurrently use the same single-owner pool.
- Release reuses only known connected idle UTF8 lane after exact DISCARD ALL response/Ready, otherwise hard-closes. Active/failed transaction hard-close causes server rollback; unknown query never replay. IdleMs=0 disables reuse; Sweep or next Acquire removes expired idle. A server may disconnect idle after reset, first later dispatch reports unknown and closes, no hidden reconnect/retry.
- Run RunLocalTests.sh and RunPoolSession.sh only on isolated cached disposable PG16 with resource headroom. Actual Mac VM/native, independent psql commit+0 residual channels, private field/forge/concrete cast external negative, generation exhaustion. No live remote/TLS pool, multi-thread, performance or production platform guarantee.
