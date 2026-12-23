#!/usr/bin/env python3
import argparse
import contextlib
import fcntl
import json
import os
import sys
import time
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

from google.auth.exceptions import RefreshError
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build

SCOPES = ["https://www.googleapis.com/auth/calendar"]

REPO_DIR = Path(__file__).resolve().parent.parent
CREDS_PATH = REPO_DIR / "secrets" / "credentials.json"
STATE_DIR = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state")) / "quickshell"
TOKEN_PATH = STATE_DIR / "gcal_token.json"
CACHE_PATH = STATE_DIR / "gcal_cache.json"   # the events of the last full sync
CACHE_MAX_AGE = 24 * 3600


AUTH_TIMEOUT_SECONDS = 300


def run_login_flow():
    """Open the browser for Google sign-in and wait for it to finish."""
    if not CREDS_PATH.exists():
        raise FileNotFoundError(f"Missing OAuth credentials at {CREDS_PATH}")
    flow = InstalledAppFlow.from_client_secrets_file(str(CREDS_PATH), SCOPES)
    # The flow prints its prompt to stdout, which Quickshell reads as JSON.
    with contextlib.redirect_stdout(sys.stderr):
        try:
            return flow.run_local_server(port=0, timeout_seconds=AUTH_TIMEOUT_SECONDS)
        except Exception as exc:
            raise RuntimeError(
                "Google sign-in was not completed in the browser; try again"
            ) from exc


def write_private(path, text):
    """Replace a file in one go; only the user can read it, also while it is being written."""
    tmp = path.with_name(f"{path.name}.{os.getpid()}.tmp")
    try:
        with open(os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as f:
            f.write(text)
        os.replace(tmp, path)
    except BaseException:
        tmp.unlink(missing_ok=True)
        raise


def save_token(creds):
    write_private(TOKEN_PATH, creds.to_json())


def get_service():
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    # Quickshell can start several of these at once; the lock makes sure only
    # one of them opens the sign-in page and the rest reuse the new token.
    with open(STATE_DIR / "gcal_auth.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)

        creds = None
        if TOKEN_PATH.exists():
            try:
                creds = Credentials.from_authorized_user_file(str(TOKEN_PATH), SCOPES)
            except ValueError:
                creds = None  # unreadable token file: sign in again

        if not creds or not creds.valid:
            if creds and creds.refresh_token:
                try:
                    creds.refresh(Request())
                except RefreshError:
                    # Refresh token expired or revoked: sign in again.
                    creds = run_login_flow()
            else:
                creds = run_login_flow()
            save_token(creds)

    return build("calendar", "v3", credentials=creds, cache_discovery=False)


def local_tz():
    return datetime.now().astimezone().tzinfo


def get_iana_timezone(service=None, calendar_id: str = "primary") -> str:
    candidates = []

    env_tz = os.environ.get("TZ", "").strip().lstrip(":")
    if env_tz:
        candidates.append(env_tz)

    try:
        resolved = str(Path("/etc/localtime").resolve())
        if "zoneinfo/" in resolved:
            candidates.append(resolved.split("zoneinfo/", 1)[1])
    except OSError:
        pass

    etc_tz = Path("/etc/timezone")
    if etc_tz.exists():
        try:
            candidates.append(etc_tz.read_text().strip())
        except OSError:
            pass

    for candidate in candidates:
        if not candidate:
            continue
        try:
            ZoneInfo(candidate)
            return candidate
        except Exception:
            continue

    if service is not None:
        try:
            cal = service.calendars().get(calendarId=calendar_id).execute()
            if cal.get("timeZone"):
                return cal["timeZone"]
        except Exception:
            pass

    return "UTC"


def tz_from_name(time_zone: str):
    try:
        return ZoneInfo(time_zone)
    except Exception:
        return local_tz()


def normalize_iso_bound(value: str) -> str:
    dt = datetime.fromisoformat(value)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=local_tz())
    return dt.isoformat()


def normalize_time_payload(value: str, all_day: bool, time_zone: str) -> dict:
    if all_day:
        return {"date": value[:10]}
    dt = datetime.fromisoformat(value)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=tz_from_name(time_zone))
    return {"dateTime": dt.isoformat(), "timeZone": time_zone}


def build_reminder_payload(reminder: str) -> dict:
    val = (reminder or "default").strip().lower()
    if val == "default":
        return {"useDefault": True}
    if val == "none":
        return {"useDefault": False, "overrides": []}
    return {"useDefault": False, "overrides": [{"method": "popup", "minutes": int(val)}]}


