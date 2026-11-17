#!/usr/bin/env python3
"""
forecast.py
------------------------------------------------------------
Readable 3-day forecast in the terminal, one column per hour (opened by a
right click on the bar's weather module).

    forecast.py [where] [c|f] [name]   where = "lat,lon", a city, or empty (IP)

Draws "now" (temperature, feels like, wind, humidity, rain, UV, sun) and one
card per day with time, weather, temperature and rain for every hour,
12 hours per row. Data and place come from yr.py (MET Norway / yr.no).
Uses the terminal's own 16 colors, so it follows the Kitty theme.

HOW TO MODIFY:
- ADD A ROW TO THE DAY CARDS: build it in day_card() like `temps` and add it to `rows`.
- CHANGE HOW MANY HOURS PER ROW: PER_ROW (CELL * PER_ROW is the card width).
- CHANGE THE NUMBER OF DAYS: DAYS.

NOTE:
- yr has hourly data for about 2.5 days. After that the entries are 6 hours
  apart; those columns get a dim "6h" under the time.
"""

import sys
from datetime import date, datetime, timedelta

import yr

CITY = sys.argv[1] if len(sys.argv) > 1 else ""
FAHRENHEIT = len(sys.argv) > 2 and sys.argv[2] == "f"
NAME = sys.argv[3] if len(sys.argv) > 3 else ""
DAYS = 3
CELL = 6       # width of one hour column
PER_ROW = 12   # hours per row
INNER = CELL * PER_ROW

# ANSI styles (16-color, so the terminal theme decides the real colors).
RESET, BOLD, DIM = "\033[0m", "\033[1m", "\033[2m"
BLUE, CYAN, GREEN, YELLOW, RED, MAGENTA = (f"\033[{n}m" for n in (34, 36, 32, 33, 31, 35))

KIND_COLORS = {"clearsky": YELLOW, "fair": YELLOW, "partlycloudy": YELLOW, "thunder": MAGENTA}
DIRECTIONS = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
              "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]


def clean(text):
    # Drops control characters so text from the network can't send terminal codes.
    return "".join(ch for ch in str(text) if ch.isprintable())


def color_of(entry):
    kind = entry["kind"]
    if entry["night"] and kind in ("clearsky", "fair", "partlycloudy"):
        return BLUE
    if kind in KIND_COLORS:
        return KIND_COLORS[kind]
    if "snow" in kind or "sleet" in kind:
        return CYAN
    if "rain" in kind:
        return BLUE
    return DIM


def degrees(celsius):
    return round(celsius * 9 / 5 + 32) if FAHRENHEIT else round(celsius)


def unit():
    return "°F" if FAHRENHEIT else "°C"


def temp_color(celsius):
    if celsius <= 0:
        return CYAN
    if celsius <= 10:
        return BLUE
    if celsius <= 20:
        return GREEN
    if celsius <= 27:
        return YELLOW
    return RED


def colored_temp(celsius, suffix="°"):
    return f"{temp_color(celsius)}{degrees(celsius)}{suffix}{RESET}"


def wind(speed):
    return f"{round(speed * 2.237)} mph" if FAHRENHEIT else f"{round(speed)} m/s"


def direction(deg):
    return "" if deg is None else DIRECTIONS[round(deg / 22.5) % 16]


def visible_len(text):
    # Length without ANSI codes.
    out, skip = 0, False
    for ch in text:
        if ch == "\033":
            skip = True
        elif skip and ch == "m":
            skip = False
        elif not skip:
            out += 1
    return out


def pad(text, width):
    return text + " " * max(0, width - visible_len(text))


def box_top(title):
    title = f" {title.strip()} "
    return f"{DIM}╭─{RESET}{BOLD}{title}{RESET}{DIM}{'─' * (INNER - visible_len(title))}╮{RESET}"


def box_row(text=""):
    return f"{DIM}│{RESET} {pad(text, INNER)}{DIM}│{RESET}"


def box_bottom():
    return f"{DIM}╰{'─' * (INNER + 1)}╯{RESET}"


