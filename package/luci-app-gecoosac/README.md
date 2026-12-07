# luci-app-gecoosac（ZWRT 本地加固版）

- 上游：`lyin888/openwrt-gecoosac` 的 2.2 版；二进制来自
  `lyin888/gecoosac-core` 的 Release `V2.2.202510151606`，`PKG_HASH` 已固定。
- 选用：在 `make menuconfig` → **LuCI → Applications** 勾选
  `luci-app-gecoosac`；`gecoosac`（AC 二进制）由依赖自动带入。
- 默认 `enabled=0`：安装后需要在 LuCI「服务 → 集客AC控制器」里手动启用。
- 启用前请确认本机有固定地址 `6.7.8.9/24`（在 `br-lan` 上加 network alias），
  否则 AC 页面会提示、AP 可能发现不了；跨网段再配 DHCP option 43 或静态路由。
- 相对上游的加固：
  - `conffiles` 改为 `/etc/config/gecoosac`（上游误指向数据库目录）；
  - 新增 `root/lib/upgrade/keep.d/gecoosac`，让 sysupgrade 备份 `/etc/gecoosac/`；
  - 启动时自动修复/恢复数据库：`/etc/gecoosac/data.db` 缺失、CURRENT/MANIFEST
    损坏或从未写入过任何 key 时，依次从 `/etc/gecoosac/data.db.seed`（镜像内置的
    站点种子）和 `/etc/gecoosac/data.db.snapshot`（服务停止时自动快照）恢复；
    损坏的旧库会改名为 `data.db.corrupt-<时间戳>` 保留现场，不再被静默丢弃；
  - 服务停止时（`stop` / 重启 / sysupgrade 前的正常 stop）由 rc.common
    停掉进程后（`service_stopped`）再快照，避免把正在写的 LevelDB 拷成半截。
  - “清理上传目录”不再把可编辑的 `upload_dir` 拼进 `rm -rf`；
  - license 元数据改为 `Proprietary`（上游声明 AGPL-3.0 但没有 LICENSE 文件）。
  - `root/etc/gecoosac/tls/` 下的自签测试证书与私钥是 gecoosac 首次启动时
    生成的运行时材料，已加入 `.gitignore`，不入库；需要 HTTPS 时请在本机
    生成自己的证书并改 `crt_file`/`key_file`。
- 许可：上游没有源码、也没有 LICENSE 文件，二进制应按未授权闭源件处理；
  随公开镜像分发前请先取得集客的书面授权。详见
  `docs/ZWRT-gecoosac-可行性分析.md`。
