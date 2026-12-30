# wang-pg-pool

PG 本机 SCRAM 可选单所有者有界连接池，根包无依赖变化。需支持
private 字段检查的 Wang 编译器。不可直接获得 Session/transport。
NewLocalScramPool 仅接受 127.0.0.1:port，容量1–64、单操作超时
1–60000ms、空闲0–600000ms（0不复用）；调用方独立为每个池提供
唯一 32 字节 CSPRNG 小写十六进制种子、每次 Acquire 新鲜 SCRAM nonce。
内部不生成 CSPRNG、重复种子不保证跨池隔离；密码仅私有内存字段，
Close 清引用但不保证内存清零。

Acquire 返回私有身份/索引/代际不可变 Lease，Pool.IsActive、
ReadyState、ExecuteBinary、Begin/Commit/Rollback、Release 仅接受
当前 token。无等待、无自动重试/重放、无多线程安全保证。只在连接
确定 idle/UTF8 且 DISCARD ALL 精确成功后复用；活跃/失败事务、
断开/未知结果、reset失败、空闲超期立即硬关闭。Sweep 或下一次
Acquire 清理超期；Close 关闭全部并使 token 失效。必须显式 Release
及 Close，无隐式健康重试或用户数据库权限安全保证。

真实独立 PG16.16 Kiri（1CPU/256MiB、随机本机端口、合成 SCRAM）
Mac VM/native 均实际双连接 PID 不同、满池拒绝、跨池/失效代际、
同 PID 的 DISCARD ALL 清除临时表与设置、活跃事务关闭回滚、
未知结果关闭且下一次明确新建、空闲超期、显式提交。独立 psql
确认每条 lane 一条已提交记录，最终0残留连接。纯 admission/代际
耗尽各1/1 VM/native，3个外部私有访问/构造/类型转换拒绝。无远程
TLS 池、吞吐、多线程或全平台生产结论；仅清理自有测试产物。

精确公共同仓根/子包6d079526be2438a5bb7c72bd40f890bd50db1381，
独立冷安装两行 v3 锁 SHA256
4274f7cc79761f857a4ae9992d02f7ef8ad205e308f8a64353efaf4f5707e4a4；
Git禁止后普通严格5/206/33，嵌套安装测试列表1、VM/native各1/1，
锁不变。pool/RunColdPool.sh，独立于真实数据库验收。

当前已验证桌面 Wang：显式 Crypto.SecureRandomBytes(32) 生成独立池标识、24字节新鲜 nonce，检查 Result 后 Crypto.HexEncode。熵失败不派发，不回退或隐藏重试。

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
