importScripts("/workers/more.js"); addEventListener("message", (e) => { let late; try { importScripts("/workers/late.js") } catch (x) { late = String(x) } e.source.postMessage([more, late]) });
