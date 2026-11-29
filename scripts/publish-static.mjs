// Keep the creature-processing toolchain out of the public game download.
import {cp, mkdir, readdir} from 'node:fs/promises';
const output = 'dist';
await mkdir(output, {recursive:true});
for (const entry of await readdir('.', {withFileTypes:true})) {
  if (entry.isDirectory() && !['assets','docs','models','vendor'].includes(entry.name)) continue;
  if (!entry.isDirectory() && !/\.(css|html|js|jpg|png|svg|webmanifest|webp)$/.test(entry.name)) continue;
  await cp(entry.name, output+'/'+entry.name, {recursive:true});
}
