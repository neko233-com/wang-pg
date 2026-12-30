# wang-pg

[English](README.md) | 简体中文

PostgreSQL 线协议编解码：startup/query/password 帧、SCRAM-SHA-256 客户端（已用 RFC 7677 向量验证）、简单查询文本结果解码（RowDescription/DataRow/CommandComplete/ErrorResponse/ReadyForQuery）。支持下文所述有界文本/二进制扩展查询帧与仅 loopback trust/SCRAM 认证的会话，不支持 TLS。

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

## 显式有界二进制扩展查询

`ExtendedBinaryQuery` 在 Parse 声明精确内置 OID，Bind 使用二进制
参数/结果格式；可信 SQL 模板不拼接值。支持 `Int16Parameter`(21)、
`Int32Parameter`(23)、`Int64Parameter`(20)、`BoolParameter`(16)、
`BinaryTextParameter`(25)、`BytesParameter`(17)、`BinaryNullParameter(oid)`。
SQL/单值 64 KiB、128 参数、Bind 1 MiB，执行前范围/UTF-8/NUL 校验。

`ExecuteBinary(session,sql,parameters,maxColumns,maxRows,maxReplyBytes)`
要求已观察服务端 UTF8 client encoding 的可信本地连接；编码变化被跟踪，
不符合则拒绝或关闭。结果元数据保留名称、OID、table OID、attribute、width；
`BinaryCell.Kind` 区分 signed int64、bool、UTF-8 text/varchar/char、
任意 bytea（含 NUL）、NULL、空文本/空 bytes。纯解码器
`DecodeBinaryDescription`、`DecodeBinaryRow` 拒绝畸形及不支持类型。
原始阶段未支持 decimal/float/date；下方为新增精确类型。后续 temporal 扩展增加 timestamp/UUID；time/arrays/未知 OID 不静默转换。

调用者上限 1–128 列、1–4096 行、128 B–2 MiB 回复总量（含 notice/status）、
4096 帧和每次操作截止时间；精确校验 Parse/Bind/Describe/Command/Ready
顺序。无部分结果；正确 SQLSTATE 与 ReadyForQuery 形成已知服务端错误，
不暴露服务器原始 SQL/参数内容并保留事务状态；尝试派发后畸形/超限/超时
或不支持类型则关闭且 `UnknownOutcome=true`，不重放。执行前错误
明确未派发。原文本方法和事务辅助仍可使用。不支持通用 SQL 类型、
COPY、cursor、多结果集、远程/TLS 或生产跨平台保证。

真实独立 PostgreSQL 16.16 ARM64 Kiri（1 CPU/256 MiB，动态本地端口，
临时 SCRAM 凭据及新 nonce）Mac VM/native AOT 均通过：signed 整数最小值、
双 boolean、UTF-8、raw bytea 含 NUL/非 UTF-8、空文本/空 bytea 与 NULL、
OID 元数据、INSERT RETURNING、SQLSTATE 23505 已知失败事务与回滚、
确认提交后读取、执行前非法参数、不支持 OID、列/行/字节上限及有界
1 秒截止时间中断 3 秒查询、显式新连接。新增 3 测试（含 11 个 TCP
场景）及相邻 5 会话测试 VM/native 通过；严格 ownership。仅清理
自己的临时容器与构建，未接触用户数据库。无 TLS/远程/WBC/Linux
原生生产结论。

### 精确有限 IEEE 浮点、DATE、NUMERIC

