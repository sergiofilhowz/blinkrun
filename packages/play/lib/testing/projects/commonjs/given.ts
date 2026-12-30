import path from 'node:path';
// `import` above and `module.exports` below, as in many configurations.
const named = path.basename(__filename);
module.exports = { named, both: (n: number) => n * 2 };