def extract_reminder_value(ev: dict) -> str:
    reminders = ev.get("reminders", {})
    if reminders.get("useDefault", True):
        return "default"
    overrides = reminders.get("overrides", [])
    if not overrides:
        return "none"
    return str(overrides[0].get("minutes", "default"))


def popup_minutes(ev: dict, default_minutes: list) -> list:
    """Minutes before start at which a desktop reminder should fire."""
    reminders = ev.get("reminders", {})
    if reminders.get("useDefault", True):
        return list(default_minutes)
    return sorted(
        {int(r["minutes"]) for r in reminders.get("overrides", []) if r.get("method") == "popup" and "minutes" in r}
    )


def extract_rrule(recurrence_list) -> str:
    if not recurrence_list:
        return ""
    for item in recurrence_list:
        if isinstance(item, str) and item.startswith("RRULE:"):
            return item
    return ""


def serialize_event(ev: dict, master_rrules: dict | None = None, default_minutes: list | None = None) -> dict:
    start_obj = ev.get("start", {})
    end_obj = ev.get("end", {})
    all_day = "date" in start_obj
    rec_id = ev.get("recurringEventId", "")
    rrule = extract_rrule(ev.get("recurrence"))
    if not rrule and rec_id and master_rrules:
        rrule = master_rrules.get(rec_id, "")

    return {
        "id": ev.get("id", ""),
        "recurringEventId": rec_id,
        "recurrence": rrule,
        "summary": ev.get("summary", "(No title)"),
        "description": ev.get("description", ""),
        "location": ev.get("location", ""),
        "start": start_obj.get("date") if all_day else start_obj.get("dateTime", ""),
        "end": end_obj.get("date") if all_day else end_obj.get("dateTime", ""),
        "allDay": all_day,
        "colorId": ev.get("colorId", ""),
        "reminder": extract_reminder_value(ev),
        "reminders": popup_minutes(ev, default_minutes or []),
        "htmlLink": ev.get("htmlLink", ""),
    }


ITEM_FIELDS = "id,recurringEventId,recurrence,summary,description,location,start,end,colorId,reminders,htmlLink"


def list_pages(service, **params):
    """All pages of a list request: the items, and the last page (it has the sync token)."""
    items = []
    while True:
        res = service.events().list(maxResults=2500, **params).execute()
        items.extend(res.get("items", []))
        if not res.get("nextPageToken"):
            return items, res
        params["pageToken"] = res["nextPageToken"]


def fetch_all(service, calendar_id, time_min, time_max):
    window = {"calendarId": calendar_id, "timeMin": time_min, "timeMax": time_max}
    # No orderBy: Google gives no sync token for a sorted list.
    items, last = list_pages(
        service, singleEvents=True, **window,
        fields=f"items({ITEM_FIELDS}),nextPageToken,nextSyncToken,defaultReminders",
    )
    items.sort(key=start_time)
    # The repeat rules are only on the series themselves: one request for all of them.
    series, _ = list_pages(service, singleEvents=False, **window, fields="items(id,recurrence),nextPageToken")
    data = {
        "window": [calendar_id, time_min, time_max],
        "fetched": time.time(),
        "syncToken": last.get("nextSyncToken", ""),
        "items": items,
        "rrules": {ev["id"]: extract_rrule(ev["recurrence"]) for ev in series if ev.get("recurrence")},
        "defaultMinutes": sorted(
            {int(r["minutes"]) for r in last.get("defaultReminders", []) if r.get("method") == "popup"}
        ),
    }
    write_private(CACHE_PATH, json.dumps(data))
    return data


def unchanged_since_last_sync(service, calendar_id, time_min, time_max):
    """The events of the last full sync, or None when they have to be loaded again."""
    try:
        data = json.loads(CACHE_PATH.read_text())
        usable = (
            data["window"] == [calendar_id, time_min, time_max]
            and data["syncToken"]
            and 0 <= time.time() - data["fetched"] < CACHE_MAX_AGE
        )
    except (OSError, ValueError, KeyError, TypeError):
        return None
    if not usable:
        return None
    try:
        changes, _ = list_pages(
            service, calendarId=calendar_id, singleEvents=True, syncToken=data["syncToken"],
            fields="items(id),nextPageToken,nextSyncToken",
        )
    except Exception as exc:
        if getattr(exc, "status_code", None) == 410:   # the token is too old
            return None
        raise
    return None if changes else data


