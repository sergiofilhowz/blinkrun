#!/usr/bin/env python3
"""Writes src/temporal/calendar_tables.kova from what Chromium answers to calendar_data.js:

    tools/calendar_tables.py answers.json

It also prints, for src/temporal/calendar.test.kova, the names and the checksums of the years."""
import json, pathlib, sys

data = json.loads(pathlib.Path(sys.argv[1]).read_text())
tables = data["tables"]


def days_from(year, month, day):
    year -= month <= 2
    era = year // 400
    of_era = year - era * 400
    of_year = (153 * (month + (-3 if month > 2 else 9)) + 2) // 5 + day - 1
    return era * 146097 + of_era * 365 + of_era // 4 - of_era // 100 + of_year - 719468


def rows(values, width):
    lines = [values[i : i + width] for i in range(0, len(values), width)]
    return "\n".join("    " + ", ".join(line) + "," for line in lines)


out = ["// Written by tools/calendar_tables.py from Chromium's answers: don't edit.", ""]
for name in ("chinese", "dangi"):
    packed = []
    for year, first, lengths, leap in tables[name]:
        bits = sum((n - 29) << i for i, n in enumerate(lengths))
        packed.append("0x%x" % (bits | leap << 13 | (first - days_from(year, 1, 1)) << 17))
    what = "The years 1900 to 2102: a bit for each month of 30 days, then the place of the leap month"
    if name == "chinese":
        out += [f"// {what}", "// from bit 13 and the days from 1 January to the first from bit 17."]
    out += [f"pub const {name.upper()}_YEARS: [{len(packed)}]u32 = [", rows(packed, 9), "]", ""]
packed = []
for year, first, lengths, _ in tables["islamic-umalqura"]:
    plain = days_from(622, 7, 19) + (year - 1) * 354 + (3 + 11 * year) // 30
    packed.append("0x%x" % (sum((n - 29) << i for i, n in enumerate(lengths)) | (first - plain + 4) << 12))
out += [
    "// The years 1300 to 1600: a bit for each month of 30 days, and from bit 12 how many days after",
    "// the first of the tabular year this one begins, plus 4.",
    f"pub const UMALQURA_YEARS: [{len(packed)}]u16 = [",
    rows(packed, 12),
    "]",
    "",
]
early = []
for year, first, _, _ in tables["persian"]:
    early.append((year, first - (days_from(622, 3, 22) + 365 * (year - 1) + (8 * year + 21) // 33)))
assert {d for _, d in early} == {-1, -2}
early = [str(y) for y, d in early if d == -2]
out += [
    "// Years that the 33-year rule would begin a day late.",
    f"pub const PERSIAN_EARLY: [{len(early)}]u16 = [",
    rows(early, 14),
    "]",
]
path = pathlib.Path(__file__).parent.parent / "src/temporal/calendar_tables.kova"
path.write_text("\n".join(out) + "\n")
for name, years in data["checks"].items():
    h = 0
    for year, first, lengths, leap in years:
        for n in [year, first, leap, *lengths]:
            h = (h * 31 + n) % 1000000007
    print(name, h)
