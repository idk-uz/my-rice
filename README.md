# my-rice

A macOS-inspired desktop for KDE Plasma 6, based on my Ryoku setup. I wanted the same dark look and the little details I liked on my Arch machine, without needing Ryoku or Hyprland on the other laptop.

The setup puts the main panel at the top and a compact, floating icon dock at the bottom. Windows still move and overlap like normal Plasma windows. There's a dark window decoration with red, yellow, and green buttons on the left, a floating KRunner, and an optional Firefox style. The dock uses Plasma's own panel, not a separate dock app.

## Try it first

You need **KDE Plasma 6**. If you're starting from scratch, [Debian's KDE live image](https://www.debian.org/CD/live/) lets you try Plasma without installing it. Arch with Plasma is fine too; you don't need Ryoku.

The older laptop this was put together for has an AMD E-350, Radeon HD 6310, and 4 GB of RAM. On hardware like that, I'd boot from a live USB and try Wi-Fi, the touchpad, two overlapping windows, and a couple of browser tabs before committing. If Wayland has graphics problems, try the Plasma X11 session if it's available. Use the SSD for the system if you install it. If Plasma still feels slow with effects off, Xfce is worth a try, but it won't run this Plasma setup.

## Set it up

Copy the whole `my-rice` folder to the new machine, including `local-assets/` if you want the same wallpaper, cursor, and third-party themes. That folder is deliberately left out of Git, so a Git clone alone won't include those files.

From a Plasma session, open a terminal in the folder and run:

```sh
bash plasma/apply.sh --apply
```

Don't use `sudo`. On Debian, install `qdbus-qt6` if the script can't find Qt's D-Bus tool. The script prints the backup location before it changes your settings.

The panel script expects either a stock bottom panel with Icons-only Task Manager or an empty layout. It won't replace a custom panel setup. If that's what you have, use Plasma's Edit Mode: move your main panel to the top, then add a centered, floating **Fit Content** panel with Icons-only Task Manager at the bottom. Set it to **Dodge Windows**. Removing the Pager widget hides the workspace numbers without removing your virtual desktops.

A couple of things are left to you:

- Set KRunner to `Meta+Space` in **System Settings → Shortcuts**. The setup doesn't take over a shortcut you already use.
- If the colored buttons don't appear, check for **My Rice Dark** under **Window Decorations**. It needs Aurorae, and apps that draw their own title bars may look different.

### GTK and Firefox

These are optional. Run `bash plasma/extras.sh gtk` for the original dark GTK palette, or `bash plasma/extras.sh gtk-whitesur` for WhiteSur Dark.

For Firefox, open `about:support`, find **Profile Folder**, and pass that folder to the helper. It won't replace an existing, different `userChrome.css`. Quit Firefox completely and reopen it afterward.

```sh
bash plasma/extras.sh firefox "/path/to/your/firefox/profile"
```

## Animations

The default setup enables a small zoom and fade: windows start at 94% size and open in 280 ms; closing takes 200 ms. KWin handles workspace slides. The timing comes from the original rice, but KWin's easing is different. The original visual settings are in [`source-rice/`](source-rice/).

```sh
bash plasma/apply.sh --apply --motion=off  # Set up without the rice's effects
bash plasma/motion.sh off                # Turn them off later
bash plasma/motion.sh on                 # Bring them back
```

Use `--motion=keep` on setup to leave your current effects alone. Magic Lamp is optional in **Desktop Effects**. On older graphics, start without Magic Lamp or blur. To reduce animations across Plasma, set **Animation speed** to **Instant** in System Settings.

This is a Plasma port, not a pixel-for-pixel MacShell clone. It doesn't reproduce the dock's icon magnification and bounce, the exact Spotlight layout, or Hyprland's window-drag motion.

## Restore or test

To undo the panel changes, move the panels back in Edit Mode or restore the backed-up config files while logged out of Plasma. No OS or drivers are installed by this project.

```sh
node --test tests/*.test.cjs
bash -n plasma/apply.sh
```

The tests cover panel and animation behavior with simulated APIs. The full setup hasn't been tested on the E-350 laptop yet.
