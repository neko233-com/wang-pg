# wang-pg

English | [简体中文](README-CN.md)

PostgreSQL wire codec: startup/query/password frames, SCRAM-SHA-256 client (RFC 7677 vector verified), simple-query text result decoding (RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery). Bounded text and explicit binary extended-query frames plus loopback-only trust/SCRAM sessions are described below. No TLS.

## Bounded extended-query codec

`ExtendedQuery(sql, parameters)` accepts SQL containing PostgreSQL placeholders
($1, $2, …) and a `List<QueryParameter>`. Construct values with
`TextParameter(value)` and `NullParameter()`. Check `Ok` / `Error` before using
the returned `Parse`, `Bind`, `Describe`, `Execute`, `Sync` hex frames, in that
order. Values never appear in the SQL string. This uses an unnamed statement
and portal, inferred parameter types, text values and text results, no binary
types or statement cache. It is a codec, not a connection or query executor.

`ParseSimpleQuery(hex)` checks a bounded single-result concatenated backend
message stream, validates frame lengths and column counts, rejects malformed
or unsupported messages, and requires a valid ReadyForQuery. Its `Nulls`
matrix parallels `Rows`, distinguishing empty text from SQL NULL. Only lowercase
hex is accepted; unsupported message types and multiple result sets fail
explicitly. Do not use partial rows when `Ok` is false. Input hex is limited to
4 Mi characters; the Bind message body is limited to 2 Mi hex characters.

Validation (Wang 1.0.9 macOS arm64):
`wang test tests --strict -j 1` and `wang test tests --native --strict -j 1`
each passed 9/9, including golden extended frames and mocked malformed/NULL
responses. That codec gate is now supplemented by the disposable PostgreSQL session gate below.

## Local development session

`ConnectLocalTrust(address, user, database, timeoutMilliseconds)` connects
only to a literal IPv4 loopback address (127.0.0.1:port) and accepts
AuthenticationOk only. It never sends a password. Check `Session.Connected`
and `Session.Error` before use.

`ExecuteParameterized(session, sql, parameters)` sends the unnamed extended
query frames and reads a bounded response through ReadyForQuery. Use
`TextParameter` and `NullParameter`, never interpolate data into SQL.
`BeginTransaction`, `CommitTransaction`, and `RollbackTransaction` enforce
the observed server transaction state (idle, transaction, failed_transaction);
a failed transaction cannot be committed through this API. Check each result
and call `CloseSession` when finished.

This is a sequential development client, not a production remote database
driver. It supports one result per query, localhost trust authentication,
text parameters and results. No TLS, SCRAM login, pooling or concurrent
session use. Current transport deadlines and uncertain outcomes are described below.
No real external
database or passwords have been used.

### Local acceptance

Mac arm64, Wang 1.0.9:
- `wang test tests --strict -j 1`: 11/11 VM.
- `wang test tests --native --strict -j 1`: 11/11 native.
- Disposable cached PostgreSQL 16 Alpine, bound only to loopback, 256 MiB
  memory cap, 128 MiB tmpfs. Run the integration tests only against a
  dedicated disposable fixture with empty database `wang`, user `postgres`,
  trust authentication. Generate the ignored `integration/SessionFixturePort.wang`
  exporting `pub fn Port() -> string { return "PORT"; }` using its assigned
  loopback port. Then `wang test integration --strict -j 1` and
  `wang test integration --native --strict -j 1`, each passed 2/2.
  Remove that generated file and the fixture container afterward.
  Verified actual Unicode text, SQL-injection-shaped parameter as data,
  NULL, rollback, committed insert, and recovery from failed transaction.
  No persistent table is created; tests use a session-local temporary table.


2026-12-29: canonical Wang `const` declaration migration. Current Mac arm64
compiler passed strict VM/native targeted suites 11/11 each. Earlier live
service receipts are unchanged; this is not a new live-service or TLS claim.

## SCRAM codec hardening (2026-12-29)

The SCRAM-SHA-256 codec now checks exactly ordered r/s/i attributes, rejects
mandatory extensions and duplicates, requires the server nonce to extend the
client nonce, and bounds nonce/salt lengths plus iteration count (4096–100000)
before PBKDF2. Password profile is printable ASCII only; Unicode SASLprep is
not implemented. Server signature comparison consumes the full fixed-size
value, without a formal constant-time compiler guarantee. The caller of the
codec must supply a cryptographically unpredictable non-reused nonce.

