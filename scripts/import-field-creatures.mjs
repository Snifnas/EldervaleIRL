import {rigFieldBoar} from './rig-field-boar.mjs';
import {rigMarketMimic} from './rig-market-mimic.mjs';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { mkdtemp, readFile, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const sources = [
  ['wild-boar', 'https://media.shuriken.studio/library/low-poly-wild-boar/9d99cae45929/low-poly-wild-boar.glb', '9d99cae4592978fcac0d345f440cb8845f082fa90f0143237c0f15d4a60cdf9b', 'Shuriken Studio free model license'],
  ['bog-monster', 'https://vinish-models.pages.dev/monsters/bog-monster.glb', 'b6cee1e1fce1e37e3b58fabddd427de09a79cc93739452068bc1bdb87bcea644', 'CC BY 4.0'],
  ['stone-golem', 'https://vinish-models.pages.dev/monsters/stone-golem.glb', '72a1baebed199b3399cae83268f904f51f22b2f47107202599b160c36f286097', 'CC BY 4.0'],
  ['gargoyle', 'https://vinish-models.pages.dev/monsters/gargoyle.glb', '36013f7375cbae1fc77163e2e31bc768c22d0e48187d9d501f58c734d1c3e876', 'CC BY 4.0'],
  ['treant', 'https://vinish-models.pages.dev/monsters/treant.glb', 'f648e6c8eae824867363ffd6fdbd6751ff1bf3d2827f399ad8a06915ce4be4fe', 'CC BY 4.0'],
  ['antler-wraith', 'https://vinish-models.pages.dev/monsters/antler-wraith.glb', '55c280fe1c9f6085ca64c1c0834bb464c87044ba4d9652bd5d3a7c2f77708ff8', 'CC BY 4.0'],
  ['deep-lurker', 'https://vinish-models.pages.dev/monsters/deep-lurker.glb', 'c2dfd0f2f0545296e29b66d1b8cdae7b292793785a5a4a828d0c9dea9721383e', 'CC BY 4.0'],
  ['horned-demon', 'https://vinish-models.pages.dev/monsters/horned-demon.glb', '1838b48ee68791b6887b1a53d9d9f7c54c632d99912cfb476051fe7a0b90ad94', 'CC BY 4.0'],
  ['lava-brute', 'https://vinish-models.pages.dev/monsters/lava-brute.glb', '1c09033dff67d08d99f61f1f8f308724bce26c5cc1990799db39bcdc56e15633', 'CC BY 4.0'],
  ['forest-treant', 'https://gobkit.com/api/community/file/nwskt6hjiqi5/model?n=3', 'afbae23334c9025970f404243c44c1b84a4bd4fea780ae5c4ae149df6767c805', 'CC0-1.0'],
  ['merchant', 'https://grab3d.com/dl/plague-doctor-rigged/plague-doctor-rigged.glb', '78a3de6da97a77754251181f22f65aacfb0130281b7874deede5867b31461d0d', 'CC0-1.0'],
  ['crab', 'https://vinish-models.pages.dev/sealife/crab.glb', '0a038d5ecc263c5485544639b6bb2504afb642c89524a40266e923eda2680ad5', 'CC BY 4.0'],
  ['purse', 'https://polyfork.dev/cdn/coin-pouch-be4dd8.glb', '8bd02ec5da5353d98d0d972dfd34aae85964ed251252e4082f7d984b0cd67c10', 'Polyfork game license'],
  ['scarecrow', 'https://gobkit.com/freebies/human011/PumpkinScarecrow.glb', '9460ee05d7a6d6bb8099ad1d2c9cfac61096c587b94d8438c7515c68df9ff436', 'CC0-1.0'],
  ['mimic', 'https://cdn.pixabay.com/download/objects3d/2025/11/23/processed_3072__0e5570aa4c.glb', '5577b32dc8034e49eab33dcc10c9accc1a8decf2430361dcb7f4ddc175cca7a4', 'Pixabay Content License'],
];

const folder = 'assets/combat';
const scratch = await mkdtemp(join(tmpdir(), 'eldervale-creatures-'));
async function sourceBytes(url, digest) {
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      const response = await fetch(url, {signal: AbortSignal.timeout(30000)});
      if (!response.ok) throw Error(url + ' returned ' + response.status);
      const bytes = Buffer.from(await response.arrayBuffer());
      if (createHash('sha256').update(bytes).digest('hex') !== digest) throw Error('Source changed at ' + url);
      return bytes;
    } catch (error) {
      if (attempt === 2) throw error;
    }
  }
}

async function prepare([id, source, digest, license]) {
  let bytes = await sourceBytes(source, digest);
  if (id === 'wild-boar') bytes = await rigFieldBoar(bytes);
  if (id === 'mimic') bytes = await rigMarketMimic(bytes);
  if (license === 'CC BY 4.0' || id === 'mimic' || id === 'merchant') {
    const input = join(scratch, id + '.glb'), output = join(scratch, id + '-field.glb');
    await writeFile(input, bytes);
    execFileSync(process.execPath, ['node_modules/gltfpack/cli.js', '-i', input, '-o', output,
      '-kn', '-si', id === 'mimic' ? '0.32' : id === 'merchant' ? '0.055' : '0.19', '-se', '0.035', '-sp', '-ke', '-km', '-af', '24']);
    bytes = await readFile(output);
  }
  const gltf = JSON.parse(bytes.subarray(20, 20 + bytes.readUInt32LE(12)).toString());
  const triangles = gltf.meshes.flatMap(mesh => mesh.primitives).reduce((count, prim) =>
    count + gltf.accessors[prim.indices ?? prim.attributes.POSITION].count / 3, 0);
  const clips = (gltf.animations || []).map(clip => clip.name);
  if (triangles > 24000 || !triangles) throw Error('Invalid field mesh budget for ' + id + ': ' + triangles);
  if (id === 'mimic') {
    if (!clips.includes('Bite') || !gltf.meshes.some(m => m.primitives.some(p => p.targets?.length === 2))) throw Error('Missing mimic jaw poses');
  } else if (id !== 'purse' && ((!gltf.skins?.length && id !== 'crab') || !clips.length)) throw Error('Missing creature rig: ' + id);
  const file = 'field-' + id + '.glb';
  await writeFile(join(folder, file), bytes);
  return {id: 'field-' + id, file, bytes: bytes.length, triangles, clips, source, license};
}

try {
  const manifest = JSON.parse(await readFile(join(folder, 'manifest.json')));
  const entries = [];
  for (let i = 0; i < sources.length; i += 4)
    entries.push(...await Promise.all(sources.slice(i, i + 4).map(prepare)));
  manifest.models = [...manifest.models.filter(m => !m.id.startsWith('field-')), ...entries.filter(m => m.id !== 'field-purse')];
  await writeFile(join(folder, 'manifest.json'), JSON.stringify(manifest, null, 2));
  console.log('Field creature imports:', entries.map(m => m.id + ' ' + m.triangles + ' tris').join(', '));
} finally {
  await rm(scratch, {recursive: true, force: true});
}
