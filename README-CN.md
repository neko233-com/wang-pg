# wang-pg

[English](README.md) | 简体中文

PostgreSQL 线协议编解码：startup/query/password 帧、SCRAM-SHA-256 客户端（已用 RFC 7677 向量验证）、简单查询文本结果解码（RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery）。不支持 TLS，也不含 socket 客户端。支持下文所述有界扩展查询文本帧。

## 有界扩展查询编解码

`ExtendedQuery(sql, parameters)` 接受带 PostgreSQL 占位符（$1、$2 等）的 SQL 和
`List<QueryParameter>`。使用 `TextParameter(value)` / `NullParameter()`
构造参数。检查 `Ok` / `Error` 后按顺序使用 `Parse`、`Bind`、`Describe`、
`Execute`、`Sync` 十六进制帧；值不会拼进 SQL。采用匿名 statement 与 portal、
类型推断、文本参数和结果，不支持二进制参数、缓存、连接与 TLS。

`ParseSimpleQuery(hex)` 有界解析单结果流，校验帧长和字段数量，并要求合法
ReadyForQuery。新增平行于 `Rows` 的 `Nulls` 矩阵，区分空字符串和 SQL NULL。
仅接受小写十六进制；不支持的消息类型、多结果集和不合法数据会明确失败。
`Ok` 为 false 时不要使用部分结果。输入限制为 4 Mi 十六进制字符；Bind 数据体限制为 2 Mi。

Wang 1.0.9（macOS arm64）VM 和 Native 定向测试各 9/9 通过。现有真实服务测试
依赖端口 15432 的 PostgreSQL，本机未启动该服务，因此不宣称真实数据库或生产级验收。
