#!/bin/sh
# Сборка и установка mdcalc.
#   ./install.sh            — в ~/.local (без sudo)
#   ./install.sh --system   — в /usr/local (понадобится sudo)
set -e
cd "$(dirname "$0")"

PREFIX="$HOME/.local"
SUDO=""
if [ "$1" = "--system" ]; then PREFIX="/usr/local"; SUDO="sudo"; fi

cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build build --parallel
$SUDO cmake --install build

# обновить меню приложений
command -v update-desktop-database >/dev/null && \
    $SUDO update-desktop-database "$PREFIX/share/applications" 2>/dev/null || true
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true

# KDE Plasma: повесить запуск на клавишу «Калькулятор» (XF86Calculator)
if command -v kwriteconfig6 >/dev/null; then
    kwriteconfig6 --file kglobalshortcutsrc --group services --group mdcalc.desktop \
        --key _launch Calculator
fi

echo
echo "Готово: $PREFIX/bin/mdcalc"
