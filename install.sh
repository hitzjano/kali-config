#!/usr/bin/env bash
# kali-config – richtet ein frisches Kali (XFCE) so ein wie mein Laptop.
# Aufruf:  git clone https://github.com/hitzjano/kali-config && ./kali-config/install.sh
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.kali-config-backup-$(date +%Y%m%d-%H%M%S)"
FEHLER=()

blau() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*"; FEHLER+=("$*"); }

if [ "$(id -u)" -eq 0 ]; then
  echo "Bitte als normaler Benutzer starten (nicht mit sudo). Das Script fragt selbst nach dem Passwort."
  exit 1
fi
sudo -v || exit 1
# sudo waehrend der Installation wach halten
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

# ---------------------------------------------------------------- Pakete
blau "Paketquellen: Brave und LibreWolf"
sudo apt-get update
sudo apt-get install -y curl gnupg ca-certificates extrepo
sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
  https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
sudo cp "$REPO/system/brave-browser-release.sources" /etc/apt/sources.list.d/
sudo extrepo enable librewolf || warn "extrepo konnte LibreWolf nicht aktivieren"

blau "Paketquelle: Claude Desktop"
sudo curl -fsSLo /usr/share/keyrings/claude-desktop-archive-keyring.asc \
  https://downloads.claude.ai/claude-desktop/key.asc
sudo cp "$REPO/system/claude-desktop.list" /etc/apt/sources.list.d/
sudo apt-get update

PAKETE=(
  # Browser
  brave-browser librewolf
  # Apps
  claude-desktop
  # Shell & Terminal
  zsh fastfetch tmux python3 flatpak git
  # Terminal-Tools
  btop s-tui lm-sensors thefuck tealdeer lazygit ncdu fortune npm linux-cpupower
  xdotool wmctrl x11-utils x11-xserver-utils freerdp3-x11 libimobiledevice-utils usbmuxd
  # Aussehen
  fonts-firacode fonts-cantarell papirus-icon-theme
  # XFCE-Panel-Plugins
  xfce4-goodies xfce4-whiskermenu-plugin xfce4-genmon-plugin xfce4-cpugraph-plugin
  xfce4-pulseaudio-plugin kali-themes
  # i3 (optional als zweite Sitzung)
  kali-desktop-i3 polybar picom feh rofi tilix
)
VORHANDEN=()
for p in "${PAKETE[@]}"; do
  if apt-cache show "$p" >/dev/null 2>&1; then VORHANDEN+=("$p"); else warn "Paket nicht gefunden: $p"; fi
done
blau "Installiere ${#VORHANDEN[@]} Pakete"
sudo apt-get install -y "${VORHANDEN[@]}" || warn "apt install hatte Fehler"

# ---------------------------------------------------------------- Proton
blau "Proton Pass"
if ! dpkg -s proton-pass >/dev/null 2>&1; then
  TMP=$(mktemp -d)
  if curl -fsSLo "$TMP/ProtonPass.deb" https://proton.me/download/PassDesktop/linux/x64/ProtonPass.deb; then
    sudo apt-get install -y "$TMP/ProtonPass.deb" || warn "Proton Pass konnte nicht installiert werden"
  else
    warn "Proton Pass Download fehlgeschlagen"
  fi
  rm -rf "$TMP"
fi

# ---------------------------------------------------------------- Brave-Erweiterungen
blau "Brave: Dark Reader und Proton Pass"
sudo mkdir -p /etc/brave/policies/managed
sudo cp "$REPO/system/brave-policy.json" /etc/brave/policies/managed/kali-config.json

# ---------------------------------------------------------------- WezTerm
blau "WezTerm (Flatpak) als Standard-Terminal"
sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
sudo flatpak install -y flathub org.wezfurlong.wezterm || warn "WezTerm-Flatpak fehlgeschlagen"
blau "Proton VPN (Flatpak)"
sudo flatpak install -y flathub com.protonvpn.www || warn "Proton-VPN-Flatpak fehlgeschlagen"
sudo install -m 755 "$REPO/system/wezterm-wrapper" /usr/local/bin/wezterm
sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/local/bin/wezterm 60
sudo update-alternatives --set x-terminal-emulator /usr/local/bin/wezterm

