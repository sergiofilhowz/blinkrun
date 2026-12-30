// `currentSrc`, and `<source>` children that come, go and fail while a player chooses.
(async () => {
  const out = {};
  const rest = (ms = 40) => new Promise((done) => setTimeout(done, ms));
  const sound = () => {
    const bytes = new Uint8Array(44 + 800);
    const view = new DataView(bytes.buffer);
    const put = (at, text) => [...text].forEach((c, i) => (bytes[at + i] = c.charCodeAt(0)));
    put(0, "RIFF"); view.setUint32(4, 836, true); put(8, "WAVEfmt "); view.setUint32(16, 16, true);
    view.setUint16(20, 1, true); view.setUint16(22, 1, true); view.setUint32(24, 8000, true); view.setUint32(28, 8000, true);
    view.setUint16(32, 1, true); view.setUint16(34, 8, true); put(36, "data"); view.setUint32(40, 800, true);
    return URL.createObjectURL(new Blob([bytes], { type: "audio/wav" }));
  };
  const good = sound();
  const bad = URL.createObjectURL(new Blob(["nothing"], { type: "audio/wav" }));
  const name = (address) => (address === good ? "good" : address === bad ? "bad" : address === "" ? "" : address === new URL(" ", document.baseURI).href ? "page" : address.replace(/^blob:.*/, "blob"));
  const make = (kind = "audio") => {
    const player = document.createElement(kind);
    const log = [];
    for (const event of ["loadstart", "progress", "error", "loadedmetadata", "emptied", "abort", "suspend"]) player.addEventListener(event, () => log.push(event));
    return { player, log };
  };
  const source = (player, address, log, id) => {
    const child = document.createElement("source");
    if (address !== undefined) child.src = address;
    child.onerror = () => log.push("error " + id);
    player.append(child);
    return child;
  };

  for (const [label, address] of [["empty", ""], ["blank", " "], ["broken", "http://["], ["secret", "https://test:test/"], ["bad", bad]]) {
    const { player, log } = make();
    player.src = address;
    const said = [name(player.currentSrc)];
    await Promise.resolve();
    said.push(name(player.currentSrc), player.networkState);
    await rest(100);
    out["src " + label] = [said, name(player.currentSrc), player.networkState, player.error?.code, log.splice(0)];
    player.src = good;
    await rest(100);
    out["then good " + label] = [name(player.currentSrc), log.splice(0)];
    player.src = address;
    said.push(name(player.currentSrc));
    await rest(100);
    out["after good " + label] = [name(player.currentSrc), player.networkState, player.error?.code, log.splice(0)];
  }
  for (const [label, address] of [["none", undefined], ["empty", ""], ["blank", " "], ["broken", "http://["], ["bad", bad]]) {
    const { player, log } = make();
    source(player, address, log, "1");
    await rest(100);
    out["source " + label] = [name(player.currentSrc), player.networkState, player.error?.code, log.splice(0)];
    source(player, good, log, "2");
    await rest(100);
    out["source later " + label] = [name(player.currentSrc), player.networkState, log.splice(0)];
  }
  {
    const { player, log } = make();
    const first = source(player, "", log, "1");
    player.onloadstart = () => {
      if (log.filter((kind) => kind === "loadstart").length === 1) player.load();
    };
    await rest();
    out.again = log.splice(0);
    const other = make();
    const gone = source(other.player, "", other.log, "1");
    other.player.onloadstart = () => gone.remove();
    await rest();
    out.gone = other.log.splice(0);
    const moved = make();
    const child = source(moved.player, "", moved.log, "1");
    source(moved.player, good, moved.log, "2");
    moved.player.onloadstart = () => document.body.append(child);
    await rest(100);
    out.moved = [moved.log.splice(0), name(moved.player.currentSrc)];
    child.remove();
  }
  {
    const { player, log } = make();
    player.src = good;
    await rest(100);
    source(player, bad, log, "1");
    player.removeAttribute("src");
    await rest();
    out.removed = [name(player.currentSrc), log.splice(0)];
    player.load();
    await rest(100);
    out.reloaded = [name(player.currentSrc), log.splice(0)];
    player.srcObject = new MediaStream();
    await rest();
    out.stream = [name(player.currentSrc)];
  }
  return out;
})()
