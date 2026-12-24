# kali-config

Sets up a fresh Kali Linux (XFCE) the way my laptop is set up.

```bash
git clone https://github.com/hitzjano/kali-config && ./kali-config/install.sh
```

First you get a question: **Install everything** or **Choose**. With "Choose" you see two lists: programs and tools first, then settings and appearance. Everything is preselected; press Space to deselect what you don't want. To skip the questions, run `./kali-config/install.sh --all`.

Run it as a normal user (not with sudo), ideally inside a running XFCE session. Log out and back in afterwards. Files that already exist are first copied to `~/.kali-config-backup-<date>`.

## What gets set up

**Appearance**
- Wallpaper `kali-linux-sn.jpg` (plus `offsec-wallpaper_man.jpg` in `~/Pictures/wallpaper`)
- GTK theme Colloid-Teal-Dark, window borders Colloid-Teal-Dark-Blue (blue window buttons)
- Custom colours in `gtk.css`: blue selection and blue Thunar
- Papirus-Dark icons, Fira Code and Cantarell fonts

**Terminal**
- WezTerm (Flatpak) as default terminal with a custom `wezterm.lua`:
  - Isotope dark colour scheme with background `#0b0f14` and a blue cursor
  - transparent when the window is not focused
  - F7: next favourite colour scheme
  - F8: pick a colour scheme by number
  - F9/F10: browse all dark colour schemes
- zsh with aliases and `thefuck`
- fastfetch with the Kali logo and an animated colour wave (`fetch-anim.py`)
- tmux: mouse on, no status bar, blue pane borders

**Browsers**
- Brave as default browser, with Dark Reader and Proton Pass
- LibreWolf

**Apps**
- Claude Desktop, with a button in the panel
- Proton Pass
- Proton VPN (Flatpak)
- AnyDesk

**XFCE**
- Panel, keyboard shortcuts, Thunar, power manager, screensaver, notifications
- Keyboard layout Swiss (`ch`)
- Window tiling: `Super+Alt+1/2/3` for thirds, `Super+Alt+U/I/J/K` for quarters
- `Super+L` locks the screen and suspends
- i3 config as a second session

**Terminal tools**

| Tool | Purpose |
|---|---|
| `btop` | system monitor |
| `s-tui`, `sensors` | CPU load and temperatures |
| `thefuck` | corrects the last mistyped command |
| `tldr` | short command help |
| `lazygit` | Git in the terminal |
| `ncdu` | disk usage |
| `fortune` | random quotes |
| `dashboard` | tmux with btop, temperatures, CPU frequency and a shell |
| `temps`, `cpufreq` | live temperatures and CPU frequencies |
| `tile` | moves the active window into a grid cell |
| `claude` | Claude Code |
| `rustup`/`cargo`, `npm` | Rust and Node, plus `openwhip` |
| `xdotool`, `wmctrl`, `xfreerdp3`, `idevice*` | window control, RDP, iPhone over USB |
