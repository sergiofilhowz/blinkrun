(async () => {
  const out = {}; let i = 0;
  const see = (t, pick = (d) => d) => { const d = new DOMParser().parseFromString(t, 'text/xml'); out[`${i++} ${t}`] = new XMLSerializer().serializeToString(pick(d)); };
  see('<e xmlns=""/>'); see('<r><e xmlns=""/></r>'); see('<r xmlns=""><e xmlns=""/></r>'); see('<r xmlns="urn:a"><e xmlns=""/></r>', (d) => d.documentElement.firstChild);
  see('<r xmlns="urn:a"><e xmlns=""><f xmlns=""/></e></r>'); see('<r xmlns="urn:a"><e xmlns="urn:a"/></r>'); see('<r xmlns="urn:a"><e xmlns="urn:a"/></r>', (d) => d.documentElement.firstChild);
  see('<p:r xmlns:p="urn:a" xmlns=""><e xmlns=""/></p:r>'); see('<p:r xmlns:p="urn:a" xmlns="urn:b"><e xmlns=""/></p:r>');
  const make = (outer, own, given) => { const d = document.implementation.createDocument(outer, 'r', null), e = d.createElementNS(own, 'e'); e.setAttributeNS('http://www.w3.org/2000/xmlns/', 'xmlns', given); d.documentElement.append(e); e.append(d.createElementNS(own, 'f')); out[`made ${outer} ${own} ${given}`] = new XMLSerializer().serializeToString(d) + ' ' + new XMLSerializer().serializeToString(e); };
  for (const outer of ['urn:a', null]) for (const own of ['urn:a', 'urn:b', null]) for (const given of ['urn:a', 'urn:b', '']) make(outer, own, given);
  const h = document.createElement('div'); h.setAttribute('xmlns', ''); out.html = new XMLSerializer().serializeToString(h);
  return out;
})()
