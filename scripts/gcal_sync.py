#!/usr/bin/env python3
import argparse
import json
import os
import sys
from datetime import datetime, timedelta
from pathlib import Path

from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build

SCOPES = ["https://www.googleapis.com/auth/calendar"]

REPO_DIR = Path(__file__).resolve().parent.parent
CREDS_PATH = REPO_DIR / "secrets" / "credentials.json"
STATE_DIR = Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local" / "state")) / "quickshell"
TOKEN_PATH = STATE_DIR / "gcal_token.json"


def get_service():
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    creds = None
    if TOKEN_PATH.exists():
        creds = Credentials.from_authorized_user_file(str(TOKEN_PATH), SCOPES)

    if not creds or not creds.valid:
        if creds and creds.expired and creds.refresh_token:
            creds.refresh(Request())
        else:
            if not CREDS_PATH.exists():
                raise FileNotFoundError(f"Missing OAuth credentials at {CREDS_PATH}")
            flow = InstalledAppFlow.from_client_secrets_file(str(CREDS_PATH), SCOPES)
            creds = flow.run_local_server(port=0)
        TOKEN_PATH.write_text(creds.to_json())

    return build("calendar", "v3", credentials=creds, cache_discovery=False)


def local_tz():
    return datetime.now().astimezone().tzinfo


def normalize_time_payload(value: str, all_day: bool) -> dict:
    if all_day:
        return {"date": value[:10]}
    dt = datetime.fromisoformat(value)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=local_tz())
    return {"dateTime": dt.isoformat()}


def serialize_event(ev: dict) -> dict:
    start_obj = ev.get("start", {})
    end_obj = ev.get("end", {})
    all_day = "date" in start_obj
    return {
        "id": ev.get("id", ""),
        "summary": ev.get("summary", "(No title)"),
        "description": ev.get("description", ""),
        "location": ev.get("location", ""),
        "start": start_obj.get("date") if all_day else start_obj.get("dateTime", ""),
        "end": end_obj.get("date") if all_day else end_obj.get("dateTime", ""),
        "allDay": all_day,
        "htmlLink": ev.get("htmlLink", ""),
    }


def cmd_list(service, args):
    now = datetime.now(local_tz())
    time_min = (now - timedelta(days=args.days_back)).isoformat()
    time_max = (now + timedelta(days=args.days_forward)).isoformat()

    res = (
        service.events()
        .list(
            calendarId=args.calendar_id,
            timeMin=time_min,
            timeMax=time_max,
            singleEvents=True,
            orderBy="startTime",
            maxResults=250,
        )
        .execute()
    )
    events = [serialize_event(item) for item in res.get("items", [])]
    print(json.dumps({"ok": True, "events": events}))


def cmd_create(service, args):
    body = {
        "summary": args.summary,
        "description": args.description,
        "location": args.location,
        "start": normalize_time_payload(args.start, args.all_day),
        "end": normalize_time_payload(args.end, args.all_day),
    }
    created = service.events().insert(calendarId=args.calendar_id, body=body).execute()
    print(json.dumps({"ok": True, "event": serialize_event(created)}))


def cmd_update(service, args):
    existing = service.events().get(calendarId=args.calendar_id, eventId=args.id).execute()
    if args.summary is not None:
        existing["summary"] = args.summary
    if args.description is not None:
        existing["description"] = args.description
    if args.location is not None:
        existing["location"] = args.location
    if args.start is not None:
        existing["start"] = normalize_time_payload(args.start, args.all_day)
    if args.end is not None:
        existing["end"] = normalize_time_payload(args.end, args.all_day)

    updated = (
        service.events()
        .update(calendarId=args.calendar_id, eventId=args.id, body=existing)
        .execute()
    )
    print(json.dumps({"ok": True, "event": serialize_event(updated)}))


def cmd_delete(service, args):
    service.events().delete(calendarId=args.calendar_id, eventId=args.id).execute()
    print(json.dumps({"ok": True, "deletedId": args.id}))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--calendar-id", default="primary")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_list = sub.add_parser("list")
    p_list.add_argument("--days-back", type=int, default=30)
    p_list.add_argument("--days-forward", type=int, default=90)

    p_create = sub.add_parser("create")
    p_create.add_argument("--summary", required=True)
    p_create.add_argument("--start", required=True)
    p_create.add_argument("--end", required=True)
    p_create.add_argument("--description", default="")
    p_create.add_argument("--location", default="")
    p_create.add_argument("--all-day", action="store_true")

    p_update = sub.add_parser("update")
    p_update.add_argument("--id", required=True)
    p_update.add_argument("--summary")
    p_update.add_argument("--start")
    p_update.add_argument("--end")
    p_update.add_argument("--description")
    p_update.add_argument("--location")
    p_update.add_argument("--all-day", action="store_true")

    p_delete = sub.add_parser("delete")
    p_delete.add_argument("--id", required=True)

    args = parser.parse_args()
    try:
        service = get_service()
        {"list": cmd_list, "create": cmd_create, "update": cmd_update, "delete": cmd_delete}[args.cmd](
            service, args
        )
    except Exception as exc:
        print(json.dumps({"ok": False, "error": str(exc)}))
        sys.exit(1)


if __name__ == "__main__":
    main()