def rain_cell(entry):
    chance = entry["rainChance"]
    if chance is not None:
        chance = round(chance)
        return f"{BLUE if chance >= 50 else DIM}{chance}%{RESET}" if chance else f"{DIM}·{RESET}"
    amount = entry["rain"]
    return f"{BLUE}{amount:g}mm{RESET}" if amount else f"{DIM}·{RESET}"


def day_card(label, day, entries):
    temps_today = [e["temperature"] for e in entries]
    high, low = max(temps_today), min(temps_today)
    title = (f"{label} {DIM}{day.strftime('%a %d %b' if label else '%A %d %b')}{RESET}{BOLD}  "
             f"{colored_temp(high)}{BOLD} / {colored_temp(low)}")
    lines = ["  " + box_top(title)]
    for start in range(0, len(entries), PER_ROW):
        chunk = entries[start:start + PER_ROW]
        times = icons = temps = rain = ""
        for entry in chunk:
            step = f"{DIM}+{entry['step']}h{RESET}" if entry["step"] > 1 else ""
            times += pad(f"{DIM}{entry['time'].hour:02d}{RESET}{step}", CELL)
            icons += pad(f"{color_of(entry)}{entry['glyph']}{RESET}", CELL)
            temps += pad(colored_temp(entry["temperature"]), CELL)
            rain += pad(rain_cell(entry), CELL)
        if start:
            lines.append("  " + box_row())
        rows = [times, icons, temps, rain]
        lines += ["  " + box_row(row) for row in rows]
    lines.append("  " + box_bottom())
    return lines


def main():
    if not yr.CONTACT:
        print(f"\n  {RED}Set CONTACT in yr.py first{RESET} (MET Norway requires it).\n")
        return
    try:
        lat, lon, place = yr.locate(CITY, NAME)
        entries = yr.hours(yr.forecast(lat, lon))
    except yr.WeatherError as error:
        print(f"\n  {RED}Could not get the weather:{RESET} {error}\n")
        return

    now = yr.current(entries)
    today = date.today()
    rest_of_today = [e for e in entries if e["time"].date() == today and e["time"] >= now["time"]]
    sunrise, sunset = yr.sun(lat, lon, today)

    # --- Now -------------------------------------------------------
    print()
    print(f"  {BOLD}{clean(place) or f'{lat}, {lon}'}{RESET}")
    print()
    print(f"  {color_of(now)}{now['glyph']}{RESET}  {BOLD}{colored_temp(now['temperature'], unit())}{RESET}"
          f"   {now['text']}")
    if rest_of_today:
        temps = [e["temperature"] for e in rest_of_today]
        print(f"     {DIM}feels like{RESET} {degrees(yr.feels_like(now['temperature'], now['wind']))}{unit()}"
              f"   {DIM}high{RESET} {degrees(max(temps))}{unit()}"
              f"   {DIM}low{RESET} {degrees(min(temps))}{unit()}")
    print()
    gust = f" {DIM}(gusts {wind(now['gust'])}){RESET}" if now["gust"] else ""
    uv = f"    {YELLOW}\U000F0599{RESET} UV {now['uv']:.0f}" if now["uv"] is not None else ""
    print(f"  {CYAN}\U000F059D{RESET} {wind(now['wind'])} {direction(now['windFrom'])}{gust}"
          f"    {BLUE}\U000F058E{RESET} {round(now['humidity'])}%"
          f"    {BLUE}\U000F0597{RESET} {now['rain']:g} mm{uv}")
    if sunrise or sunset:
        print(f"  {YELLOW}\U000F059C{RESET} {sunrise or '--:--'}"
              f"    {MAGENTA}\U000F059B{RESET} {sunset or '--:--'}")
    print()

    # --- One card per day ------------------------------------------
    names = ["Today", "Tomorrow"]
    for index in range(DAYS):
        day = today + timedelta(days=index)
        day_entries = rest_of_today if index == 0 else [e for e in entries if e["time"].date() == day]
        if not day_entries:
            continue
        label = names[index] if index < len(names) else ""
        for line in day_card(label, day, day_entries):
            print(line)
    print(f"  {DIM}rain chance on the bottom row · weather from {yr.SOURCE}{RESET}")
    print()


if __name__ == "__main__":
    main()
