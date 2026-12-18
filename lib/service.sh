# lib/service.sh — build-time module; assembled by scripts/build.py.
# Keep progress on stderr so callers can still capture paths and version strings.
core_fetch(){
 local url=$1 output=$2 seconds=$3 rc
 local -a options=(-q -fSL --connect-timeout 8 --max-time "$seconds" --speed-limit 1024 --speed-time 15 --proto '=https' --proto-redir '=https')
 if [[ -t 2 && $output == *.tar.gz ]];then options+=(--progress-bar);else options+=(-s);fi
 if curl "${options[@]}" "$url" -o "$output";then return 0;else rc=$?;fi
 case $rc in
  6|7|18|28|35|52|55|56|92)
   warn "$(L "下载中断或超时（curl ${rc}），改用 IPv4 重试一次……" "Transfer failed (curl $rc), retrying once over IPv4…")" >&2
   rm -f -- "$output" || return 1
   if curl "${options[@]}" -4 "$url" -o "$output";then return 0;else rc=$?;fi;;
 esac
 err "$(L "下载失败（curl ${rc}），请检查 GitHub API、发布文件下载网络和磁盘空间。" "Download failed (curl $rc). Check access to the GitHub API and release assets, and available disk space.")"
 return 1
}
download_binary() (
 local version=$1 target=$2 manifest=${3:-} arch tmp asset sum
 [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
 arch=$(rescue_engine arch "$(uname -m)" sing-box) || return 1
 if [[ -n ${SKYBYTE_ASSET_DIR:-} ]];then rescue_engine asset "$SKYBYTE_ASSET_DIR" sing-box "$version" "$(uname -m)" "$target";return $?;fi
 tmp=$(mktemp -d) || return 1
 trap 'rm -rf -- "$tmp"' EXIT
 asset="sing-box-$version-linux-$arch.tar.gz"
 if [[ -z $manifest ]];then
  say "正在查询官方发布信息 v${version}……" "Checking official release v${version}…" >&2
  manifest=$tmp/release.json
  core_fetch "https://api.github.com/repos/SagerNet/sing-box/releases/tags/v$version" "$manifest" 25 || return 1
 fi
 sum=$(python3 - "$manifest" "$asset" "$version" <<'PY'
import json,re,sys
with open(sys.argv[1]) as f: r=json.load(f)
if r.get('draft') is not False or r.get('prerelease') is not False or r.get('tag_name')!='v'+sys.argv[3]:
 raise SystemExit('Invalid stable release metadata / 官方稳定版信息无效')
assets=[a for a in r.get('assets',[]) if a.get('name')==sys.argv[2]]
if len(assets)!=1:raise SystemExit('Missing or ambiguous release asset / 未找到唯一匹配的官方安装包')
digest=assets[0].get('digest') or ''
if not re.fullmatch('sha256:[a-fA-F0-9]{64}',digest):raise SystemExit('Invalid SHA256 / 官方 SHA-256 摘要无效')
print(digest.split(':',1)[1])
PY
 ) || return 1
 say "正在下载 ${asset}（连续 15 秒低于 1 KiB/s 将超时，单次最多 180 秒）……" "Downloading $asset (timeout below 1 KiB/s for 15s, up to 180s per attempt)…" >&2
 core_fetch "https://github.com/SagerNet/sing-box/releases/download/v$version/$asset" "$tmp/$asset" 180 || return 1
 say '正在校验 SHA-256 并解压内核……' 'Verifying SHA-256 and extracting core…' >&2
 printf '%s  %s\n' "$sum" "$tmp/$asset" | sha256sum -c - >/dev/null || { err "$(L '内核 SHA-256 校验失败，已拒绝安装。' 'Core SHA-256 verification failed. Installation refused.')";return 1; }
 tar -xzf "$tmp/$asset" -C "$tmp" "sing-box-$version-linux-$arch/sing-box" || return 1
 command install -m 755 "$tmp/sing-box-$version-linux-$arch/sing-box" "$target"
)
setup_service(){ cat >"$SYSTEMD_DIR/sing-box.service" <<EOF
[Unit]
Description=sing-box (managed by singbox-v2)
After=network-online.target
Wants=network-online.target
[Service]
ExecStart=$BIN run -c $CONF
Restart=on-failure
RestartSec=3
LimitNOFILE=1048576
UMask=0077
NoNewPrivileges=true
PrivateTmp=true
ProtectSystem=full
ProtectHome=read-only
CapabilityBoundingSet=CAP_NET_BIND_SERVICE
[Install]
WantedBy=multi-user.target
EOF
 systemctl daemon-reload; }
# Installation requires a clean deployment; configuration generation is separately testable.
latest(){
 curl -q -fsSL --connect-timeout 10 --proto '=https' --proto-redir '=https' --max-time 25 https://api.github.com/repos/SagerNet/sing-box/releases/latest | python3 -c '
import json,re,sys
d=json.load(sys.stdin)
tag=d.get("tag_name", "")
if d.get("prerelease") is not False or d.get("draft") is not False or not isinstance(tag,str) or not re.fullmatch(r"v[0-9]+\.[0-9]+\.[0-9]+",tag):
 raise SystemExit("Invalid stable release metadata / 官方稳定版信息无效")
if sys.argv[1]:
 with open(sys.argv[1],"w") as f:json.dump(d,f)
print(tag[1:])' "${1:-}"
}
download_install_core(){
 local version
 if [[ -n ${SKYBYTE_ASSET_DIR:-} ]];then
  version=$CORE_RECOMMENDED
  say "离线安装：使用安装包版本 ${version}，无法查询在线最新版本。" "Offline install: using package version $version; online latest is not queried."
 else
  say '正在查询 sing-box 官方最新稳定版……' 'Resolving the latest official stable sing-box release…'
  version=$(latest) || { err "$(L '无法获取官方最新稳定版，停止安装；请检查 GitHub 网络后重试，不会回退旧版。' 'Cannot resolve the latest official stable release. Installation stopped; check GitHub access and retry. No older fallback is used.')";return 1; }
 fi
 [[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { err 'Invalid core version / 内核版本号无效';return 1; }
 say "安装 sing-box 内核：$version" "Installing sing-box core: $version"
 download_binary "$version" "$1"
}
update(){
 check_owned || return 1
 local new current
 current=$("$BIN" version | awk 'NR==1{print $3}'); new=$(latest) || return 1
 printf '%s -> %s\n' "$current" "$new"
 [[ $current != "$new" ]] || return 0
 confirm "$(L '更新会短暂中断连接，继续？' 'Update briefly interrupts connections. Continue?')" || return 0
 apply_update "$new"
}
# Capture the services to restart only once, before changing the binary.
# A failed restart must not exclude that unit from recovery.
core_restart_group(){
 local unit failed=false
 for unit in "${core_units[@]}";do
  say "正在处理服务 ${unit}……" "Processing service ${unit}…"
  if [[ $unit == sing-box.service ]];then
   if [[ $origin == scheduled ]];then
    if ! systemctl restart sing-box.service || ! service_healthy;then failed=true;fi
   elif ! admin_restart;then failed=true;fi
  elif ! systemctl restart "$unit" || ! systemctl is-active --quiet "$unit";then
   failed=true
  fi
  if [[ $failed == true ]];then
   err "$(L '服务未恢复：' 'Service did not recover: ')$unit"
   if [[ $1 != rollback ]];then return 1;fi
   failed=false
   rc_recovery=1
  fi
 done
}
core_update_finish(){
 local rc=$? rc_recovery=0
 trap - EXIT
 if [[ $switched == true && $complete != true ]];then
  if mv -f -- "$stage/previous" "$BIN";then
   core_restart_group rollback || rc_recovery=1
  else rc_recovery=1;fi
  if [[ $rc_recovery == 0 ]];then
   err "$(L '更新失败，已恢复原内核和服务。' 'Update failed. Previous binary and services restored.')"
  else
   err "$(L '回滚不完整，请立即检查服务。备份：' 'Rollback incomplete. Check services now. Backup: ')$snap"
  fi
  rc=1
 fi
 rm -rf -- "$stage"
 return "$rc"
}
core_config_check(){
 local rc
 if timeout -k 5 30 "$1" check -c "$2" </dev/null;then return 0;else rc=$?;fi
 err "$(L "配置检查失败或超时（${rc}）：${2}，保留原内核。" "Config check failed or timed out ($rc): $2. Previous core retained.")"
 return 1
}
apply_update() (
 local new=$1 origin=${2:-manual} snap='' stage candidate reported unit switched=false complete=false
 local -a core_units=()
 check_owned || return 1
 [[ -f $BIN && ! -L $BASE/core-version.json ]] || return 1
 stage=$(mktemp -d "${BIN%/*}/.skybyte-core.XXXXXX") || return 1
 trap core_update_finish EXIT
 trap 'exit 130' INT
 trap 'exit 143' TERM
 trap 'exit 129' HUP
 candidate=$stage/candidate
 say "正在准备 sing-box ${new}，暂不切换内核……" "Preparing sing-box $new before switching…"
 download_binary "$new" "$candidate" "${3:-}" || { err "$(L '未能获取内核，原内核和配置未更改。' 'Could not obtain core. Existing binary and configuration unchanged.')";return 1; }
 say '正在检查候选内核和托管配置……' 'Checking candidate core and managed configurations…'
 if [[ $origin == scheduled ]];then
  reported=$(timeout -k 5 15 "$candidate" version | awk 'NR==1{print $3}') || return 1
  [[ $reported == "$new" ]] || { err 'Candidate version mismatch / 候选版本不符';return 1; }
 fi
 if [[ -f $BASE/warp-gateway.json ]];then core_config_check "$candidate" "$BASE/warp-gateway.json" || return 1;fi
 core_config_check "$candidate" "$CONF" || return 1
 if [[ -f $BASE/argo-server.json ]];then core_config_check "$candidate" "$BASE/argo-server.json" || return 1;fi
 if [[ -f $BASE/users.json ]];then users_guard && users_engine validate "$candidate" || return 1;fi
 say '正在备份当前内核和配置……' 'Backing up the current core and configuration…'
 snap=$(backup) || return 1
 # Keep both sides of the rename on the binary's filesystem.
 command install -m 755 "$snap/sing-box.bin" "$stage/previous" || return 1
 cmp -s "$BIN" "$stage/previous" || return 1
 if [[ $origin == scheduled ]];then
  scheduled_core_owned || return 1
  systemctl is-active --quiet sing-box.service || return 1
 fi
 if [[ -f $BASE/warp-gateway.json ]] && systemctl is-active --quiet skybyte-warp-gateway.service;then
  core_units+=(skybyte-warp-gateway.service)
 fi
 core_units+=(sing-box.service)
 for unit in skybyte-argo-node.service skybyte-argo-tunnel.service skybyte-users.service;do
  if [[ -f $SYSTEMD_DIR/$unit ]] && systemctl is-active --quiet "$unit";then core_units+=("$unit");fi
 done
 chmod 755 "$candidate" || return 1
 say "正在切换至 $new 并重启服务，连接可能短暂中断……" "Switching to $new and restarting services. Connections may briefly drop…"
 switched=true
 mv -f -- "$candidate" "$BIN" || return 1
 core_restart_group apply || return 1
 python3 - "$BASE/core-version.json" "$new" "$CORE_RECOMMENDED" <<'PY_CORE_VERSION' || return 1
import json,os,pathlib,sys,tempfile,time
p=pathlib.Path(sys.argv[1])
if p.is_symlink():raise SystemExit('Version metadata symlink')
fd,tmp=tempfile.mkstemp(dir=p.parent)
try:
 with os.fdopen(fd,'w') as f:json.dump({'owner':'SKYBYTE core version v1','version':sys.argv[2],'tested':sys.argv[3],'updated_at':int(time.time())},f)
 os.replace(tmp,p)
finally:
 if os.path.exists(tmp):os.unlink(tmp)
PY_CORE_VERSION
 complete=true
 if [[ $origin == manual ]];then rm -f -- "$BASE/skybyte-core-update.status" || :;fi
 ok "$(L '更新完成，请检查客户端连接' 'Updated; verify client connectivity')"
)
service_healthy(){ sleep 2; systemctl is-active --quiet sing-box; }
retire_auto_update(){
 local unit timer saved
 unit=$SYSTEMD_DIR/singbox-v2-update.service;timer=$SYSTEMD_DIR/singbox-v2-update.timer
 [[ -e $unit || -e $timer || -L $unit || -L $timer ]] || return 0
 if [[ -L $unit || -L $timer ]] || { [[ -f $unit ]] && { ! grep -Fxq 'Description=sing-box v2 weekly update' "$unit" || ! grep -Fxq "ExecStart=/bin/bash $MANAGER_BIN --auto-update" "$unit"; }; } || { [[ -f $timer ]] && ! grep -Fxq 'Description=sing-box v2 weekly update timer' "$timer"; }; then
  warn "$(L '旧更新服务归属异常，保留不修改' 'Legacy update unit ownership mismatch; retained')"; return 0
 fi
 mkdir -p "$BASE/manager-backups"
 saved=$(mktemp -d "$BASE/manager-backups/legacy-auto.XXXXXX") || return 1
 [[ ! -f $unit ]] || cp "$unit" "$saved/" || return 1
 [[ ! -f $timer ]] || cp "$timer" "$saved/" || return 1
 [[ ! -f $timer ]] || systemctl disable --now singbox-v2-update.timer || return 1
 [[ ! -f $unit ]] || systemctl stop singbox-v2-update.service || return 1
 rm -f "$unit" "$timer";systemctl daemon-reload || return 1
 say "已停用旧每周更新，服务文件备份：$saved" "Legacy weekly updater retired; unit backups: $saved"
}
update_auto(){ warn "$(L '旧定时任务已停用。新任务请从 f → 10 设置。' 'Legacy task disabled. Configure the new schedule in f → 10.')"; }
status(){
 systemctl --no-pager status sing-box 2>&1 | head -25 || :
 local protocol port
 if [[ -f $CONF ]];then
  for protocol in vless hysteria2;do
   if port=$(protocol_port "$protocol" 2>/dev/null);then
    printf '%s: %s\n' "$protocol" "$port"
    if [[ $protocol == vless ]];then ss -ltn "( sport = :$port )";else ss -lun "( sport = :$port )";fi
   fi
  done
 fi
 echo 'UFW:';firewall_audit;echo 'Hop:'
 if [[ -f $META && $(state hop_backend) == iptables ]];then iptables -w 5 -t nat -S SKYBYTE_HY2_HOP 2>/dev/null || :;else nft list table ip singbox_v2_hop 2>/dev/null || :;fi
}
configuration_check(){
 check_owned || return 1
 if [[ ! -x $BIN ]];then
  err "$(L '[未检查] sing-box 核心不存在或不可执行' '[Not checked] sing-box binary is missing or not executable')"
  return 1
 fi
 say '===== sing-box 配置检查 =====' '===== sing-box configuration check ====='
 printf '%s: %s\n' "$(L '配置文件' 'Configuration file')" "$CONF"
 if "$BIN" check -c "$CONF";then
  say '[通过] 配置检查通过' '[PASS] Configuration check passed'
  say '检查范围：配置有效性，不代表服务已运行或公网已连通。' 'Scope: configuration validity; service status and public connectivity are not tested.'
 else
  err "$(L '[失败] 配置检查未通过，请查看上方核心报错' '[FAIL] Configuration check failed; see the core error above')"
  return 1
 fi
}
service_manager(){
 local x
 # --menu renders only; a numeric argument executes one selected operation.
 if [[ $# == 0 || $1 == --menu ]]; then
 prompt_options '1. 状态
2. 启动
3. 重启
4. 停止
5. 开机自启
6. 配置检查
0. 返回' '1. Status
2. Start
3. Restart
4. Stop
5. Enable at boot
6. Config check
0. Back'
 [[ ${1:-} != --menu ]] || return 0
 prompt_read '> ' x || return
 else
  x=$1
 fi
 case "$x" in
  1) report_output status ;;
  2|3|4|5)
   check_owned || return 1
   case "$x" in
    2) confirm "$(L '启动 sing-box？' 'Start sing-box?')" || return 0
       systemctl start sing-box ;;
    3) confirm "$(L '重启 sing-box？' 'Restart sing-box?')" || return 0
       "$BIN" check -c "$CONF" || return 1
       systemctl restart sing-box ;;
    4) warn "$(L '管理员直连节点将断开连接；Argo 和受限用户请单独管理' 'Admin direct nodes will disconnect; manage Argo and quota users separately')"
       confirm "$(L '停止 sing-box？' 'Stop sing-box?')" || return 0
       systemctl stop sing-box ;;
    5) confirm "$(L '设置开机自启？' 'Enable sing-box at boot?')" || return 0
       systemctl enable sing-box ;;
   esac ;;
  6) report_output configuration_check ;;
  0) return 0 ;;
  *) err "$(L '无效选择' 'Invalid choice')"; return 1 ;;
 esac
}
