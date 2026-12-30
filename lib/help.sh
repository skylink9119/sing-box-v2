usage_help(){
 printf '%s' "$YELLOW"
 if [[ ${LANGUAGE_CHOICE:-zh_CN} == en_US ]];then cat <<'HELP_EN'
SKYBYTE Manager — quick guide
GRUB (BIOS): --grub-check is read-only. Use d → 15 or --grub-repair for guided repair.
XHTTP: a → 3 starts guided deployment; a → 6 selects manual parameters; b → 11 manages nodes. Xray is downloaded only when needed; sing-box and Xray use separate services/configs. Parameters: b → 7.
1. Install: a1 Reality, a2 HY2, a3 XHTTP, a4 both, a5 IPv6 Reality. Review the plan, y installs, e edits. For custom parameters use a → 6. Please allow actual TCP/UDP ports in provider firewall.
2. Node ports: b → 8 (Reality/HY2 or XHTTP; Enter keeps current values). Port checks: b → 12. Other node edits: main b → 9. Change admin ports/address/SNI or add/remove a protocol without resetting credentials. TCP-only port edits retain HY2 hopping; changing HY2 ports disables hopping. Re-enable it for the current listener.
3. Client import: main b → 1 or 4. Use Shadowrocket native links/QR, v2rayN, full Mihomo YAML or sing-box JSON. Self-signed HY2 needs explicit public-certificate trust; never share private keys.
4. Local subscription: b → 2 exports client files without enabling HTTPS. Keep them private.
5. HTTPS subscriptions: obtain a trusted certificate through main f → 6, then main b → 6. Use option 6 there to issue, rotate or revoke the main node token. Configure provider TCP access. Tokens grant access to credentials: keep links private. Revocation does not rotate node passwords.
6. Certificates: main f → 6 issues isolated ACME/Certbot certificates using HTTP-01 or Cloudflare DNS-01; auto-renew is opt-in. HTTP requires public TCP80. DNS tokens remain private. Existing websites/certificates are preserved.
7. WARP/media: main d → 9 → 8. WARP defaults to selected media/AI domains. It cannot guarantee location or unlocking. Anonymous tests do not verify playback. WARP menu 6 maintains catalogs; applying them is a separate confirmation.
8. Backup: main f → 2 creates a backup; 3 restores it; 7 lists/preflights/encrypts/imports or explicitly prunes old backups. Backups contain keys. Restore keeps current subscription tokens.
9. Versions: main f → 1 selects this release's tested core, latest stable or a specific version/downgrade. Every managed config must validate; f → 9 schedules manager notifications. f → 10 schedules sing-box upgrades. Both start off.
10. Resources: main d → 7 shows processes, RAM, cgroup limits and load.
11. Residential landing / VPS relay: main d → 10, then 7 to paste an HTTP, HTTPS or SOCKS5 proxy, or 6 for help. Import one Reality/Vision or HY2 landing URI/JSON. Clients connect to this VPS and destinations see the landing exit. Self-signed HY2 requires trusted public certificate material. Relay and WARP are alternative routing policies; failed relay traffic has no automatic direct fallback. Measure both links before judging speed.
12. HAProxy TCP passthrough: main d → 11, then 12 for help, 13 for the passthrough Reality + Vision QR or 14 for the local primary QR. For v2rayN, copy the link from 15 (passthrough) or 16 (local) and press Ctrl+V to import. A may run only the TCP forwarder; B runs the authenticated Reality/Trojan node. On the phone, keep B's credentials/SNI/TLS trust and change only the address/port to A. HY2/raw UDP are unsupported. This menu has separate backup/restore/uninstall controls; full sing-box backups include a haproxy subdirectory for separate restoration.
13. Reality target checks: main d → 12. Check configured targets or a custom hostname/port/SNI; verify DNS, TCP, TLS 1.3, certificate and HTTP/2. Read-only, with bounded network timeouts; this does not test client-to-VPS connectivity.
14. Node parameters: main b → 7 shows UUID/public key/short ID/SNI. Important data is stored on this VPS: keep it private and install/enable a firewall through d → 2 after allowing SSH and node ports.
15. Installation checks run automatically; there is no separate preflight menu. New installs and Reality additions run preflight checks; local binds do not prove public inbound access. Use the version-pinned install command in the release README.
CLI: --help, --self-check, --check-port HOST PORT. Maintenance flags are used by owned systemd services.
HELP_EN
 else cat <<'HELP_ZH'
SKYBYTE Manager — 快速使用说明
GRUB（BIOS）：--grub-check 只读检查，d → 15 或 --grub-repair 交互修复。
XHTTP：a → 3 自动部署；a → 6 手动安装；b → 11 管理节点。按需下载 Xray，双内核配置和服务独立；b → 7 查看保密参数。
1. 安装：a1 Reality、a2 HY2、a3 XHTTP、a4 双协议、a5 IPv6 Reality。查看计划后按 y 安装、e 编辑、回车取消。自定义参数选 a → 6。云安全组需放行实际 TCP/UDP 端口。
2. 修改节点端口：b → 8（可选 Reality/HY2 或 XHTTP，回车保留当前端口）；端口检测：b → 12；其它节点修改：主菜单b → 9，可改管理员端口、地址、SNI或增删协议，保留凭据。仅改 TCP 端口保留 HY2 跳跃；更改 HY2 端口后请重新开启跳跃。
3. 导入客户端：主菜单b → 1或4，提供小火箭专用链接/二维码、v2rayN、完整 Mihomo YAML与sing-box JSON。自签名 HY2 须信任公开证书；不要分享私钥。
4. 本地订阅：b → 2 导出客户端文件，不开启 HTTPS 服务。请妥善保管。
5. 在线订阅：主菜单f → 6获取可信证书，再通过主菜单b → 6配置HTTPS服务。在该菜单选 6 签发、重置或撤销主节点链接。云安全组需允许订阅 TCP 端口。Token可获取节点凭据，链接请保密；撤销订阅不等于更换节点密码。
6. 证书：主菜单f → 6，用隔离的 ACME/Certbot 目录通过 HTTP-01 或 Cloudflare DNS-01申请，自动续签需手动开启。HTTP须公网 TCP80可达，DNS Token私密保存，不停止已有网站、不覆盖外部证书。
7. WARP/流媒体：主菜单d → 9 → 8。WARP默认仅所选流媒体和AI域名，不能保证国家或解锁；匿名检测不验证播放。WARP菜单6维护规则列表，应用新列表需单独确认。
8. 备份：主菜单f → 2新建、3恢复、7列表/预检/加密导出/导入/确认清理旧备份。备份含私钥。恢复保留当前订阅Token。
9. 版本：主菜单f → 1选脚本已验证版本（可能降级）、最新稳定版或指定版本/降级，须检查全部托管配置。f → 9 定时检查管理脚本，f → 10 定时更新 sing-box 内核，默认均关闭。
10. 资源：主菜单 d → 7 查看进程、内存、cgroup 限制与负载。
11. 住宅落地 / VPS 中转：主菜单d → 10，选 7 粘贴 HTTP / HTTPS / SOCKS5 代理，选 6 查看说明。也可选 1 导入一个 Reality/Vision 或 HY2 落地链接/JSON。客户端连接本 VPS，网站看到落地出口。自签名 HY2 须提供可信公开证书；中转与 WARP 分流择一启用，中转失败不自动直连。速度需按两段链路实测。
12. HAProxy TCP 透传：主菜单d → 11，选 12 查看说明，13 生成小火箭透传二维码，14 查看本机主节点二维码和出站状态。v2rayN 选 15 生成透传链接，选 16 查看本机链接，复制后按 Ctrl+V 导入。A 可只运行 TCP 转发，B 运行带认证的 Reality/Trojan 节点；手机保留 B 的认证、SNI及TLS验证，仅改连接地址和端口为 A。不支持 HY2/原生UDP。本菜单可单独备份、恢复与卸载，完整 sing-box 备份中的 haproxy 子目录需单独恢复。
13. Reality 握手检测：主菜单 d → 12。检测当前目标或自定义域名/端口/SNI；检查 DNS、TCP、TLS 1.3、证书和 HTTP/2。只读且有网络超时，不代表客户端到 VPS 已连通。
14. 节点参数：主菜单 b → 7 查看 UUID、公钥、Short ID 和 SNI。重要数据保存在本 VPS，请做好保密；务必通过 d → 2 安装并启用防火墙，先放行 SSH 和实际节点端口。
15. 新装及追加 Reality 会自动检查，独立的安装前检测菜单已移除。端口可绑定不等于公网入站连通；请从发布版 README 复制带版本和校验值的命令。
命令行：--help、--self-check。维护参数供本工具的 systemd 服务使用。
HELP_ZH
 fi
 printf '%s' "$RESET"
}