Current Mac arm64 compiler: strict VM/native 12/12 each, including the
RFC 7677 golden vector and malformed/duplicate/nonce/iteration rejection.
This codec stage is followed by the live localhost SCRAM gate below; no TLS.

## Local SCRAM startup (2026-12-29)

`ConnectLocalScram(address, user, database, password, nonce, timeoutMilliseconds)`
accepts only literal 127.0.0.1:port and the non-channel-binding SCRAM-SHA-256
mechanism. User/password are printable ASCII, password at most 1,024 bytes;
the caller must provide a fresh cryptographically unpredictable 24–128 byte
printable nonce (no spaces or commas) for **each** login attempt. Nonce input
validation is not random generation or proof of entropy. Never log credentials,
challenge/proof/verifier values. Non-ASCII SASLprep is unsupported.

Startup accepts only SASL, SASLContinue, SASLFinal with verified server
signature, AuthenticationOk, then idle ReadyForQuery in that order. It rejects
a trust/cleartext/MD5 downgrade, PLUS-only offer, invalid challenge, and bad
server proof rather than treating connection setup as success. Startup/query
wire writes and reads use recoverable TCP byte windows. Startup frames are
bounded at 8 KiB, and connect is bounded. The next deadline stage shares one monotonic transport deadline across
connect and startup. Bounded CPU parsing/PBKDF2 is not preempted; OS ownership
or setup failures may still trap. No automatic query retry.

Current Mac arm64 compiler: strict VM/native 14/14 each. Local TCP fake peer
verified downgrade rejection, unsupported mechanism, nonce failure before proof,
and invalid server signature. The standalone `integration/ScramSession.wang`
passed VM and native AOT against fresh cached PostgreSQL **16.16 Alpine**
(256 MiB, one CPU, 128 MiB tmpfs, dynamic loopback port). The mapped TCP path
required SCRAM: trust API and wrong password both rejected, correct synthetic
credentials and independently generated nonces passed, SQL-injection-shaped
Unicode bound data, transaction rollback and commit checked. Container and
owned scratch removed. This is not remote production login, TLS, channel
binding, SASLprep, pooling or Linux native execution.

## Monotonic session deadlines and unknown outcomes (2026-12-29)

Both local trust and SCRAM sessions now use a single monotonic transport
deadline for TCP connect plus startup and authentication exchanges. Each
`ExecuteParameterized` dispatch resets one deadline after local frame
validation; nonblocking reads/writes and readiness waits share it through
ReadyForQuery. Bounded CPU parsing and PBKDF2 are not preempted, and this is
not a server statement timeout or cancellation protocol. `CloseSession` makes
a bounded best-effort Terminate write, then closes; a faulted connection is
already closed and does not send further frames.

Result `UnknownOutcome=true` is set on post-dispatch send, transport, framing
or incomplete-response failure; the client closes and returns no partial
rows. A local validation failure is not dispatched and has
`UnknownOutcome=false`. A valid server ErrorResponse and ReadyForQuery is a
known error (including failed transaction state), not an uncertain transport
failure. ReadyForQuery without CommandComplete or EmptyQueryResponse is not
a success. Invalid UTF-8 in decoded text is rejected, not silently replaced.
Never replay uncertain SQL writes or assume a timeout rolled back a server
commit; application-level idempotency and reconciliation are required.

Current Mac arm64 compiler: strict VM/native 16/16 each. Local fake TCP
fixtures enforce shared startup/query deadlines, no duplicate Execute after
partial response, no false success from bare ReadyForQuery and no corrupted
UTF-8. Standalone VM/native AOT reran against a separate disposable PostgreSQL
16.16 Alpine fixture with the same caps: authenticated bound transactions,
real duplicate-key known error and failed-transaction recovery, and deliberate
3-second query interrupted by a 1-second client deadline producing unknown
outcome/closed connection. Exact owned container and scratch removed.
No real external database or cross-platform production claim.

Strict ownership follow-up: operation deadline and poll buffer mutation remain inside the Session owner. Strict package and session consumer checks pass; five affected local session VM/native tests each (SCRAM negatives, parameterized query, startup/query deadline) pass. Previous actual PG16 proof remains separately scoped; no new service gate was run for this owner-only change.

## Explicit bounded binary extended query

