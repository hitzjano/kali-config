#!/usr/bin/env bash
# kali-config – sets up a fresh Kali (XFCE) the way my laptop is set up.
#
#   ./install.sh        asks whether to install everything or let you choose
#   ./install.sh --all  installs everything without asking
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.kali-config-backup-$(date +%Y%m%d-%H%M%S)"
WARNINGS=()

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*"; WARNINGS+=("$*"); }

if [ "$(id -u)" -eq 0 ]; then
  echo "Please run as a normal user (not with sudo). The script asks for your password itself."
  exit 1
fi

# ================================================================ Selection
# key | description
PROGRAMS=(
  proton-pass    "Proton Pass"
  proton-vpn     "Proton VPN (Flatpak)"
  claude-code    "Claude Code (terminal)"
  claude-desktop "Claude Desktop"
  anydesk        "AnyDesk"
  btop           "btop - system monitor"
  sensors        "s-tui + lm-sensors - CPU load and temperatures"
  thefuck        "thefuck - corrects the last command"
  tldr           "tealdeer (tldr) - short command help"
  lazygit        "lazygit - Git in the terminal"
  ncdu           "ncdu - disk usage"
  fortune        "fortune - random quotes"
  dashboard      "dashboard, temps, cpufreq (with tmux and btop)"
  rust           "Rust (rustup, cargo)"
  npm            "npm + openwhip"
  freerdp        "FreeRDP 3 - remote desktop"
  iphone         "libimobiledevice - iPhone over USB"
  i3             "i3 session (polybar, picom, rofi, feh, tilix)"
)
SETTINGS=(
  wallpaper "Wallpaper (kali-linux-sn + offsec)"
  theme     "Colloid theme, blue window buttons/colours, Papirus, fonts"
  wezterm   "WezTerm with config as default terminal"
  zsh       "zsh config with aliases, zsh as default shell"
  fastfetch "fastfetch with Kali logo and animation"
  tmux      "tmux config"
  brave     "Brave + Dark Reader + Proton Pass, default browser"
  librewolf "LibreWolf"
  panel     "XFCE panel"
  shortcuts "Keyboard shortcuts + window tiling (tile)"
  xfce      "Other XFCE settings (Thunar, power, ...)"
  keyboard  "Keyboard layout Swiss (ch)"
)

