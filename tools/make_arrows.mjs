import fs from 'fs';
import path from 'path';
import { fileURLToPath, pathToFileURL } from 'url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(here);
const compilerDir = process.env.ARROWS_COMPILER || '/tmp/arrows-compiler';
const { convert } = await import(pathToFileURL(path.join(compilerDir, 'js/convert.js')).href);

const sourcePath = path.join(root, 'tokipona_online.asm');
const outPath = path.join(root, 'tokipona_chubrik32k.arrows');
const source = fs.readFileSync(sourcePath, 'utf8');
const res = await convert(source, 'asm-v2', '32k');
if (res.errors && res.errors.length) {
  console.error('Compilation failed:', res.errors.length);
  for (const e of res.errors.slice(0, 20)) console.error(e);
  process.exit(1);
}
fs.writeFileSync(outPath, res.text, 'utf8');
console.log('errors:', res.errors?.length ?? 0);
console.log('byteCount:', res.byteCount);
console.log('textLength:', res.text.length);
console.log('written:', outPath);
