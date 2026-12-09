import datetime as dt
import unittest

import yandee_stats as ys


class IngestTest(unittest.TestCase):
    def setUp(self):
        self.db = ys.connect(":memory:")
        self.today = dt.date(2026, 12, 9)

    def report(self, days, **kw):
        return {"v": 1, "app": "1.5.0", "platform": "ios", "store": "appstore", "days": days, **kw}

    def test_sums_counts_and_devices(self):
        ys.ingest(self.db, self.report({"2026-12-08": {"app.open": 2, "scene.zoo.tap.elephant": 5}}), self.today)
        ys.ingest(self.db, self.report({"2026-12-08": {"app.open": 1}}), self.today)
        s = ys.summary(self.db, 7, self.today)
        self.assertEqual(s["by_day"], [("2026-12-08", 2, 3)])
        self.assertIn(("scene.zoo.tap.elephant", 5), s["events"])
        self.assertEqual(s["by_store"], [("ios", "appstore", 2)])

    def test_drops_junk(self):
        taken = ys.ingest(self.db, self.report({
            "2026-12-08": {"Bad Name": 1, "x.y": -3, "z": True, "ok.one": 1},
            "1999-01-01": {"app.open": 1},
            "nonsense": {"app.open": 1},
        }, platform="<script>"), self.today)
        self.assertEqual(taken, 1)
        s = ys.summary(self.db, 7, self.today)
        self.assertEqual(s["events"], [("ok.one", 1)])
        self.assertEqual(s["by_store"], [("other", "appstore", 1)])

    def test_bad_report(self):
        with self.assertRaises(ValueError):
            ys.ingest(self.db, [], self.today)

    def test_renders(self):
        ys.ingest(self.db, self.report({"2026-12-08": {"app.open": 2, "scene.zoo.open": 1, "colors.open": 1}}), self.today)
        s = ys.summary(self.db, 7, self.today)
        self.assertIn("Зоопарк · открыли", ys.render_text(s))
        self.assertIn("Цвета (Монстрики)", ys.render_html(s, 7))


if __name__ == "__main__":
    unittest.main()
