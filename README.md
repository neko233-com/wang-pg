# wang-pg

English | [简体中文](README-CN.md)

PostgreSQL wire codec: startup/query/password frames, SCRAM-SHA-256 client (RFC 7677 vector verified), simple-query text result decoding (RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery). Bounded extended-query frames and a loopback-only trust-authentication session are described below. No TLS.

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