`ExtendedBinaryQuery(sql, parameters)` declares exact built-in OIDs in Parse
and binary parameter/result format in Bind, with trusted SQL templates and
unnamed statement/portal. Constructors: `Int16Parameter` (OID 21),
`Int32Parameter` (23), `Int64Parameter` (20), `BoolParameter` (16),
`BinaryTextParameter` (25), `BytesParameter` (17) and
`BinaryNullParameter(oid)` for a supported explicit type. Range/UTF-8/NUL
validation precedes dispatch; 64 KiB SQL/value each, ≤128 parameters and 1 MiB
Bind body. Values never interpolate into SQL.

`ExecuteBinary(session, sql, parameters, maxColumns, maxRows, maxReplyBytes)`
requires the existing trusted loopback session with observed UTF8 client encoding.
Changes to client encoding are tracked; a non-UTF8/unknown session rejects
binary admission, and drift during a binary operation closes. Supports exact
signed int16/int32/int64, bool, UTF-8 text/varchar/char and arbitrary bytea
including NUL. Result `BinaryTable` exposes ordered metadata (OID, table OID,
attribute, width, name), `BinaryCell.Kind` and typed `Integer/Boolean/Text/Data`
fields; null, empty text and empty bytea differ. Pure
`DecodeBinaryDescription(bytes,maxColumns)` and
`DecodeBinaryRow(bytes,columns)` reject malformed/unsupported metadata, row
length or format. The original binary lane lacked decimal/float/date; the extension below adds these exact types. Timestamp and UUID are added in the later temporal extension; time/arrays/unknown OIDs are not silently converted. No statement cache, cursor, COPY or multiple results.

Caller bounds 1–128 columns, 1–4096 rows and 128 B–2 MiB total reply bytes
(including ignored notices and status messages) plus 4096 frame cap and one
session operation deadline. ParseComplete/BindComplete/Describe/rows/
CommandComplete/ReadyForQuery sequence is checked; no partial result on any
error. Valid ErrorResponse with exact five-character SQLSTATE followed by
valid ReadyForQuery is known, keeps the session synchronized and updates
transaction state; only SQLSTATE and fixed error, not raw server SQL or values,
are exposed. Anything malformed/unsupported/timed out after attempted dispatch
has `UnknownOutcome=true` and closes; local failures dispatch nothing. Never
automatically replay a write; use fresh explicitly authorized connection to
reconcile. Existing text lane and transaction helpers remain available.

```wang
const result = Pg.ExecuteBinary(session, "SELECT name,payload FROM players WHERE id=$1",
    [Pg.Int64Parameter(7)], 8, 4, 65536);
if (result.Ok && result.Rows.Len() == 1) {
    Io.Println(result.Rows.Get(0).Get(0).Text);
}
```

Actual fresh cached PostgreSQL 16.16 ARM64 Kiri (one CPU/256 MiB, random
localhost-only forwarding, synthetic SCRAM credentials and fresh nonces) passed
Mac VM and standalone native AOT: binary signed integer minima, both booleans,
UTF-8, raw bytea including NUL/non-UTF8, empty text/bytea versus NULL, exact OID
metadata, typed INSERT RETURNING, known SQLSTATE 23505/failed transaction and
rollback, committed typed row independently read, local invalid parameter,
unsupported OID, column/row/byte caps, a 1-second deadline interrupting a
3-second supported typed query, and explicit fresh reconnect. Three new focused
tests (pure encoders/decoders and 11 TCP peer modes) plus five affected session
tests pass VM/native; strict package and fixture ownership pass. Compiler
SHA-256 `a07d69617215e8ba6902e0a78f96b1e49d2690b4ef3b164448dd558963137a06`.
`integration/RunBinarySession.sh` removes only its disposable container and
build scratch; no live user database touched. No TLS, remote, WBC, Linux
native or production acceptance claim.

### Exact finite IEEE float, DATE and NUMERIC

`Float32Parameter(float32)` (OID 700) and `Float64Parameter(float64)`
(OID 701) preserve finite IEEE binary bits; `BinaryCell.Kind` is
`float32` or `float64` with typed `Float32Value`/`Float64Value`.
Signed zero and subnormal values are retained, no float64 narrowing in the
float32 constructor. NaN and ±Infinity are rejected in bind and result,
not silently converted or normalized. Server SQL operations may have their
own float semantics.

