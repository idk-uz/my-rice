#!/usr/bin/env bash
set -euo pipefail
base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
case "${1:-}" in
  on|off|keep) mode=$1 ;;
  *) echo "bash plasma/motion.sh on|off|keep"; exit 2 ;;
esac
[[ "$mode" != keep ]] || exit 0
[[ $EUID -ne 0 && "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || {
  echo "Run this from your Plasma session, without sudo." >&2; exit 1;
}
command -v kwriteconfig6 >/dev/null
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
umask 077
mkdir -p -- "$state/my-rice"
backup=$(mktemp -d "$state/my-rice/motion.XXXXXXXX")
if [[ -f "$conf/kwinrc" ]]; then cp -p -- "$conf/kwinrc" "$backup/kwinrc"; fi
dest="$data/kwin/effects/myricemotion"
if [[ ! -e "$dest" && ! -L "$dest" ]]; then
  mkdir -p -- "$(dirname -- "$dest")"
  cp -R -- "$base/effects/myricemotion" "$dest"
fi
set_effect() {
  kwriteconfig6 --file kwinrc --group Plugins --key "${1}Enabled" --type bool "$2"
}
for effect in scale fade glide fadeDesktop; do set_effect "$effect" false; done
if [[ "$mode" == on ]]; then
  set_effect myricemotion true
  set_effect slide true
else
  set_effect myricemotion false
  set_effect slide false
  set_effect magiclamp false
fi
for dbus in qdbus6 /usr/lib/qt6/bin/qdbus qdbus; do
  if command -v "$dbus" >/dev/null; then
    "$dbus" org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
    break
  fi
done
printf 'My Rice motion mode: %s. Settings backup: %s\n' "$mode" "$backup"
