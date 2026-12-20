#!/usr/bin/env bash
set -euo pipefail
base=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
conf="${XDG_CONFIG_HOME:-$HOME/.config}"
state="${XDG_STATE_HOME:-$HOME/.local/state}"
[[ $EUID -ne 0 && "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || {
  echo "Run this from your Plasma session, without sudo." >&2; exit 1;
}
umask 077
mkdir -p -- "$state/my-rice"
backup=$(mktemp -d "$state/my-rice/extras.XXXXXXXX")
case "${1:-}" in
  gtk|gtk-whitesur)
    [[ $# -eq 1 ]]
    assets="$base/local-assets/gtk"
    [[ -f "$assets/gtk3-palette.css" && -f "$assets/gtk4-palette.css" ]] || {
      echo "The GTK assets are missing. Copy the full my-rice folder, including local-assets." >&2; exit 1;
    }
    command -v gsettings >/dev/null
    for gtk in gtk-3.0 gtk-4.0; do
      mkdir -p -- "$conf/$gtk" "$backup/$gtk"
      for f in gtk.css gtk-dark.css; do
        p="$conf/$gtk/$f"
        if [[ -e "$p" || -L "$p" ]]; then cp -a -- "$p" "$backup/$gtk/$f"; fi
      done
    done
    function css() {
      local tmp
      tmp=$(mktemp "$(dirname -- "$2")/.my-rice.XXXXXXXX")
      cat -- "$1" > "$tmp"
      mv -fT -- "$tmp" "$2"
    }
    if [[ "$1" == gtk-whitesur ]]; then
      if [[ ! -e "$conf/gtk-4.0/whitesur-dark" && ! -L "$conf/gtk-4.0/whitesur-dark" ]]; then
        cp -a -- "$assets/whitesur-dark" "$conf/gtk-4.0/"
      fi
      printf '@import url("whitesur-dark/gtk-dark.css");\n' > "$backup/import.css"
      css "$backup/import.css" "$conf/gtk-4.0/gtk.css"
      css "$backup/import.css" "$conf/gtk-4.0/gtk-dark.css"
      gsettings set org.gnome.desktop.interface gtk-theme WhiteSur-Dark
    else
      css "$assets/gtk3-palette.css" "$conf/gtk-3.0/gtk.css"
      css "$assets/gtk4-palette.css" "$conf/gtk-4.0/gtk.css"
      css "$assets/gtk4-palette.css" "$conf/gtk-4.0/gtk-dark.css"
      gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
    fi
    gsettings set org.gnome.desktop.wm.preferences button-layout 'close,minimize,maximize:'
    printf 'GTK look applied. Backup: %s\n' "$backup"
    ;;
  firefox)
    [[ $# -eq 2 && -f "$2/prefs.js" ]] || {
      echo "Pass the Profile Folder path from Firefox's about:support page." >&2; exit 2;
    }
    profile=$(realpath -- "$2")
    [[ "$profile" == "$HOME/"* ]] || { echo "Choose a Firefox profile inside your home folder." >&2; exit 2; }
    css="$profile/chrome/userChrome.css"
    prefs="$profile/user.js"
    [[ ! -L "$profile/chrome" && ! -L "$css" && ! -L "$prefs" ]] || exit 2
    if [[ -f "$css" ]] && ! cmp -s -- "$base/shared/firefox/userChrome.css" "$css"; then
      echo "Your existing userChrome.css was left alone. Back it up before merging the styles by hand." >&2; exit 2
    fi
    toggle='user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);'
    if [[ -f "$prefs" ]] && grep -qF '"toolkit.legacyUserProfileCustomizations.stylesheets"' "$prefs" &&
       ! grep -qxF "$toggle" "$prefs"; then
      echo "Your Firefox setting was left alone. You can enable the stylesheet in about:config." >&2; exit 2
    fi
    mkdir -p -- "$profile/chrome"
    if [[ ! -e "$css" ]]; then install -m 644 -- "$base/shared/firefox/userChrome.css" "$css"; fi
    if [[ ! -f "$prefs" ]] || ! grep -qxF "$toggle" "$prefs"; then
      if [[ -f "$prefs" ]]; then cp -p -- "$prefs" "$backup/user.js"; fi
      printf '\n%s\n' "$toggle" >> "$prefs"
    fi
    echo "Quit Firefox completely, then open it again."
    ;;
  *) echo "bash plasma/extras.sh gtk|gtk-whitesur|firefox /path/to/profile"; exit 2 ;;
esac
