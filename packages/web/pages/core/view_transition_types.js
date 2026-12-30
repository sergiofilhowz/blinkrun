(async () => {
  const out = {};
  const root = document.documentElement;
  const look = () => [':active-view-transition', ':active-view-transition-type(slide, x)', ':active-view-transition-type(more)', ':active-view-transition-type(none)'].map((selector) => root.matches(selector));
  const style = document.head.appendChild(document.createElement('style'));
  style.textContent = ':root:active-view-transition { --is: on } :root:active-view-transition-type(more) { --more: on }';
  const styles = () => ['--is', '--more'].map((name) => getComputedStyle(root).getPropertyValue(name));
  out.before = [look(), styles()];
  const t = document.startViewTransition({ update: () => { out.update = [look(), styles()]; }, types: ['slide', 'left'] });
  out.started = [look(), styles()];
  t.types.add('more');
  out.added = [look(), styles()];
  await t.ready;
  out.ready = [look(), styles(), document.body.matches(':active-view-transition')];
  t.types.delete('more'); t.types.delete('slide');
  out.deleted = [look(), styles()];
  t.skipTransition();
  out.skipped = [look(), styles()];
  await t.finished;
  out.after = [look(), styles()];
  return out;
})()
