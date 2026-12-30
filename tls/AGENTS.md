# wang-pg-tls

Read `.agents/skills/wang-pg-tls/SKILL.md` first. Optional native Linux x64 TLS1.3 only. Keep the root PostgreSQL package TLS-free, both source rows on one exact immutable application lock, and credentials only after verified SSLRequest upgrade. No external service, GitHub Actions, or real credentials in fixtures.

<!-- wang-cwang-policy:v2 -->
## Native dependency policy

- Default validation and final acceptance for every official Wang library/feature, including optional TLS, H2, H3 and QUIC, require explicit `CWANG=0` with compiler-shipped verified target providers. No user-installed external archive, native library or C toolchain for official features. Prefer only affected VM/WBC or supported stock native tests.
- Never silently set `CWANG=1` or retry using a hosted toolchain after a stock failure. Unset transitional behavior or a link-only artifact is not proof of stock native execution. Report unsupported targets and actual gaps honestly.
- `CWANG=1` is restricted to an explicitly selected user-supplied foreign C ABI, dynamic library or external provider. Current official adapters that still need a separately supplied archive may have explicitly selected `CWANG=1` transitional compatibility receipts only; this is not final/default acceptance. Keep exact pins and do not broaden runtime/platform claims.
- This official optional native adapter must ultimately work in stock `CWANG=0` with compiler-owned target providers. Its current external-archive `CWANG=1` gate, if any, is transitional only; do not claim stock native, VM/WBC TLS or unstaged platforms until actually verified.
<!-- /wang-cwang-policy:v2 -->

Current official bundled native TLS stock0 verified through actual pool-tls Linux amd64 target graph; no external archive or user compiler/linker/SDK. Git source custody allowed. Separate direct TLS script migration not rerun; prior archive1 receipts historical.

- Use canonical PascalCase code-visible aliases Pg, PgPool, PgTls, PgPoolTls and exact entry file paths; preserve Git origin/subdir/commit identity. No retired aliases.
