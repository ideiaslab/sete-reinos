// Gera android/jni/terrain_consts.h a partir das mesmas constantes do jogo.
import { writeFileSync, mkdirSync } from 'node:fs';

const F = (v) => (String(v).includes('.') ? `${v}f` : `${v}.0f`);
const SCALE_X = 54;
const SCALE_Z = 54;
const WORLD_GROW = SCALE_X / 36;

const BASE_CONTINENT = [
  [-28, -7], [-23, -11.5], [-14, -14], [-4, -15], [5, -14.6], [13, -13],
  [20, -10.5], [26, -6.5], [29, -1], [28.5, 5], [26, 10], [20, 13],
  [11, 14.8], [2, 15.5], [-7, 15], [-15, 13.5], [-21, 11], [-25, 7],
  [-28, 7.5], [-31, 6.5], [-31.5, 4.5], [-30, 3], [-28, 2], [-29, -3],
];

const BASE_REGIONS = [
  { name: 'Guilherme', poly: [[-28.5,-1.5],[-22,-4.6],[-16,-5.6],[-9,-5.2],[-2.8,-5.5],[-2,-9.5],[-1.5,-14.8],[-4,-15],[-14,-14],[-23,-11.5],[-28,-7],[-29,-3]] },
  { name: 'Lincoln', poly: [[-1.5,-14.8],[5,-14.6],[13,-13],[20,-10.5],[26,-6.5],[29,-1],[24,-1],[18,-3.8],[7,-3.8],[-4,-3.5],[-2.8,-5.5],[-2,-9.5]] },
  { name: 'Taracha', poly: [[18,-3.8],[24,-1],[29,-1],[28.5,5],[26,10],[18,10.2],[11,9.3],[11,9],[9,7.5],[8,3],[8.5,-1]] },
  { name: 'Tadeu', poly: [[-4,-3.5],[-5,0.5],[-4.5,4.5],[-4.5,7.5],[-1,9.3],[5,9.8],[11,9.3],[11,9],[9,7.5],[8,3],[8.5,-1],[18,-3.8],[7,-3.8]] },
  { name: 'Matheus', poly: [[-19,7],[-16,8.5],[-12,9.8],[-1,9.3],[5,9.8],[11,9.3],[18,10.2],[26,10],[20,13],[11,14.8],[2,15.5],[-7,15],[-15,13.5],[-21,11],[-22,10]] },
  { name: 'Isaac', poly: [[-4,-3.5],[-2.8,-5.5],[-9,-5.2],[-16,-5.6],[-19,-4.4],[-17.5,-2],[-17,2],[-19,7],[-16,8.5],[-12,9.8],[-1,9.3],[-4.5,7.5],[-4.5,4.5],[-5,0.5]] },
  { name: 'Silas', poly: [[-28.5,-1.5],[-22,-4.6],[-19,-4.4],[-17.5,-2],[-17,2],[-19,7],[-22,10],[-25,7],[-28,7.5],[-31,6.5],[-31.5,4.5],[-30,3],[-28,2]] },
];

const scalePoly = (poly) => poly.map(([x, z]) => [x * SCALE_X, z * SCALE_Z]);
const MAT_PIVOT_Z = 9 * SCALE_Z;
const extendSouth = (poly) =>
  poly.map(([x, z]) => [x, z > MAT_PIVOT_Z ? MAT_PIVOT_Z + (z - MAT_PIVOT_Z) * 1.3 : z]);

const CONTINENT = extendSouth(scalePoly(BASE_CONTINENT));
const REGIONS = BASE_REGIONS.map((r) => ({ name: r.name, poly: extendSouth(scalePoly(r.poly)) }));

const centroid = (poly) => {
  let x = 0, z = 0;
  for (const [px, pz] of poly) { x += px; z += pz; }
  return [x / poly.length, z / poly.length];
};
const regionCenter = (name) => centroid(REGIONS.find((r) => r.name === name).poly);

const C = (name) => regionCenter(name);

