# kali-config

Richtet ein frisches Kali Linux (XFCE) so ein wie meinen Laptop.

```bash
git clone https://github.com/hitzjano/kali-config && ./kali-config/install.sh
```

Zuerst kommt eine Frage: **Alles installieren** oder **Auswählen**. Bei „Auswählen“ siehst du zwei Listen. In der ersten stehen die Programme und Tools, in der zweiten die Einstellungen und das Aussehen. Alles ist vorausgewählt, mit der Leertaste wählst du ab, was du nicht willst. Ohne Fragen geht es mit `./kali-config/install.sh --alles`.

Am besten in einer laufenden XFCE-Sitzung starten, als normaler Benutzer (nicht mit sudo). Danach einmal ab- und wieder anmelden. Dateien, die schon da waren, kommen vorher nach `~/.kali-config-backup-<datum>`.

## Was eingerichtet wird

**Aussehen**
- Hintergrundbild `kali-linux-sn.jpg` (dazu `offsec-wallpaper_man.jpg` in `~/Pictures/wallpaper`)
- GTK-Theme Colloid-Teal-Dark, Fensterrahmen Colloid-Teal-Dark-Blau (blaue Fensterknöpfe)
- Eigene Farben in `gtk.css`: blaue Auswahl und blaues Thunar
- Icons Papirus-Dark, Schriften Fira Code und Cantarell

**Terminal**
- WezTerm (Flatpak) als Standard-Terminal mit eigener `wezterm.lua`:
  - Farbschema Isotope dark mit Hintergrund `#0b0f14` und blauem Cursor
  - durchsichtig, wenn das Fenster keinen Fokus hat
  - F7: zum nächsten Favoriten-Farbschema
  - F8: Farbschema nach Nummer wählen
  - F9/F10: alle dunklen Farbschemen durchblättern
- zsh mit Aliasen und `thefuck`
- fastfetch mit Kali-Logo und animierter Farbwelle (`fetch-anim.py`)
- tmux: Maus an, ohne Statusleiste, mit blauen Rahmen

**Browser**
- Brave als Standard-Browser, mit Dark Reader und Proton Pass
- LibreWolf

**Apps**
- Claude Desktop, mit Knopf im Panel
- Proton Pass
- Proton VPN (Flatpak)
- AnyDesk

**XFCE**
- Panel, Tastenkürzel, Thunar, Energieverwaltung, Bildschirmschoner, Benachrichtigungen
- Tastatur-Layout Schweiz (`ch`)
- Fenster kacheln: `Super+Alt+1/2/3` für Drittel, `Super+Alt+U/I/J/K` für Viertel
- `Super+L` sperrt den Bildschirm und geht in den Schlafmodus
- i3-Konfiguration als zweite Sitzung

**Terminal-Tools**

| Tool | Wofür |
|---|---|
| `btop` | Systemmonitor |
| `s-tui`, `sensors` | CPU-Last und Temperaturen |
| `thefuck` | letzten falschen Befehl korrigieren |
| `tldr` | kurze Anleitungen zu Befehlen |
| `lazygit` | Git in der Konsole |
| `ncdu` | Speicherverbrauch anzeigen |
| `fortune` | zufällige Sprüche |
| `dashboard` | tmux mit btop, Temperaturen, CPU-Frequenz und einer Shell |
| `temps`, `cpufreq` | Live-Anzeige der Temperaturen und CPU-Frequenzen |
| `claude` | Claude Code |
| `rustup`/`cargo`, `npm` | Rust und Node, dazu `openwhip` |
| `xdotool`, `wmctrl`, `xfreerdp3`, `idevice*` | Fenstersteuerung, RDP, iPhone über USB |
