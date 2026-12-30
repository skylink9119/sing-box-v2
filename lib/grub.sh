# Explicit maintenance only. Never run a package configuration from apt_install.
grub_bios_disk(){
 local root boot layout disks parts parent start option
 [[ -d /sys/firmware && ! -e /sys/firmware/efi ]] || return 1
 [[ $(dpkg --print-architecture) == amd64 ]] || return 1
 for option in --container --chroot; do
  if systemd-detect-virt "$option" --quiet; then return 1; else [[ $? == 1 ]] || return 1; fi
 done
 root=$(findmnt -nro SOURCE -T /) || return 1
 boot=$(findmnt -nro SOURCE -T /boot/grub) || return 1
 [[ $root == /dev/* && $root == "$boot" && -b $root ]] || return 1
 layout=$(lsblk -nrpo NAME,TYPE) || return 1
 disks=$(awk '$2=="disk"{print $1}' <<< "$layout") || return 1
 parts=$(awk '$2=="part"{print $1}' <<< "$layout") || return 1
 [[ $disks =~ ^/dev/(vd[a-z]+|sd[a-z]+|xvd[a-z]+|nvme[0-9]+n[0-9]+)$ && -b $disks && $parts == "$root" ]] || return 1
 parent=$(lsblk -dnro PKNAME "$root") || return 1
 [[ /dev/$parent == "$disks" && $(lsblk -dnro PTTYPE "$disks") == dos ]] || return 1
 start=$(lsblk -dnro START "$root") || return 1
 [[ $start =~ ^[1-9][0-9]*$ ]] && (( start >= 2048 )) || return 1
 printf '%s\n' "$disks"
}
grub_matches_disk(){
 local target=$1 disk=$2
 [[ $target == /dev/* && $target != *,* && $(readlink -f -- "$target") == "$disk" ]]
}
grub_verify(){
 local disk=$1 targets status audit
 status=$(apt_package_status grub-pc) || return 1
 targets=$(apt_grub_targets) || return 1
 [[ $status == 'install ok installed' || $status == 'hold ok installed' ]] || return 1
 grub_matches_disk "$targets" "$disk" || return 1
 audit=$(dpkg --audit) || return 1
 if [[ -n $audit ]];then printf '%s\n' "$audit" >&2;return 1;fi
 [[ -s /boot/grub/grub.cfg ]] && grub-script-check /boot/grub/grub.cfg
}
grub_maintenance(){
 local mode=$1 state targets disk action answer current_targets
 need_root
 state=$(apt_package_status grub-pc) || { warn "$(L '无法查询 grub-pc。此功能仅适用于已安装 grub-pc 的 BIOS 系统。' 'Cannot query grub-pc. This tool requires a BIOS system with grub-pc.')";return 1; }
 targets=$(apt_grub_targets) || { err "$(L '无法读取引导设备配置。请检查 debconf-show 和软件包锁。' 'Cannot read the device setting. Check debconf-show and package locks.')";return 1; }
 printf 'grub-pc: %s\ngrub-pc/install_devices: %s\n' "$state" "${targets:-$(L '空' 'empty')}"
 if ! disk=$(grub_bios_disk);then
  warn "$(L '无法确认单盘 BIOS/MBR 直连根分区。仅显示信息，请通过服务商控制台核对启动方式与磁盘。' 'Cannot confirm a single BIOS/MBR disk with one direct root partition. Check the boot mode and drive in the provider console.')"
  return 1
 fi
 printf '%s %s\n' "$(L '系统盘候选' 'Candidate system disk')" "$disk"
 if [[ -n $targets ]] && ! grub_matches_disk "$targets" "$disk";then
  err "$(L '保存的目标与候选盘不一致，请人工核对，暂勿重启。' 'Saved device differs from the candidate. Review manually before rebooting.')";return 1
 fi
 case $state in
  'install ok half-configured'|'install ok unpacked') action=configure;;
  'install ok installed'|'hold ok installed')
   if [[ -n $targets ]];then
    if grub_verify "$disk";then
     ok "$(L '设备记录、包状态和 GRUB 配置语法检查通过。未测试实际启动。' 'Device setting, package state and GRUB syntax checks passed. Boot not tested.')";return 0
    fi
    err "$(L '目标已记录，其他检查未通过。请检查 dpkg --audit 和 grub.cfg，暂勿重启。' 'Target recorded but checks failed. Inspect dpkg --audit and grub.cfg before rebooting.')";return 1
   fi
   action=reconfigure;;
  *) err "$(L '此软件包状态需人工处理。' 'This package state needs manual review.')";return 1;;
 esac
 warn "$(L 'GRUB 配置待处理，暂勿重启。' 'GRUB needs attention. Avoid rebooting.')"
 if [[ $mode == check ]];then say '使用 --grub-repair 进入交互修复。' 'Use --grub-repair for guided repair.';return 1;fi
 if [[ $mode != repair || ! -t 0 || ! -t 1 ]];then err "$(L '修复需要交互终端。' 'An interactive terminal is required.')";return 1;fi
 warn "$(L '继续可能写入引导区。先在服务商控制台核对启动盘并确认有救援途径。' 'Continuing may write boot sectors. Confirm the boot disk and rescue access in the provider console first.')"
 say "保留原内核参数。在设备列表按空格只勾选 [*] $disk 整盘，再按 Tab 和回车。若询问是否跳过安装，选 No。" "Keep existing kernel options. Use Space to select only [*] $disk (whole disk), then Tab and Enter. If asked to continue without installing GRUB, choose No."
 prompt_read "$(L '输入完整磁盘路径确认，直接回车取消：' 'Enter the full disk path to confirm, or Enter to cancel: ')" answer || return 1
 if [[ $answer != "$disk" ]];then say '已取消，未运行修复。' 'Cancelled. No repair was run.';return 0;fi
 if ! current_targets=$(apt_grub_targets) || [[ $current_targets != "$targets" || $(grub_bios_disk) != "$disk" || $(apt_package_status grub-pc) != "$state" ]];then
  err "$(L '引导目标、磁盘或软件包状态有变化，已停止。' 'Boot target, disk or package state changed. Stopping.')";return 1
 fi
 if [[ $action == configure ]];then
  DEBIAN_FRONTEND=dialog dpkg --configure grub-pc || return 1
 else
  dpkg-reconfigure -f dialog grub-pc || return 1
 fi
 if ! grub_verify "$disk";then
  err "$(L '复查未通过，请保留上方输出并检查引导目标，暂勿重启。' 'Verification failed. Keep this output and review boot devices before rebooting.')";return 1
 fi
 ok "$(L '复查通过，未测试实际启动。可重试原软件安装。' 'Checks passed. Actual boot not tested. Retry the original installation.')"
}
