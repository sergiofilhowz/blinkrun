/** The terminal's styles. Off until the runner turns them on. */
export const colors = { enabled: false };

function style(open: number, close: number) {
  const begin = `\x1b[${open}m`, end = `\x1b[${close}m`;
  return (text: string): string => {
    if (!colors.enabled || !text) return text;
    // A nested style of the same kind ends this one too: it begins again behind it. Lines stand each for itself.
    if (text.includes(end)) text = text.replaceAll(end, end + begin);
    if (text.includes('\n')) text = text.replaceAll('\n', `${end}\n${begin}`);
    return begin + text + end;
  };
}
export const bold = style(1, 22), dim = style(2, 22), underline = style(4, 24), inverse = style(7, 27);
export const red = style(31, 39), green = style(32, 39), yellow = style(33, 39), cyan = style(36, 39), gray = style(90, 39);
export const bgYellow = style(43, 49);
export const stripAnsi = (text: string): string => (text.includes('\x1b') ? text.replace(/\x1b\[[0-9;]*m/g, '') : text);
