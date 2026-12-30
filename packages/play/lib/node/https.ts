import { Agent, secure } from './http.ts';
export { Agent };
export const globalAgent = new Agent(), request = secure.request, get = secure.get;
export const createServer = () => { throw new Error('https.createServer is not there in Blinkrun'); };
export default { Agent, globalAgent, request, get, createServer };
