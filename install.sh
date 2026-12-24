#!/usr/bin/env bash
# kali-config – richtet ein frisches Kali (XFCE) so ein wie mein Laptop.
#
#   ./install.sh          fragt, ob alles installiert werden soll oder ob du auswaehlen willst
#   ./install.sh --alles  installiert alles ohne Fragen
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

# ================================================================ Auswahl
# Schluessel | Beschreibung
PROGRAMME=(
  proton-pass    "Proton Pass"
  proton-vpn     "Proton VPN (Flatpak)"
  claude-code    "Claude Code (Terminal)"
  claude-desktop "Claude Desktop"
  anydesk        "AnyDesk"
  btop           "btop – Systemmonitor"
  sensors        "s-tui + lm-sensors – CPU-Last und Temperaturen"
  thefuck        "thefuck – korrigiert den letzten Befehl"
  tldr           "tealdeer (tldr) – kurze Anleitungen"
  lazygit        "lazygit – Git in der Konsole"
  ncdu           "ncdu – Speicherverbrauch"
  fortune        "fortune – zufaellige Sprueche"
  dashboard      "dashboard, temps, cpufreq (mit tmux und btop)"
  rust           "Rust (rustup, cargo)"
  npm            "npm + openwhip"
  freerdp        "FreeRDP 3 – Remote Desktop"
  iphone         "libimobiledevice – iPhone ueber USB"
  i3             "i3-Sitzung (polybar, picom, rofi, feh, tilix)"
)
EINSTELLUNGEN=(
  wallpaper "Hintergrundbild (kali-linux-sn + offsec)"
  theme     "Theme Colloid, blaue Fensterknoepfe/Farben, Papirus, Schriften"
  wezterm   "WezTerm mit Config als Standard-Terminal"
  zsh       "zsh-Config mit Aliasen, zsh als Standard-Shell"
  fastfetch "fastfetch mit Kali-Logo und Animation"
  tmux      "tmux-Config"
  brave     "Brave + Dark Reader + Proton Pass, Standard-Browser"
  librewolf "LibreWolf"
  panel     "XFCE-Panel"
  shortcuts "Tastenkuerzel + Fenster kacheln (kachel)"
  xfce      "Weitere XFCE-Einstellungen (Thunar, Energie, ...)"
  keyboard  "Tastatur-Layout Schweiz (ch)"
)

