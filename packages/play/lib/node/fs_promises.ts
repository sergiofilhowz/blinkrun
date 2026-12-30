import { promises } from './fs.ts';
export default promises;
export const { constants, readFile, writeFile, appendFile, stat, lstat, readdir, mkdir, rmdir, unlink, rm, rename, copyFile, cp, link, symlink, readlink, realpath, chmod, utimes, access, open, truncate, mkdtemp, opendir, watch, chown, statfs } = promises;