declare -A SEL=()
select_all() { local -n list=$1; for ((i=0; i<${#list[@]}; i+=2)); do SEL[${list[i]}]=1; done; }
on() { [[ -n "${SEL[$1]:-}" ]]; }

checklist() {  # $1 title, $2 text, $3 name of the array
  local -n list=$3; local args=() out
  for ((i=0; i<${#list[@]}; i+=2)); do args+=("${list[i]}" "${list[i+1]}" ON); done
  out=$(whiptail --title "$1" --separate-output --checklist \
        "$2\n\nSpace = select/deselect, Enter = continue" 24 78 15 "${args[@]}" 3>&1 1>&2 2>&3) || return 1
  while read -r k; do [ -n "$k" ] && SEL[$k]=1; done <<< "$out"
}

MODE=all
if [[ "${1:-}" != "--all" && "${1:-}" != "-y" ]] && [ -t 0 ]; then
  command -v whiptail >/dev/null || sudo apt-get install -y whiptail
  whiptail --title "kali-config" --yes-button "Install everything" --no-button "Choose" \
    --yesno "Sets up this Kali the way my laptop is set up.\n\nInstall everything, or first deselect what you don't want?" 12 70
  case $? in 0) MODE=all ;; 1) MODE=choose ;; *) echo "Cancelled."; exit 0 ;; esac
fi

if [ "$MODE" = all ]; then
  select_all PROGRAMS; select_all SETTINGS
else
  checklist "1/2: Programs and tools" "What should be installed?" PROGRAMS || { echo "Cancelled."; exit 0; }
  checklist "2/2: Settings and appearance" "What should be set up?" SETTINGS || { echo "Cancelled."; exit 0; }
  if [ ${#SEL[@]} -eq 0 ]; then echo "Nothing selected."; exit 0; fi
  whiptail --title "kali-config" --yesno "${#SEL[@]} items selected. Install now?" 8 60 || { echo "Cancelled."; exit 0; }
fi

step "Selected: ${!SEL[*]}"
sudo -v || exit 1
# keep sudo alive during the installation
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

# ================================================================ Package sources
step "Package sources"
sudo apt-get update
sudo apt-get install -y curl gnupg ca-certificates git python3
sudo mkdir -p -m 755 /etc/apt/keyrings

if on brave; then
  sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
    https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
  sudo cp "$REPO/system/brave-browser-release.sources" /etc/apt/sources.list.d/
fi
if on librewolf; then
  sudo apt-get install -y extrepo && sudo extrepo enable librewolf || warn "extrepo could not enable LibreWolf"
fi
if on claude-desktop; then
  sudo curl -fsSLo /usr/share/keyrings/claude-desktop-archive-keyring.asc https://downloads.claude.ai/claude-desktop/key.asc
  sudo cp "$REPO/system/claude-desktop.list" /etc/apt/sources.list.d/
fi
if on anydesk; then
  sudo curl -fsSLo /etc/apt/keyrings/keys.anydesk.com.asc https://keys.anydesk.com/repos/DEB-GPG-KEY
  sudo cp "$REPO/system/anydesk-stable.list" /etc/apt/sources.list.d/
fi
sudo apt-get update

# ================================================================ Packages
PACKAGES=()
on claude-desktop && PACKAGES+=(claude-desktop)
on anydesk     && PACKAGES+=(anydesk)
on proton-vpn  && PACKAGES+=(flatpak)
on btop        && PACKAGES+=(btop)
on sensors     && PACKAGES+=(s-tui lm-sensors linux-cpupower)
on thefuck     && PACKAGES+=(thefuck)
on tldr        && PACKAGES+=(tealdeer)
on lazygit     && PACKAGES+=(lazygit)
on ncdu        && PACKAGES+=(ncdu)
on fortune     && PACKAGES+=(fortune)
on dashboard   && PACKAGES+=(tmux btop lm-sensors)
on npm         && PACKAGES+=(npm)
on freerdp     && PACKAGES+=(freerdp3-x11)
on iphone      && PACKAGES+=(libimobiledevice-utils usbmuxd)
on i3          && PACKAGES+=(kali-desktop-i3 polybar picom feh rofi tilix)
on theme       && PACKAGES+=(fonts-firacode fonts-cantarell papirus-icon-theme)
on wezterm     && PACKAGES+=(flatpak)
on zsh         && PACKAGES+=(zsh)
on fastfetch   && PACKAGES+=(fastfetch)
on tmux        && PACKAGES+=(tmux)
on brave       && PACKAGES+=(brave-browser)
on librewolf   && PACKAGES+=(librewolf)
on panel       && PACKAGES+=(xfce4-whiskermenu-plugin xfce4-genmon-plugin xfce4-cpugraph-plugin xfce4-pulseaudio-plugin kali-themes)
on shortcuts   && PACKAGES+=(xdotool wmctrl x11-utils x11-xserver-utils)

if [ ${#PACKAGES[@]} -gt 0 ]; then
  AVAILABLE=()
  for p in $(printf '%s\n' "${PACKAGES[@]}" | sort -u); do
    if apt-cache show "$p" >/dev/null 2>&1; then AVAILABLE+=("$p"); else warn "Package not found: $p"; fi
  done
  step "Installing ${#AVAILABLE[@]} packages"
  sudo apt-get install -y "${AVAILABLE[@]}" || warn "apt install reported errors"
fi

# ================================================================ Programs outside apt
if on proton-pass && ! dpkg -s proton-pass >/dev/null 2>&1; then
  step "Proton Pass"
  TMP=$(mktemp -d)
  if curl -fsSLo "$TMP/ProtonPass.deb" https://proton.me/download/PassDesktop/linux/x64/ProtonPass.deb; then
    sudo apt-get install -y "$TMP/ProtonPass.deb" || warn "Proton Pass could not be installed"
  else
    warn "Proton Pass download failed"
  fi
  rm -rf "$TMP"
fi

if on proton-vpn || on wezterm; then
  sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
fi
if on proton-vpn; then
  step "Proton VPN (Flatpak)"
  sudo flatpak install -y flathub com.protonvpn.www || warn "Proton VPN Flatpak failed"
fi

if on wezterm; then
  step "WezTerm (Flatpak) as default terminal"
  sudo flatpak install -y flathub org.wezfurlong.wezterm || warn "WezTerm Flatpak failed"
  sudo install -m 755 "$REPO/system/wezterm-wrapper" /usr/local/bin/wezterm
  sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/local/bin/wezterm 60
  sudo update-alternatives --set x-terminal-emulator /usr/local/bin/wezterm
fi

if on brave; then
  step "Brave: Dark Reader and Proton Pass"
  sudo mkdir -p /etc/brave/policies/managed
  sudo cp "$REPO/system/brave-policy.json" /etc/brave/policies/managed/kali-config.json
fi

if on keyboard; then
  step "Keyboard layout: Swiss (ch)"
  sudo sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="ch"/' /etc/default/keyboard
  [ -n "${DISPLAY:-}" ] && setxkbmap ch
fi

# ================================================================ Files into home
# deploy <path relative to home/> ...   (folders or files; existing files go to the backup)
deploy() {
  local rel f dest
  for rel in "$@"; do
    [ -e "$REPO/home/$rel" ] || { warn "missing in repo: $rel"; continue; }
    while read -r f; do
      dest="$HOME/$f"
      if [ -e "$dest" ]; then mkdir -p "$BACKUP/$(dirname "$f")"; cp -a "$dest" "$BACKUP/$f"; fi
      mkdir -p "$(dirname "$dest")"
      cp "$REPO/home/$f" "$dest"
      grep -q __HOME__ "$dest" 2>/dev/null && sed -i "s#__HOME__#$HOME#g" "$dest"
    done < <(cd "$REPO/home" && find "$rel" -type f)
  done
}
XML=.config/xfce4/xfconf/xfce-perchannel-xml
helper() {  # helper <key> <value> in ~/.config/xfce4/helpers.rc
  local d="$HOME/.config/xfce4/helpers.rc"; mkdir -p "$(dirname "$d")"; touch "$d"
  if grep -q "^$1=" "$d"; then sed -i "s#^$1=.*#$1=$2#" "$d"; else echo "$1=$2" >> "$d"; fi
}

step "Copying configuration"
XFCONF=0
for k in theme panel shortcuts xfce; do on $k && XFCONF=1; done
if [ $XFCONF = 1 ]; then
  # stop the XFCE settings daemon, otherwise it overwrites the new files
  xfce4-panel --quit >/dev/null 2>&1
  pkill -x xfconfd 2>/dev/null; sleep 1
fi

if on theme; then
  deploy .themes/Colloid-Teal-Dark .themes/Colloid-Teal-Dark-Blue .themes/Colloid-Teal-Dark-hdpi \
         .themes/Colloid-Teal-Dark-xhdpi .config/gtk-3.0/gtk.css $XML/xsettings.xml $XML/xfwm4.xml
fi
on wezterm   && { deploy .config/wezterm/wezterm.lua; helper TerminalEmulator wezterm; }
on zsh       && deploy .zshrc
on fastfetch && deploy .config/fastfetch/config.jsonc .local/bin/fetch-anim.py
on tmux      && deploy .tmux.conf
on dashboard && deploy .local/bin/dashboard .local/bin/temps .local/bin/cpufreq
on i3        && deploy .config/i3/config
on shortcuts && deploy $XML/xfce4-keyboard-shortcuts.xml .local/bin/tile .local/bin/lock-sleep.sh
if on xfce; then
  for f in catfish keyboards ristretto thunar xfce4-notifyd xfce4-power-manager xfce4-screensaver \
           xfce4-settings-editor xfce4-taskmanager xfce4-terminal; do deploy "$XML/$f.xml"; done
fi
if on panel; then
  deploy $XML/xfce4-panel.xml .config/xfce4/panel
  if ! on claude-desktop; then
    # remove the Claude button (plugin-6) from the panel
    rm -rf "$HOME/.config/xfce4/panel/launcher-6"
    python3 -I - "$HOME/$XML/xfce4-panel.xml" <<'EOF'
import re, sys
p = sys.argv[1]; s = open(p).read()
s = s.replace('        <value type="int" value="6"/>\n', '', 1)
s = re.sub(r'\n    <property name="plugin-6" type="string" value="launcher">.*?\n    </property>', '', s, count=1, flags=re.S)
open(p, 'w').write(s)
EOF
  fi
fi
[ -d "$HOME/.local/bin" ] && chmod +x "$HOME"/.local/bin/* 2>/dev/null

if on zsh; then
  [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"
fi

# ================================================================ Wallpaper
if on wallpaper; then
  step "Wallpaper"
  mkdir -p "$HOME/Pictures/wallpaper" "$HOME/.local/bin"
  cp "$REPO"/wallpapers/* "$HOME/Pictures/wallpaper/"
  install -m 755 "$REPO/system/set-wallpaper" "$HOME/.local/bin/set-wallpaper"
  if ! { [ -n "${DISPLAY:-}" ] && "$HOME/.local/bin/set-wallpaper"; }; then
    # not in an XFCE session: set it once at the next login
    mkdir -p "$HOME/.config/autostart"
    cat > "$HOME/.config/autostart/kali-config-wallpaper.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=kali-config wallpaper
Exec=sh -c '$HOME/.local/bin/set-wallpaper && rm -f $HOME/.config/autostart/kali-config-wallpaper.desktop'
EOF
    echo "  Will be set at the next login."
  fi
fi

if on brave; then
  xdg-settings set default-web-browser brave-browser.desktop 2>/dev/null || warn "Default browser not set"
  helper WebBrowser brave-browser
fi

# ================================================================ Developer tools
if on rust || on zsh; then
  grep -q 'cargo/env' "$HOME/.zshenv" 2>/dev/null || echo '[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"' >> "$HOME/.zshenv"
fi
if on rust && ! command -v rustup >/dev/null && [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  step "Rust (rustup)"
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path || warn "rustup failed"
fi
if on npm; then
  step "npm: openwhip"
  sudo npm install -g openwhip || warn "openwhip failed"
fi
if on claude-code && ! command -v claude >/dev/null && [ ! -x "$HOME/.local/bin/claude" ]; then
  step "Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code failed"
fi
on tldr && { tldr --update >/dev/null 2>&1 || true; }

# ================================================================ Reload XFCE
if [ $XFCONF = 1 ] && [ -n "${DISPLAY:-}" ]; then
  step "Reloading XFCE"
  (xfsettingsd --replace >/dev/null 2>&1 &)
  (xfwm4 --replace >/dev/null 2>&1 &)
  (xfce4-panel >/dev/null 2>&1 &)
fi

step "Done"
if [ ${#WARNINGS[@]} -gt 0 ]; then
  echo "Notes:"; printf '  - %s\n' "${WARNINGS[@]}"
fi
echo "It's best to log out and back in now."
[ -d "$BACKUP" ] && echo "Your old files are in: $BACKUP"
exit 0
