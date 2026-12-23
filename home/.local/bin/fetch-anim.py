#!/usr/bin/env python3
"""fastfetch mit animiertem Logo: eine blaue Farbwelle läuft über das Logo."""
import getpass, math, os, re, socket, subprocess, sys, time

DAUER = 2.5      # Sekunden Animation
FPS = 30
# Farbverlauf (dunkel -> hell)
FARBEN = [(10, 40, 60), (30, 124, 168), (58, 160, 208), (140, 220, 255)]
ENDFARBE = (30, 124, 168)

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def zerlege(zeile):
    """Zeile -> Liste von (zeichen, aktiver_sgr_code)."""
    out, sgr, pos = [], "", 0
    for m in ANSI.finditer(zeile):
        for ch in zeile[pos:m.start()]:
            out.append((ch, sgr))
        code = m.group(0)
        if code.endswith("m"):
            sgr = "" if code in ("\x1b[m", "\x1b[0m") else sgr + code
        pos = m.end()
    for ch in zeile[pos:]:
        out.append((ch, sgr))
    return out


def mische(t):
    t = max(0.0, min(1.0, t)) * (len(FARBEN) - 1)
    i = min(int(t), len(FARBEN) - 2)
    f = t - i
    a, b = FARBEN[i], FARBEN[i + 1]
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))


def zeichne(zeilen, logo_breite, zeit, ende=False):
    teile = []
    for y, zeile in enumerate(zeilen):
        buf = []
        for x, (ch, sgr) in enumerate(zeile):
            if x < logo_breite:
                if ch == " ":
                    buf.append("\x1b[0m ")
                    continue
                if ende:
                    r, g, b = ENDFARBE
                else:
                    welle = math.sin(x * 0.12 + y * 0.35 - zeit * 5)
                    r, g, b = mische(0.5 + 0.5 * welle)
                buf.append(f"\x1b[0;1;38;2;{r};{g};{b}m{ch}")
            else:
                buf.append(f"\x1b[0m{sgr}{ch}")
        teile.append("".join(buf) + "\x1b[0m\x1b[K")
    return "\n".join(teile)


def cursor_zeile():
    """Fragt das Terminal nach der aktuellen Cursor-Zeile (1-basiert)."""
    import termios, tty, select
    fd = os.open("/dev/tty", os.O_RDWR)
    alt = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        os.write(fd, b"\x1b[6n")
        antwort = b""
        while select.select([fd], [], [], 0.3)[0]:
            antwort += os.read(fd, 32)
            if antwort.endswith(b"R"):
                break
        m = re.search(rb"\[(\d+);(\d+)R", antwort)
        return int(m.group(1)) if m else None
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, alt)
        os.close(fd)


def logo_bild(zeilen, breite, zeit, oben, ende=False):
    """Zeichnet nur den Logo-Bereich an absoluter Position, Cursor bleibt wo er ist."""
    teile = ["\x1b7"]
    for y, zeile in enumerate(zeilen):
        teile.append(f"\x1b[{oben + y};1H")
        for x, (ch, _) in enumerate(zeile[:breite]):
            if ch == " ":
                teile.append("\x1b[C")
                continue
            if ende:
                r, g, b = ENDFARBE
            else:
                welle = math.sin(x * 0.12 + y * 0.35 - zeit * 5)
                r, g, b = mische(0.5 + 0.5 * welle)
            teile.append(f"\x1b[0;1;38;2;{r};{g};{b}m{ch}")
    teile.append("\x1b[0m\x1b8")
    return "".join(teile)


def main():
    try:
        roh = subprocess.run(["fastfetch", "--pipe", "false"],
                             capture_output=True, text=True).stdout
    except FileNotFoundError:
        print("fastfetch nicht gefunden")
        return
    zeilen = [zerlege(z) for z in roh.rstrip("\n").split("\n")]

    titel = f"{getpass.getuser()}@{socket.gethostname()}"
    breite = 0
    for z in zeilen:
        text = "".join(ch for ch, _ in z)
        if titel in text:
            breite = text.index(titel)
            break

    if not sys.stdout.isatty() or not breite:
        sys.stdout.write(roh)
        return

    # Erstes Bild sofort ausgeben
    sys.stdout.write(zeichne(zeilen, breite, 0) + "\n")
    sys.stdout.flush()

    try:
        unten = cursor_zeile()
    except Exception:
        unten = None
    if not unten:
        return
    oben = unten - len(zeilen)
    if oben < 1:
        return

    # Animation im Hintergrund, Eingabezeile ist sofort frei
    try:
        fd = os.open("/dev/tty", os.O_WRONLY)
    except OSError:
        return
    if os.fork() != 0:
        os.close(fd)
        return
    os.setsid()
    import signal
    signal.signal(signal.SIGHUP, signal.SIG_IGN)
    try:
        start = time.time()
        while (jetzt := time.time() - start) < DAUER:
            os.write(fd, logo_bild(zeilen, breite, jetzt, oben).encode())
            time.sleep(1 / FPS)
        os.write(fd, logo_bild(zeilen, breite, 0, oben, ende=True).encode())
    except Exception:
        pass
    os._exit(0)


if __name__ == "__main__":
    main()
