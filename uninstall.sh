#!/bin/sh
# Удаление mdcalc (тот же флаг, что при установке).
set -e
PREFIX="$HOME/.local"; SUDO=""
if [ "$1" = "--system" ]; then PREFIX="/usr/local"; SUDO="sudo"; fi
$SUDO rm -f "$PREFIX/bin/mdcalc" "$PREFIX/share/applications/mdcalc.desktop"
command -v kwriteconfig6 >/dev/null && \
    kwriteconfig6 --file kglobalshortcutsrc --group services --group mdcalc.desktop --key _launch --delete || true
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
echo "mdcalc удалён"
