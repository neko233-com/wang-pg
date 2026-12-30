# wang-pg-tls

Optional native Linux x64 TLS1.3 verified transport for the existing bounded
PostgreSQL root SCRAM client. Root remains TLS-free; shared core
`tlsraw` owns TCP/TLS upgrade/windows. This package sends only the exact
8-byte PostgreSQL SSLRequest, requires response S (N or any other response
fails closed), verifies the supplied DER CA and independent DNS/IPv4 SAN
before constructing the root Session or sending StartupMessage/SCRAM
authentication. No plaintext fallback.

## Install and build

```toml
[dependencies]
Pg = { git = "https://github.com/neko233-com/wang-pg", branch = "main" }
PgTls = { git_package = { origin = "https://github.com/neko233-com/wang-pg", branch = "main", subdir = "tls" } }
```

Install one child alias at an exact reviewed reachable commit:
`wang get . --install PgTls --commit <commit> --reachable`.
Root and child must resolve one immutable same-origin application v3 lock;
no child self-referential lock. Current official bundled provider is stock `CWANG=0` native
`x86_64-unknown-linux-musl`, verified through the actual pool-tls application
with compiler SHA256 `afc6a807544132929773d7fa833d85f7eeda60d5c6c9f2a47e264657f1d12e8b`.
No supplied raw TLS/unwind archive, C toolchain, linker, SDK or fallback.
Git allowed for exact dependency acquisition and source custody. Other
actual TLS platforms/VM/WBC not supported. Earlier external-archive proof
below is historical; standalone direct fixture migrated but not rerun in
this stock0 pass.

```wang
import Pg;
import PgTls;
const session = PgTls.ConnectTlsScram("127.0.0.1:5432", "db.example.com", caDer,
    user, database, password, nonce, 2000);
if (session.Connected) {
    const result = Pg.ExecuteBinary(session, "SELECT price FROM items WHERE id=$1",
        [Pg.Int64Parameter(7)], 4, 4, 65536);
    if (result.Ok) { /* read exact typed result */ }
    Pg.CloseSession(session);
}
```

Caller authorizes numeric IPv4 endpoint and separately trusted name, one DER
CA and fresh unpredictable SCRAM nonce. TLS1.3 exact no ALPN; no DNS, system
roots, trust bypass, TLS1.2, client certs, automatic replay or fallback.
Existing SCRAM-SHA-256 ASCII policy and server proof verification, no SCRAM-
PLUS/channel-binding or SASLprep claim. Initial single absolute 1–60000 ms
deadline covers dial, SSLRequest, verified upgrade, StartupMessage and SCRAM.
Existing text/typed binary query bounds, SQLSTATE vs unknown outcome and
transaction semantics remain in root package. Never replay uncertain writes.

## Reproducer

`CWANG=0 WANG_GATE_COMPILER=wang bash scripts/RunNativeGate.sh <exact public source commit>` creates isolated
cold WANG_HOME, exact same root/child lock, Git-only offline stock build, private loopback namespace and
cached PostgreSQL16 ARM64 TLS-required server plus native x64 client.
Synthetic fresh certificates/credentials/nonces. Independent local N/X
SSLRequest peers should observe no startup bytes before close; wrong CA/name/
password, TLS version, typed transaction and independent server observation
are included. No host port, external service, or existing database touched.

Actual local shared tlsraw source proof: strict consumer and native Linux
x64 static compile, frozen Mac Wang compiler SHA256 `2aa7241d357f2ec864f8c900bb209034dd761345bdf282c3cfbff1259511ee73`,
raw TLS archive SHA256 `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`,
client ELF `b30ec564cc9f18a9606504e9bb6170410abc615b82fe799c791e16a10876ec1a`.
Disposable cached PostgreSQL16.16 ARM64 Kiri 256MiB/1CPU + x64 client
128MiB/1CPU, TLS1.3 mandatory, independent N/X SSLRequest peers observe no
StartupMessage, successful verified SCRAM, typed transaction/commit plus
wrong CA/name/password and ten fresh sessions passed. Independent server
observed exact row `1:123.40:00ff78:2000-01-01:1.25:英雄茶`; owned network,
container, credentials and scratch removed. New public same-snapshot cold
package gate now passed below; no live external/user DB, SCRAM-PLUS, other
platform or generalized production claim.

Exact **cold public same-snapshot** source `ef4873e77145f69e919c840cae8a10c28cedc971` passed with fresh isolated WANG_HOME and v3 root+tls lock SHA256 `0aa5ae8d754fb6244cff876eea30186e09b6adc4be171f394b0597bb2653d47d`, strict consumer (6 modules / 205 functions / 32 structs). Frozen Wang1.0.10 compiler `b0f1664c7dc80e63d75d9bc056843f7ec85a7c25c75868f59c0381fcb2a8baed`, existing archive `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`, native Linux x64 ELF `18b5832c881cd7d666f4a002e7cba490cdeb9fb0912dc47caeb705ca5384d4ed`. Actual disposable TLS-only PostgreSQL16.16, typed transaction and independently committed row, wrong CA/name/password, 10 fresh sessions, mandatory plaintext rejection and owned network/container/cold cache cleanup all passed. No external database, wider auth or other platform claim.

**Current bundled provider, scoped actual:** exact public root/pool/tls/pool-tls
snapshot `0549ad294472b391ab8e5a87fac5a2ba15b963ea` and lock
`a012b257ca7ab7fc3b3a8db7c85727bd0c3ed90872beb60a165ffe5c0babcbb3`
unchanged after Git-only offline strict8/258/41 and stock0 native static
Linux amd64 guest ELF `ff578993bba51d8e39ad97c306ce3d685fbbac35e5ac4dee3f3bdf9590604177`.
Actual [pool TLS proof](../pool-tls/README.md) exercises shared TLS transport
SSLRequest N/X refusal without startup, exact trust CA/name/password,
TLS1.3 SCRAM and real PostgreSQL16.16 disposable service, independent SQL
row/no residual sessions. No user DB, no physical x64 performance or other
platform claim. The separate standalone `tls/scripts/RunNativeGate.sh` is
now explicit stock0 with exact pin/Git-only PATH and policy preflight/syntax
validated; its distinct direct integration suite was intentionally **not rerun**
in this migration. Prior standalone actual receipts above historical.

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
