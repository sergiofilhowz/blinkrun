import { promises } from './dns.ts';
export const { lookup, resolve, resolve4, resolve6, setServers, getServers, setDefaultResultOrder } = promises;
export default promises;