def start_time(ev):
    start = ev.get("start", {})
    try:
        value = datetime.fromisoformat(start.get("dateTime") or start.get("date"))
    except (TypeError, ValueError):
        return 0
    return (value if value.tzinfo else value.replace(tzinfo=local_tz())).timestamp()


def cmd_list(service, args):
    now = datetime.now(local_tz())
    time_min = (
        normalize_iso_bound(args.time_min)
        if args.time_min
        else (now - timedelta(days=args.days_back)).isoformat()
    )
    time_max = (
        normalize_iso_bound(args.time_max)
        if args.time_max
        else (now + timedelta(days=args.days_forward)).isoformat()
    )

    data = unchanged_since_last_sync(service, args.calendar_id, time_min, time_max)
    if data is None:
        data = fetch_all(service, args.calendar_id, time_min, time_max)
    events = [serialize_event(item, data["rrules"], data["defaultMinutes"]) for item in data["items"]]
    print(json.dumps({"ok": True, "events": events}))


def cmd_create(service, args):
    cal_tz = get_iana_timezone(service, args.calendar_id)
    body = {
        "summary": args.summary,
        "description": args.description,
        "location": args.location,
        "start": normalize_time_payload(args.start, args.all_day, cal_tz),
        "end": normalize_time_payload(args.end, args.all_day, cal_tz),
    }
    if args.recurrence:
        rrule = args.recurrence if args.recurrence.startswith("RRULE:") else f"RRULE:{args.recurrence}"
        body["recurrence"] = [rrule]
    if args.reminder:
        body["reminders"] = build_reminder_payload(args.reminder)
    if args.color_id:
        body["colorId"] = args.color_id

    created = service.events().insert(calendarId=args.calendar_id, body=body).execute()
    print(json.dumps({"ok": True, "event": serialize_event(created)}))


def shift_master_times(
    target_ev: dict,
    new_start: str,
    new_end: str,
    all_day: bool,
    instance_start: str | None,
    time_zone: str,
):
    """Preserve the master series start date while applying updated clock times or date offsets."""
    tz_name = target_ev.get("start", {}).get("timeZone") or time_zone
    master_start_raw = target_ev.get("start", {}).get("date") or target_ev.get("start", {}).get("dateTime", "")
    if not master_start_raw:
        return (
            normalize_time_payload(new_start, all_day, tz_name),
            normalize_time_payload(new_end, all_day, tz_name),
        )

    if all_day:
        s_new = datetime.fromisoformat(new_start[:10]).date()
        e_new = datetime.fromisoformat(new_end[:10]).date()
        duration_days = max(1, (e_new - s_new).days)
        m_date = datetime.fromisoformat(master_start_raw[:10]).date()
        if instance_start:
            inst_date = datetime.fromisoformat(instance_start[:10]).date()
            m_date = m_date + (s_new - inst_date)
        return {"date": m_date.isoformat()}, {"date": (m_date + timedelta(days=duration_days)).isoformat()}

    tzinfo = tz_from_name(tz_name)
    s_new_dt = datetime.fromisoformat(new_start)
    e_new_dt = datetime.fromisoformat(new_end)
    if s_new_dt.tzinfo is None:
        s_new_dt = s_new_dt.replace(tzinfo=tzinfo)
    if e_new_dt.tzinfo is None:
        e_new_dt = e_new_dt.replace(tzinfo=tzinfo)
    duration = e_new_dt - s_new_dt

    m_dt = datetime.fromisoformat(master_start_raw)
    if m_dt.tzinfo is None:
        m_dt = m_dt.replace(tzinfo=tzinfo)
    m_date = m_dt.date()
    if instance_start:
        inst_date = datetime.fromisoformat(instance_start[:10]).date()
        m_date = m_date + (s_new_dt.date() - inst_date)

    updated_start = datetime.combine(m_date, s_new_dt.timetz())
    updated_end = updated_start + duration
    return (
        {"dateTime": updated_start.isoformat(), "timeZone": tz_name},
        {"dateTime": updated_end.isoformat(), "timeZone": tz_name},
    )


