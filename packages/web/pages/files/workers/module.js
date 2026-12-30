import { value } from "./part.js";
const late = await import("./late.js");
postMessage([value, late.default, import.meta.url, typeof importScripts, self.name]);
