addEventListener("connect", (e) => e.ports[0].postMessage("lives")); setTimeout(() => { throw new Error("up") }); throw new Error("at once");
