"""Steer the Defold Linux smoke run using the game's on-screen touch joystick."""
import math
import re
import subprocess
import sys
import time
from pathlib import Path


def xdotool(*args):
    subprocess.run(("xdotool", *map(str, args)), check=True)


def walk(window, log, x, y, stick_x, stick_y, stop_event=None):
    xdotool("mousemove", "--window", window, stick_x, stick_y, "mousedown", "1")
    try:
        deadline = time.monotonic() + 7
        while time.monotonic() < deadline:
            events = log.read_text()
            if stop_event and stop_event in events:
                return

            positions = re.findall(r"SR_DUNGEON_POS (-?[\d.]+) (-?[\d.]+)", events)
            if not positions:
                time.sleep(.05)
                continue
            px, py = map(float, positions[-1])
            dx, dy = x - px, y - py
            distance = math.hypot(dx, dy)
            if distance < 5:
                return

            # Slow down near a turn so we stay inside the next corridor.
            offset = min(48, 10 + distance * 1.15)
            xdotool("mousemove", "--window", window,
                    round(stick_x + dx * offset / distance),
                    round(stick_y - dy * offset / distance))
            time.sleep(.075)
        raise RuntimeError(f"Не удалось дойти до {x}, {y}")
    finally:
        xdotool("mouseup", "1")
        time.sleep(.08)


def wait_for(log, event, timeout=16):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        if event in log.read_text():
            return
        time.sleep(.05)
    raise RuntimeError(f"Движок не зарегистрировал {event}")


def main():
    window, log_path, route_path, boss_frame, stick_y = sys.argv[1:]
    log = Path(log_path)
    for line in Path(route_path).read_text().splitlines():
        x, y, room, kind = line.split()
        event = "SR_DUNGEON_ROOM_ENTERED " + room + "\n"
        walk(window, log, int(x), int(y), 92, int(stick_y),
             event if kind == "boss" else None)
        if kind in {"combat", "elite"}:
            wait_for(log, "SR_DUNGEON_ROOM_DEFEATED " + room + "\n")
        elif kind == "boss":
            wait_for(log, event)
            wait_for(log, "SR_BOSS_TELEGRAPH_READY")
            # The log is written during update. Let Defold draw the warning before capture.
            time.sleep(.15)
            subprocess.run(("import", "-window", window, boss_frame), check=True)


if __name__ == "__main__":
    main()
