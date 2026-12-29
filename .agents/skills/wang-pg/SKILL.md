---
name: wang-pg
description: "Use PostgreSQL local wire protocol, bounded SCRAM startup, parameterized queries and transactions."
---

<!-- wang-library-agent-skill:v1 -->
# wang-pg

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-pg`, manifest version `0.1.0`, entry `src/lib.wang`.
- Source revision: `01ce1b73e797532e48ce15353433acaa2a960e63` (reviewed source, not a release tag).
- Catalog source evidence: `01ce1b73e797532e48ce15353433acaa2a960e63` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import pg;`. Do not silently update an existing lock.

## Choose the API

`ConnectLocalTrust`, `ConnectLocalScram`, `ExecuteParameterized`, `BeginTransaction`, `RollbackTransaction`, `CloseSession`, `ExecuteBinary`, `ExtendedBinaryQuery`, `Int16Parameter`, `Int32Parameter`, `Int64Parameter`, `BoolParameter`, `BinaryTextParameter`, `BytesParameter`, `BinaryNullParameter`, `DecodeBinaryDescription`, `DecodeBinaryRow`, `Float32Parameter`, `Float64Parameter`, `DateDaysParameter`, `NumericParameter`, `DecodeBinaryNumeric`, `AuthenticateScram`

- Supply a fresh synthetic SCRAM nonce only in isolated tests, verify server result and use bound text/null parameters.
- Check Ready and UnknownOutcome; do not replay a timed-out write or assume server rollback.
- Use ExecuteBinary with explicitly typed OID parameters, observed UTF8 client encoding and caller column/row/total-byte limits. Inspect BinaryCell.Kind and typed fields; NULL/empty bytes/text differ. Known valid SQLSTATE preserves Ready transaction status; any malformed/unsupported/timeout after dispatch closes and returns UnknownOutcome. Run integration/RunBinarySession.sh only against its own disposable cached PG.
- Use finite Float32Parameter/Float64Parameter and matching BinaryCell typed fields for exact IEEE bits; DateDaysParameter uses signed days since 2000-01-01; NumericParameter/DecodeBinaryNumeric preserve exact decimal Text/NumericScale with ≤1000 expanded digits. Inspect Kind and TypeModifier; server typmod may round independently. Run integration/RunNumericSession.sh against only own disposable cached PG.
- The owned root SessionTransport seam is for trusted optional adapters only; AuthenticateScram sends startup/SCRAM once over already verified transport when used by a secure child. Existing root local APIs remain plaintext/no TLS import; this seam is checked preflight, not a new actual TLS proof.

## Boundaries

- Local-only trust/SCRAM subset; no remote TLS, SASLprep or full database production guarantee.
- Explicit binary subset: bool, signed int2/4/8, selected text/varchar/char, bytea, finite float32/64, finite DATE, exact NUMERIC≤1000 digits and typed null. Reject nonfinite, out-of-range/oversized or unsupported OID and no implicit coercion, COPY, cursor, statement cache, multi-results or replay.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BinaryNumeric.test.wang`, `tests/BinaryQuery.test.wang`, `tests/ExtendedQuery.test.wang`, `tests/Pg.test.wang`, `tests/Session.test.wang`, `tests/TransportContract.test.wang`.
- Example from repo root: `wang test tests/BinaryNumeric.test.wang --strict -j 1` and `wang test tests/BinaryNumeric.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.