`DateDaysParameter(daysSince2000)` (OID 1082) is signed days from
2000-01-01, not Unix seconds or a timezone. `BinaryCell.Kind=date` and
`DateDaysSince2000` retain that exact count; bounds -2,451,545 through
2,145,031,948 inclusive match PostgreSQL 16 finite date range. Infinity and
out-of-range dates reject. No timestamp/timezone/calendar-string parser claim.
Reference: [PostgreSQL 16 date epoch and bounds](https://github.com/postgres/postgres/blob/REL_16_STABLE/src/include/datatype/timestamp.h).

`NumericParameter(value)` (OID 1700) encodes exact canonical finite decimal
ASCII into PostgreSQL base-10000 groups, preserving supplied scale; no
exponent/plus, leading integer zeros, negative zero or nonfinite values.
`DecodeBinaryNumeric(bytes)` checks exact header/weight/sign/digit count,
group bounds, no hidden discarded fractional precision, and emits decimal
text with the full display scale restored. Expanded integer digits plus
scale ≤1000; zero integer part does not consume precision. Up to 251 groups,
scale ≤1000. No implicit float conversion, rounding or unlimited expansion.
`BinaryCell.Kind=decimal`, `Text` and `NumericScale` retain the exact
value, including trailing fractional zeros; `BinaryColumn.TypeModifier`
retains raw original signed type modifier for server schema context. The
server target typmod/SQL operations may independently round. Reference:
[PostgreSQL 16 NUMERIC binary implementation](https://github.com/postgres/postgres/blob/REL_16_STABLE/src/backend/utils/adt/numeric.c).

These are additive to existing typed OID/NULL/bytea/int/bool/text APIs with
the same caller row/column/total-byte/deadline bounds, exact query state
sequence, known server SQLSTATE vs unknown post-dispatch close/no replay.
At that numeric-only stage, unsupported timestamp/time/UUID/other OIDs and nonfinite/oversized/malformed
typed result fail explicitly with no partial values.

Actual cached disposable PostgreSQL 16.16 ARM64 Kiri (one CPU/256 MiB,
dynamic localhost, synthetic SCRAM credentials and independent fresh
nonces) passed Mac VM/native AOT: float32/64 signed-zero and subnormal bits,
max finite float64, exact DATE min/max/day -1/epoch 0, exact NUMERIC(65,38),
scaled zero and sparse fraction, typed INSERT RETURNING, committed textual
server read, local nonfinite rejection. Actual server NaN/Infinity and DATE
infinity, 1001-digit NUMERIC expansion and scale >1000 explicitly fail closed.
Adjacent previous binary OID/transaction fixture also passed VM/native with
UUID as unsupported result type. Two new focused pure tests plus three
adjacent binary wire tests strict VM/native pass; strict package and both
integration consumers. Compiler SHA-256
`ae49dbda4c1059c1a64f41abc2c43f89a841f27a5cda39fa698b3b376abad0a9`.
`integration/RunNumericSession.sh` runs both fixtures in one exact disposable
container and removes only its own container/build scratch. No existing
database, TLS, remote, Linux/WBC or production platform acceptance claim.

## Owned transport seam for optional TLS adapter (preflight)

The root protocol/session owns one `SessionTransport` interface with exact
byte-window reads, whole-operation deadline writes and Close. Existing
`ConnectLocalTrust` and `ConnectLocalScram` still restrict plaintext to local
numeric loopback and have no TLS import. A trusted optional adapter constructs
one session only **after** its verified transport upgrade and invokes
`Session.AuthenticateScram`; startup/user/database and SCRAM are dispatched
through that owned transport, once, under the original absolute deadline.
The seam itself is not encryption or a user-facing trust guarantee; do not
supply an untrusted transport implementation. No automatic downgrade/replay.

Strict root preflight: new synthetic owned transport test (invalid SCRAM
pre-dispatch, unsupported auth after startup, malformed exact read,
no duplicate startup), existing five session tests and three binary query
tests all VM/native passed. Compiler SHA-256
`79251bf5f36cb1ff54f16182f518d38103c456a23763c7a124bf640db4c7e2b2`
for new/adjacent binary tests. Existing real PG16 proofs above are from
earlier source; this transport refactor's new actual database regression and
optional TLS gate are pending local resource availability. No new live
TLS or production claim.

Optional same-repo `tls` child now provides the mandatory exact PostgreSQL SSLRequest S-only, verified CA/name TLS1.3 then root SCRAM/typed operations. Actual disposable TLS-only PG16.16 local native Linux x64 typed commit and negative trust/auth/no-startup proof passed; exact cold public package gate passed. Root remains TLS-free. See tls/README.md.

## Exact finite timestamp and UUID binary values

`TimestampMicrosecondsParameter` (OID1114) binds a naive timestamp and
`TimestampWithTimeZoneMicrosecondsParameter` (OID1184) binds a UTC instant;
both carry signed int64 microseconds since PostgreSQL epoch 2000-01-01,
not Unix seconds. The finite PostgreSQL16 interval is
[-211813488000000000, 9223371331200000000); endpoints and sentinels are
checked before dispatch and on decode. Result Kind respectively
`timestamp_without_time_zone` and `timestamp_with_time_zone` exposes
`TimestampMicrosecondsSince2000`. No local timezone conversion, offset
storage, calendar-string parsing or infinity coercion.
`UuidParameter` (OID2950) accepts exactly canonical 8-4-4-4-12 hex text
(case-insensitive); `UuidBytesParameter` requires exactly 16 raw bytes,
snapshotted. UUID cells carry exact bytes and normalized lowercase Text;
no generation or version restrictions. Typed null remains separate for
all three OIDs; TIME, arrays and other unsupported types still reject.
[PostgreSQL16 timestamp bounds](https://github.com/postgres/postgres/blob/REL_16_STABLE/src/include/datatype/timestamp.h).

Actual cached disposable PG16.16 ARM64 Kiri (1CPU/256MiB, synthetic
loopback SCRAM) with Mac VM/native passed exact finite endpoints, value
9007199254740993, pre-epoch -1, both timestamp kinds, all-FF UUID,
three typed nulls, typed insert/return/commit, session timezone change,
pre-dispatch invalid argument/known UUID SQLSTATE and four actual server
infinities with unknown outcome/closed socket/no partial rows. Independent
psql verified timestamp, UTC timestamp, UUID and NULL in both committed
rows. Run `integration/RunTemporalSession.sh` using an exact compiler;
owned container and build scratch removed. Compiler SHA256
`b0f1664c7dc80e63d75d9bc056843f7ec85a7c25c75868f59c0381fcb2a8baed`.
Focused temporal2 and numeric2 tests VM/native, adjacent binary query3
VM/native; strict package and actual consumer. This is root plaintext
loopback scope; the earlier optional TLS gate has not been rerun for these
new types. No external/production server or whole-platform claim.

Optional same-repository [pool](pool/README.md) adds bounded single-owner
local SCRAM pooling (1–64 slots, opaque private generation lease token,
verified DISCARD ALL reset or hard-close). Current root stays unchanged.
Actual PG16.16 local VM/native and private-field checks verified, no TLS
pool/multi-thread/remote production guarantee.

Generated [API reference](docs/Api.md): checked signatures and explicitly scoped bilingual behavior.

## Explicit OS entropy

For current verified desktop Wang, generate the SCRAM nonce from an explicit fresh `Crypto.SecureRandomBytes(24)` Result, then `Crypto.HexEncode` on successful bytes (48 ASCII hex chars). The pool identity independently uses 32 fresh bytes/64 lowercase hex. Stop on entropy error before connecting; no automatic retry, no log or legacy Random/Uuid. See [core entropy contract](https://github.com/neko233-com/wang-mig/blob/777b493dca33bd14e4bc3f81f96747f24d2e8d26/docs/secure-random.md).

Optional verified native TLS PostgreSQL pool: [pool-tls](pool-tls/README.md), shared checked single-owner lease engine with [pool](pool/README.md), actual disposable TLS-only PG16.16 native Linux x64 gate. Root stays TLS-free.

Current [official bundled stock0 TLS pool](pool-tls/README.md), same shared pg_tls transport actual on Linux amd64 guest with cached private PostgreSQL16.16 TLS1.3, exact four-row cold lock unchanged, SSLRequest N/X no startup, wrong trust/auth/plaintext refusal, two-slot/reset/rollback/unknown close and independently one row/no residual. No external TLS archive or C toolchain; separate direct standalone script migrated but not rerun, previous archive receipts historical.

## Canonical source / 规范源码

Mac strict retirement compiler19f2689062bb CWANG=0: root ownership clean, 24/24 local synthetic VM actual, optional same-source child graphs ownership clean and pool 2/2 local admission/no replay; 125 compiler API entries regenerated. Use Pg, PgPool, PgTls, PgPoolTls canonical dependency keys and exact root entry `src/Lib.wang`. Historical native/live DB receipts retain their exact source/lock; no new live DB or native claim.
