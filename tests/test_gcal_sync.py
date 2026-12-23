"""Tests for scripts/gcal_sync.py with a stand-in for Google's API (no network, no account)."""
import contextlib
import copy
import io
import json
import os
import pathlib
import stat
import sys
import tempfile
import unittest

TMP = tempfile.TemporaryDirectory()
os.environ["XDG_STATE_HOME"] = TMP.name
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent / "scripts"))
import gcal_sync  # noqa: E402

RULE = "RRULE:FREQ=WEEKLY;BYDAY=MO,WE,FR"
ALERTS = {"useDefault": False, "overrides": [{"method": "popup", "minutes": 10}, {"method": "email", "minutes": 1440}]}
WINDOW = ["--time-min", "2026-01-01T00:00:00", "--time-max", "2027-12-31T23:59:59"]


def at(day, hour):
    return {"dateTime": f"{day}T{hour:02}:00:00+01:00", "timeZone": "Europe/Amsterdam"}


class Gone(Exception):
    status_code = 410


class Answer:
    def __init__(self, value):
        self.value = value

    def execute(self):
        if isinstance(self.value, Exception):
            raise self.value
        return copy.deepcopy(self.value)


class Google:
    """Just enough of the API: one series with two instances and one single event."""

    def __init__(self):
        self.master = {"id": "m", "summary": "Gym", "start": at("2026-01-05", 18), "end": at("2026-01-05", 19),
                       "recurrence": [RULE], "reminders": ALERTS}
        self.single = {"id": "s", "summary": "Dentist", "start": at("2026-12-24", 9), "end": at("2026-12-24", 10)}
        self.changes, self.expired, self.calls, self.saved = [], False, [], None

    def events(self):
        return self

    def instance(self, day):
        one = dict(self.master, id="m_" + day, recurringEventId="m", start=at(day, 18), end=at(day, 19))
        del one["recurrence"]
        return one

    def list(self, **kw):
        self.calls.append("changes" if kw.get("syncToken") else "events" if kw.get("singleEvents") else "series")
        if kw.get("syncToken"):
            assert not {"timeMin", "timeMax", "orderBy"} & {k for k, v in kw.items() if v}, "Google refuses these with a syncToken"
            return Answer(Gone() if self.expired else {"items": self.changes, "nextSyncToken": "t2"})
        if not kw.get("singleEvents"):
            return Answer({"items": [self.master]})
        # Like Google: a sorted list gets no token.
        end = {} if kw.get("orderBy") else {"nextSyncToken": "t1"}
        return Answer({"items": [self.single, self.instance("2026-12-21"), self.instance("2026-12-23")], **end})

    def get(self, calendarId, eventId):
        self.calls.append("get")
        return Answer(self.master if eventId == "m" else self.instance("2026-12-23"))

    def update(self, calendarId, eventId, body):
        self.saved = (eventId, body)
        return Answer(body)


class Calendar(unittest.TestCase):
    def setUp(self):
        self.google = Google()
        gcal_sync.get_service = lambda: self.google
        for f in gcal_sync.STATE_DIR.glob("*") if gcal_sync.STATE_DIR.exists() else []:
            f.unlink()
        gcal_sync.STATE_DIR.mkdir(parents=True, exist_ok=True)

    def run_script(self, *args):
        sys.argv = ["gcal_sync.py", *args]
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            gcal_sync.main()
        self.google.last, self.google.calls = self.google.calls, []
        return json.loads(out.getvalue())

    def test_title_edit_keeps_repeat_rule_and_alerts(self):
        self.run_script("update", "--id=m_2026-12-23", "--summary=Gym!", "--start=2026-12-23T18:00:00",
                        "--end=2026-12-23T19:00:00", "--description=", "--location=", "--color-id=", "--update-series")
        event_id, body = self.google.saved
        self.assertEqual((event_id, body["summary"]), ("m", "Gym!"))
        self.assertEqual(body["recurrence"], [RULE])
        self.assertEqual(body["reminders"], ALERTS)

    def test_first_sync_asks_once_for_all_series(self):
        got = self.run_script("list", *WINDOW)
        self.assertEqual([e["id"] for e in got["events"]], ["m_2026-12-21", "m_2026-12-23", "s"])
        self.assertEqual([e["recurrence"] for e in got["events"]], [RULE, RULE, ""])
        self.assertEqual(self.google.last, ["events", "series"])

    def test_nothing_changed_uses_what_is_saved(self):
        first = self.run_script("list", *WINDOW)
        again = self.run_script("list", *WINDOW)
        self.assertEqual(self.google.last, ["changes"])
        self.assertEqual(again, first)

    def test_a_change_loads_everything_again(self):
        self.run_script("list", *WINDOW)
        self.google.single["summary"] = "Moved"
        self.google.changes = [self.google.single]
        got = self.run_script("list", *WINDOW)
        self.assertEqual(self.google.last, ["changes", "events", "series"])
        self.assertIn("Moved", [e["summary"] for e in got["events"]])

    def test_expired_token_loads_everything_again(self):
        self.run_script("list", *WINDOW)
        self.google.expired = True
        self.assertEqual(len(self.run_script("list", *WINDOW)["events"]), 3)
        self.assertEqual(self.google.last, ["changes", "events", "series"])

    def test_other_dates_load_everything_again(self):
        self.run_script("list", *WINDOW)
        self.run_script("list", "--time-min", "2025-01-01T00:00:00", "--time-max", "2027-12-31T23:59:59")
        self.assertEqual(self.google.last, ["events", "series"])

    def test_damaged_saved_copy_is_ignored(self):
        self.run_script("list", *WINDOW)
        for f in gcal_sync.STATE_DIR.glob("*cache*"):
            f.write_text("{not json")
        self.assertEqual(len(self.run_script("list", *WINDOW)["events"]), 3)

    def test_token_and_events_are_only_readable_by_the_user(self):
        class Creds:
            def to_json(self):
                return "{}"
        modes = []
        replace = os.replace
        os.replace = lambda a, b: (modes.append(stat.S_IMODE(os.stat(a).st_mode)), replace(a, b))
        try:
            gcal_sync.save_token(Creds())
            self.run_script("list", *WINDOW)
        finally:
            os.replace = replace
        self.assertEqual(modes, [0o600, 0o600])
        self.assertEqual({stat.S_IMODE(f.stat().st_mode) for f in gcal_sync.STATE_DIR.glob("*.json")}, {0o600})


unittest.main(verbosity=1)
