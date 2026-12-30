const N = globalThis.__blinkrun;
export const getHeapStatistics = () => { const { rss, heapUsed } = N.process.usage(); return { total_heap_size: heapUsed, total_physical_size: rss, used_heap_size: heapUsed, heap_size_limit: N.process.memory.total, malloced_memory: 0, external_memory: 0 }; };
export const setFlagsFromString = () => {}, getHeapSpaceStatistics = () => [], cachedDataVersionTag = () => 0;
export const serialize = (value: any) => (globalThis as any).Buffer.from(JSON.stringify(value)), deserialize = (data: any) => JSON.parse((globalThis as any).Buffer.from(data).toString());
export const startupSnapshot = { isBuildingSnapshot: () => false };
export default { getHeapStatistics, setFlagsFromString, getHeapSpaceStatistics, cachedDataVersionTag, serialize, deserialize, startupSnapshot };
