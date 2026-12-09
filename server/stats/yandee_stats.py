#!/usr/bin/env python3
"""Yandee anonymous usage counters: receiver, private page and report.

Runs on the site's VPS behind nginx, standard library only.

  serve            listen on 127.0.0.1:8787 (see yandee-stats.service)
  report [DAYS]    print the numbers for the last DAYS days (default 7)

The app (lib/platform/usage_stats.dart) POSTs to /api/stats, once a day,
the counters of the days that have ended:

  {"v": 1, "app": "1.5.0", "platform": "ios", "store": "appstore",
   "days": {"2026-12-08": {"app.open": 3, "scene.zoo.tap.elephant": 9}}}

Only sums are stored: per day and event, and per day how many reports
(= devices that played that day) came from each platform/store/version.
No IP address, header or anything else about the sender is kept.

The private page is /api/stats/view?key=<STATS_KEY>.
"""
import datetime as dt
import hmac
import html
import json
import os
import re
import sqlite3
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

DB_PATH = os.environ.get("STATS_DB", "/var/lib/yandee-stats/stats.db")
KEY = os.environ.get("STATS_KEY", "")
HOST = os.environ.get("STATS_HOST", "127.0.0.1")
PORT = int(os.environ.get("STATS_PORT", "8787"))

MAX_BODY = 64 * 1024
MAX_EVENTS_PER_DAY = 1000
MAX_COUNT = 100_000
EVENT_RE = re.compile(r"^[a-z0-9_]+(\.[a-z0-9_-]+)*$")
DAY_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
LABEL_RE = re.compile(r"^[a-z0-9._-]{1,20}$")


def connect(path=None):
    db = sqlite3.connect(path or DB_PATH, timeout=10)
    db.executescript(
        """
        CREATE TABLE IF NOT EXISTS counts (
          day TEXT NOT NULL, event TEXT NOT NULL, n INTEGER NOT NULL,
          PRIMARY KEY (day, event));
        CREATE TABLE IF NOT EXISTS devices (
          day TEXT NOT NULL, platform TEXT NOT NULL, store TEXT NOT NULL,
          app TEXT NOT NULL, n INTEGER NOT NULL,
          PRIMARY KEY (day, platform, store, app));
        """
    )
    return db


def _label(value):
    value = str(value or "")
    return value if LABEL_RE.match(value) else "other"


def ingest(db, report, today=None):
    """Adds one report to the sums. Returns the number of days taken."""
    if not isinstance(report, dict) or not isinstance(report.get("days"), dict):
        raise ValueError("bad report")
    today = today or dt.date.today()
    platform, store, app = _label(report.get("platform")), _label(report.get("store")), _label(report.get("app"))
    taken = 0
    with db:
        for day, counts in report["days"].items():
            if not isinstance(day, str) or not DAY_RE.match(day) or not isinstance(counts, dict):
                continue
            try:
                date = dt.date.fromisoformat(day)
            except ValueError:
                continue
            # Phones with a wrong clock: keep only plausible days.
            if not (today - dt.timedelta(days=40) <= date <= today + dt.timedelta(days=1)):
                continue
            rows = [
                (day, event, int(n))
                for event, n in list(counts.items())[:MAX_EVENTS_PER_DAY]
                if isinstance(event, str) and len(event) <= 80 and EVENT_RE.match(event)
                and isinstance(n, int) and not isinstance(n, bool) and 0 < n <= MAX_COUNT
            ]
            if not rows:
                continue
            db.executemany(
                "INSERT INTO counts(day, event, n) VALUES (?,?,?) "
                "ON CONFLICT(day, event) DO UPDATE SET n = n + excluded.n",
                rows,
            )
            db.execute(
                "INSERT INTO devices(day, platform, store, app, n) VALUES (?,?,?,?,1) "
                "ON CONFLICT(day, platform, store, app) DO UPDATE SET n = n + 1",
                (day, platform, store, app),
            )
            taken += 1
    return taken


# ------------------------------------------------------------------ report

SCENES = {
    "home": "Дом", "kitchen": "Кухня", "farm": "Ферма", "street": "Улица",
    "bathroom": "Ванная", "playground": "Площадка", "zoo": "Зоопарк",
    "forest": "Лес", "toys": "Игрушки", "sea": "Море",
}
AREAS = {
    "app": "Запуски", "home": "Главный экран", "scene": "Слова (сцены)",
    "colors": "Цвета (Монстрики)", "shapes": "Фигуры",
    "opposites": "Противоположности", "numbers": "Цифры", "parents": "Для родителей",
}


def summary(db, days=7, today=None):
    today = today or dt.date.today()
    since = (today - dt.timedelta(days=days)).isoformat()
    by_day = db.execute(
        "SELECT d.day, d.n, COALESCE(c.n, 0) FROM "
        "(SELECT day, SUM(n) n FROM devices WHERE day >= ? GROUP BY day) d "
        "LEFT JOIN counts c ON c.day = d.day AND c.event = 'app.open' ORDER BY d.day DESC",
        (since,),
    ).fetchall()
    by_store = db.execute(
        "SELECT platform, store, SUM(n) FROM devices WHERE day >= ? GROUP BY platform, store ORDER BY 3 DESC",
        (since,),
    ).fetchall()
    by_version = db.execute(
        "SELECT app, SUM(n) FROM devices WHERE day >= ? GROUP BY app ORDER BY 2 DESC", (since,)
    ).fetchall()
    events = db.execute(
        "SELECT event, SUM(n) FROM counts WHERE day >= ? GROUP BY event ORDER BY 2 DESC", (since,)
    ).fetchall()
    return {"since": since, "by_day": by_day, "by_store": by_store, "by_version": by_version, "events": events}


