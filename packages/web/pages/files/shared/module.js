import { word } from "/shared/part.js";
onconnect = (e) => e.ports[0].postMessage([word, typeof importScripts, String(self), location.pathname]);
