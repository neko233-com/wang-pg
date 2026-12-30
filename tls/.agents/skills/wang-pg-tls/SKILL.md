---
name: wang-pg-tls
description: Use optional native Linux x64 verified TLS1.3 PostgreSQL SSLRequest and bounded SCRAM typed query session.
---

- `wang-pg-tls` entry `src/Lib.wang`, parent `pg` root same repository snapshot. Install `git_package` subdir `tls` at exact reviewed reachable commit; one child alias install resolves root and child v3 application lock. No self-reference child lock. Requires the explicit shared `tlsraw` builtin (core d9bab37daee7e657938592608fd75c2f3614e76f or later), with official bundled stock0 native Linux amd64 provider, no external archive/C compiler/linker/SDK. Current actual shared transport via pool-tls; direct standalone historical.
- `ConnectTlsScram(address,trustedName,caDer,user,database,password,nonce,timeoutMs)` requires canonical numeric IPv4:port and independently trusted DNS/IPv4 SAN, one DER CA and fresh cryptographically unpredictable nonce. Exact eight-byte SSLRequest, only S accepted, N/other fails closed; no StartupMessage/SCRAM before verified TLS, no fallback or implicit retry.
- Root `SessionTransport` owns protocol, `ExecuteBinary`/text and transaction state, SQLSTATE known vs UnknownOutcome. No SCRAM-PLUS, SASLprep, TLS1.2, system roots or mTLS guarantee. Never log password, nonce-derived proof, keys or sensitive SQL.
- Native Linux x64 musl only, VM/WBC and other targets unsupported for actual TLS. Use `CWANG=0 bash scripts/RunNativeGate.sh <reviewed exact source>` for disposable private-network TLS-only PostgreSQL16 proof (cached images); no existing DB touched. Actual cold live gate passed; see exact receipt in README.

- Actual local shared tlsraw TLS-only PG16.16 Kiri proof passed exact native Linux x64 ELF b30ec564: SSLRequest S-only; N/X no startup; correct trust/SCRAM and typed transaction, wrong CA/name/password, ten fresh sessions, independent committed row and exact cleanup. New public cold same-snapshot gate passed; no external/user DB or other platform claim.

- Current stock0 shared transport actual through exact pool-tls graph0549ad2, compiler afc6a807, lock a012b257, private TLS-only PG16.16, SSLRequest N/X no startup, wrong CA/name/password and TLS1.3. Direct standalone script migrated and policy/syntax validated but not rerun; no broader claims.

- Canonical exact source 96b3be1fa13fda1749f8262560411a26917636fb; current strict retirement compiler19f2689 CWANG=0 root ownership and 24/24 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