declare -A W=()
alle_waehlen() { local -n liste=$1; for ((i=0; i<${#liste[@]}; i+=2)); do W[${liste[i]}]=1; done; }
an() { [[ -n "${W[$1]:-}" ]]; }

checkliste() {  # $1 Titel, $2 Text, $3 Name des Arrays
  local -n liste=$3; local args=() out
  for ((i=0; i<${#liste[@]}; i+=2)); do args+=("${liste[i]}" "${liste[i+1]}" ON); done
  out=$(whiptail --title "$1" --separate-output --checklist \
        "$2\n\nLeertaste = an/abwaehlen, Enter = weiter" 24 78 15 "${args[@]}" 3>&1 1>&2 2>&3) || return 1
  while read -r k; do [ -n "$k" ] && W[$k]=1; done <<< "$out"
}

MODUS=alles
if [[ "${1:-}" != "--alles" && "${1:-}" != "-y" ]] && [ -t 0 ]; then
  command -v whiptail >/dev/null || sudo apt-get install -y whiptail
  whiptail --title "kali-config" --yes-button "Alles installieren" --no-button "Auswaehlen" \
    --yesno "Richtet dieses Kali so ein wie mein Laptop.\n\nAlles installieren oder vorher auswaehlen, was du nicht willst?" 12 70
  case $? in 0) MODUS=alles ;; 1) MODUS=auswahl ;; *) echo "Abgebrochen."; exit 0 ;; esac
fi

if [ "$MODUS" = alles ]; then
  alle_waehlen PROGRAMME; alle_waehlen EINSTELLUNGEN
else
  checkliste "1/2: Programme und Tools" "Was soll installiert werden?" PROGRAMME || { echo "Abgebrochen."; exit 0; }
  checkliste "2/2: Einstellungen und Aussehen" "Was soll eingerichtet werden?" EINSTELLUNGEN || { echo "Abgebrochen."; exit 0; }
  if [ ${#W[@]} -eq 0 ]; then echo "Nichts ausgewaehlt."; exit 0; fi
  whiptail --title "kali-config" --yesno "${#W[@]} Punkte ausgewaehlt. Jetzt installieren?" 8 60 || { echo "Abgebrochen."; exit 0; }
fi

blau "Ausgewaehlt: ${!W[*]}"
sudo -v || exit 1
# sudo waehrend der Installation wach halten
while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done 2>/dev/null &

# ================================================================ Paketquellen
blau "Paketquellen"
sudo apt-get update
sudo apt-get install -y curl gnupg ca-certificates git python3
sudo mkdir -p -m 755 /etc/apt/keyrings

if an brave; then
  sudo curl -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg \
    https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
  sudo cp "$REPO/system/brave-browser-release.sources" /etc/apt/sources.list.d/
fi
if an librewolf; then
  sudo apt-get install -y extrepo && sudo extrepo enable librewolf || warn "extrepo konnte LibreWolf nicht aktivieren"
fi
if an claude-desktop; then
  sudo curl -fsSLo /usr/share/keyrings/claude-desktop-archive-keyring.asc https://downloads.claude.ai/claude-desktop/key.asc
  sudo cp "$REPO/system/claude-desktop.list" /etc/apt/sources.list.d/
fi
if an anydesk; then
  sudo curl -fsSLo /etc/apt/keyrings/keys.anydesk.com.asc https://keys.anydesk.com/repos/DEB-GPG-KEY
  sudo cp "$REPO/system/anydesk-stable.list" /etc/apt/sources.list.d/
fi
sudo apt-get update

# ================================================================ Pakete
PAKETE=()
an claude-desktop && PAKETE+=(claude-desktop)
an anydesk     && PAKETE+=(anydesk)
an proton-vpn  && PAKETE+=(flatpak)
an btop        && PAKETE+=(btop)
an sensors     && PAKETE+=(s-tui lm-sensors linux-cpupower)
an thefuck     && PAKETE+=(thefuck)
an tldr        && PAKETE+=(tealdeer)
an lazygit     && PAKETE+=(lazygit)
an ncdu        && PAKETE+=(ncdu)
an fortune     && PAKETE+=(fortune)
an dashboard   && PAKETE+=(tmux btop lm-sensors)
an npm         && PAKETE+=(npm)
an freerdp     && PAKETE+=(freerdp3-x11)
an iphone      && PAKETE+=(libimobiledevice-utils usbmuxd)
an i3          && PAKETE+=(kali-desktop-i3 polybar picom feh rofi tilix)
an theme       && PAKETE+=(fonts-firacode fonts-cantarell papirus-icon-theme)
an wezterm     && PAKETE+=(flatpak)
an zsh         && PAKETE+=(zsh)
an fastfetch   && PAKETE+=(fastfetch)
an tmux        && PAKETE+=(tmux)
an brave       && PAKETE+=(brave-browser)
an librewolf   && PAKETE+=(librewolf)
an panel       && PAKETE+=(xfce4-whiskermenu-plugin xfce4-genmon-plugin xfce4-cpugraph-plugin xfce4-pulseaudio-plugin kali-themes)
an shortcuts   && PAKETE+=(xdotool wmctrl x11-utils x11-xserver-utils)

if [ ${#PAKETE[@]} -gt 0 ]; then
  VORHANDEN=()
  for p in $(printf '%s\n' "${PAKETE[@]}" | sort -u); do
    if apt-cache show "$p" >/dev/null 2>&1; then VORHANDEN+=("$p"); else warn "Paket nicht gefunden: $p"; fi
  done
  blau "Installiere ${#VORHANDEN[@]} Pakete"
  sudo apt-get install -y "${VORHANDEN[@]}" || warn "apt install hatte Fehler"
fi

# ================================================================ Programme ausserhalb von apt
if an proton-pass && ! dpkg -s proton-pass >/dev/null 2>&1; then
  blau "Proton Pass"
  TMP=$(mktemp -d)
  if curl -fsSLo "$TMP/ProtonPass.deb" https://proton.me/download/PassDesktop/linux/x64/ProtonPass.deb; then
    sudo apt-get install -y "$TMP/ProtonPass.deb" || warn "Proton Pass konnte nicht installiert werden"
  else
    warn "Proton Pass Download fehlgeschlagen"
  fi
  rm -rf "$TMP"
fi

if an proton-vpn || an wezterm; then
  sudo flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
fi
if an proton-vpn; then
  blau "Proton VPN (Flatpak)"
  sudo flatpak install -y flathub com.protonvpn.www || warn "Proton-VPN-Flatpak fehlgeschlagen"
fi

if an wezterm; then
  blau "WezTerm (Flatpak) als Standard-Terminal"
  sudo flatpak install -y flathub org.wezfurlong.wezterm || warn "WezTerm-Flatpak fehlgeschlagen"
  sudo install -m 755 "$REPO/system/wezterm-wrapper" /usr/local/bin/wezterm
  sudo update-alternatives --install /usr/bin/x-terminal-emulator x-terminal-emulator /usr/local/bin/wezterm 60
  sudo update-alternatives --set x-terminal-emulator /usr/local/bin/wezterm
fi

if an brave; then
  blau "Brave: Dark Reader und Proton Pass"
  sudo mkdir -p /etc/brave/policies/managed
  sudo cp "$REPO/system/brave-policy.json" /etc/brave/policies/managed/kali-config.json
fi

if an keyboard; then
  blau "Tastatur-Layout: Schweiz (ch)"
  sudo sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="ch"/' /etc/default/keyboard
  [ -n "${DISPLAY:-}" ] && setxkbmap ch
fi

# ================================================================ Dateien ins Home
# kopiere <Pfad relativ zu home/> ...   (Ordner oder Dateien; Altes kommt ins Backup)
kopiere() {
  local rel f ziel
  for rel in "$@"; do
    [ -e "$REPO/home/$rel" ] || { warn "fehlt im Repo: $rel"; continue; }
    while read -r f; do
      ziel="$HOME/$f"
      if [ -e "$ziel" ]; then mkdir -p "$BACKUP/$(dirname "$f")"; cp -a "$ziel" "$BACKUP/$f"; fi
      mkdir -p "$(dirname "$ziel")"
      cp "$REPO/home/$f" "$ziel"
      grep -q __HOME__ "$ziel" 2>/dev/null && sed -i "s#__HOME__#$HOME#g" "$ziel"
    done < <(cd "$REPO/home" && find "$rel" -type f)
  done
}
XML=.config/xfce4/xfconf/xfce-perchannel-xml
helper() {  # helper <Schluessel> <Wert> in ~/.config/xfce4/helpers.rc
  local d="$HOME/.config/xfce4/helpers.rc"; mkdir -p "$(dirname "$d")"; touch "$d"
  if grep -q "^$1=" "$d"; then sed -i "s#^$1=.*#$1=$2#" "$d"; else echo "$1=$2" >> "$d"; fi
}

blau "Konfiguration kopieren"
XFCONF=0
for k in theme panel shortcuts xfce; do an $k && XFCONF=1; done
if [ $XFCONF = 1 ]; then
  # XFCE-Einstellungsdienst stoppen, sonst ueberschreibt er die neuen Dateien
  xfce4-panel --quit >/dev/null 2>&1
  pkill -x xfconfd 2>/dev/null; sleep 1
fi

if an theme; then
  kopiere .themes/Colloid-Teal-Dark .themes/Colloid-Teal-Dark-Blau .themes/Colloid-Teal-Dark-hdpi \
          .themes/Colloid-Teal-Dark-xhdpi .config/gtk-3.0/gtk.css $XML/xsettings.xml $XML/xfwm4.xml
fi
an wezterm   && { kopiere .config/wezterm/wezterm.lua; helper TerminalEmulator wezterm; }
an zsh       && kopiere .zshrc
an fastfetch && kopiere .config/fastfetch/config.jsonc .local/bin/fetch-anim.py
an tmux      && kopiere .tmux.conf
an dashboard && kopiere .local/bin/dashboard .local/bin/temps .local/bin/cpufreq
an i3        && kopiere .config/i3/config
an shortcuts && kopiere $XML/xfce4-keyboard-shortcuts.xml .local/bin/kachel .local/bin/lock-sleep.sh
if an xfce; then
  for f in catfish keyboards ristretto thunar xfce4-notifyd xfce4-power-manager xfce4-screensaver \
           xfce4-settings-editor xfce4-taskmanager xfce4-terminal; do kopiere "$XML/$f.xml"; done
fi
if an panel; then
  kopiere $XML/xfce4-panel.xml .config/xfce4/panel
  if ! an claude-desktop; then
    # Claude-Knopf (plugin-6) aus dem Panel nehmen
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

if an zsh; then
  [ "$(getent passwd "$USER" | cut -d: -f7)" = /usr/bin/zsh ] || sudo chsh -s /usr/bin/zsh "$USER"
fi

# ================================================================ Hintergrundbild
if an wallpaper; then
  blau "Hintergrundbild"
  mkdir -p "$HOME/Pictures/wallpaper" "$HOME/.local/bin"
  cp "$REPO"/wallpapers/* "$HOME/Pictures/wallpaper/"
  install -m 755 "$REPO/system/set-wallpaper" "$HOME/.local/bin/set-wallpaper"
  if ! { [ -n "${DISPLAY:-}" ] && "$HOME/.local/bin/set-wallpaper"; }; then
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
fi

if an brave; then
  xdg-settings set default-web-browser brave-browser.desktop 2>/dev/null || warn "Standard-Browser nicht gesetzt"
  helper WebBrowser brave-browser
fi

# ================================================================ Entwickler-Tools
if an rust || an zsh; then
  grep -q 'cargo/env' "$HOME/.zshenv" 2>/dev/null || echo '[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"' >> "$HOME/.zshenv"
fi
if an rust && ! command -v rustup >/dev/null && [ ! -x "$HOME/.cargo/bin/rustup" ]; then
  blau "Rust (rustup)"
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path || warn "rustup fehlgeschlagen"
fi
if an npm; then
  blau "npm: openwhip"
  sudo npm install -g openwhip || warn "openwhip fehlgeschlagen"
fi
if an claude-code && ! command -v claude >/dev/null && [ ! -x "$HOME/.local/bin/claude" ]; then
  blau "Claude Code"
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code fehlgeschlagen"
fi
an tldr && { tldr --update >/dev/null 2>&1 || true; }

# ================================================================ XFCE neu laden
if [ $XFCONF = 1 ] && [ -n "${DISPLAY:-}" ]; then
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
