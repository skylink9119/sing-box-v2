# Manager updates affect script copies, never node credentials or configurations.
manager_latest(){
 local target=$1
 curl -q -fsSL --proto '=https' --proto-redir '=https' --retry 2 --connect-timeout 10 --max-time 30 https://api.github.com/repos/skylink9119/sing-box-v2/releases/latest -o "$target" || return 1
 python3 - "$target" <<'PY'
import json,re,sys
r=json.load(open(sys.argv[1]));tag=r['tag_name']
if r.get('draft') is not False or r.get('prerelease') is not False or not re.fullmatch(r'v[0-9]+\.[0-9]+\.[0-9]+',tag):
 raise SystemExit('Invalid stable manager release')
a=next(a for a in r['assets'] if a['name']=='singbox-v2.sh')
if not re.fullmatch(r'sha256:[a-fA-F0-9]{64}',a.get('digest','')):raise SystemExit('Invalid manager digest')
print(tag[1:])
PY
}
manager_publish(){
 local source=$1 path=$2 stage
 mkdir -p "$(dirname "$path")" || return 1
 stage=$(mktemp "$path.stage.XXXXXX") || return 1
 if ! command install -m 700 "$source" "$stage" || ! mv -f -- "$stage" "$path";then
  rm -f -- "$stage";return 1
 fi
}
manager_resume(){
 local unit rc=0
 for unit in ${paused[@]+"${paused[@]}"};do
  if ! systemctl start "$unit" || ! systemctl is-active --quiet "$unit";then
   err "$(L '服务未恢复：' 'Service not restored: ')$unit"
   rc=1
  fi
 done
 return "$rc"
}
manager_rollback(){
 local rc=$? unit path failed=false
 [[ $committed != true ]] || return "$rc"
 trap - EXIT
 if [[ $published == true ]];then
  for unit in ${paused[@]+"${paused[@]}"};do
   systemctl stop "$unit" || { err "stop: $unit";failed=true; }
  done
  for path in "${targets[@]}";do
   if [[ -f $snapshot/${path##*/} ]];then
    manager_publish "$snapshot/${path##*/}" "$path" || { err "restore: $path";failed=true; }
   else rm -f -- "$path" || failed=true;fi
  done
 fi
 manager_resume || failed=true
 if [[ $failed == true ]];then
  err "$(L '管理脚本更新失败，回滚不完整。请检查上述服务及备份：' 'Update failed, rollback incomplete. Check the listed services and backup: ')$snapshot"
 else
  err "$(L '更新失败，已恢复旧脚本和先前运行的服务。备份：' 'Update failed. Original scripts and active services restored. Backup: ')$snapshot"
 fi
 return 1
}
manager_update_apply() (
 local candidate=$1 version=$2 snapshot=$3 path unit item committed=false published=false
 local -a targets=("$MANAGER_LIB") paused=()
 for path in "$MANAGER_LIB" "$MANAGER_BIN";do
  [[ ! -L $path ]] || { err "$(L '管理脚本是符号链接，拒绝覆盖' 'Refusing manager symlink')";return 1; }
  if [[ -e $path ]];then
   if [[ ! -f $path ]] || ! grep -q '^# SKYBYTE Manager V2.1 community manager;' "$path";then
    err "$(L '管理脚本归属异常' 'Manager ownership mismatch')";return 1
   fi
   if [[ $path != "$MANAGER_LIB" ]];then targets+=("$path");fi
  fi
 done
 bash -n "$candidate" && [[ $(bash "$candidate" --self-check) == "$version" ]] || return 1
 users_guard && argo_guard && online_guard || return 1
 mkdir -m 700 "$snapshot" || return 1
 for path in "${targets[@]}";do
  if [[ -f $path ]];then cp -p "$path" "$snapshot/${path##*/}" || return 1;fi
 done
 trap manager_rollback EXIT
 trap 'exit 130' INT
 trap 'exit 143' TERM
 trap 'exit 129' HUP
 for item in users.json:skybyte-users.service argo-state.json:skybyte-argo-tunnel.service subscriptions.json:skybyte-subscriptions.service;do
  unit=${item#*:}
  if [[ -f $BASE/${item%:*} ]] && systemctl is-active --quiet "$unit";then
   paused+=("$unit")
   printf '%s\n' "$unit" >> "$snapshot/active-services" || return 1
   systemctl stop "$unit" || return 1
  fi
 done
 published=true
 for path in "${targets[@]}";do manager_publish "$candidate" "$path" || return 1;done
 manager_resume || return 1
 committed=true
 trap - EXIT
 ok "$(L '管理脚本更新完成：' 'Manager updated: ')v$version"
 say "脚本备份：$snapshot" "Script backup: $snapshot"
 if ! manager_history complete "$snapshot";then warn "$(L '备份保留，未自动清理历史版本' 'Backup retained. History cleanup skipped.')";fi
)
manager_history(){
 python3 - "$BASE/manager-backups" "$MANAGER_VERSION" "${MANAGER_LIB##*/}" "${MANAGER_BIN##*/}" "$@" <<'PY_HISTORY'
# @include manager_history.py
PY_HISTORY
}
manager_update(){
 local tmp version digest snapshot rc
 require_cmd curl && require_cmd python3 || return 1
 tmp=$(mktemp -d "$BASE/manager-update.XXXXXX") || return 1
 version=$(manager_latest "$tmp/release.json") || { rm -rf "$tmp"; return 1; }
 say "管理脚本：v$MANAGER_VERSION → v$version" "Manager: v$MANAGER_VERSION → v$version"
 if [[ $MANAGER_VERSION == "$version" ]]; then rm -rf "$tmp"; ok "$(L '已是最新发布版' 'Already on the latest release')"; return 0; fi
 if ! python3 - "$MANAGER_VERSION" "$version" <<'PY'
import sys
sys.exit(0 if tuple(map(int,sys.argv[2].split('.')))>tuple(map(int,sys.argv[1].split('.'))) else 1)
PY
 then rm -rf "$tmp"; warn "$(L '当前版本更新，不自动降级' 'Current version is newer; refusing downgrade')"; return 0; fi
 confirm "$(L '更新管理脚本？正在运行的用户配额、Argo 隧道和 HTTPS 订阅服务会短暂重启。' 'Update manager? Active quota, Argo tunnel and HTTPS subscription services will briefly restart.')" || { rm -rf "$tmp"; return 0; }
 digest=$(python3 - "$tmp/release.json" <<'PY'
import json,sys
print(next(a['digest'][7:] for a in json.load(open(sys.argv[1]))['assets'] if a['name']=='singbox-v2.sh'))
PY
 ) || { rm -rf "$tmp"; return 1; }
 if ! curl -q -fsSL --connect-timeout 10 --proto '=https' --proto-redir '=https' --retry 2 --max-time 120 "https://github.com/skylink9119/sing-box-v2/releases/download/v$version/singbox-v2.sh" -o "$tmp/candidate" ||
    ! python3 - "$tmp/candidate" "$digest" <<'PY'
import hashlib,sys
sys.exit(0 if hashlib.sha256(open(sys.argv[1],'rb').read()).hexdigest()==sys.argv[2].lower() else 1)
PY
 then rm -rf "$tmp"; err "$(L '下载或 SHA256 验证失败' 'Download or SHA256 verification failed')"; return 1; fi
 if [[ -L $BASE/manager-backups ]] || ! mkdir -p "$BASE/manager-backups";then rm -rf "$tmp";return 1;fi
 snapshot="$BASE/manager-backups/$(date +%Y%m%d-%H%M%S)-$RANDOM"
 rc=0; manager_update_apply "$tmp/candidate" "$version" "$snapshot" || rc=$?
 rm -rf "$tmp"; return "$rc"
}
users_summary(){
 if [[ -f $BASE/users.json ]]; then
  users_engine summary || warn "$(L '用户数据异常，请进入用户诊断' 'Invalid user data; open diagnostics')"
  startup_service_info "$(L '用户配额服务' 'User quota supervisor')" true skybyte-users.service
 else say '用户管理：尚未初始化' 'User management: not initialized'; fi
}
users_diagnostics(){
 users_guard || return 1
 report_output users_engine diagnose
 say '恢复步骤：修复配置/端口冲突后，选择启用用户；服务未启动时选择启动用户服务。' 'Recovery: fix config/port conflicts, then enable the account; start the supervisor if inactive.'
 say '日志可能含节点地址，请在本机检查，不要公开完整日志。' 'Logs may contain node addresses; inspect locally and avoid publishing full logs.'
 systemctl --no-pager status skybyte-users.service || :
}
resource_info(){
 require_cmd ps || { say '请安装 procps 后重试' 'Install procps and retry'; return 1; }
 python3 - "$BASE" "$BIN" "${LANGUAGE_CHOICE:-zh_CN}" <<'PY'
# @include resources.py
PY
}
certificate_info(){
 [[ -f $CONF ]] || return 0
 require_cmd openssl || return 1
 python3 - "$CONF" "${LANGUAGE_CHOICE:-zh_CN}" <<'PY'
import datetime,json,ssl,subprocess,sys
cfg=json.load(open(sys.argv[1]));en=sys.argv[2]=='en_US'
for inbound in cfg.get('inbounds',[]):
 if inbound['type']!='hysteria2':continue
 path=inbound['tls']['certificate_path']
 try:r=subprocess.run(['openssl','x509','-in',path,'-noout','-enddate'],capture_output=True,text=True,timeout=2)
 except (OSError,subprocess.TimeoutExpired):
  print('HY2 certificate check unavailable or timed out' if en else 'HY2 证书检查不可用或超时');continue
 if r.returncode:
  print('HY2 certificate unreadable' if en else 'HY2 证书无法读取');continue
 expiry=ssl.cert_time_to_seconds(r.stdout.strip().split('=',1)[1])
 days=int((expiry-datetime.datetime.now(datetime.timezone.utc).timestamp())//86400)
 print(('HY2 certificate days remaining: ' if en else 'HY2 证书剩余天数：')+str(days))
 if days<=30:print('WARNING: expired or expires within 30 days; renew and reload.' if en else '警告：证书已过期或将在 30 天内到期，请续签并重载。')
PY
}
certificate_guard(){
 local unit expected
 for unit in skybyte-certificate.service skybyte-certificate.timer; do
  expected='Description=SKYBYTE managed certificate monitor'
  if [[ -e $SYSTEMD_DIR/$unit || -L $SYSTEMD_DIR/$unit ]]; then
   if [[ -L $SYSTEMD_DIR/$unit ]] || ! grep -Fxq "$expected" "$SYSTEMD_DIR/$unit"; then err "$(L '证书服务归属异常' 'Certificate unit ownership mismatch')"; return 1; fi
   if [[ $unit == *.service ]]; then grep -Fxq "ExecStart=/bin/bash $MANAGER_BIN --certificate-check" "$SYSTEMD_DIR/$unit" || return 1; fi
  fi
 done
 [[ ! -L $BASE/certificate-status.json ]] || return 1
}
certificate_identity(){
 python3 - "$CONF" <<'PY'
import json,sys
for i in json.load(open(sys.argv[1]))['inbounds']:
 if i['type']=='hysteria2':
  t=i['tls'];print(t['certificate_path']);print(t['key_path']);print(t['server_name']);break
else:sys.exit(1)
PY
}
certificate_record(){
 python3 - "$BASE/certificate-status.json" "$1" <<'PY'
import json,os,pathlib,sys,tempfile
p=pathlib.Path(sys.argv[1]);assert not p.is_symlink()
fd,tmp=tempfile.mkstemp(dir=p.parent)
with os.fdopen(fd,'w') as f:json.dump({'fingerprint':sys.argv[2]},f);f.flush();os.fsync(f.fileno())
os.replace(tmp,p)
PY
}
certificate_reload(){
 check_owned && certificate_guard && users_guard || return 1
 local identity cert key name fingerprint snap active=false admin=false
 identity=$(certificate_identity) || return 1
 { IFS= read -r cert; IFS= read -r key; IFS= read -r name; } <<<"$identity"
 validate_certificate "$cert" "$key" "$name" && "$BIN" check -c "$CONF" || return 1
 fingerprint=$(openssl x509 -in "$cert" -noout -fingerprint -sha256) || return 1
 snap=$(backup) || return 1
 if systemctl is-active --quiet sing-box.service; then admin=true; fi
 if [[ -f $BASE/users.json ]] && systemctl is-active --quiet skybyte-users.service; then active=true; users_stop || return 1; fi
 if [[ -f $BASE/users.json ]]; then
  if ! users_engine certificates || ! users_engine validate "$BIN"; then users_restore_snapshot "$snap" || :; [[ $active == true ]] || users_stop || :; return 1; fi
 fi
 if { [[ $admin == true ]] && ! { systemctl restart sing-box.service && service_healthy; }; } ||
    { [[ $active == true ]] && ! { systemctl start skybyte-users.service && systemctl is-active --quiet skybyte-users.service; }; }; then
  [[ $active != true ]] || users_stop || :
  users_restore_snapshot "$snap" || :
  [[ $active == true ]] || users_stop || :
  err "$(L '重载失败，已尝试恢复用户证书；请检查主服务' 'Reload failed; attempted user certificate rollback; inspect main service')"; return 1
 fi
 exports >/dev/null || return 1
 if [[ -f $BASE/users.json ]]; then users_engine export_all | while IFS= read -r id; do users_export "$id" >/dev/null || return 1; done; fi
 certificate_record "$fingerprint" || return 1
 ok "$(L '证书已同步并重载原先运行的 HY2 服务' 'Certificate synchronized; previously running HY2 services reloaded')"
 warn "$(L '自签名证书更换后，客户端须重新核实并导入信任。' 'If a self-signed certificate changed, verify and re-import client trust.')"
}
certificate_check(){
 check_owned && certificate_guard || return 1
 certificate_info
 local identity cert key name fingerprint previous
 identity=$(certificate_identity) || return 0
 { IFS= read -r cert; IFS= read -r key; IFS= read -r name; } <<<"$identity"
 validate_certificate "$cert" "$key" "$name" || return 1
 fingerprint=$(openssl x509 -in "$cert" -noout -fingerprint -sha256) || return 1
 if [[ ! -f $BASE/certificate-status.json ]]; then
  if [[ $(state cert_mode) == 2 ]];then certificate_reload;else certificate_record "$fingerprint";fi
  return
 fi
 previous=$(python3 - "$BASE/certificate-status.json" <<'PY'
import json,sys
print(json.load(open(sys.argv[1]))['fingerprint'])
PY
 ) || return 1
 [[ $fingerprint != "$previous" ]] || return 0
 if [[ $(state cert_mode) == 2 ]]; then certificate_reload; else warn "$(L '自签名证书已变化，请手动重载并更新客户端信任' 'Self-signed certificate changed; reload manually and update client trust')"; fi
}
certificate_menu(){
 check_owned && certificate_guard || return 1
 certificate_identity >/dev/null || { err "$(L '未安装 HY2' 'HY2 not installed')"; return 1; }
 local choice
 # --menu renders only; a numeric argument executes one selected operation.
 if [[ $# == 0 || $1 == --menu ]]; then
 prompt_options '1. 查看证书有效期
2. 续签后同步并重载
3. 开启每日检查
4. 关闭每日检查
0. 返回' '1. Expiry
2. Reload renewed certificate
3. Enable daily checks
4. Disable daily checks
0. Back'
 [[ ${1:-} != --menu ]] || return 0
 prompt_read '> ' choice || return 0
 else
  choice=$1
 fi
 case $choice in
  1) report_output certificate_info;;
  2) confirm "$(L '同步证书并重启正在运行的 HY2 服务？' 'Sync certificates and restart active HY2 services?')" || return 0; certificate_reload;;
  3)
   users_guard setup || return 1
   certificate_check || return 1
   if [[ ! $SCRIPT_PATH -ef $MANAGER_BIN ]]; then command install -m 700 "$SCRIPT_PATH" "$MANAGER_BIN" || return 1; fi
   cat >"$SYSTEMD_DIR/skybyte-certificate.service" <<UNIT
[Unit]
Description=SKYBYTE managed certificate monitor
[Service]
Type=oneshot
ExecStart=/bin/bash $MANAGER_BIN --certificate-check
UMask=0077
UNIT
   cat >"$SYSTEMD_DIR/skybyte-certificate.timer" <<'UNIT'
[Unit]
Description=SKYBYTE managed certificate monitor
[Timer]
OnCalendar=daily
RandomizedDelaySec=15m
Persistent=true
[Install]
WantedBy=timers.target
UNIT
   systemctl daemon-reload && systemctl enable --now skybyte-certificate.timer
   say '检查不会申请证书。域名证书有效续签后会自动同步；可在续签工具中设置 --certificate-reload 钩子。' 'Checks do not issue certificates. Valid renewed domain certificates are synchronized; renewal tools can call --certificate-reload.';;
  4) if [[ -f $SYSTEMD_DIR/skybyte-certificate.timer ]]; then systemctl disable --now skybyte-certificate.timer; fi;;
  0) return 0;; *) return 1;;
 esac
}

debian_security_update() (
 need_root
 local distro codename suite work preview
 distro=$(awk -F= '$1=="ID" {gsub(/"/,"",$2);print $2}' "$OS_RELEASE") || return 1
 codename=$(awk -F= '$1=="VERSION_CODENAME" {gsub(/"/,"",$2);print $2}' "$OS_RELEASE") || return 1
 if [[ $distro != debian || ( $codename != bookworm && $codename != trixie ) ]];then
  say '此菜单支持 Debian 12（bookworm）和 Debian 13（trixie）。' 'This menu supports Debian 12 (bookworm) and Debian 13 (trixie).'
  return 0
 fi
 require_cmd apt-get || return 1
 local keyring=/usr/share/keyrings/debian-archive-keyring.gpg
 if [[ ! -r $keyring ]];then
  err "$(L '缺少 Debian 官方归档签名密钥，请先修复 debian-archive-keyring。' 'Debian archive keyring missing. Repair debian-archive-keyring first.')"
  return 1
 fi
 suite=$codename-security
 work=$(mktemp -d /tmp/skybyte-debian-security.XXXXXX) || return 1
 trap 'rm -rf -- "$work"' EXIT
 # APT's _apt sandbox must be able to traverse this directory to fetch indexes.
 chmod 0755 "$work" && mkdir -m 0755 "$work/lists" || return 1
 printf 'deb [signed-by=%s] https://deb.debian.org/debian-security %s main contrib non-free non-free-firmware\n' "$keyring" "$suite" > "$work/security.list" || return 1
 local -a apt_options=(
  -o "Dir::Etc::sourcelist=$work/security.list" -o Dir::Etc::sourceparts=-
  -o "Dir::State::lists=$work/lists" -o Dir::Cache::pkgcache= -o Dir::Cache::srcpkgcache=
  -o APT::Default-Release= -o Acquire::Check-Valid-Until=true
  -o APT::Get::AutomaticRemove=false -o APT::Ignore-Hold=false
 )
 local -a upgrade_options=(--with-new-pkgs --no-remove --no-install-recommends)
 say "正在检查 Debian 安全仓库（${suite}）……" "Checking the Debian security archive (${suite})..."
 apt-get "${apt_options[@]}" -o APT::Update::Error-Mode=any -o Acquire::Retries=2 update || return 1
 preview=$(LC_ALL=C apt-get "${apt_options[@]}" "${upgrade_options[@]}" -s upgrade) || return 1
 printf '%s\n' "$preview"
 if ! grep -q '^Inst ' <<< "$preview";then
  say '当前没有可直接安装的安全更新。上面列出的暂缓软件包请另行检查。' 'No security updates can be installed now. Review any packages listed as kept back.'
  return 0
 fi
 warn "$(L '软件包更新可能重启相关服务。' 'Package updates may restart affected services.')"
 confirm "$(L '安装上面列出的 Debian 安全更新？' 'Install the Debian security updates listed above?')" || return 0
 DEBIAN_FRONTEND=noninteractive apt-get "${apt_options[@]}" "${upgrade_options[@]}" -o DPkg::Lock::Timeout=30 -y upgrade || return 1
 ok "$(L 'Debian 安全更新已执行。' 'Debian security update completed.')"
 if [[ -f /run/reboot-required ]];then
  warn "$(L '系统提示需要重启，请选择合适时间手动重启。' 'The system requests a reboot. Schedule a manual reboot when convenient.')"
 fi
)

