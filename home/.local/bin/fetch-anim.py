#!/usr/bin/env python3
"""fastfetch with an animated logo: a blue colour wave runs across the logo."""
import getpass, math, os, re, socket, subprocess, sys, time

DURATION = 2.5   # seconds of animation
FPS = 30
# colour gradient (dark -> light)
COLOURS = [(10, 40, 60), (30, 124, 168), (58, 160, 208), (140, 220, 255)]
FINAL_COLOUR = (30, 124, 168)

ANSI = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]")


def split_line(line):
    """Line -> list of (char, active_sgr_code)."""
    out, sgr, pos = [], "", 0
    for m in ANSI.finditer(line):
        for ch in line[pos:m.start()]:
            out.append((ch, sgr))
        code = m.group(0)
        if code.endswith("m"):
            sgr = "" if code in ("\x1b[m", "\x1b[0m") else sgr + code
        pos = m.end()
    for ch in line[pos:]:
        out.append((ch, sgr))
    return out


def blend(t):
    t = max(0.0, min(1.0, t)) * (len(COLOURS) - 1)
    i = min(int(t), len(COLOURS) - 2)
    f = t - i
    a, b = COLOURS[i], COLOURS[i + 1]
    return tuple(int(a[k] + (b[k] - a[k]) * f) for k in range(3))


def render(lines, logo_width, t, final=False):
    parts = []
    for y, line in enumerate(lines):
        buf = []
        for x, (ch, sgr) in enumerate(line):
            if x < logo_width:
                if ch == " ":
                    buf.append("\x1b[0m ")
                    continue
                if final:
                    r, g, b = FINAL_COLOUR
                else:
                    wave = math.sin(x * 0.12 + y * 0.35 - t * 5)
                    r, g, b = blend(0.5 + 0.5 * wave)
                buf.append(f"\x1b[0;1;38;2;{r};{g};{b}m{ch}")
            else:
                buf.append(f"\x1b[0m{sgr}{ch}")
        parts.append("".join(buf) + "\x1b[0m\x1b[K")
    return "\n".join(parts)


def cursor_row():
    """Asks the terminal for the current cursor row (1-based)."""
    import termios, tty, select
    fd = os.open("/dev/tty", os.O_RDWR)
    old = termios.tcgetattr(fd)
    try:
        tty.setraw(fd)
        os.write(fd, b"\x1b[6n")
        reply = b""
        while select.select([fd], [], [], 0.3)[0]:
            reply += os.read(fd, 32)
            if reply.endswith(b"R"):
                break
        m = re.search(rb"\[(\d+);(\d+)R", reply)
        return int(m.group(1)) if m else None
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old)
        os.close(fd)


def logo_frame(lines, width, t, top, final=False):
    """Draws only the logo area at an absolute position; the cursor stays where it is."""
    parts = ["\x1b7"]
    for y, line in enumerate(lines):
        parts.append(f"\x1b[{top + y};1H")
        for x, (ch, _) in enumerate(line[:width]):
            if ch == " ":
                parts.append("\x1b[C")
                continue
            if final:
                r, g, b = FINAL_COLOUR
            else:
                wave = math.sin(x * 0.12 + y * 0.35 - t * 5)
                r, g, b = blend(0.5 + 0.5 * wave)
            parts.append(f"\x1b[0;1;38;2;{r};{g};{b}m{ch}")
    parts.append("\x1b[0m\x1b8")
    return "".join(parts)


def main():
    try:
        raw = subprocess.run(["fastfetch", "--pipe", "false"],
                             capture_output=True, text=True).stdout
    except FileNotFoundError:
        print("fastfetch not found")
        return
    lines = [split_line(l) for l in raw.rstrip("\n").split("\n")]

    title = f"{getpass.getuser()}@{socket.gethostname()}"
    width = 0
    for l in lines:
        text = "".join(ch for ch, _ in l)
        if title in text:
            width = text.index(title)
            break

    if not sys.stdout.isatty() or not width:
        sys.stdout.write(raw)
        return

    # print the first frame right away
    sys.stdout.write(render(lines, width, 0) + "\n")
    sys.stdout.flush()

    try:
        bottom = cursor_row()
    except Exception:
        bottom = None
    if not bottom:
        return
    top = bottom - len(lines)
    if top < 1:
        return

    # animate in the background so the prompt is usable immediately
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
        while (now := time.time() - start) < DURATION:
            os.write(fd, logo_frame(lines, width, now, top).encode())
            time.sleep(1 / FPS)
        os.write(fd, logo_frame(lines, width, 0, top, final=True).encode())
    except Exception:
        pass
    os._exit(0)


if __name__ == "__main__":
    main()
