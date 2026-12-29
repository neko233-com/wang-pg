---
name: wang-pg
description: "Use PostgreSQL local wire protocol, bounded SCRAM startup, parameterized queries and transactions."
---

<!-- wang-library-agent-skill:v1 -->
# wang-pg

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-pg`, manifest version `0.1.0`, entry `src/lib.wang`.
- Source revision: `65cef4782d900145de1d14bfd802deab28a97230` (reviewed source, not a release tag).
- Catalog source evidence: `65cef4782d900145de1d14bfd802deab28a97230` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import pg;`. Do not silently update an existing lock.

## Choose the API

`ConnectLocalTrust`, `ConnectLocalScram`, `ExecuteParameterized`, `BeginTransaction`, `RollbackTransaction`, `CloseSession`

- Supply a fresh synthetic SCRAM nonce only in isolated tests, verify server result and use bound text/null parameters.
- Check Ready and UnknownOutcome; do not replay a timed-out write or assume server rollback.

## Boundaries

- Local-only trust/SCRAM subset; no remote TLS, SASLprep or full database production guarantee.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/ExtendedQuery.test.wang`, `tests/Pg.test.wang`, `tests/Session.test.wang`.
- Example from repo root: `wang test tests/ExtendedQuery.test.wang --strict -j 1` and `wang test tests/ExtendedQuery.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.
