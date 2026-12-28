# Keep credentials out of files, arguments, tracing and the normal node exports.
haproxy_passthrough_export() (
 set +ax
 local format=$1 rows row listen port peer peer_port label selection=1 info hint entry source='paste' choice link='' uri
 export -n link uri
 local -a rules
 rows=$(haproxy_backend qr_rules) || return 1
 if [[ -z $rows ]];then
  say '还没有透传规则。请先在本菜单选 1 添加 TCP 规则。' 'No passthrough rules. Choose 1 to add a TCP rule first.'
  return 0
 fi
 mapfile -t rules <<< "$rows"
 case $format in
  qr) say '小火箭透传二维码 · VLESS + Reality + Vision（TCP）' 'Shadowrocket passthrough QR · VLESS + Reality + Vision (TCP)';;
  v2rayn) say 'v2rayN 透传链接 · VLESS + Reality + Vision（TCP）' 'v2rayN passthrough link · VLESS + Reality + Vision (TCP)';;
  *) return 1;;
 esac
 say '仅在本机生成，不修改直连节点、订阅或转发规则。' 'Generated locally. Direct nodes, subscriptions and forwarding rules stay unchanged.'
 for row in "${!rules[@]}";do
  IFS=$'\t' read -r listen port peer peer_port label <<< "${rules[row]}"
  printf ' %d. %s | A TCP %s → B %s (%s)\n' "$((row+1))" "$label" "$port" "$peer" "$peer_port"
 done
 if (( ${#rules[@]} > 1 ));then
  prompt_read "$(L '选择规则序号（0 返回）> ' 'Rule number (0 to go back) > ')" selection || return 0
  [[ -n $selection && $selection != 0 ]] || return 0
  if [[ ! $selection =~ ^[1-9][0-9]?$ ]] || (( selection > ${#rules[@]} ));then
   err "$(L '规则序号无效' 'Invalid rule number')";return 1
  fi
 fi
 IFS=$'\t' read -r listen port peer peer_port label <<< "${rules[selection-1]}"
 info=$(warp_engine relay_qr_info "$listen" "$peer" "$peer_port") || return 1
 hint=${info#*|}
 say '请核对 A 的公网入口。只填 IP 或域名，端口取自规则。' 'Check the public entry address of A. Enter only the IP or hostname. The port comes from the rule.'
 prompt_read "$(L 'A 公网地址' 'A public address')${hint:+ [$hint]} $(L '（0 返回）> ' '(0 to go back) > ')" entry || return 0
 entry=${entry:-$hint}
 [[ $entry != 0 ]] || return 0
 [[ -n $entry ]] || { err "$(L '请填写入口 A 的公网 IP 或域名。' 'Enter the public IP or hostname of A.')";return 1; }
 entry=$(rescue_engine address "$entry" 2>/dev/null) || { err "$(L '地址无效，请只填 A 的公网 IP 或域名。' 'Invalid address. Use a public IP or hostname only.')";return 1; }
 if [[ ${info%%|*} == yes ]];then
  prompt_options '1. 使用 d → 10 已保存的匹配落地节点（默认）
2. 粘贴 B 的新链接，仅本次使用
0. 返回' '1. Use matching landing saved in d → 10 (default)
2. Paste a fresh B link for this export only
0. Back'
  prompt_read '> ' choice || return 0
  case ${choice:-1} in
   1) source=saved;;2) source='paste';;0) return 0;;
   *) err "$(L '无效选项' 'Invalid option')";return 1;;
  esac
 fi
 if [[ $source == paste ]];then
  say '在 B 上选 b → 1，复制与规则目标地址和端口一致的 Reality 链接（vless://）。' 'On B, choose b → 1 and copy the Reality link (vless://) matching the destination address and port in the rule.'
  say '支持标准和小火箭专用链接。隐藏输入，仅本次使用，回车留空取消。' 'Standard and Shadowrocket links are accepted. Hidden, one-time input. Leave blank to cancel.'
  IFS= prompt_read 'B vless:// > ' link secret || return 0
  echo
  [[ -n $link ]] || return 0
 fi
 uri=$(printf '%s' "$link" | warp_engine "relay_$format" "$source" "$entry" "$port" "$peer" "$peer_port" "$label" 3<&0) || return 1
 unset link
 [[ $uri == vless://* ]] || return 1
 printf '\n%s · HAProxy %s | %s → %s\n' "$label" "$port" "$entry" "$peer"
 if [[ $format == v2rayn ]];then
  haproxy_show_v2rayn "$uri"
  return $?
 fi
 warn "$(L '二维码含 B 的节点凭据，请勿公开。扫码后选择新节点即可。' 'The QR contains credentials for B. Keep it private and select the new node after scanning.')"
 printf '%s' "$uri" | terminal_qr || return 1
 unset uri
 haproxy_export_pause "$format"
)

haproxy_local_export() (
 set +ax
 local format=$1 data route uri
 [[ $format == qr || $format == v2rayn ]] || return 1
 export -n data uri
 check_owned || return 1
 data=$(client_payload "primary-$format") || return 1
 route=${data%%$'\n'*}
 uri=${data#*$'\n'}
 unset data
 case $uri in
  vless://*) say 'A 本机主节点 · Reality + Vision' 'A local primary node · Reality + Vision';;
  hysteria2://*) say 'A 本机主节点 · HY2（请核实证书信任）' 'A local primary node · HY2 (verify certificate trust)';;
  *) return 1;;
 esac
 case $route in
  direct) ok "$(L '本机主节点当前配置为直连出口。' 'The local primary node is configured for direct egress.')";;
  skybyte-relay) warn "$(L '当前为全局中转，两个节点可能使用相同出口。若需本机直出，在 d → 10 → 4 恢复直连，会影响现有用户。' 'Global relay is active. Both nodes may use the same exit. Restoring direct egress in d → 10 → 4 affects existing users.')";;
  skybyte-warp) warn "$(L '本机主节点使用全局 WARP，请在 d → 9 核对出站。' 'Global WARP is active on the local node. Check d → 9.')";;
  *) warn "$(L '本机主节点使用分流或自定义路由，请核对实际出口。' 'Selective or custom routing is configured. Verify the actual exit.')";;
 esac
 if [[ $format == v2rayn ]];then
  haproxy_show_v2rayn "$uri"
  return $?
 fi
 warn "$(L '二维码含本机节点凭据，请勿公开。仅显示原节点，未更改路由。' 'Keep this QR private. It shows the existing node and leaves routing unchanged.')"
 printf '%s' "$uri" | terminal_qr || return 1
 unset uri
 haproxy_export_pause "$format"
)

haproxy_show_v2rayn(){
 warn "$(L '链接含节点凭据，请勿公开。复制下方完整一行，在 v2rayN 按 Ctrl+V 导入。' 'Keep this link private. Copy the entire line below and press Ctrl+V in v2rayN.')"
 # One plain line, with no color codes, prefix or external process arguments.
 builtin printf '%s\n' "$1" || return 1
 haproxy_export_pause v2rayn
}

haproxy_export_pause(){
 local choice
 if [[ -t 0 && -t 1 ]];then
  # Do not hold the session lock while the user scans or copies the link.
  if [[ -n ${SKYBYTE_SESSION_FILE:-} ]];then flock -u 9 || return 1;fi
  if [[ $1 == v2rayn ]];then
   prompt_read "$(L '复制后按回车返回。' 'Press Enter after copying.')" choice || :
  else
   prompt_read "$(L '扫码后按回车返回。' 'Press Enter after scanning.')" choice || :
  fi
 fi
}
