---
name: wang-pg-tls
description: Use optional native Linux x64 verified TLS1.3 PostgreSQL SSLRequest and bounded SCRAM typed query session.
---

- `wang-pg-tls` entry `src/Lib.wang`, parent `pg` root same repository snapshot. Install `git_package` subdir `tls` at exact reviewed reachable commit; one child alias install resolves root and child v3 application lock. No self-reference child lock. Requires the explicit shared `tlsraw` builtin (core d9bab37daee7e657938592608fd75c2f3614e76f or later), and matching trusted native TLS archive.
- `ConnectTlsScram(address,trustedName,caDer,user,database,password,nonce,timeoutMs)` requires canonical numeric IPv4:port and independently trusted DNS/IPv4 SAN, one DER CA and fresh cryptographically unpredictable nonce. Exact eight-byte SSLRequest, only S accepted, N/other fails closed; no StartupMessage/SCRAM before verified TLS, no fallback or implicit retry.
- Root `SessionTransport` owns protocol, `ExecuteBinary`/text and transaction state, SQLSTATE known vs UnknownOutcome. No SCRAM-PLUS, SASLprep, TLS1.2, system roots or mTLS guarantee. Never log password, nonce-derived proof, keys or sensitive SQL.
- Native Linux x64 musl only, VM/WBC and other targets unsupported for actual TLS. Use `scripts/RunNativeGate.sh <reviewed exact source>` for disposable private-network TLS-only PostgreSQL16 proof (cached images); no existing DB touched. This source is currently compile-preflight until actual live gate.

- Actual local shared tlsraw TLS-only PG16.16 Kiri proof passed exact native Linux x64 ELF b30ec564: SSLRequest S-only; N/X no startup; correct trust/SCRAM and typed transaction, wrong CA/name/password, ten fresh sessions, independent committed row and exact cleanup. New public cold same-snapshot gate pending; no external/user DB or other platform claim.
