---
name: wang-pg
description: "Use PostgreSQL local wire protocol, bounded SCRAM startup, parameterized queries and transactions."
---

<!-- wang-library-agent-skill:v1 -->
# wang-pg

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-pg`, manifest version `0.1.0`, entry `src/Lib.wang`.
- Source revision: `96b3be1fa13fda1749f8262560411a26917636fb` (reviewed source, not a release tag).
- Catalog source evidence: `ba26c5c73d012407d95d88689b22c99431dbe0b2` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/Lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `Pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import Pg;`. Do not silently update an existing lock.

## Choose the API

`ConnectLocalTrust`, `ConnectLocalScram`, `ExecuteParameterized`, `BeginTransaction`, `RollbackTransaction`, `CloseSession`, `ExecuteBinary`, `ExtendedBinaryQuery`, `Int16Parameter`, `Int32Parameter`, `Int64Parameter`, `BoolParameter`, `BinaryTextParameter`, `BytesParameter`, `BinaryNullParameter`, `DecodeBinaryDescription`, `DecodeBinaryRow`, `Float32Parameter`, `Float64Parameter`, `DateDaysParameter`, `NumericParameter`, `DecodeBinaryNumeric`, `AuthenticateScram`, `TimestampMicrosecondsParameter`, `TimestampWithTimeZoneMicrosecondsParameter`, `UuidParameter`, `UuidBytesParameter`

- Supply a fresh synthetic SCRAM nonce only in isolated tests, verify server result and use bound text/null parameters.
- Check Ready and UnknownOutcome; do not replay a timed-out write or assume server rollback.
- Use ExecuteBinary with explicitly typed OID parameters, observed UTF8 client encoding and caller column/row/total-byte limits. Inspect BinaryCell.Kind and typed fields; NULL/empty bytes/text differ. Known valid SQLSTATE preserves Ready transaction status; any malformed/unsupported/timeout after dispatch closes and returns UnknownOutcome. Run integration/RunBinarySession.sh only against its own disposable cached PG.
- Use finite Float32Parameter/Float64Parameter and matching BinaryCell typed fields for exact IEEE bits; DateDaysParameter uses signed days since 2000-01-01; NumericParameter/DecodeBinaryNumeric preserve exact decimal Text/NumericScale with ≤1000 expanded digits. Inspect Kind and TypeModifier; server typmod may round independently. Run integration/RunNumericSession.sh against only own disposable cached PG.
- Root SessionTransport is a trusted adapter seam. Optional tls child (tls/.agents/skills/wang-pg-tls/SKILL.md) requires exact SSLRequest S, supplied trusted DER CA/name, then SCRAM once, no downgrade. Actual local-source TLS-only PG16.16 passed; new exact cold same-snapshot proof also passed. Root remains plaintext.
- Use TimestampMicrosecondsParameter and TimestampWithTimeZoneMicrosecondsParameter for distinct finite naive/UTC signed int64 micros since PostgreSQL2000 epoch, range [-211813488000000000,9223371331200000000). UUID exact canonical text or raw16 snapshot, typed null separate. Inspect BinaryCell.TimestampMicrosecondsSince2000, Kind, UUID Text/Data. Actual isolated PG16.16 VM/native plus independent psql exact rows; RunTemporalSession.sh only own disposable Kiri. New types not rerun on optional TLS.
- Optional pool child (pool/.agents/skills/wang-pg-pool/SKILL.md) single-owner bounded local SCRAM pool 1–64 with immutable private generation lease, caller unique32B identity/fresh nonce, no raw Session or wait/replay. Release only known idle after exact DISCARD ALL or hard-close; explicit Sweep/Close. Actual disposable PG16.16 Mac VM/native plus independent psql zero residual connections; exact public cold root+pool v3 lock and offline installed tests. Same lease engine now shared with the verified TLS child; no multi-thread/remote claim.
- On verified desktop Wang core777b493d generate explicit fresh SCRAM nonce with Crypto.SecureRandomBytes(24) Result then Crypto.HexEncode (48 ASCII hex); pool identity independent32 bytes/64 hex. Stop on entropy failure before dispatch; no seeded UUID/Random or logging.
- Optional pool-tls member (pool-tls/.agents/skills/wang-pg-pool-tls/SKILL.md) exact root/pool/tls/pool-tls four-row same-source v3 lock; private DER snapshot and mandatory verified TLS1.3 SCRAM, returns opaque Pool, no raw Session/engine/cast. Actual disposable PostgreSQL16.16 Kiri native x64 guest two slots/reset/rollback/unknown close and independent SQL/no residual; cold strict/native link separately. No fallback, other-platform or live remote claim. TrustedPoolEngine/Connector is explicit trusted integration seam, stable auth policy and fresh unaliased Session, not security sandbox. Current official bundled stock0 actual installed four-row graph0549ad2 lock a012b257 unchanged Git-only offline, compiler afc6a807/static ELF ff578993, private TLS-only PG16.16. No external TLS/unwind archive or user C toolchain; independent direct tls script migrated but direct standalone suite not rerun, old archive1 historical.

## Boundaries

- Root local trust/SCRAM subset; optional tls child verified native Linux x64 TLS1.3 SSLRequest, no remote external service or other platform guarantee; no SASLprep.
- Explicit binary subset: bool, signed int2/4/8, selected text/varchar/char, bytea, finite float32/64, finite DATE, exact NUMERIC≤1000 digits, finite timestamp/timestamptz and UUID, typed null. Reject nonfinite, out-of-range/oversized or unsupported OID and no implicit coercion, COPY, cursor, statement cache, multi-results or replay.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BinaryNumeric.test.wang`, `tests/BinaryQuery.test.wang`, `tests/BinaryTemporal.test.wang`, `tests/ExtendedQuery.test.wang`, `tests/Pg.test.wang`, `tests/Session.test.wang`, `tests/TransportContract.test.wang`.
- Example from repo root: `wang test tests/BinaryNumeric.test.wang --strict -j 1` and `wang test tests/BinaryNumeric.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.

- Canonical exact source 96b3be1fa13fda1749f8262560411a26917636fb; current strict retirement compiler19f2689 CWANG=0 root ownership and 24/24 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