`Float32Parameter` (700)、`Float64Parameter` (701) 保留有限 IEEE
bits，结果 Kind 为 float32/float64 及 Float32Value/Float64Value；
负零/次正规值保留，NaN/±Infinity 执行前或返回时明确拒绝。
`DateDaysParameter(daysSince2000)` (1082) 为 2000-01-01 起有符号日数，
非 Unix 秒/时区；DateDaysSince2000 精确保留 -2451545 到 2145031948
有限 PostgreSQL16 date 范围，拒绝无穷及越界。参考
[PostgreSQL 16 date 定义](https://github.com/postgres/postgres/blob/REL_16_STABLE/src/include/datatype/timestamp.h)。

`NumericParameter(value)` (1700) 精确有限十进制文本编码 base-10000，
不经过浮点或舍入；拒绝指数、+、前导整数零、负零、特殊值。
`DecodeBinaryNumeric` 严格检查 header/weight/sign/digits/scale，
不截掉小数精度；整数位加 scale ≤1000，整数零不计，≤251 groups。
结果 Kind=decimal，Text/NumericScale 保留精确值和末尾小数零。
TypeModifier 保留服务端原始列 typmod；目标 schema 和服务端运算可能
自行舍入。参考 [PostgreSQL 16 NUMERIC](https://github.com/postgres/postgres/blob/REL_16_STABLE/src/backend/utils/adt/numeric.c)。
保持已有有界列/行/字节/截止时间、SQLSTATE/未知结果关闭、不自动重放；
本数值阶段 timestamp/time/UUID 等其他 OID 尚未支持。

真实独立 PostgreSQL16.16 ARM64 Kiri（1 CPU/256 MiB 动态本地端口）
Mac VM/native AOT 均通过：float32/64 负零/次正规 bits、最大有限
float64、DATE 最小/最大/-1/epoch、NUMERIC(65,38) 原文、小数末尾零、
稀疏小数、类型化 INSERT RETURNING、提交后文本读取、本地 nonfinite
拒绝。实际服务端 NaN/Infinity、DATE infinity、1001 位及 scale>1000
明确关闭。相邻既有二进制 OID/事务 fixture 同样 VM/native 通过，
新 2 及相邻 3 定向测试严格 VM/native，包和两个消费者 ownership。
`integration/RunNumericSession.sh` 一次性独立容器运行两个 fixture，
仅清理自己的容器及构建；无现有数据库、TLS、远程或生产跨平台结论。

## 可选 TLS 的 owned transport seam（预检）

根协议 Session 独立持有 `SessionTransport` 精确读写/截止时间/关闭
接口；原本机 trust/SCRAM 明文入口仍限 loopback，无 TLS import。
可信可选适配器必须在已认证 TLS upgrade 后才构造 Session，
调用 `AuthenticateScram`，startup/user/database/SCRAM 走同一
owned transport、原截止时间且只发一次。seam 本身不代表加密保证，
不可提供不可信伪造 transport；不降级/重放。

新增 synthetic transport 用例（非法 SCRAM 未派发、不支持认证、
错误读窗口、无重复 startup），相邻 5 会话及 3 二进制查询测试
严格 VM/native 通过。上文真实 PG16 是旧阶段证据，本次实际 DB
回归与 TLS 验收待本地资源空闲，未宣称新真实 TLS/生产完成。

可选同仓 tls 子包强制 PostgreSQL SSLRequest S、独立 CA/名称 TLS1.3 验证后才发送 Startup/SCRAM；实际 TLS 专用 PG16.16 临时实例原生 Linux x64 验证强类型提交、错误信任/密码且 N/X 不发送启动报文。公共同仓精确冷安装验收已通过，根包无 TLS 依赖，见 tls/README.md。

## 精确有限时间戳和 UUID 二进制值

TimestampMicrosecondsParameter (1114) 为无时区时间戳，
TimestampWithTimeZoneMicrosecondsParameter (1184) 为 UTC 瞬时，
均为 PostgreSQL epoch 2000-01-01 起有符号 int64 微秒，
有限范围 [-211813488000000000, 9223371331200000000)，编解码均检查。
Kind 分别 timestamp_without_time_zone / timestamp_with_time_zone，
TimestampMicrosecondsSince2000 原值；不自动转换本地时区、不存偏移量、
不解析日历字符串、不转换无穷。UuidParameter(2950) 仅接受标准
8-4-4-4-12 十六进制（大小写均可），UuidBytesParameter 精确16字节，
入参快照。结果 Kind=uuid、Data 精确原字节、Text 小写规范字符串，
不生成 UUID/不限制版本。三种 OID 均严格区分 typed null；TIME、
数组和其他未支持类型明确拒绝。

真实缓存 PG16.16 独立 Kiri ARM64（1CPU/256MiB、随机本机端口、
合成 SCRAM）Mac VM/native 均通过有限边界、>2^53、epoch -1、
两种时间戳、UUID/typed null、事务插入返回提交及时区更改；
非法参数未派发、UUID SQLSTATE 可继续、四种实际服务端无穷拒绝、
未知结果关闭且无部分行。独立 psql 确认两行精确时间戳/UTC/UUID/NULL。
integration/RunTemporalSession.sh 仅清理自有容器和编译临时目录。
新增2及相邻数值2、二进制查询3定向 VM/native，包和消费者 ownership。
当前根包本机明文证据，新增类型尚未复验可选 TLS、无远程/生产全平台结论。

可选同仓 [pool](pool/README-CN.md) 为本机 SCRAM 单所有者连接池
（1–64槽，私有代际 token，精确 DISCARD ALL 或硬关闭）。根包运行时
不变。实际 PG16.16 本机 VM/native 验证通过，无 TLS 池/多线程/远程
生产结论。

自动生成 [API 参考](docs/Api.md)：编译器签名及明确范围的双语行为说明。

## 显式操作系统安全随机数

当前已验证桌面 Wang：SCRAM nonce 显式调用 Crypto.SecureRandomBytes(24)，检查 Result 后 Crypto.HexEncode 得48位 ASCII hex；池身份另独立32字节/64位小写 hex。熵失败不连接；不重试、不记录、不使用旧 Random/Uuid。

可选 [TLS 连接池](pool-tls/README-CN.md) 与本地 pool 共用单所有者租约引擎；实际独立 TLS-only PG16.16 Linux x64 native 验证，根库无 TLS 依赖。

当前可选 [TLS 池](pool-tls/README.md) 官方内置提供器显式 CWANG=0 实际通过，四行同版本锁不变，Linux amd64 目标 guest 和 ARM64 PostgreSQL16.16 隔离实例，TLS1.3、错误信任/密码、SSLRequest 拒绝、双槽复位/回滚/未知关闭、独立单行/零残留。无外部 TLS archive 或用户 C 工具链，直接 TLS 独立用例本次不重复。

## Canonical source / 规范源码

Mac strict retirement compiler19f2689062bb CWANG=0: root ownership clean, 24/24 local synthetic VM actual, optional same-source child graphs ownership clean and pool 2/2 local admission/no replay; 125 compiler API entries regenerated. Use Pg, PgPool, PgTls, PgPoolTls canonical dependency keys and exact root entry `src/Lib.wang`. Historical native/live DB receipts retain their exact source/lock; no new live DB or native claim.
