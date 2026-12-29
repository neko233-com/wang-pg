# wang-pg

[English](README.md) | 简体中文

PostgreSQL 线协议编解码：startup/query/password 帧、SCRAM-SHA-256 客户端（已用 RFC 7677 向量验证）、简单查询文本结果解码（RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery）。支持下文所述有界扩展查询文本帧与仅 loopback trust 认证的会话，不支持 TLS。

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

Wang 1.0.9（macOS arm64）VM 和 Native 定向测试各 9/9 通过。该编解码测试现已补充下述一次性 PostgreSQL 会话验收。

## 本机开发会话

`ConnectLocalTrust(address, user, database, timeoutMilliseconds)` 仅支持明确
127.0.0.1:port 的本机地址及 AuthenticationOk；不发送密码，使用前检查
`Session.Connected` 和 `Session.Error`。

`ExecuteParameterized(session, sql, parameters)` 发送匿名扩展查询帧并读取
有界 ReadyForQuery 结果。通过 `TextParameter`、`NullParameter` 绑定数据，
不要拼接 SQL。`BeginTransaction`、`CommitTransaction` 和
`RollbackTransaction` 依据实际服务端状态管理事务；失败事务不可直接提交。
检查每次结果并在使用完毕后 `CloseSession`。

该实现是顺序本机开发客户端，不是生产远程驱动；单结果集、文本参数与结果，
不支持 TLS、SCRAM 登录、连接池及并发复用。底层 Net I/O 可能 trap，
timeoutMilliseconds 是每次 socket I/O 超时，并非总时限。

Wang 1.0.9（macOS arm64）：本机 VM/Native 定向测试各 11/11；
一次性 PostgreSQL 16 Alpine 容器（仅 loopback，256 MiB 内存、128 MiB tmpfs）
真实集成 VM/Native 各 2/2。包含中文、SQL 注入形态参数按普通数据保存、
NULL、回滚、提交、事务失败后的恢复。仅使用会话临时表。
复现需专用一次性 trust 数据库，生成 ignored `integration/SessionFixturePort.wang`
指定分配的端口，命令见英文 README；完成后删除该文件并停止容器。


2026-12-29：旧声明迁移到 `const`；当前 Mac arm64 编译器严格 VM/native 各 11/11。未重新验证真实服务。


2026-12-29：SCRAM codec 校验 nonce 扩展、重复字段和限定 PBKDF2 迭代次数；仅可打印 ASCII 密码，不支持 SASLprep；当前 Mac arm64 严格 VM/native 各 12/12。尚未包含真实 SCRAM 登录。


2026-12-29：ConnectLocalScram 仅支持 127.0.0.1 TCP 和 SCRAM-SHA-256，调用方提供每次独立且不可预测的 nonce；必须校验服务端签名，拒绝降级和错误密码。Mac arm64 严格 VM/native 各 14/14；隔离 PostgreSQL 16.16 Alpine 真实 VM/AOT 登录、错误密码、绑定参数、事务回滚和提交均通过。不代表远程生产认证、TLS、SASLprep 或其他平台验证。


2026-12-29：新增连接/握手和单次查询绝对传输截止时间，发送后故障 UnknownOutcome=true 并关闭连接，不重试、不声称服务端回滚；有效 ErrorResponse+ReadyForQuery 是已知失败。Mac arm64 严格 VM/native 各 16/16，独立 PostgreSQL16.16 真实 VM/AOT 验证事务、重复键错误及客户端超时。

严格所有权修正：操作时限及轮询缓冲修改置于 Session 所有者内。严格包及会话调用者检查通过，受影响本机会话 VM/Native 各 5 项通过（SCRAM 拒绝、参数查询、启动/查询时限）。此前真实 PG16 回执仍单独记录，本次仅所有权修改未重跑真实服务。
