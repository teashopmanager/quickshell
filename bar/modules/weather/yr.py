#!/usr/bin/env python3
"""
yr.py
------------------------------------------------------------
Weather from MET Norway (yr.no) for the bar's weather module. Run it for the
bar (prints one JSON line) or import it (forecast.py does).

    yr.py [where] [name]      bar JSON; where = "lat,lon", a city, or empty (IP)
    yr.py search <text>       places matching text, as a JSON list

RESPONSIBILITY:
- Finds the place: coordinates as given (Setup › System › Location saves
  them), a city name via OpenStreetMap Nominatim, or your IP location via
  ipinfo.io. Lookups are cached (city forever, IP for 6 hours).
- Searches places for the Location window. Nominatim's rules: at most one
  request per second and no search-as-you-type (the window searches on Enter).
- Fetches locationforecast/2.0/complete and sunrise/3.0 the way the MET
  terms ask (https://api.met.no/doc/TermsOfService): an identifying
  User-Agent, at most 4 decimals, a cache that only asks again after
  "Expires" and then with If-Modified-Since (unchanged = 304, no data).
- Turns yr symbol codes into Nerd Font glyphs and text.

HOW TO MODIFY:
- CONTACT: your e-mail or a URL. MET Norway and Nominatim require it.
- ADD A SYMBOL: add the yr code (without _day/_night/_polartwilight) to SYMBOLS.
- ADD A FIELD FOR THE BAR: add it to the dict in bar_json().

NOTE:
- yr has one entry per hour for about 2.5 days, then one per 6 hours.
- Without network the last cached forecast is used.
- Prints {"error": "..."} and exits 1 when there is nothing to show.
"""

import calendar
import email.utils
import gzip
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime

# Required by MET Norway and Nominatim, so they can contact you instead of blocking you.
CONTACT = "hbackman04@gmail.com"
USER_AGENT = f"hampus-quickshell/1.0 {CONTACT}".strip()
SOURCE = "MET Norway (yr.no)"
FORECAST_URL = "https://api.met.no/weatherapi/locationforecast/2.0/complete?lat={lat}&lon={lon}"
SUN_URL = "https://api.met.no/weatherapi/sunrise/3.0/sun?lat={lat}&lon={lon}&date={date}&offset={offset}"
CITY_URL = "https://nominatim.openstreetmap.org/search?format=jsonv2&limit=1&q={q}"
SEARCH_URL = ("https://nominatim.openstreetmap.org/search?format=jsonv2&addressdetails=1"
              "&limit=8&accept-language=sv,en&q={q}")
IP_URL = "https://ipinfo.io/json"
CACHE_DIR = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "quickshell", "weather")
FALLBACK_TTL = 1800  # seconds, when a reply has no Expires header
IP_TTL = 6 * 3600    # seconds; the laptop moves, a city doesn't

# yr symbol code -> (day glyph, night glyph, text).
SYMBOLS = {
    "clearsky": ("\U000F0599", "\U000F0594", "Clear sky"),
    "fair": ("\U000F0595", "\U000F0F31", "Fair"),
    "partlycloudy": ("\U000F0595", "\U000F0F31", "Partly cloudy"),
    "cloudy": ("\U000F0590", "\U000F0590", "Cloudy"),
    "fog": ("\U000F0591", "\U000F0591", "Fog"),
    "lightrainshowers": ("\U000F0597", "\U000F0597", "Light rain showers"),
    "rainshowers": ("\U000F0597", "\U000F0597", "Rain showers"),
    "heavyrainshowers": ("\U000F0596", "\U000F0596", "Heavy rain showers"),
    "lightrain": ("\U000F0597", "\U000F0597", "Light rain"),
    "rain": ("\U000F0597", "\U000F0597", "Rain"),
    "heavyrain": ("\U000F0596", "\U000F0596", "Heavy rain"),
    "lightsleet": ("\U000F067F", "\U000F067F", "Light sleet"),
    "sleet": ("\U000F067F", "\U000F067F", "Sleet"),
    "heavysleet": ("\U000F067F", "\U000F067F", "Heavy sleet"),
    "lightsleetshowers": ("\U000F067F", "\U000F067F", "Light sleet showers"),
    "sleetshowers": ("\U000F067F", "\U000F067F", "Sleet showers"),
    "heavysleetshowers": ("\U000F067F", "\U000F067F", "Heavy sleet showers"),
    "lightsnow": ("\U000F0598", "\U000F0598", "Light snow"),
    "snow": ("\U000F0598", "\U000F0598", "Snow"),
    "heavysnow": ("\U000F0F36", "\U000F0F36", "Heavy snow"),
    "lightsnowshowers": ("\U000F0598", "\U000F0598", "Light snow showers"),
    "snowshowers": ("\U000F0598", "\U000F0598", "Snow showers"),
    "heavysnowshowers": ("\U000F0F36", "\U000F0F36", "Heavy snow showers"),
}
THUNDER_GLYPH = "\U000F0593"


