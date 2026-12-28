# wang-pg

English | [简体中文](README-CN.md)

PostgreSQL wire codec: startup/query/password frames, SCRAM-SHA-256 client (RFC 7677 vector verified), simple-query text result decoding (RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery). No TLS or socket client. Bounded extended-query text frame support is described below.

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
responses. Existing live integration requires PostgreSQL on port 15432; the
server was not running, so the live gate is not verified. No TLS or production
driver claim.
