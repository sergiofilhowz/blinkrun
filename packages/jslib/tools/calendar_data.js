// Asks Chromium for the years of the calendars that need tables: see calendar_tables.py.
(() => {
  const epoch = new Temporal.PlainDate(1970, 1, 1);
  const days = (d) => epoch.until(d.withCalendar("iso8601"), { largestUnit: "day" }).days;
  // The first day of a year, the lengths of its months (over 29) and its leap month's place.
  const year = (calendar, y) => {
    const first = Temporal.PlainDate.from({ calendar, year: y, month: 1, day: 1 });
    const lengths = [];
    let leap = 0;
    for (let month = 1; month <= first.monthsInYear; month++) {
      const d = Temporal.PlainDate.from({ calendar, year: y, month, day: 1 });
      lengths.push(d.daysInMonth);
      if (d.monthCode.endsWith("L")) leap = month;
    }
    return [y, days(first), lengths, leap];
  };
  const years = (calendar, from, to, step = 1) => {
    const out = [];
    for (let y = from; y <= to; y += step) out.push(year(calendar, y));
    return out;
  };
  const out = {
    tables: {
      chinese: years("chinese", 1900, 2102),
      dangi: years("dangi", 1900, 2102),
      "islamic-umalqura": years("islamic-umalqura", 1300, 1600),
      persian: years("persian", 1100, 3500),
    },
    checks: {},
  };
  for (const c of ["gregory", "japanese", "roc", "buddhist", "coptic", "ethiopic", "ethioaa", "hebrew", "indian",
    "islamic-civil", "islamic-tbla", "islamic-umalqura", "persian", "chinese", "dangi"]) {
    out.checks[c] = [...years(c, -5000, 9000, 97), ...years(c, 1200, 1700), ...years(c, 1850, 2150)];
  }
  return out;
})();
