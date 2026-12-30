(() => {
  const out = {};
  const e = document.createElement('div'); document.body.append(e);
  const t = (name, f) => { try { out[name] = JSON.stringify(f()); } catch (x) { out[name] = x.name + ': ' + x.message; } };
  const frames = k => new KeyframeEffect(e, k, 1000).getKeyframes().map(f => [f.offset, f.computedOffset, f.easing, f.composite, f.opacity, f.left].join());
  for (const o of ['0.5', '50%', 'calc(0.5)', ' calc(0.5) ', 'calc(50%)', 'calc(NaN)', 'calc(infinity)', 'min(0.5, 0.75)', '', ' ', 'foo', 'from', 'to', 'entry', '1.5', '-1', '150%', '0.5 ', '5e-1', '+.5', '0x1', '50 %', 'calc(1px)', 'null', 'calc(150%)', '10px', 'var(--x)', '0.5 0.6', 'Infinity', 'NaN', true, false, null, undefined, NaN, Infinity, 0.5, [0.5], {}, 'normal', 'auto'])
    { t('listed ' + (typeof o) + ' ' + String(o), () => frames([{ offset: o, opacity: 0 }, { opacity: 1 }])); t('indexed ' + (typeof o) + ' ' + String(o), () => frames({ offset: o, opacity: [0, 1] })); }
  t('indexed list', () => frames({ offset: ['0%', 'calc(0.25)', '1'], opacity: [0, 1, 0] }));
  for (const [n, k] of Object.entries({
    'easing alone': { easing: 'x' }, 'easing list alone': { easing: ['ease', 'x'] }, 'easing empty': { easing: '' }, 'easing unused': { opacity: [0, 1], easing: ['ease', 'ease', 'x'] }, 'easing empty list': { opacity: [0, 1], easing: [] },
    'offsets more': { opacity: [0, 1], offset: [0, .5, 2] }, 'offsets more fall': { opacity: [0, 1], offset: [0, .5, .2] }, 'offset alone': { offset: 2 }, 'offset alone fall': { offset: [.5, .2] }, 'composite alone': { composite: 'x' }, 'composite more': { opacity: [0, 1], composite: ['add', 'replace', 'x'] },
    'frame easing': [{ easing: 'x' }], 'frame offset': [{ offset: 2 }], 'frames fall': [{ offset: .5 }, { offset: .2 }], 'frame both': [{ offset: 2, easing: 'x' }], 'frames both': [{ easing: 'x' }, { offset: 2 }],
  })) t(n, () => frames(k));
  const seen = [];
  for (const kind of ['listed', 'indexed'])
    for (const n of ['contain', 'direction', 'willChange', 'writingMode', 'unicodeBidi', 'textOrientation', 'textCombineUpright', 'webkitTextFillColor', 'WebkitTextFillColor', 'display', 'containerName', 'containerType', 'float', 'cssFloat', 'content', 'position', 'animationName', 'animation', 'transition', 'transitionDuration', 'transitionBehavior', 'animationComposition', 'animationTimeline', 'viewTimelineName', 'scrollTimeline', 'contentVisibility', 'background-color', 'zoom', 'font', 'margin', 'd', 'cx', 'fontVariantEmoji', 'textRendering', 'interpolateSize', 'positionAnchor', 'timelineScope', 'viewTransitionName', 'webkitMask', 'WebkitMask', 'mask', 'marginInlineStart', 'inset', 'webkitLineClamp', 'webkitBoxReflect', 'speak', 'pageOrientation', 'nonsense', 'overflowAnchor', 'dynamicRangeLimit', 'fieldSizing', 'inlineSize', 'textDecorationSkipInk', 'colorScheme', 'forcedColorAdjust', 'printColorAdjust', 'webkitPrintColorAdjust', 'webkitFontSmoothing', 'mathDepth', 'fontPalette', 'webkitUserModify', 'webkitWritingMode', 'textWrap', 'textWrapMode', 'whiteSpace', 'anchorName', 'cornerShape', 'webkitBoxDirection']) {
      let asked = 0; const o = {}; Object.defineProperty(o, n, { enumerable: true, get() { asked++; return ''; } });
      try { new KeyframeEffect(e, kind === 'listed' ? [o, o] : o, 1); } catch (x) { asked += x.name; }
      seen.push(n + asked);
      out[kind + ' asks for ' + n] = asked;
    }
  e.remove();
  return out;
})()