# ---------------------------------------------------------------- Tastatur
blau "Tastatur-Layout: Schweiz (ch)"
sudo sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="ch"/' /etc/default/keyboard
[ -n "${DISPLAY:-}" ] && setxkbmap ch

# ---------------------------------------------------------------- Dateien ins Home
blau "Konfiguration kopieren (alte Dateien -> $BACKUP)"
# XFCE-Einstellungsdienst stoppen, sonst ueberschreibt er die neuen Dateien
xfce4-panel --quit >/dev/null 2>&1
pkill -x xfconfd 2>/dev/null; sleep 1

cd "$REPO/home"
find . -type f | while read -r f; do
  ziel="$HOME/${f#./}"
  if [ -e "$ziel" ]; then mkdir -p "$BACKUP/$(dirname "${f#./}")"; cp -a "$ziel" "$BACKUP/${f#./}"; fi
  mkdir -p "$(dirname "$ziel")"
  cp "$f" "$ziel"
done
cd "$REPO"
sed -i "s#__HOME__#$HOME#g" "$HOME"/.config/xfce4/xfconf/xfce-perchannel-xml/*.xml \
  "$HOME"/.config/xfce4/panel/launcher-*/*.desktop
chmod +x "$HOME"/.local/bin/*
grep -q 'cargo/env' "$HOME/.zshenv" 2>/dev/null || echo '[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"' >> "$HOME/.zshenv"

mkdir -p "$HOME/Pictures/wallpaper"
cp "$REPO"/wallpapers/* "$HOME/Pictures/wallpaper/"

# ---------------------------------------------------------------- Hintergrundbild
blau "Hintergrundbild"
install -m 755 "$REPO/system/set-wallpaper" "$HOME/.local/bin/set-wallpaper"
if [ -n "${DISPLAY:-}" ] && "$HOME/.local/bin/set-wallpaper"; then
  :
else
  # Nicht in einer XFCE-Sitzung: beim naechsten Login einmal setzen
  mkdir -p "$HOME/.config/autostart"
  cat > "$HOME/.config/autostart/kali-config-wallpaper.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=kali-config Hintergrundbild
Exec=sh -c '$HOME/.local/bin/set-wallpaper && rm -f $HOME/.config/autostart/kali-config-wallpaper.desktop'
EOF
  echo "  Wird beim naechsten Login gesetzt."
fi

# ---------------------------------------------------------------- Standard-Programme
blau "Standard-Browser: Brave, Standard-Shell: zsh"
xdg-settings set default-web-browser brave-browser.desktop 2>/dev/null || warn "Standard-Browser nicht gesetzt"
[ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"

# ---------------------------------------------------------------- Entwickler-Tools
blau "Rust (rustup)"
if ! command -v rustup >/dev/null && [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path \
    || warn "rustup fehlgeschlagen"
fi

blau "npm: openwhip"
sudo npm install -g openwhip || warn "openwhip fehlgeschlagen"

blau "Claude Code"
command -v claude >/dev/null || curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code fehlgeschlagen"

blau "tldr-Seiten herunterladen"
tldr --update >/dev/null 2>&1 || true

# ---------------------------------------------------------------- XFCE neu laden
if [ -n "${DISPLAY:-}" ]; then
  blau "XFCE neu laden"
  (xfsettingsd --replace >/dev/null 2>&1 &)
  (xfwm4 --replace >/dev/null 2>&1 &)
  (xfce4-panel >/dev/null 2>&1 &)
fi

blau "Fertig"
if [ ${#FEHLER[@]} -gt 0 ]; then
  echo "Hinweise:"; printf '  - %s\n' "${FEHLER[@]}"
fi
echo "Am besten jetzt einmal ab- und wieder anmelden."
[ -d "$BACKUP" ] && echo "Deine alten Dateien liegen in: $BACKUP"
exit 0