VERBS = {"open": "открыли", "tap": "нажали", "mode": "режим", "feed": "покормили",
         "done": "собрали", "card": "карточка", "round": "раунд", "ok": "съел", "no": "не съел"}


def _area(event):
    head = event.split(".", 1)[0]
    return AREAS.get(head, head)


def _pretty(event):
    parts = [VERBS.get(p, p) for p in event.split(".")]
    if parts[0] == "scene" and len(parts) > 1:
        parts[1] = SCENES.get(parts[1], parts[1])
    return " · ".join(parts[1:]) or event


def render_text(s):
    out = [f"С {s['since']} (дни, когда хоть кто-то играл):", ""]
    out.append("день         устройств  запусков")
    for day, dev, opens in s["by_day"]:
        out.append(f"{day}   {dev:>9}  {opens:>8}")
    out += ["", "Сторы (устройство-дни):"]
    out += [f"  {p}/{st}: {n}" for p, st, n in s["by_store"]]
    out += ["", "Версии:"] + [f"  {a}: {n}" for a, n in s["by_version"]]
    last = None
    for event, n in s["events"]:
        area = _area(event)
        if area != last:
            out += ["", area]
            last = area
        out.append(f"  {n:>7}  {_pretty(event)}")
    return "\n".join(out) + "\n"


def render_html(s, days):
    def table(head, rows):
        th = "".join(f"<th>{html.escape(h)}</th>" for h in head)
        trs = "".join("<tr>" + "".join(f"<td>{html.escape(str(c))}</td>" for c in r) + "</tr>" for r in rows)
        return f"<table><tr>{th}</tr>{trs}</table>"

    groups = {}
    for event, n in s["events"]:
        groups.setdefault(_area(event), []).append((_pretty(event), n))
    links = " · ".join(f'<a href="?key={{key}}&days={d}">{d} дн.</a>' for d in (1, 7, 30))
    parts = [
        f"<h1>Yandee: что нажимают</h1><p>За {days} дн., с {s['since']}. {links}</p>",
        "<h2>По дням</h2>", table(["День", "Устройств", "Запусков"], s["by_day"]),
        "<h2>Сторы</h2>", table(["Платформа", "Стор", "Устройство-дни"], s["by_store"]),
        "<h2>Версии</h2>", table(["Версия", "Устройство-дни"], s["by_version"]),
    ]
    for area, rows in groups.items():
        parts += [f"<h2>{html.escape(area)}</h2>", table(["Что", "Раз"], rows)]
    style = ("body{font:15px/1.4 -apple-system,system-ui,sans-serif;max-width:720px;margin:24px auto;padding:0 16px;"
             "color:#3b2a1a;background:#fffaf2}table{border-collapse:collapse;width:100%}"
             "td,th{text-align:left;padding:4px 8px;border-bottom:1px solid #eee}td:last-child,th:last-child{text-align:right}")
    return ("<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width'>"
            "<meta name=robots content=noindex><title>Yandee — статистика</title>"
            f"<style>{style}</style>" + "".join(parts))


# ------------------------------------------------------------------ server


class Handler(BaseHTTPRequestHandler):
    server_version = "yandee-stats"

    def log_message(self, *args):  # keep no request log (no IPs)
        pass

    def _reply(self, code, body=b"", ctype="text/plain; charset=utf-8"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        if urlparse(self.path).path != "/api/stats":
            return self._reply(404)
        length = int(self.headers.get("Content-Length") or 0)
        if not 0 < length <= MAX_BODY:
            return self._reply(413)
        try:
            report = json.loads(self.rfile.read(length))
            db = connect()
            try:
                ingest(db, report)
            finally:
                db.close()
        except (ValueError, TypeError, AttributeError):
            return self._reply(400)
        self._reply(204)

    def do_GET(self):
        url = urlparse(self.path)
        if url.path != "/api/stats/view":
            return self._reply(404)
        q = parse_qs(url.query)
        key = (q.get("key") or [""])[0]
        if not KEY or not hmac.compare_digest(key.encode(), KEY.encode()):
            return self._reply(404)
        try:
            days = max(1, min(int((q.get("days") or ["7"])[0]), 365))
        except ValueError:
            days = 7
        db = connect()
        try:
            page = render_html(summary(db, days), days).replace("{key}", html.escape(key))
        finally:
            db.close()
        self._reply(200, page.encode(), "text/html; charset=utf-8")


def main(argv):
    cmd = argv[1] if len(argv) > 1 else "serve"
    if cmd == "serve":
        os.makedirs(os.path.dirname(DB_PATH), exist_ok=True)
        connect().close()
        ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
    elif cmd == "report":
        days = int(argv[2]) if len(argv) > 2 else 7
        db = connect()
        sys.stdout.write(render_text(summary(db, days)))
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
