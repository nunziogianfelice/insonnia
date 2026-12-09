#!/bin/sh
# Permette a questo utente di lanciare SOLO "pmset -a disablesleep 0/1" senza password.
# Da eseguire una volta con: sudo sh install-permesso.sh
set -e
U="${1:-${SUDO_USER:-$USER}}"
F=/etc/sudoers.d/insonnia
TMP=$(mktemp)
printf '%s ALL=(root) NOPASSWD: /usr/bin/pmset -a disablesleep 0, /usr/bin/pmset -a disablesleep 1\n' "$U" > "$TMP"
visudo -cf "$TMP"
install -m 0440 -o root -g wheel "$TMP" "$F"
rm -f "$TMP"
echo "Permesso installato in $F"
