import { constants as files } from './fs.ts';
import { constants as system } from './os.ts';
export default { ...files, ...system.signals };
