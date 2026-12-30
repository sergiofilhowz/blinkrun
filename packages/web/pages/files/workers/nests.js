// Makes workers of its own, and tells what its timeline has of them.
(async () => {
  for (const type of ['classic', 'module']) {
    const w = new Worker(`leaf.js?${type}`, { type });
    await new Promise((yes) => { w.onmessage = yes; });
  }
  await new Promise((yes) => setTimeout(yes, 100));
  postMessage(performance.getEntriesByType('resource').map((e) => `${e.name.replace(/.*[/]/, '')} ${e.initiatorType} ${e.responseStatus}`).join(', '));
})();
