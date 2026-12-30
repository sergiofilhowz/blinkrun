// Intl's objects: what JavaScript sees of them. The formats themselves are compared in `text`.
(() => {
  const out = [];
  const show = (v) =>
    typeof v === 'string' ? v : typeof v === 'function' ? `fn ${v.name}/${v.length}` : v === undefined ? 'undefined' : JSON.stringify(v);
  const t = (name, f) => {
    let r;
    try {
      r = show(f());
    } catch (e) {
      r = `${e.name}: ${e.message}`;
    }
    out.push(`${name} => ${r}`);
  };
  const kinds = ['NumberFormat', 'DateTimeFormat', 'Collator', 'PluralRules', 'RelativeTimeFormat', 'ListFormat', 'DisplayNames', 'Segmenter', 'DurationFormat', 'Locale', 'v8BreakIterator'];
  for (const k of kinds) {
    const C = Intl[k];
    const base = k === 'DisplayNames' ? { type: 'region' } : undefined;
    t(`${k}()`, () => Object.prototype.toString.call(C()));
    for (const l of [null, 'x', [1], [null], ['pt-BR', 'pt-br', 'xx'], 5, {}, { length: 1, 0: 'de' }, '', ['a_b'], new Intl.Locale('fr')])
      t(`${k} locale ${show(l)}`, () => {
        const o = new C(l, base);
        return o.resolvedOptions ? o.resolvedOptions().locale : String(o);
      });
    for (const o of [null, 'x', 5]) t(`${k} options ${show(o)}`, () => Object.prototype.toString.call(new C('en', o)));
    t(`${k} matcher`, () => new C('en', { ...base, localeMatcher: 'x' }) && 'ok');
    t(`${k} numbering`, () => new C('en', { ...base, numberingSystem: 'x' }) && 'ok');
    const log = [];
    const spy = new Proxy({}, {
      get(_, p) {
        log.push(String(p));
        return p === 'type' && base ? 'region' : undefined;
      },
    });
    t(`${k} reads`, () => (new C('en', spy), log.join(' ')));
    for (const p of Object.getOwnPropertyNames(C.prototype)) {
      if (p === 'constructor') continue;
      const d = Object.getOwnPropertyDescriptor(C.prototype, p);
      t(`${k}.${p} of {}`, () => (d.get ?? d.value).call({}));
    }
    if (C.supportedLocalesOf) {
      t(`${k} supported`, () => C.supportedLocalesOf(['en', 'pt-BR', 'xx', 'pt-br', 'de-u-nu-thai', 'zh']));
      t(`${k} supported matcher`, () => C.supportedLocalesOf('en', { localeMatcher: 'x' }));
      t(`${k} supported null`, () => C.supportedLocalesOf('en', null));
    }
  }

  // Getters that give bound functions, and the old constructors that wrap objects.
  const nf = new Intl.NumberFormat('en');
  t('format fn', () => [nf.format.name, nf.format.length, nf.format === nf.format, 'prototype' in nf.format]);
  t('compare fn', () => {
    const c = new Intl.Collator('en');
    return [c.compare.name, c.compare.length, c.compare === c.compare];
  });
  for (const k of ['NumberFormat', 'DateTimeFormat', 'Collator']) {
    t(`${k} wraps`, () => {
      const o = Object.create(Intl[k].prototype);
      const r = Intl[k].call(o, 'en');
      return [r === o, Object.getOwnPropertySymbols(o).map(String), Object.getOwnPropertySymbols(o).map((s) => Object.getOwnPropertyDescriptor(o, s)).map((d) => [d.writable, d.enumerable, d.configurable]), r.resolvedOptions().locale];
    });
  }

  // Numbers.
  const parts = (f, ...a) => f.formatToParts(...a).map((p) => Object.entries(p).map(([k, v]) => `${k}:${v}`).join(',')).join(' ');
  for (const v of [1234.5, -0, '1e3', 123456789012345678901234567890n, '123456789012345678901234567890.5', null, undefined, NaN, 'x', { valueOf: () => 7 }, true, '0x10', ' 12 ', Infinity, '-0'])
    t(`format ${typeof v} ${String(typeof v === 'object' && v ? 'object' : v)}`, () => nf.format(v));
  t('format symbol', () => nf.format(Symbol('a')));
  t('format none', () => nf.format());
  t('parts', () => parts(new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' }), -1234.5));
  t('parts json', () => nf.formatToParts(1.5));
  t('range', () => nf.formatRange(1, 3) + ' ' + nf.formatRange(3, 3) + ' ' + nf.formatRange('1', 5n));
  t('range none', () => nf.formatRange(1));
  t('range NaN', () => nf.formatRange(1, NaN));
  t('range x', () => nf.formatRange('x', 1));
  t('range parts', () => nf.formatRangeToParts(1, 3));
  t('unwrap', () => Intl.NumberFormat.prototype.resolvedOptions.call(1));
  for (const o of [{ useGrouping: 'true' }, { useGrouping: 'false' }, { useGrouping: true }, { useGrouping: false }, { useGrouping: '' }, { useGrouping: null }, { useGrouping: 'x' }, { useGrouping: 'min2' }, { useGrouping: undefined, notation: 'compact' }])
    t(`useGrouping ${JSON.stringify(o)}`, () => new Intl.NumberFormat('en', o).resolvedOptions().useGrouping);
  for (const o of [{ style: 'currency' }, { style: 'unit' }, { currency: 'x' }, { unit: 'x' }, { currency: 'usd', style: 'currency' }, { minimumFractionDigits: 101 }, { maximumFractionDigits: -1 }, { minimumFractionDigits: 5, maximumFractionDigits: 2 }, { minimumIntegerDigits: 22 }, { minimumIntegerDigits: 'x' }, { minimumSignificantDigits: 3 }, { maximumFractionDigits: '2' }, { roundingIncrement: 3 }, { roundingIncrement: 5 }, { roundingIncrement: 5, maximumFractionDigits: 2, minimumFractionDigits: 2 }, { numberingSystem: 'thai' }, { numberingSystem: 'arab', signDisplay: 'always' }])
    t(`number ${JSON.stringify(o)}`, () => new Intl.NumberFormat('en', o).resolvedOptions());
  t('digits order', () => {
    const log = [];
    const spy = {};
    for (const p of ['minimumIntegerDigits', 'minimumFractionDigits', 'maximumFractionDigits', 'minimumSignificantDigits', 'maximumSignificantDigits', 'roundingIncrement', 'roundingMode', 'signDisplay'])
      Object.defineProperty(spy, p, {
        get() {
          log.push(p);
          return p === 'roundingMode' || p === 'signDisplay' ? undefined : { valueOf() { log.push('= ' + p); return 1; } };
        },
      });
    new Intl.NumberFormat('en', spy);
    return log;
  });
  t('Number', () => [(1234.5).toLocaleString(), (1234.5).toLocaleString('pt-BR', { minimumFractionDigits: 2 }), (12n).toLocaleString('de'), [1.5, null, 1234567, undefined].toLocaleString('pt-BR'), new Float32Array([1.5, 1000]).toLocaleString('de')]);
  t('Number symbol', () => Number.prototype.toLocaleString.call('x'));
  t('Number null', () => (1).toLocaleString(null));

  // Plurals, lists, relative times and names.
  const pr = new Intl.PluralRules('en', { type: 'ordinal' });
  t('plural', () => [pr.select(1), pr.select('22'), pr.select(3n), pr.selectRange(1, 2)]);
  t('plural BigInt', () => new Intl.PluralRules('en').select(1n));
  t('plural none', () => pr.selectRange(1));
  t('plural NaN', () => pr.selectRange(1, NaN));
  t('plural resolved', () => pr.resolvedOptions());
  const lf = new Intl.ListFormat('en');
  t('list', () => [lf.format(['a', 'b', 'c']), lf.format('abc'), lf.format(new Set(['x', 'y'])), lf.format(undefined), lf.format([])]);
  t('list number', () => lf.format([1]));
  t('list null', () => lf.format(null));
  t('list parts', () => lf.formatToParts(['a', 'b']));
  t('list resolved', () => lf.resolvedOptions());
  const rt = new Intl.RelativeTimeFormat('en', { numeric: 'auto' });
  t('relative', () => [rt.format(-1, 'day'), rt.format('3', 'months'), rt.format(2, 'quarter'), rt.format(-0, 'second')]);
  t('relative unit', () => rt.format(1, 'x'));
  t('relative no unit', () => rt.format(1));
  t('relative infinite', () => rt.format(Infinity, 'day'));
  t('relative infinite parts', () => rt.formatToParts(Infinity, 'day'));
  t('relative bigint', () => rt.format(1n, 'day'));
  t('relative parts', () => rt.formatToParts(-1000, 'day'));
  t('relative parts word', () => rt.formatToParts(-1, 'day'));
  t('relative resolved', () => rt.resolvedOptions());
  const dn = new Intl.DisplayNames('en', { type: 'region', fallback: 'none' });
  t('names', () => [dn.of('BR'), dn.of('br'), String(dn.of('ZX')), new Intl.DisplayNames('en', { type: 'currency' }).of('xyz')]);
  t('names wrong', () => dn.of('x-y'));
  t('names none', () => new Intl.DisplayNames('en'));
  t('names none 2', () => new Intl.DisplayNames('en', {}));
  t('names undefined', () => dn.of());
  t('names resolved', () => new Intl.DisplayNames('en', { type: 'language' }).resolvedOptions());

  // Locale.
  const l = new Intl.Locale('zh-Hant-TW-u-ca-roc-co-zhuyin-hc-h23-kf-upper-kn-nu-hanidec-fw-mon-x-foo');
  for (const p of ['baseName', 'language', 'script', 'region', 'calendar', 'caseFirst', 'collation', 'firstDayOfWeek', 'hourCycle', 'numeric', 'numberingSystem']) t(`Locale ${p}`, () => [l[p], new Intl.Locale('en')[p]]);
  t('Locale toString', () => [String(l), String(l.maximize()), String(l.minimize()), new Intl.Locale('en').maximize().toString()]);
  t('Locale options', () => String(new Intl.Locale('en', { language: 'pt', script: 'Latn', region: 'BR', calendar: 'buddhist', hourCycle: 'h11', numeric: true, caseFirst: 'false', firstDayOfWeek: 'sun', collation: 'emoji', numberingSystem: 'latn' })));
  for (const o of [{ language: 'x' }, { region: 'xxxx' }, { script: 'a' }, { hourCycle: 'x' }, { caseFirst: 'x' }, { calendar: 'x' }, { collation: '' }, { firstDayOfWeek: 7 }, { firstDayOfWeek: 'x' }, { firstDayOfWeek: 'monday' }, { language: '' }, { variants: 'fonipa' }, { numeric: false }, { numeric: 0 }, { language: undefined }])
    t(`Locale ${JSON.stringify(o)}`, () => String(new Intl.Locale('en-US', o)));
  t('Locale of Locale', () => String(new Intl.Locale(l, { region: 'HK' })));
  for (const n of ['en-US', 'pt-BR', 'ar-EG', 'he', 'th', 'ja-JP', 'fa-IR', 'de', 'zh-Hant-TW', 'en-u-ca-buddhist-hc-h23-nu-thai-co-emoji', 'es-419', 'xx', 'en-GB', 'hi-IN'])
    t(`Locale info ${n}`, () => {
      const x = new Intl.Locale(n);
      return [x.getCalendars(), x.getCollations(), x.getHourCycles(), x.getNumberingSystems(), x.getTimeZones(), x.getTextInfo(), x.getWeekInfo()];
    });
  t('canonical', () => Intl.getCanonicalLocales(['PT-br', 'iw', 'zh-min-nan', 'en-u-kn-true', 'sl-rozaj-biske-1994', 'cmn', 'pt-BR']));
  t('canonical none', () => [Intl.getCanonicalLocales(), Intl.getCanonicalLocales('en')]);
  t('canonical wrong', () => Intl.getCanonicalLocales('e'));
  t('canonical null', () => Intl.getCanonicalLocales(null));
  for (const k of ['calendar', 'collation', 'currency', 'numberingSystem', 'timeZone', 'unit', 'x', undefined]) t(`values ${k}`, () => Intl.supportedValuesOf(k).join(' '));

  // Segments.
  const sg = new Intl.Segmenter('en', { granularity: 'word' });
  const segments = sg.segment('Hi, 3.5 cafés!');
  t('segments', () => [...segments]);
  t('segments 2', () => [...new Intl.Segmenter('en').segment('a👨‍👩‍👧b')]);
  t('segments 3', () => [...new Intl.Segmenter('en', { granularity: 'sentence' }).segment('One. Two? Three')]);
  t('containing', () => [segments.containing(5), segments.containing(), segments.containing(-1), segments.containing(100), segments.containing('1.9')]);
  t('segments tags', () => {
    const it = segments[Symbol.iterator]();
    const p = Object.getPrototypeOf(it);
    return [Object.prototype.toString.call(segments), Object.prototype.toString.call(it), Object.getOwnPropertyNames(p), Object.getOwnPropertyNames(Object.getPrototypeOf(segments)), it.next(), Object.getPrototypeOf(p) === Iterator.prototype];
  });
  t('containing of {}', () => Object.getPrototypeOf(segments).containing.call({}));
  t('iterator of {}', () => Object.getPrototypeOf(segments)[Symbol.iterator].call({}));
  t('next of {}', () => Object.getPrototypeOf(segments[Symbol.iterator]()).next.call({}));
  t('segment undefined', () => [...sg.segment()]);
  t('segmenter resolved', () => sg.resolvedOptions());
  for (const type of ['character', 'word', 'sentence', 'line'])
    t(`breaks ${type}`, () => {
      const b = new Intl.v8BreakIterator('en', { type });
      const r = [b.first.name, b.first.length, b.adoptText.length, b.resolvedOptions()];
      r.push(b.current(), b.next());
      b.adoptText('Hi, 3.5 cafés! Oi 日本.');
      r.push(b.first(), b.breakType());
      for (let i = 0; i < 40; i++) {
        const n = b.next();
        r.push(`${n} ${b.breakType()} ${b.current()}`);
        if (n === -1) break;
      }
      return r;
    });

  // Case and order.
  t('case', () => ['İI'.toLocaleLowerCase('tr'), 'iı'.toLocaleUpperCase('tr'), 'ΑΣ'.toLocaleLowerCase('el'), 'άέ'.toLocaleUpperCase('el'), 'Ì'.toLocaleLowerCase('lt'), 'ß'.toLocaleUpperCase(), 'I'.toLocaleLowerCase(['en', 'tr'])]);
  t('case wrong', () => 'a'.toLocaleLowerCase('x'));
  t('case null', () => 'a'.toLocaleUpperCase(null));
  t('compare', () => ['a'.localeCompare('B'), 'a'.localeCompare('á'), 'a'.localeCompare('a'), 'ä'.localeCompare('z', 'de'), 'a'.localeCompare(), '10'.localeCompare('2', undefined, { numeric: true }), 'a'.localeCompare('A', 'pt', { sensitivity: 'base' })]);
  t('compare wrong', () => 'a'.localeCompare('b', 'x'));
  t('compare order', () => ['z', 'a', 'Z', 'ã', 'A', 'á', '_', '1', ' ', 'ç', 'c', 'd', 'é', 'e', '-', 'co-op', 'coop', 'Coop'].sort((a, b) => a.localeCompare(b, 'pt-BR')));
  t('collator', () => [new Intl.Collator('de', { usage: 'search', numeric: true }).resolvedOptions(), new Intl.Collator('en-u-kn-kf-upper').resolvedOptions(), new Intl.Collator('de-u-co-phonebk').resolvedOptions(), new Intl.Collator('en', { sensitivity: 'base', ignorePunctuation: true }).resolvedOptions()]);
  return out;
})()
