# Separate opt-in timers. Neither uses the retired singbox-v2-update units.
schedule_service(){
 local task=$1
 cat <<UNIT
[Unit]
Description=SKYBYTE scheduled $task v1
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
ExecStart=/bin/bash $MANAGER_LIB --scheduled-$task
UMask=0077
PrivateTmp=true
NoNewPrivileges=true
TimeoutStartSec=20min
UNIT
 if [[ $task == manager-check ]];then
  # /run is volatile. The first check after boot must create the shared lock.
  printf 'ProtectSystem=strict\nReadWritePaths=%s /run\n' "$BASE"
 fi
}
schedule_timer(){
 local task=$1 calendar=$2 persistent=false
 if [[ $task == manager-check ]];then persistent=true;fi
 cat <<UNIT
[Unit]
Description=SKYBYTE scheduled $task timer v1

[Timer]
OnCalendar=$calendar
Persistent=$persistent
AccuracySec=1min
Unit=skybyte-$task.service

[Install]
WantedBy=timers.target
UNIT
}
schedule_guard(){
 local task=$1 stem=$SYSTEMD_DIR/skybyte-$1 calendar suffix
 case $task in manager-check|core-update) ;; *) return 1;; esac
 for suffix in service timer;do
  if [[ -L $stem.$suffix || -e $stem.$suffix.d || -L $stem.$suffix.d ]];then return 1;fi
 done
 [[ -e $stem.service || -e $stem.timer ]] || return 0
 [[ -f $stem.timer && -f $stem.service ]] || return 1
 calendar=$(sed -n 's/^OnCalendar=//p' "$stem.timer") || return 1
 [[ $calendar =~ ^(Mon[[:space:]])?\*-\*-\*[[:space:]]([01][0-9]|2[0-3]):[0-5][0-9]:00$ ]] || return 1
 schedule_service "$task" | cmp -s - "$stem.service" || return 1
 schedule_timer "$task" "$calendar" | cmp -s - "$stem.timer"
}
schedule_owned(){
 if ! schedule_guard "$1";then
  err "$(L '定时单元不完整或已修改，保留原文件：' 'Incomplete or modified schedule, left unchanged: ')skybyte-$1"
  return 1
 fi
}
schedule_revert(){
 local rc=$? suffix failed=false
 trap - EXIT
 if [[ $changed == true ]];then
  systemctl disable --now "$unit.timer" >/dev/null 2>&1 || failed=true
  for suffix in timer service;do
   if [[ -f $stage/old.$suffix ]];then
    mv -f -- "$stage/old.$suffix" "$stem.$suffix" || failed=true
   else rm -f -- "$stem.$suffix" || failed=true;fi
  done
  systemctl daemon-reload || failed=true
  if [[ $enabled == true ]];then systemctl enable "$unit.timer" || failed=true;fi
  if [[ $active == true ]];then systemctl start "$unit.timer" || failed=true;fi
 fi
 if [[ $failed == true ]];then
  err "$(L '请复核定时器状态，保留恢复目录：' 'Check timer state. Recovery folder: ')$stage"
 else rm -rf -- "$stage";fi
 return "$rc"
}
schedule_set() (
 local task=$1 calendar=$2 unit=skybyte-$1 stem=$SYSTEMD_DIR/skybyte-$1
 local stage suffix changed=false active=false enabled=false
 schedule_owned "$task" || return 1
 if [[ $calendar != off ]];then
  [[ $calendar =~ ^(Mon[[:space:]])?\*-\*-\*[[:space:]]([01][0-9]|2[0-3]):[0-5][0-9]:00$ ]] || return 1
  if [[ ! -f $MANAGER_LIB || -L $MANAGER_LIB ]] || ! cmp -s "$SCRIPT_PATH" "$MANAGER_LIB";then
   err "$(L '请先安装当前版本的管理脚本。' 'Install this manager version first.')";return 1
  fi
  if [[ $task == core-update ]];then scheduled_core_owned || return 1;fi
 fi
 if [[ $calendar == off && ! -f $stem.timer ]];then return 0;fi
 stage=$(mktemp -d "$SYSTEMD_DIR/.skybyte-schedule.XXXXXX") || return 1
 trap schedule_revert EXIT
 trap 'exit 130' INT
 trap 'exit 143' TERM
 trap 'exit 129' HUP
 if [[ -f $stem.timer ]];then
  for suffix in timer service;do cp -p -- "$stem.$suffix" "$stage/old.$suffix" || return 1;done
  if systemctl is-enabled --quiet "$unit.timer";then enabled=true;fi
  if systemctl is-active --quiet "$unit.timer";then active=true;fi
 fi
 if [[ $calendar != off ]];then
  schedule_service "$task" > "$stage/new.service" || return 1
  schedule_timer "$task" "$calendar" > "$stage/new.timer" || return 1
  chmod 644 "$stage/new.timer" "$stage/new.service" || return 1
 fi
 changed=true
 if [[ -f $stem.timer ]];then systemctl disable --now "$unit.timer" || return 1;fi
 if [[ $calendar == off ]];then
  rm -f -- "$stem.service" "$stem.timer" || return 1
 else
  for suffix in service timer;do mv -f -- "$stage/new.$suffix" "$stem.$suffix" || return 1;done
 fi
 systemctl daemon-reload || return 1
 if [[ $calendar != off ]];then
  systemctl enable --now "$unit.timer" || return 1
  systemctl is-active --quiet "$unit.timer" || return 1
  systemctl is-enabled --quiet "$unit.timer" || return 1
 fi
 changed=false
)
stable_version(){
 [[ $1 =~ ^(0|[1-9][0-9]{0,7})\.(0|[1-9][0-9]{0,7})\.(0|[1-9][0-9]{0,7})$ ]]
}
version_newer(){
 local a b c x y z
 stable_version "$1" && stable_version "$2" || return 1
 IFS=. read -r a b c <<< "$1"
 IFS=. read -r x y z <<< "$2"
 (( a>x || (a==x && (b>y || (b==y && c>z))) ))
}
schedule_record(){
 local file=$BASE/skybyte-$1.status tmp stamp
 [[ ! -L $file && ( ! -e $file || -f $file ) ]] || return 1
 stamp=$(date -u '+%Y-%m-%dT%H:%M:%SZ') || return 1
 tmp=$(mktemp "$BASE/.schedule-result.XXXXXX") || return 1
 if ! printf '%s %s %s %s\n' "$stamp" "$2" "$3" "$4" > "$tmp" || ! mv -f -- "$tmp" "$file";then
  rm -f -- "$tmp";return 1
 fi
}
schedule_status(){
 local task=$1 file=$BASE/skybyte-$1.status stamp result current remote label
 [[ -f $file && ! -L $file ]] || return 0
 read -r stamp result current remote < "$file" || return 0
 [[ $stamp =~ ^[0-9T:Z-]+$ ]] || return 0
 case $result in
  available)
   if [[ $task == manager-check ]];then
    version_newer "$remote" "$MANAGER_VERSION" || return 0
    label=$(L "管理脚本有新版 v${remote}，按 f → 4 更新" "Manager v$remote available. Update via f → 4")
   else
    stable_version "$remote" || return 0
    label=$(L "sing-box 有新版 v${remote}" "sing-box v$remote available")
   fi;;
  current) label=$(L '没有更高的稳定版本' 'No newer stable version');;
  inactive) label=$(L '主服务未运行，跳过更新' 'Skipped while the main service was inactive');;
  major) label=$(L '跨主版本，需通过 f → 1 手动确认' 'Major version change. Review via f → 1');;
  updated) label=$(L 'sing-box 内核已更新' 'sing-box core updated');;
  failed) label=$(L '任务失败，请检查服务日志' 'Task failed. Check the service log');;
  *) return 0;;
 esac
 if [[ ${2:-} == banner && $result != failed && $result != available && $result != major ]];then return 0;fi
 printf '%s · %s · %s\n' "$task" "$stamp" "$label"
 if [[ ${2:-} != banner ]] && stable_version "$current" && stable_version "$remote";then
  say "检查时版本 v$current / 最新稳定版 v$remote" "At check v$current / latest stable v$remote"
 fi
}
scheduled_core_owned(){
 local unit=$SYSTEMD_DIR/sing-box.service
 check_owned || return 1
 if [[ ! -x $BIN || ! -f $BIN || ! -f $unit || -L $unit ]] ||
    ! grep -Fxq 'Description=sing-box (managed by singbox-v2)' "$unit" ||
    ! grep -Fxq "ExecStart=$BIN run -c $CONF" "$unit";then
  err "$(L '仅支持本工具托管的 sing-box 服务' 'A managed sing-box service is required')";return 1
 fi
}
schedule_run() (
 local task=$1 mode=$2 current remote result tmp
 case $task in
  manager-check)
   current=$MANAGER_VERSION
   tmp=$(mktemp "$BASE/.manager-check.XXXXXX") || return 1
   trap 'rm -f -- "$tmp"' EXIT
   remote=$(manager_latest "$tmp") || return 1;;
  core-update)
   scheduled_core_owned || return 1
   if [[ $mode == timer ]] && ! systemctl is-active --quiet sing-box.service;then
    schedule_record "$task" inactive - -;return $?
   fi
   current=$("$BIN" version | awk 'NR==1{print $3}') || return 1
   remote=$(latest) || return 1;;
  *) return 1;;
 esac
 stable_version "$current" && stable_version "$remote" || return 1
 result=current
 if version_newer "$remote" "$current";then
  result=available
  if [[ $task == core-update && $mode == timer ]];then
   if [[ ${remote%%.*} != "${current%%.*}" ]];then result=major
   else
    unset SKYBYTE_ASSET_DIR
    apply_update "$remote" scheduled || return 1
    result=updated
   fi
  fi
 fi
 schedule_record "$task" "$result" "$current" "$remote"
)
schedule_check(){
 if ! schedule_run "$1" "$2";then
  schedule_record "$1" failed - - || :
  err "$(L '检查或更新失败：' 'Check or update failed: ')$1";return 1
 fi
 schedule_status "$1"
}
scheduled_entry(){
 local task=$1
 need_root || return 1
 [[ -d $BASE && ! -L $BASE && ! -L $LOCK && ( ! -e $LOCK || -f $LOCK ) ]] || return 1
 exec 9>"$LOCK" || return 1
 flock -n 9 || { echo 'SKYBYTE busy, skipped / 管理任务正在运行，已跳过';return 0; }
 load_language
 schedule_owned "$task" || return 1
 if [[ ! -f $SYSTEMD_DIR/skybyte-$task.timer ]] || ! systemctl is-enabled --quiet "skybyte-$task.timer";then return 0;fi
 schedule_check "$task" timer
}
schedule_menu(){
 local task=$1 choice=${2:-} unit=skybyte-$1 calendar time default=09:00
 schedule_owned "$task" || return 1
 if [[ $task == core-update ]];then default=04:00;fi
 if [[ $choice == --menu ]];then
  if [[ -f $SYSTEMD_DIR/$unit.timer ]];then
   if systemctl is-enabled --quiet "$unit.timer" && systemctl is-active --quiet "$unit.timer";then
    say '定时器已启用' 'Timer enabled'
   else say '定时器未运行或未启用' 'Timer stopped or disabled';fi
   grep '^OnCalendar=' "$SYSTEMD_DIR/$unit.timer"
   systemctl show "$unit.timer" -p NextElapseUSecRealtime --no-pager || :
  else say '未启用定时任务' 'Schedule off';fi
  schedule_status "$task"
  printf 'journalctl -u %s.service -n 20 --no-pager\n' "$unit"
  if [[ $task == core-update ]];then
   warn "$(L '自动更新 sing-box 同一主版本的稳定版，可能短暂断线。错过时间不补跑。' 'Auto-update stable sing-box within the same major version. Brief downtime possible. No catch-up runs.')"
  else say '仅查询管理脚本，不自动安装。' 'Manager notifications only. No automatic installation.';fi
  say '1. 立即检查（不安装）  2. 每天  3. 每周一  4. 关闭  0. 返回' '1. Check now (no install)  2. Daily  3. Mondays  4. Disable  0. Back'
  return 0
 fi
 case $choice in
  1) schedule_check "$task" preview;;
  2|3)
   prompt_read "$(L "服务器本地时间 HH:MM [$default]：" "Server local time HH:MM [$default]: ")" time || return 0
   time=${time:-$default}
   [[ $time =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]] || { err 'HH:MM';return 1; }
   calendar="*-*-* $time:00"
   if [[ $choice == 3 ]];then calendar="Mon $calendar";fi
   if [[ $task == core-update ]];then
    warn "$(L '会备份后更新 sing-box 并重启相关服务，可能短暂断线。Linux 内核不会更新。' 'Back up, update sing-box and restart affected services. Brief downtime possible. Linux kernel unchanged.')"
   fi
   confirm "$(L "启用 $task ($calendar)？" "Enable $task ($calendar)?")" || return 0
   schedule_set "$task" "$calendar" || return 1
   ok "$(L '定时任务已启用' 'Schedule enabled')";;
  4) confirm "$(L '关闭此定时任务？' 'Disable this schedule?')" || return 0
   schedule_set "$task" off || return 1
   rm -f -- "$BASE/$unit.status" || return 1
   ok "$(L '定时任务已关闭' 'Schedule disabled')";;
  0) return 0;; *) return 1;;
 esac
}
manager_schedule(){ schedule_menu manager-check "$@"; }
core_schedule(){ schedule_menu core-update "$@"; }
