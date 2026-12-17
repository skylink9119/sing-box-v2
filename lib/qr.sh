# Always pass the URI on a pipe, never in argv, the environment or a file.
terminal_qr(){
 if command -v qrencode >/dev/null;then
  qrencode -t ANSIUTF8 -m 2
 else
  python3 -I -S - "${LANGUAGE_CHOICE:-zh_CN}" 3<&0 <<'PY_TERMINAL_QR'
# @include terminal_qr.py
PY_TERMINAL_QR
 fi
}