class WeatherError(Exception):
    pass


def symbol(code):
    """'lightrainshowersandthunder_night' -> (glyph, text, kind, night)."""
    if not code:
        return "\U000F0590", "Unknown", "cloudy", False
    base, _, part = code.partition("_")
    night = part in ("night", "polartwilight")
    if "thunder" in base:
        plain = base.replace("andthunder", "")
        text = SYMBOLS.get(plain, (0, 0, "Rain"))[2] + " and thunder"
        return THUNDER_GLYPH, text, "thunder", night
    day_glyph, night_glyph, text = SYMBOLS.get(base, SYMBOLS["cloudy"])
    return (night_glyph if night else day_glyph), text, base, night


# --- HTTP with the cache MET asks for -------------------------------------

def _cache_path(name):
    safe = "".join(c if c.isalnum() or c in ".-_" else "_" for c in name)
    return os.path.join(CACHE_DIR, safe + ".json")


def _load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return None


def _save(path, entry):
    os.makedirs(CACHE_DIR, exist_ok=True)
    with open(path + ".tmp", "w") as f:
        json.dump(entry, f)
    os.replace(path + ".tmp", path)


def _expires(headers, ttl):
    value = headers.get("Expires") if headers else None
    if value:
        try:
            return email.utils.parsedate_to_datetime(value).timestamp()
        except (TypeError, ValueError):
            pass
    return time.time() + ttl


def get_json(url, cache_name, ttl=FALLBACK_TTL, honor_expires=True):
    """GET url as JSON, cached. Uses the cache while valid and when offline."""
    path = _cache_path(cache_name)
    cache = _load(path)
    if cache and time.time() < cache.get("expires", 0):
        return cache["data"]

    headers = {"User-Agent": USER_AGENT, "Accept-Encoding": "gzip", "Accept": "application/json"}
    if cache and cache.get("lastModified"):
        headers["If-Modified-Since"] = cache["lastModified"]
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=15) as reply:
            body = reply.read()
            if reply.headers.get("Content-Encoding") == "gzip":
                body = gzip.decompress(body)
            data = json.loads(body)
            _save(path, {
                "data": data,
                "expires": _expires(reply.headers if honor_expires else None, ttl),
                "lastModified": reply.headers.get("Last-Modified"),
            })
            return data
    except urllib.error.HTTPError as error:
        if error.code == 304 and cache:
            cache["expires"] = _expires(error.headers if honor_expires else None, ttl)
            _save(path, cache)
            return cache["data"]
        if cache:
            return cache["data"]
        hint = " (check CONTACT in yr.py)" if error.code == 403 else ""
        raise WeatherError(f"{urllib.parse.urlsplit(url).netloc} answered {error.code}{hint}")
    except (urllib.error.URLError, TimeoutError, OSError, ValueError) as error:
        if cache:
            return cache["data"]
        raise WeatherError(f"no connection ({getattr(error, 'reason', error)})")


# --- Place ----------------------------------------------------------------

def _nominatim_pause():
    """Nominatim allows one request per second; waits if the last one was sooner."""
    stamp = os.path.join(CACHE_DIR, "nominatim-last")
    os.makedirs(CACHE_DIR, exist_ok=True)
    try:
        wait = 1.1 - (time.time() - os.path.getmtime(stamp))
        if wait > 0:
            time.sleep(wait)
    except OSError:
        pass
    with open(stamp, "w"):
        pass


def _detail(address):
    """'Täby kommun, Stockholms län, Sverige' from Nominatim's address block."""
    keys = ("municipality", "city", "town", "county", "state", "country")
    parts = []
    for key in keys:
        value = address.get(key)
        if value and value not in parts:
            parts.append(value)
    return ", ".join(parts[:3])


def search(text):
    """Places for the Location window: [{name, detail, lat, lon}]."""
    text = " ".join(text.split())
    if not text:
        return []
    if not _load(_cache_path("search-" + text.lower())):
        _nominatim_pause()
    found = get_json(SEARCH_URL.format(q=urllib.parse.quote(text)), "search-" + text.lower(),
                     ttl=7 * 86400, honor_expires=False)
    places = []
    for item in found:
        lat, lon = round(float(item["lat"]), 4), round(float(item["lon"]), 4)
        if any(p["lat"] == lat and p["lon"] == lon for p in places):
            continue
        places.append({
            "name": item.get("name") or item.get("display_name", "").split(",")[0],
            "detail": _detail(item.get("address", {})),
            "lat": lat,
            "lon": lon,
        })
    return places


