#!/usr/bin/env bash
# Disposable GitHub-hosted Linux VM only. No network calls or core installations.
set -Eeuo pipefail
[[ -f /etc/runner-images/image-release || -d /opt/hostedtoolcache ]] || exit 1
source ./singbox-v2.sh
for path in "$BASE" "$LOCK" "${MANAGER_LIB%/*}" "$SYSTEMD_DIR"/skybyte-{manager-check,core-update}.{service,timer}; do
 [[ ! -e $path && ! -L $path ]] || exit 1
done
cleanup(){
 local task
 for task in manager-check core-update;do
  journalctl -u "skybyte-$task.service" --no-pager -n 15 || :
  schedule_set "$task" off || :
 done
 rm -f -- "$LOCK" "$MANAGER_LIB" "$BASE"/skybyte-*.status
 rmdir "$BASE" "${MANAGER_LIB%/*}" || :
}
trap cleanup EXIT
install -d -m 700 "$BASE" "${MANAGER_LIB%/*}"
# Keep the real CLI dispatcher, lock, unit guards, service state checks and result files.
sed '/^if \[\[ ${BASH_SOURCE\[0\]} == "\$0" \]\]; then/i \
manager_latest(){ echo 99.0.0; }\
scheduled_core_owned(){ :; }\
latest(){ return 1; }\
apply_update(){ return 1; }' singbox-v2.sh > "$MANAGER_LIB"
grep -q 'echo 99.0.0' "$MANAGER_LIB"
SCRIPT_PATH=$MANAGER_LIB
schedule_set manager-check "*-*-* $(date -d '+80 seconds' '+%H:%M'):00"
schedule_set core-update "Mon *-*-* $(date -d '+2 hours' '+%H:%M'):00"
systemd-analyze verify "$SYSTEMD_DIR"/skybyte-{manager-check,core-update}.{timer,service}
for i in {1..150};do
 [[ -s $BASE/skybyte-manager-check.status ]] && break
 sleep 1
done
grep -F "available $MANAGER_VERSION 99.0.0" "$BASE/skybyte-manager-check.status"
systemctl start skybyte-manager-check.service
systemctl start skybyte-core-update.service
grep -F 'inactive - -' "$BASE/skybyte-core-update.status"
schedule_set core-update off
schedule_set manager-check off
