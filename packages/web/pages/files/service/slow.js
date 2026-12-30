addEventListener("install", (e) => e.waitUntil(new Promise((done) => setTimeout(done, 30)))); addEventListener("activate", (e) => e.waitUntil(clients.claim()));