def locate(city="", name=""):
    """Returns (lat, lon, place name), rounded to the 4 decimals MET accepts."""
    city = city.strip()
    parts = city.split(",")
    if len(parts) == 2:
        try:
            return round(float(parts[0]), 4), round(float(parts[1]), 4), name
        except ValueError:
            pass
    if city:
        if not _load(_cache_path("city-" + city.lower())):
            _nominatim_pause()
        found = get_json(CITY_URL.format(q=urllib.parse.quote(city)), "city-" + city.lower(),
                         ttl=10 * 365 * 86400, honor_expires=False)
        if not found:
            raise WeatherError(f"could not find the city \"{city}\"")
        lat, lon = float(found[0]["lat"]), float(found[0]["lon"])
        name = found[0].get("name") or city
    else:
        found = get_json(IP_URL, "ip-location", ttl=IP_TTL, honor_expires=False)
        try:
            lat, lon = (float(x) for x in found["loc"].split(","))
        except (KeyError, ValueError):
            raise WeatherError("could not find your location; set city in Module.qml")
        name = found.get("city", "")
    return round(lat, 4), round(lon, 4), name


# --- Forecast -------------------------------------------------------------

def iso_epoch(value):
    """'2026-11-12T21:00:00Z' -> epoch seconds."""
    return calendar.timegm(time.strptime(value, "%Y-%m-%dT%H:%M:%SZ"))


def forecast(lat, lon):
    return get_json(FORECAST_URL.format(lat=lat, lon=lon), f"forecast-{lat}-{lon}")


def hours(data):
    """Every forecast entry as a flat dict, in local time."""
    out = []
    for entry in data["properties"]["timeseries"]:
        details = entry["data"]["instant"]["details"]
        period = entry["data"].get("next_1_hours")
        step = 1
        if not period:
            period, step = entry["data"].get("next_6_hours") or {}, 6
        glyph, text, kind, night = symbol(period.get("summary", {}).get("symbol_code"))
        extra = period.get("details", {})
        out.append({
            "time": datetime.fromtimestamp(iso_epoch(entry["time"])),
            "step": step,
            "temperature": details.get("air_temperature", 0.0),
            "wind": details.get("wind_speed", 0.0),
            "gust": details.get("wind_speed_of_gust"),
            "windFrom": details.get("wind_from_direction"),
            "humidity": details.get("relative_humidity", 0.0),
            "uv": details.get("ultraviolet_index_clear_sky"),
            "rain": extra.get("precipitation_amount", 0.0),
            "rainChance": extra.get("probability_of_precipitation"),
            "glyph": glyph,
            "text": text,
            "kind": kind,
            "night": night,
        })
    return out


def current(entries):
    """The latest hour that has started (the first entry can lie in the past)."""
    now = datetime.now()
    started = [e for e in entries if e["time"] <= now]
    return started[-1] if started else entries[0]


def sun(lat, lon, day):
    """(sunrise, sunset) as 'HH:MM' for a date, or (None, None)."""
    offset = datetime.now().astimezone().strftime("%z")
    offset = offset[:3] + ":" + offset[3:]
    try:
        data = get_json(SUN_URL.format(lat=lat, lon=lon, date=day.isoformat(), offset=urllib.parse.quote(offset)),
                        f"sun-{lat}-{lon}-{day.isoformat()}", ttl=86400)
        props = data["properties"]
        pick = lambda key: (props.get(key) or {}).get("time", "")[11:16] or None
        return pick("sunrise"), pick("sunset")
    except (WeatherError, KeyError, TypeError):
        return None, None


def feels_like(temp, wind):
    """Wind chill (the formula yr and SMHI use) at 10 °C or less with wind."""
    kmh = wind * 3.6
    if temp > 10 or kmh < 4.8:
        return temp
    return 13.12 + 0.6215 * temp - 11.37 * kmh ** 0.16 + 0.3965 * temp * kmh ** 0.16


def bar_json(city, name=""):
    lat, lon, place = locate(city, name)
    entries = hours(forecast(lat, lon))
    now = current(entries)
    return {
        "celsius": round(now["temperature"], 1),
        "icon": now["glyph"],
        "condition": now["text"],
        "night": now["night"],
        "place": place,
        "source": SOURCE,
    }


def main():
    if not CONTACT:
        print(json.dumps({"error": "set CONTACT in bar/modules/weather/yr.py (MET Norway requires it)"}))
        return 1
    args = sys.argv[1:]
    try:
        if args[:1] == ["search"]:
            print(json.dumps(search(" ".join(args[1:])), ensure_ascii=False))
        else:
            print(json.dumps(bar_json(*(args + ["", ""])[:2]), ensure_ascii=False))
        return 0
    except (WeatherError, KeyError, IndexError, ValueError) as error:
        print(json.dumps({"error": str(error)}))
        return 1


if __name__ == "__main__":
    sys.exit(main())