const PEAKS = [
  { x: C('Guilherme')[0], z: C('Guilherme')[1], r: 300, h: 52 },
  { x: C('Lincoln')[0], z: C('Lincoln')[1], r: 260, h: 40 },
  { x: C('Isaac')[0], z: C('Isaac')[1], r: 240, h: 34 },
  { x: C('Matheus')[0], z: C('Matheus')[1], r: 220, h: 30 },
  { x: C('Silas')[0], z: C('Silas')[1], r: 150, h: 16 },
  { x: C('Taracha')[0], z: C('Taracha')[1], r: 130, h: 12 },
  { x: C('Tadeu')[0], z: C('Tadeu')[1], r: 100, h: 8 },
  { x: C('Guilherme')[0] + 120, z: C('Guilherme')[1] - 100, r: 140, h: 22 },
  { x: C('Guilherme')[0] - 150, z: C('Guilherme')[1] + 120, r: 120, h: 18 },
  { x: C('Lincoln')[0] + 100, z: C('Lincoln')[1] + 80, r: 130, h: 16 },
  { x: C('Lincoln')[0] - 120, z: C('Lincoln')[1] - 90, r: 110, h: 14 },
  { x: C('Isaac')[0] + 90, z: C('Isaac')[1] + 100, r: 120, h: 15 },
  { x: C('Isaac')[0] - 100, z: C('Isaac')[1] - 80, r: 100, h: 12 },
  { x: C('Matheus')[0] + 110, z: C('Matheus')[1] - 90, r: 110, h: 13 },
  { x: C('Matheus')[0] - 90, z: C('Matheus')[1] + 100, r: 100, h: 11 },
  { x: C('Silas')[0] + 70, z: C('Silas')[1] + 60, r: 90, h: 9 },
  { x: C('Taracha')[0] + 60, z: C('Taracha')[1] - 50, r: 80, h: 8 },
  { x: C('Tadeu')[0] + 80, z: C('Tadeu')[1] + 70, r: 90, h: 7 },
  { x: C('Tadeu')[0] + 400, z: C('Tadeu')[1] - 300, r: 180, h: -16 },
  { x: C('Isaac')[0] - 300, z: C('Isaac')[1] + 200, r: 160, h: -12 },
  { x: C('Matheus')[0] + 200, z: C('Matheus')[1] + 300, r: 200, h: -18 },
  { x: C('Guilherme')[0] - 200, z: C('Guilherme')[1] + 250, r: 150, h: -10 },
  { x: C('Tadeu')[0] - 200, z: C('Tadeu')[1] + 150, r: 160, h: -14 },
  { x: C('Isaac')[0] + 180, z: C('Isaac')[1] - 160, r: 150, h: -12 },
  { x: C('Matheus')[0] - 180, z: C('Matheus')[1] - 180, r: 170, h: -16 },
  { x: C('Guilherme')[0] + 160, z: C('Guilherme')[1] + 180, r: 140, h: -10 },
  { x: C('Lincoln')[0] - 140, z: C('Lincoln')[1] + 160, r: 130, h: -9 },
  { x: C('Silas')[0] + 120, z: C('Silas')[1] - 100, r: 120, h: -8 },
  { x: C('Taracha')[0] - 100, z: C('Taracha')[1] + 120, r: 110, h: -7 },
];

mkdirSync('android/jni', { recursive: true });

let h = `#ifndef TERRAIN_CONSTS_H\n#define TERRAIN_CONSTS_H\n\n`;
h += `#define SCALE_X ${SCALE_X}\n#define SCALE_Z ${SCALE_Z}\n#define WORLD_GROW ${F(WORLD_GROW)}\n`;
h += `#define HFX ${F(2.4 / SCALE_X)}\n#define HFZ ${F(2.4 / SCALE_Z)}\n\n`;
const CTAD = C('Tadeu');
h += `#define PLAIN_X ${F(CTAD[0])}\n#define PLAIN_Z ${F(CTAD[1])}\n#define PLAIN_R 240.0f\n\n`;

h += `static const int CONTINENT_N = ${CONTINENT.length};\n`;
h += `static const float CONTINENT[${CONTINENT.length}][2] = {\n`;
for (const [x, z] of CONTINENT) h += `  {${F(x)}, ${F(z)}},\n`;
h += `};\n\n`;

h += `static const int PEAKS_N = ${PEAKS.length};\n`;
h += `typedef struct { float x, z, r, hh; } Peak;\n`;
h += `static const Peak PEAKS[${PEAKS.length}] = {\n`;
for (const p of PEAKS) h += `  {${F(p.x)}, ${F(p.z)}, ${F(p.r)}, ${F(p.h)}},\n`;
h += `};\n\n`;
h += `#endif\n`;

writeFileSync('android/jni/terrain_consts.h', h);
console.log('gerado android/jni/terrain_consts.h');
console.log('PEAKS', PEAKS.length, 'CONTINENT', CONTINENT.length);
