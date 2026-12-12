#!/usr/bin/env python3
"""Emit current UTC offsets and abbreviations for requested IANA timezones."""

from datetime import datetime
import json
import sys
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError


def main():
    local_now = datetime.now().astimezone()
    local_offset = local_now.utcoffset()
    local_minutes = int(local_offset.total_seconds() // 60) if local_offset else 0

    zones = {}
    for name in sys.argv[1:]:
        zone_name = name.strip()
        if not zone_name or zone_name in zones:
            continue
        try:
            tz = ZoneInfo(zone_name)
            there = local_now.astimezone(tz)
            offset = there.utcoffset()
            minutes = int(offset.total_seconds() // 60) if offset else 0
            zones[zone_name] = {
                "valid": True,
                "offsetMinutes": minutes,
                "abbr": there.tzname() or "",
            }
        except (ZoneInfoNotFoundError, ValueError):
            zones[zone_name] = {
                "valid": False,
                "offsetMinutes": 0,
                "abbr": "",
            }

    print(json.dumps({
        "localOffsetMinutes": local_minutes,
        "zones": zones,
    }))


if __name__ == "__main__":
    main()