def cmd_update(service, args):
    cal_tz = get_iana_timezone(service, args.calendar_id)
    existing = service.events().get(calendarId=args.calendar_id, eventId=args.id).execute()
    instance_start = existing.get("start", {}).get("date") or existing.get("start", {}).get("dateTime")
    master_id = existing.get("recurringEventId", "")

    editing_series = bool(args.update_series and master_id)
    target_id = master_id if editing_series else args.id
    target_ev = (
        service.events().get(calendarId=args.calendar_id, eventId=target_id).execute()
        if editing_series
        else existing
    )

    if args.summary is not None:
        target_ev["summary"] = args.summary
    if args.description is not None:
        target_ev["description"] = args.description
    if args.location is not None:
        target_ev["location"] = args.location

    if args.start is not None and args.end is not None:
        if editing_series:
            start_payload, end_payload = shift_master_times(
                target_ev, args.start, args.end, args.all_day, instance_start, cal_tz
            )
            target_ev["start"] = start_payload
            target_ev["end"] = end_payload
        else:
            target_ev["start"] = normalize_time_payload(args.start, args.all_day, cal_tz)
            target_ev["end"] = normalize_time_payload(args.end, args.all_day, cal_tz)

    if args.recurrence is not None and (editing_series or not master_id):
        if args.recurrence == "":
            target_ev.pop("recurrence", None)
        else:
            rrule = args.recurrence if args.recurrence.startswith("RRULE:") else f"RRULE:{args.recurrence}"
            non_rrule = [r for r in target_ev.get("recurrence", []) if not r.startswith("RRULE:")]
            target_ev["recurrence"] = [rrule] + non_rrule

    if args.reminder is not None:
        target_ev["reminders"] = build_reminder_payload(args.reminder)

    if args.color_id is not None:
        if args.color_id == "":
            target_ev.pop("colorId", None)
        else:
            target_ev["colorId"] = args.color_id

    updated = (
        service.events()
        .update(calendarId=args.calendar_id, eventId=target_id, body=target_ev)
        .execute()
    )
    print(json.dumps({"ok": True, "event": serialize_event(updated)}))


def cmd_delete(service, args):
    target_id = args.id
    if args.delete_series:
        existing = service.events().get(calendarId=args.calendar_id, eventId=args.id).execute()
        if existing.get("recurringEventId"):
            target_id = existing["recurringEventId"]
    service.events().delete(calendarId=args.calendar_id, eventId=target_id).execute()
    print(json.dumps({"ok": True, "deletedId": target_id}))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--calendar-id", default="primary")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_list = sub.add_parser("list")
    p_list.add_argument("--days-back", type=int, default=365)
    p_list.add_argument("--days-forward", type=int, default=730)
    p_list.add_argument("--time-min")
    p_list.add_argument("--time-max")

    p_create = sub.add_parser("create")
    p_create.add_argument("--summary", required=True)
    p_create.add_argument("--start", required=True)
    p_create.add_argument("--end", required=True)
    p_create.add_argument("--description", default="")
    p_create.add_argument("--location", default="")
    p_create.add_argument("--all-day", action="store_true")
    p_create.add_argument("--recurrence", default="")
    p_create.add_argument("--reminder", default="default")
    p_create.add_argument("--color-id", default="")

    p_update = sub.add_parser("update")
    p_update.add_argument("--id", required=True)
    p_update.add_argument("--summary")
    p_update.add_argument("--start")
    p_update.add_argument("--end")
    p_update.add_argument("--description")
    p_update.add_argument("--location")
    p_update.add_argument("--all-day", action="store_true")
    p_update.add_argument("--recurrence")
    p_update.add_argument("--reminder")
    p_update.add_argument("--color-id")
    p_update.add_argument("--update-series", action="store_true")

    p_delete = sub.add_parser("delete")
    p_delete.add_argument("--id", required=True)
    p_delete.add_argument("--delete-series", action="store_true")

    args = parser.parse_args()
    try:
        service = get_service()
        {"list": cmd_list, "create": cmd_create, "update": cmd_update, "delete": cmd_delete}[args.cmd](
            service, args
        )
    except Exception as exc:
        msg = str(exc)
        if hasattr(exc, "error_details") and exc.error_details:
            detail = exc.error_details[0] if isinstance(exc.error_details, list) else exc.error_details
            if isinstance(detail, dict):
                msg = f"{getattr(exc, 'status_code', 'HTTP')}: {detail.get('message', msg)}"
        print(json.dumps({"ok": False, "error": msg}))
        sys.exit(1)


if __name__ == "__main__":
    main()
