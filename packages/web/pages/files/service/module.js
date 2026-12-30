import { value } from "../workers/part.js"; self.value = value; addEventListener("message", (e) => e.source.postMessage([value, typeof importScripts]));
