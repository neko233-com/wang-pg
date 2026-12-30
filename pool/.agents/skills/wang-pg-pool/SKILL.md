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

- Reviewed exact root+pool source `6d079526be2438a5bb7c72bd40f890bd50db1381`, cold v3 two-row lock `4274f7cc79761f857a4ae9992d02f7ef8ad205e308f8a64353efaf4f5707e4a4`; strict ordinary5/206/33 and nested installed list1/VM/native1/1 with Git disabled, unchanged lock. Run RunColdPool.sh with exact pin. Actual local PG proof separate; no remote service.

- On verified desktop Wang use explicit Crypto.SecureRandomBytes(32) for fresh independent identity seed and SecureRandomBytes(24) per SCRAM nonce, check Result then Crypto.HexEncode. Entropy failure before admission, never legacy Random/Uuid fallback or logs. Core scope 777b493d (Mac/Linux actual, Windows linked only).

- Shared `NewTrustedPoolEngine` / `TrustedConnector` are explicit trusted adapter integration only. Connector borrowed for one synchronous admission, never stored; fresh authenticated unaliased Session, fixed endpoint/credential/trust policy for engine lifetime. Local `Pool` does not expose/cast to engine. Optional mandatory TLS child `../pool-tls` (repository relative) uses this engine; never duplicate lease logic. Existing local live VM/native regression and focused synthetic refusal no hidden retry passed.

- Canonical exact source 96b3be1fa13fda1749f8262560411a26917636fb; current strict retirement compiler19f2689 CWANG=0 root ownership and 24/24 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
