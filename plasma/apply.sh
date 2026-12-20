#!/usr/bin/env bash
set -euo pipefail
base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
use=0
motion=on
for arg in "$@"; do
  case "$arg" in
    --apply) use=1 ;;
    --motion=on|--motion=off|--motion=keep) motion=${arg#*=} ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done
if (( ! use )); then
  printf '%s\n' "Usage on Plasma 6: bash plasma/apply.sh --apply [--motion=on|off|keep]"
  exit 0
fi
[[ $EUID -ne 0 ]] || { echo "Run this as your regular user, without sudo." >&2; exit 1; }
[[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || { echo "Log in to a KDE Plasma session before running this." >&2; exit 1; }
command -v kwriteconfig6 >/dev/null || { echo "This script needs kwriteconfig6." >&2; exit 1; }
command -v plasmashell >/dev/null || { echo "Could not find plasmashell." >&2; exit 1; }
[[ "$(plasmashell --version)" == *" 6."* ]] || { echo "This setup requires KDE Plasma 6." >&2; exit 1; }
if command -v qdbus6 >/dev/null; then dbus=$(command -v qdbus6)
elif [[ -x /usr/lib/qt6/bin/qdbus ]]; then dbus=/usr/lib/qt6/bin/qdbus
elif command -v qdbus >/dev/null; then dbus=$(command -v qdbus)
else echo "The Qt D-Bus tool is missing. On Debian, install qdbus-qt6." >&2; exit 1
fi
"$dbus" org.kde.plasmashell /PlasmaShell >/dev/null
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
umask 077
mkdir -p -- "$state/my-rice"
backup=$(mktemp -d "$state/my-rice/before.XXXXXXXX")
for f in plasma-org.kde.plasma.desktop-appletsrc plasmashellrc kdeglobals kwinrc krunnerrc kcminputrc; do
  if [[ -f "$conf/$f" ]]; then cp -p -- "$conf/$f" "$backup/$f"; fi
done
printf 'Settings backup: %s\n' "$backup"
result=$("$dbus" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$(cat "$base/plasma/panels.js")")
case "$result" in
  my-rice:ok|my-rice:already) ;;
  *) printf 'Plasma did not confirm the panel changes: %s\n' "$result" >&2; exit 1 ;;
esac
put_dir() {
  local src=$1 dest=$2
  if [[ -d "$src" && ! -e "$dest" && ! -L "$dest" ]]; then
    mkdir -p -- "$(dirname -- "$dest")"; cp -a -- "$src" "$dest"
  fi
}
put_dir "$base/shared/icons/MyRice-Dock" "$data/icons/MyRice-Dock"
put_dir "$base/plasma/decoration/MyRiceDark" "$data/aurorae/themes/MyRiceDark"
for ico in WhiteSur WhiteSur-dark macOS; do
  put_dir "$base/local-assets/icons/$ico" "$data/icons/$ico"
done
for theme in WhiteSur-Dark adw-gtk3-dark; do
  put_dir "$base/local-assets/themes/$theme" "$data/themes/$theme"
done

if command -v plasma-apply-colorscheme >/dev/null; then
  plasma-apply-colorscheme BreezeDark || echo "Couldn't apply Breeze Dark. You can pick it in System Settings."
fi
kwriteconfig6 --file kdeglobals --group Icons --key Theme MyRice-Dock
kwriteconfig6 --file kdeglobals --group General --key AccentColor 10,132,255
kwriteconfig6 --file krunnerrc --group General --key FreeFloating --type bool true
if [[ -d "$data/icons/macOS" ]]; then
  kwriteconfig6 --file kcminputrc --group Mouse --key cursorTheme macOS
  kwriteconfig6 --file kcminputrc --group Mouse --key cursorSize 24
fi

dec=org.kde.kdecoration2
kwriteconfig6 --file kwinrc --group "$dec" --key ButtonsOnLeft XIA
kwriteconfig6 --file kwinrc --group "$dec" --key ButtonsOnRight ""
aurorae=0
for module in /usr/lib/qt6/plugins/org.kde.kdecoration{2,3}/org.kde.kwin.aurorae.so /usr/lib/*/qt6/plugins/org.kde.kdecoration{2,3}/org.kde.kwin.aurorae.so; do
  [[ ! -f "$module" ]] || aurorae=1
done
if (( aurorae )); then
  kwriteconfig6 --file kwinrc --group "$dec" --key library org.kde.kwin.aurorae
  kwriteconfig6 --file kwinrc --group "$dec" --key theme __aurorae__svg__MyRiceDark
else
  echo "Aurorae wasn't found, so the current window decoration was kept."
fi

if [[ -f "$base/local-assets/wallpapers/current.webp" ]]; then
  wdir="$data/my-rice"
  mkdir -p -- "$wdir"
  if [[ ! -e "$wdir/wallpaper.webp" && ! -L "$wdir/wallpaper.webp" ]]; then
    install -m 644 -- "$base/local-assets/wallpapers/current.webp" "$wdir/wallpaper.webp"
  fi
  if command -v plasma-apply-wallpaperimage >/dev/null; then
    plasma-apply-wallpaperimage "$wdir/wallpaper.webp" || echo "Set the wallpaper manually from this file: $wdir/wallpaper.webp"
  else
    echo "Set the wallpaper manually from this file: $wdir/wallpaper.webp"
  fi
fi
bash "$base/plasma/motion.sh" "$motion"
"$dbus" org.kde.KWin /KWin org.kde.KWin.reconfigure >/dev/null 2>&1 || true
printf '%s\n' "My Rice is set up. If the theme or animation doesn't show up yet, log out and back in." \
  "To use Meta+Space for KRunner, set it in System Settings > Shortcuts."
