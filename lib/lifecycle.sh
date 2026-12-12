uninstall_select(){
 local mode
 prompt_options '1. 仅卸载管理脚本（保留服务与配置）
2. 仅卸载托管服务（保留脚本与备份）
3. 卸载托管服务与脚本（保留备份）
0. 返回' '1. Remove manager only (keep services and configuration)
2. Remove managed services only (keep manager and backups)
3. Remove services and manager (keep backups)
0. Back'
 prompt_read '> ' mode || return 0
 case $mode in
  1) uninstall_manager manager;;
  2) uninstall_manager services;;
  3) uninstall_manager full;;
  0|'') return 0;;
  *) err "$(L '无效选项' 'Invalid choice')";return 1;;
 esac
}
remove_owned_manager(){
 local file
 manager_shortcut_remove || return 1
 for file in "$MANAGER_BIN" "$MANAGER_LIB";do
  if [[ -f $file && ! -L $file ]] && grep -q '^# SKYBYTE Manager V2.1 community manager;' "$file";then
   rm -f -- "$file" || return 1
  fi
 done
}
removal_files(){
 python3 - "$1" "$BASE" "$journal" "${@:2}" <<'PY_REMOVAL'
# @include removal.py
PY_REMOVAL
}
removal_finish(){
 local rc=$? name active enabled failed=false
 trap - EXIT
 if [[ $armed == true && $done != true ]];then
  err "$(L '卸载中断，失败阶段：' 'Removal interrupted at: ')$phase"
  cat "$journal/progress" >&2 || :
  removal_files recover || failed=true
  if [[ -s $journal/services ]];then
   systemctl daemon-reload || failed=true
   while read -r name active enabled;do
    if [[ $enabled == true ]];then
     systemctl enable "$name" || { err "enable: $name";failed=true; }
    elif systemctl is-enabled --quiet "$name";then
     systemctl disable "$name" || { err "disable: $name";failed=true; }
    fi
    if [[ $active == true ]];then
     if ! systemctl start "$name" || ! systemctl is-active --quiet "$name";then err "start: $name";failed=true;fi
    elif systemctl is-active --quiet "$name";then
     systemctl stop "$name" || { err "stop: $name";failed=true; }
    fi
   done < "$journal/services"
  fi
  if [[ $external == true ]];then
   warn "$(L '请复核 WARP 客户端和主机规则，外部状态可能已改变。' 'Review external WARP state and host rules manually.')"
   failed=true
  fi
  if [[ $failed == true ]];then
   err "$(L '回滚可能不完整，保留私密恢复目录：' 'Rollback may be incomplete. Private recovery data: ')$journal"
  else
   warn "$(L '已恢复删除的文件及服务状态。' 'Removed files and service states restored.')"
  fi
  [[ -z $snap ]] || warn "$(L '备份：' 'Backup: ')$snap"
  rc=1
 fi
 if [[ $failed != true ]];then rm -rf -- "$journal" || warn "$journal";fi
 return "$rc"
}
removal_step(){
 phase=$1;shift
 "$@" || return 1
 printf '✓ %s\n' "$phase" >> "$journal/progress"
}
uninstall_manager() (
 need_root || return 1
 local mode=${1:-full} phase=prepare armed=false done=false external=false journal='' snap=''
 local file name active enabled managed_certs='' main=false extra=false
 local task
 local -a schedules=(core-update)
 local -a paths=() units=() artifacts=(state.json language.conf hop.nft hop-iptables.sh core-version.json warp-rules.json warp-rules.previous.json nodes.txt subscription-base64.txt v2rayn-nodes.txt v2rayn-subscription.txt shadowrocket-nodes.txt shadowrocket-subscription.txt shadowrocket-native-nodes.txt shadowrocket-native-subscription.txt sing-box-client.json sing-box-client-ipv6.json clash-verge.yaml outbounds.json mihomo-proxies.yaml subscription-notes.txt hy2-client-ca.pem hy2-client-ca.cer hy2-client-ca.mobileconfig)
 case $mode in manager|services|full) ;; *) return 2;; esac
 if [[ $mode != services ]];then
  paths+=("$MANAGER_BIN" "$MANAGER_LIB" "$MANAGER_SHORTCUT")
  schedules+=(manager-check)
 fi
 for task in "${schedules[@]}";do
  schedule_owned "$task" || return 1
  if [[ -f $SYSTEMD_DIR/skybyte-$task.timer ]];then
   say "将关闭定时任务：$task" "Remove schedule: $task"
   units+=("skybyte-$task.timer")
   paths+=("$SYSTEMD_DIR/skybyte-$task.service")
  fi
  paths+=("$BASE/skybyte-$task.status")
 done
 if [[ $mode == manager || ( ! -f $META && ! -f $BASE/xhttp/state.json ) ]];then
  if [[ $mode == services ]];then err "$(L '未发现托管服务' 'No managed services found')";return 1;fi
  for file in "$SYSTEMD_DIR"/*.service "$SYSTEMD_DIR"/*.timer "$SYSTEMD_DIR"/*.service.d/*.conf;do
   [[ -f $file ]] || continue
   case $file in "$SYSTEMD_DIR/skybyte-core-update.service"|"$SYSTEMD_DIR/skybyte-manager-check.service") continue;; esac
   if grep -Fq -e "$MANAGER_BIN" -e "$MANAGER_LIB" -e "$MANAGER_SHORTCUT" "$file";then
    err "$(L '以下服务依赖管理脚本，已取消：' 'Manager required by: ')${file##*/}"
    return 1
   fi
  done
  mode=manager
  say '仅移除可识别的脚本和 sb 快捷入口，保留配置、服务与备份。' 'Only recognized manager copies and the sb shortcut will be removed. Services, configuration and backups stay.'
 else
  xhttp_command guard || return 1
  if [[ -f $BASE/xhttp/state.json ]];then
   extra=true
   paths+=("$BASE/xhttp" "$BASE/xhttp-core")
   units+=(skybyte-sb-xhttp.service)
  fi
  if [[ -f $META ]];then
   main=true
   validate_main_removal || return 1
   paths+=("$BIN" "$CONF" "$META" "$BASE/users" "$BASE/acme" "$BASE/haproxy")
   while IFS= read -r file;do [[ -z $file ]] || paths+=("$file");done <<<"$managed_certs"
   for file in "${artifacts[@]}" users.json argo-state.json argo-server.json argo-empty.yml argo.token cloudflared warp-state.json warp-gateway.json warp-client.json subscriptions.json subscription-backup.crt subscription-backup.key acme-state.json certificate-status.json;do
    paths+=("$BASE/$file")
   done
   units+=(skybyte-warp-gateway.service sing-box.service skybyte-users.service skybyte-argo-node.service skybyte-argo-tunnel.service skybyte-subscriptions.service skybyte-haproxy.service singbox-v2-hop.service skybyte-acme.service skybyte-acme.timer skybyte-certificate.service skybyte-certificate.timer singbox-v2-update.service singbox-v2-update.timer)
  fi
  say '将移除以下托管服务及配置，保留私密备份和外部证书。' 'Remove these managed services and configurations. Keep private backups and external certificates.'
  for name in "${units[@]}";do
   if [[ -f $SYSTEMD_DIR/$name ]];then printf '  • %s\n' "$name";fi
  done
  if [[ $mode == services ]];then say '保留管理脚本与快捷入口。' 'Keep manager and shortcut.'
  else say '同时移除管理脚本与快捷入口。' 'Also remove the manager and shortcut.';fi
 fi
 confirm "$(L '确认执行上述卸载？' 'Confirm the removal described above?')" || return 0
 if [[ $main == true ]];then
  snap=$(backup uninstall) || { err "$(L '备份失败，已取消卸载' 'Backup failed; uninstall cancelled')";return 1; }
 fi
 journal=$(mktemp -d "$BASE/.uninstall.XXXXXX") || return 1
 trap removal_finish EXIT
 trap 'exit 130' INT
 trap 'exit 143' TERM
 trap 'exit 129' HUP
 : > "$journal/progress" || return 1
 : > "$journal/services" || return 1
 for name in ${units[@]+"${units[@]}"};do
  [[ -f $SYSTEMD_DIR/$name ]] || continue
  paths+=("$SYSTEMD_DIR/$name")
  active=false;enabled=false
  if systemctl is-active --quiet "$name";then active=true;fi
  if systemctl is-enabled --quiet "$name";then enabled=true;fi
  printf '%s %s %s\n' "$name" "$active" "$enabled" >> "$journal/services" || return 1
 done
 removal_files capture "${paths[@]}" || return 1
 armed=true
 for task in "${schedules[@]}";do
  if [[ -f $SYSTEMD_DIR/skybyte-$task.timer ]];then
   removal_step "$task" schedule_set "$task" off || return 1
  fi
  rm -f -- "$BASE/skybyte-$task.status" || return 1
 done
 if [[ $main == true ]];then
  removal_step users-stop users_stop || return 1
  if [[ -f $BASE/users.json ]];then
   removal_step ledger users_engine ledger "$snap" || return 1
   removal_step manifest backup_engine reseal "$snap" || return 1
   # Preserve the supervisor's final sample for a late uninstall rollback.
   cp -p -- "$BASE/users.json" "$journal/final.tmp" || return 1
   mv -- "$journal/final.tmp" "$journal/final-ledger" || return 1
  fi
 fi
 if [[ $extra == true ]];then removal_step XHTTP xhttp_command purge --confirmed || return 1;fi
 if [[ $main == true ]];then
  removal_step subscriptions online_remove || return 1
  removal_step HAProxy haproxy_engine purge >/dev/null || return 1
  removal_step ACME acme_remove || return 1
  removal_step users users_remove || return 1
  if [[ -f $BASE/warp-client.json ]];then external=true;fi
  removal_step WARP warp_remove || return 1
  if [[ -f $BASE/argo-state.json ]];then removal_step Argo argo_remove_internal || return 1;fi
  removal_step sing-box remove_main_files || return 1
  removal_step systemd systemctl daemon-reload || return 1
 fi
 if [[ $mode != services ]];then removal_step manager remove_owned_manager || return 1;fi
 done=true
 ok "$(L '卸载完成；已保留私密备份。' 'Uninstalled; private backups retained.')"
 [[ -z $snap ]] || say "备份：$snap" "Backup: $snap"
 if [[ $extra == true ]];then say "XHTTP 备份：$BASE/xhttp/backups" "XHTTP backup: $BASE/xhttp/backups";fi
 if [[ $main == true ]];then warn "$(L '系统规则和备份中的私钥仍保留，请妥善保管。' 'Host rules and backup private keys remain. Keep them private.')";fi
)

