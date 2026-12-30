# wang-pg-pool-tls

可选的 PostgreSQL TLS1.3 SCRAM 单所有者连接池。与本地明文池共享同一套租约、状态复位、事务和资源上限逻辑，不暴露原始 Session、连接器或内部状态。

入口 `NewTlsScramPool` 返回 `PgPool.Pool`，明确传入 IPv4 地址、独立受信任名称、DER CA、用户名、库名、密码、独立随机32字节种子的十六进制、容量1–64、超时1–60000毫秒及空闲时间0–600000毫秒。每次 Acquire 显式使用新鲜 SCRAM nonce。CA 字节构造时独立复制；验证证书和名称前不发送 Startup/SCRAM。无明文降级、自动重放、自动重试；未知操作结果必须由业务主动核对，活跃或异常事务连接直接关闭。

已验证 Linux x64 native 静态程序和独立临时 PostgreSQL16.16 TLS1.3 服务，包含错误信任/密码、拒绝 SSLRequest、真实双连接租约、同连接 DISCARD ALL 清理、事务回滚和提交，以及独立 SQL 单行/无残留会话检查。不是云数据库、跨平台、并发连接池或生产性能证明。精确依赖及复现脚本见 [English README](README.md)。

当前官方内置 TLS 提供器显式 CWANG=0 Linux amd64 musl 实测通过，无用户 TLS/unwind archive、C 编译器/链接器或 SDK。精确同版本四行 v3 锁 `a012b257ca7ab7fc3b3a8db7c85727bd0c3ed90872beb60a165ffe5c0babcbb3` 不变，Git-only PATH/锁后禁止网络，严格8/258/41，静态 ELF ff578993。真实缓存 PG16.16 ARM64 私有 loopback + amd64 guest，SSLRequest N/X 无 startup、错误信任/密码、TLS1.3、双槽复位/事务回滚/未知关闭与独立单行零残留会话通过。直接 TLS 独立用例本次不重复实测；历史外部 archive 仅旧回执。

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