validate_main_removal(){
 certificate_guard && warp_guard && hop_guard && acme_guard && online_guard && haproxy_guard || return 1
 users_guard || return 1
 check_owned || return 1
 argo_guard || return 1
 local unit file description
 unit="$SYSTEMD_DIR/sing-box.service"
 # Metadata alone is insufficient: refuse to remove another service or a replacement binary symlink.
 if [[ ! -f $unit || -L $unit || -L $BIN || -L $CONF || -L $META ]] ||
    ! grep -Fxq 'Description=sing-box (managed by singbox-v2)' "$unit" ||
    ! grep -Fxq "ExecStart=$BIN run -c $CONF" "$unit"; then
  err "$(L '服务不属于本工具或已被修改，拒绝卸载' 'Service is not owned by this manager or has changed; refusing uninstall')"; return 1
 fi
 for file in singbox-v2-update.service singbox-v2-update.timer singbox-v2-hop.service; do
  case $file in
   singbox-v2-update.service) description='Description=sing-box v2 weekly update';;
   singbox-v2-update.timer) description='Description=sing-box v2 weekly update timer';;
   singbox-v2-hop.service) description='Description=singbox V2 HY2 IPv4 port hopping';;
  esac
  if [[ -e $SYSTEMD_DIR/$file || -L $SYSTEMD_DIR/$file ]]; then
   if [[ -L $SYSTEMD_DIR/$file ]] || ! grep -Fxq "$description" "$SYSTEMD_DIR/$file"; then
    err "$(L "附属服务 $file 已修改，拒绝卸载" "Auxiliary unit $file has changed; refusing uninstall")"; return 1
   fi
  fi
 done
 managed_certs=$(python3 - "$META" "$CONF" <<'PY'
import json,sys,pathlib
s=json.load(open(sys.argv[1])); root=pathlib.Path(sys.argv[2]).parent
paths=s.get('managed_certificates',[])
# Legacy generated self-signed certificates have a known managed pathname and mode.
if 'managed_certificates' not in s and s.get('cert_mode')=='1' and s.get('cert_path')==str(root/'hy2-selfsigned.crt'):
 paths=[str(root/'hy2-selfsigned.crt'),str(root/'hy2-selfsigned.key')]
allowed={'hy2-selfsigned.crt','hy2-selfsigned.key','hy2-backup.crt','hy2-backup.key','hy2-added.crt','hy2-added.key'}
for value in paths:
 p=pathlib.Path(value)
 if p.parent==root and p.name in allowed: print(p)
PY
 ) || return 1
}
remove_main_files(){
 local unit="$SYSTEMD_DIR/sing-box.service" file
 if [[ -f $SYSTEMD_DIR/singbox-v2-update.timer ]]; then systemctl disable --now singbox-v2-update.timer || return 1; fi
 if [[ -f $SYSTEMD_DIR/singbox-v2-update.service ]]; then systemctl stop singbox-v2-update.service || return 1; fi
 if [[ -f $SYSTEMD_DIR/singbox-v2-hop.service ]]; then systemctl disable --now singbox-v2-hop.service || return 1; fi
 if [[ -f $SYSTEMD_DIR/singbox-v2-hop.service ]] && grep -Fxq "ExecStart=/usr/sbin/nft -f $BASE/hop.nft" "$SYSTEMD_DIR/singbox-v2-hop.service" && command -v nft >/dev/null && nft list table ip singbox_v2_hop >/dev/null 2>&1; then external=true;nft delete table ip singbox_v2_hop || return 1; fi
 if [[ -f $SYSTEMD_DIR/skybyte-certificate.timer ]]; then systemctl disable --now skybyte-certificate.timer || return 1; fi
 if [[ -f $SYSTEMD_DIR/skybyte-certificate.service ]]; then systemctl stop skybyte-certificate.service || return 1; fi
 rm -f "$SYSTEMD_DIR/skybyte-certificate.timer" "$SYSTEMD_DIR/skybyte-certificate.service" "$BASE/certificate-status.json" || return 1
 systemctl disable --now sing-box.service || return 1
 # Remove explicit managed files only; never recursively delete user configuration directories.
 rm -f -- "$unit" "$SYSTEMD_DIR/singbox-v2-update.service" "$SYSTEMD_DIR/singbox-v2-update.timer" "$SYSTEMD_DIR/singbox-v2-hop.service" "$BIN" "$CONF" || return 1
 while IFS= read -r file; do if [[ -n $file ]]; then rm -f -- "$file" || return 1; fi; done <<<"$managed_certs"
 for file in "${artifacts[@]}";do
  if [[ $file == language.conf && $mode == services ]];then continue;fi
  rm -f -- "$BASE/$file" || return 1
 done
}
