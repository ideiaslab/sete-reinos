import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import './style.css';

/* =========================================================
   Abertura: tela de carregamento, menu e carregamento do mundo
   O mundo é montado em passos, com pausas para a tela pintar.
   ========================================================= */
async function bootGame() {
  const bootTextEl = document.getElementById('bootText');
  const nextPaint = () => new Promise((r) => requestAnimationFrame(() => setTimeout(r, 0)));
  const bootStatus = (text) => {
    if (bootTextEl) bootTextEl.textContent = text;
  };
  bootStatus('Lendo o mundo…');
  await nextPaint();


/* =========================================================
   Mapa do continente (modelo do desenho)
   Coordenadas base: x = leste/oeste, z = norte(-)/sul(+)
   O mundo é desenhado na escala base e depois multiplicado.
   ========================================================= */

const SCALE_X = 54; // mapa 2,25x maior em área
const SCALE_Z = 54; // campo bem mais amplo
const WORLD_GROW = SCALE_X / 36;

const BASE_CONTINENT = [
  [-28, -7], [-23, -11.5], [-14, -14], [-4, -15], [5, -14.6], [13, -13],
  [20, -10.5], [26, -6.5], [29, -1], [28.5, 5], [26, 10], [20, 13],
  [11, 14.8], [2, 15.5], [-7, 15], [-15, 13.5], [-21, 11], [-25, 7],
  [-28, 7.5], [-31, 6.5], [-31.5, 4.5], [-30, 3], [-28, 2], [-29, -3],
];

const BASE_REGIONS = [
  {
    name: 'Guilherme',
    title: 'Reino das Montanhas',
    color: 0x8fb3ff,
    ground: '#5c6a72',
    shape: 'mountain',
    story: 'As montanhas de Guilherme raspam o céu. Suba os picos e olhe o continente inteiro.',
    poly: [
      [-28.5, -1.5], [-22, -4.6], [-16, -5.6], [-9, -5.2], [-2.8, -5.5],
      [-2, -9.5], [-1.5, -14.8], [-4, -15], [-14, -14], [-23, -11.5],
      [-28, -7], [-29, -3],
    ],
  },
  {
    name: 'Lincoln',
    title: 'Reino das Nuvens Divinas',
    color: 0xffb066,
    ground: '#c08a55',
    shape: 'cloud',
    story: 'Lincoln é o reino do poente. Nuvens divinas passam devagar sobre o planalto dourado.',
    poly: [
      [-1.5, -14.8], [5, -14.6], [13, -13], [20, -10.5], [26, -6.5],
      [29, -1], [24, -1], [18, -3.8], [7, -3.8], [-4, -3.5], [-2.8, -5.5],
      [-2, -9.5],
    ],
  },
  {
    name: 'Taracha',
    title: 'Reino do Oásis Rúnico',
    color: 0x34d399,
    ground: '#3d7a52',
    shape: 'oasis',
    story: 'No oásis de Taracha a água corre entre pedras com runas antigas gravadas.',
    poly: [
      [18, -3.8], [24, -1], [29, -1], [28.5, 5], [26, 10], [18, 10.2],
      [11, 9.3], [11, 9], [9, 7.5], [8, 3], [8.5, -1],
    ],
  },
  {
    name: 'Tadeu',
    title: 'Reino da Imensidão',
    color: 0xf3d27a,
    ground: '#9a8c5d',
    shape: 'vast',
    story: 'Tadeu é a imensidão: planície aberta até onde a vista alcança. Aqui o vento é o único som.',
    poly: [
      [-4, -3.5], [-5, 0.5], [-4.5, 4.5], [-4.5, 7.5], [-1, 9.3], [5, 9.8],
      [11, 9.3], [11, 9], [9, 7.5], [8, 3], [8.5, -1], [18, -3.8], [7, -3.8],
    ],
  },
  {
    name: 'Matheus',
    title: 'Reino do Centro Urbano',
    color: 0xa78bfa,
    ground: '#584a78',
    shape: 'city',
    story: 'Matheus é o centro urbano, também chamado reino da aura. As luzes das ruas nunca apagam.',
    poly: [
      [-19, 7], [-16, 8.5], [-12, 9.8], [-1, 9.3], [5, 9.8], [11, 9.3],
      [18, 10.2], [26, 10], [20, 13], [11, 14.8], [2, 15.5], [-7, 15],
      [-15, 13.5], [-21, 11], [-22, 10],
    ],
  },
  {
    name: 'Isaac',
    title: 'Reino da Filosofia e História',
    color: 0xfde68a,
    ground: '#b3a482',
    shape: 'ruins',
    story: 'Em Isaac ficam as ruínas e os livros dos antigos. Cada pilar guarda uma lição.',
    poly: [
      [-4, -3.5], [-2.8, -5.5], [-9, -5.2], [-16, -5.6], [-19, -4.4],
      [-17.5, -2], [-17, 2], [-19, 7], [-16, 8.5], [-12, 9.8], [-1, 9.3],
      [-4.5, 7.5], [-4.5, 4.5], [-5, 0.5],
    ],
  },
  {
    name: 'Silas',
    title: 'Reino da Tecnologia e Riqueza',
    color: 0x22d3ee,
    ground: '#2b7a83',
    shape: 'tech',
    story: 'Silas nasce com o sol. Torres de metal e riqueza brilham na costa leste.',
    poly: [
      [-28.5, -1.5], [-22, -4.6], [-19, -4.4], [-17.5, -2], [-17, 2],
      [-19, 7], [-22, 10], [-25, 7], [-28, 7.5], [-31, 6.5],
      [-31.5, 4.5], [-30, 3], [-28, 2],
    ],
  },
];

const scalePoly = (poly) => poly.map(([x, z]) => [x * SCALE_X, z * SCALE_Z]);

/* O Reino do Matheus cresce 1,3x para o sul; o continente acompanha */
const MAT_PIVOT_Z = 9 * SCALE_Z;
const extendSouth = (poly) =>
  poly.map(([x, z]) => [x, z > MAT_PIVOT_Z ? MAT_PIVOT_Z + (z - MAT_PIVOT_Z) * 1.3 : z]);

const CONTINENT = extendSouth(scalePoly(BASE_CONTINENT));
const REGIONS = BASE_REGIONS.map((r) => ({ ...r, poly: extendSouth(scalePoly(r.poly)) }));

const MAP_W = 64 * SCALE_X;
const MAP_H = 32 * SCALE_Z;

const TAU = Math.PI * 2;
const WALK_SPEED = 16;
const GRAVITY = 24;
const JUMP_V = 9.8;
const IS_TOUCH = window.matchMedia('(pointer: coarse)').matches || navigator.maxTouchPoints > 0;
document.documentElement.classList.toggle('touch', IS_TOUCH);

/* ---------- Nível do aparelho (referência: perfis por RAM do Minecraft) ----------
   No celular escolhe o perfil pela memória e pelos núcleos. No computador usa
   sempre o perfil alto. O perfil fica guardado para não reavaliar toda vez. */
let mobileTier = 'high';
if (IS_TOUCH) {
  try {
    const saved = localStorage.getItem('sete-reinos-tier');
    if (saved === 'low' || saved === 'mid' || saved === 'high') mobileTier = saved;
    else {
      const mem = navigator.deviceMemory || 4;
      const cores = navigator.hardwareConcurrency || 4;
      if (mem <= 3 || cores <= 4) mobileTier = 'low';
      else if (mem <= 6 || cores <= 6) mobileTier = 'mid';
      else mobileTier = 'high';
      localStorage.setItem('sete-reinos-tier', mobileTier);
    }
  } catch {
    mobileTier = 'mid';
  }
}
const IS_LOW_TIER = IS_TOUCH && mobileTier === 'low';

/* Teto de pixels por ponto: 1 no celular (sem borrar), até 1.5 no computador */
let pixelCap = IS_TOUCH ? 1 : 1.5;
try {
  const n = localStorage.getItem('sete-reinos-nitidez');
  if (n === '1' || n === '1.25' || n === '1.5') pixelCap = Number(n);
} catch {}
function applyPixelRatio() {
  renderer.setPixelRatio(Math.min(window.devicePixelRatio, pixelCap));
  if (composer) composer.setPixelRatio(renderer.getPixelRatio());
}
const TOTAL_FRAGMENTS = REGIONS.length * 3;

/* ---------- Utilidades ---------- */
function mulberry32(seed) {
  return function () {
    seed |= 0;
    seed = (seed + 0x6d2b79f5) | 0;
    let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/* MeshLambertMaterial: shader mais leve que Standard (sem PBR), mantém iluminação */
const mat = (color, opts = {}) =>
  new THREE.MeshLambertMaterial({ color, ...opts });

function pointInPoly(x, z, poly) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const xi = poly[i][0];
    const zi = poly[i][1];
    const xj = poly[j][0];
    const zj = poly[j][1];
    if (zi > z !== zj > z && x < ((xj - xi) * (z - zi)) / (zj - zi) + xi) inside = !inside;
  }
  return inside;
}

/* Ruído barato para relevo rochoso e texturas */
function hash2(ix, iz) {
  let h = Math.imul(ix, 374761393) + Math.imul(iz, 668265263);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}

function noise2(x, z) {
  const ix = Math.floor(x);
  const iz = Math.floor(z);
  const fx = x - ix;
  const fz = z - iz;
  const ux = fx * fx * (3 - 2 * fx);
  const uz = fz * fz * (3 - 2 * fz);
  const a = hash2(ix, iz);
  const b = hash2(ix + 1, iz);
  const c = hash2(ix, iz + 1);
  const d = hash2(ix + 1, iz + 1);
  return a + (b - a) * ux + (c - a) * uz + (a - b - c + d) * ux * uz;
}

function ridged2(x, z) {
  const n = noise2(x, z) * 0.65 + noise2(x * 2.1 + 13, z * 2.1 - 7) * 0.35;
  return 1 - Math.abs(n * 2 - 1);
}

function distToEdges(x, z, poly) {
  let best = Infinity;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const [ax, az] = poly[j];
    const [bx, bz] = poly[i];
    const dx = bx - ax;
    const dz = bz - az;
    const len2 = dx * dx + dz * dz || 1;
    let t = ((x - ax) * dx + (z - az) * dz) / len2;
    t = Math.max(0, Math.min(1, t));
    const px = ax + dx * t;
    const pz = az + dz * t;
    best = Math.min(best, Math.hypot(x - px, z - pz));
  }
  return best;
}

function centroid(poly) {
  let x = 0;
  let z = 0;
  for (const [px, pz] of poly) {
    x += px;
    z += pz;
  }
  return [x / poly.length, z / poly.length];
}

function polyBounds(poly) {
  let minX = Infinity;
  let maxX = -Infinity;
  let minZ = Infinity;
  let maxZ = -Infinity;
  for (const [x, z] of poly) {
    minX = Math.min(minX, x);
    maxX = Math.max(maxX, x);
    minZ = Math.min(minZ, z);
    maxZ = Math.max(maxZ, z);
  }
  return { minX, maxX, minZ, maxZ };
}

/* ---------- Relevo do chão ---------- */
const HFX = 2.4 / SCALE_X;
const HFZ = 2.4 / SCALE_Z;

const regionCenter = (name) => centroid(REGIONS.find((r) => r.name === name).poly);
const C_GUI = regionCenter('Guilherme');
const C_LIN = regionCenter('Lincoln');
const C_ISA = regionCenter('Isaac');
const C_TAD = regionCenter('Tadeu');
const C_MAT = regionCenter('Matheus');
const C_SIL = regionCenter('Silas');
const C_TAR = regionCenter('Taracha');

/* Serras e planaltos próprios de cada reino */
/* Reinos de montanhas grandes: Guilherme, Lincoln, Isaac, Matheus */
/* Reinos de montanhas médias/baixas: Silas, Tadeu, Taracha */
const PEAKS = [
  { x: C_GUI[0], z: C_GUI[1], r: 300, h: 52 },
  { x: C_LIN[0], z: C_LIN[1], r: 260, h: 40 },
  { x: C_ISA[0], z: C_ISA[1], r: 240, h: 34 },
  { x: C_MAT[0], z: C_MAT[1], r: 220, h: 30 },
  { x: C_SIL[0], z: C_SIL[1], r: 150, h: 16 },
  { x: C_TAR[0], z: C_TAR[1], r: 130, h: 12 },
  { x: C_TAD[0], z: C_TAD[1], r: 100, h: 8 },
  /* Montanhas médias e baixas extras */
  { x: C_GUI[0] + 120, z: C_GUI[1] - 100, r: 140, h: 22 },
  { x: C_GUI[0] - 150, z: C_GUI[1] + 120, r: 120, h: 18 },
  { x: C_LIN[0] + 100, z: C_LIN[1] + 80, r: 130, h: 16 },
  { x: C_LIN[0] - 120, z: C_LIN[1] - 90, r: 110, h: 14 },
  { x: C_ISA[0] + 90, z: C_ISA[1] + 100, r: 120, h: 15 },
  { x: C_ISA[0] - 100, z: C_ISA[1] - 80, r: 100, h: 12 },
  { x: C_MAT[0] + 110, z: C_MAT[1] - 90, r: 110, h: 13 },
  { x: C_MAT[0] - 90, z: C_MAT[1] + 100, r: 100, h: 11 },
  { x: C_SIL[0] + 70, z: C_SIL[1] + 60, r: 90, h: 9 },
  { x: C_TAR[0] + 60, z: C_TAR[1] - 50, r: 80, h: 8 },
  { x: C_TAD[0] + 80, z: C_TAD[1] + 70, r: 90, h: 7 },
  /* Vales e depressões extras */
  { x: C_TAD[0] + 400, z: C_TAD[1] - 300, r: 180, h: -16 },
  { x: C_ISA[0] - 300, z: C_ISA[1] + 200, r: 160, h: -12 },
  { x: C_MAT[0] + 200, z: C_MAT[1] + 300, r: 200, h: -18 },
  { x: C_GUI[0] - 200, z: C_GUI[1] + 250, r: 150, h: -10 },
  { x: C_TAD[0] - 200, z: C_TAD[1] + 150, r: 160, h: -14 },
  { x: C_ISA[0] + 180, z: C_ISA[1] - 160, r: 150, h: -12 },
  { x: C_MAT[0] - 180, z: C_MAT[1] - 180, r: 170, h: -16 },
  { x: C_GUI[0] + 160, z: C_GUI[1] + 180, r: 140, h: -10 },
  { x: C_LIN[0] - 140, z: C_LIN[1] + 160, r: 130, h: -9 },
  { x: C_SIL[0] + 120, z: C_SIL[1] - 100, r: 120, h: -8 },
  { x: C_TAR[0] - 100, z: C_TAR[1] + 120, r: 110, h: -7 },
];
const PLAINS = [{ x: C_TAD[0], z: C_TAD[1], r: 240, flat: 1 }];

function terrainHeightJS(x, z) {
  const X = x * HFX;
  const Z = z * HFZ;
  let h =
    Math.sin(X * 0.055 + 1.7) * Math.cos(Z * 0.062 - 0.6) * 3.6 +
    Math.sin(X * 0.128 - 0.9) * Math.cos(Z * 0.108 + 2.1) * 1.7 +
    Math.sin((X + Z) * 0.235) * 0.55 +
    Math.sin(X * 0.61 - Z * 0.37) * 0.18 +
    Math.sin(X * 0.019 + 2.1) * Math.cos(Z * 0.027 - 1.4) * 2.8;
  h += (noise2(x * 0.014 + 3.1, z * 0.014 - 8.2) - 0.5) * 3.4;
  const ridge = Math.sin(X * 0.031 + 0.4) * Math.cos(Z * 0.043 - 1.2);
  h += Math.max(0, ridge) ** 2 * 9.5;
  const ridge2 = Math.sin(X * 0.071 - 0.6) * Math.cos(Z * 0.059 + 1.1);
  h += Math.max(0, ridge2) ** 2 * 4.0;
  const edge = distToEdges(x, z, CONTINENT);
  let y = 1.2 + h * THREE.MathUtils.smoothstep(edge, 1.2, 26 * WORLD_GROW);

  /* Picos com faces irregulares: menos cones lisos, mais cristas e ravinas */
  let mountain = 0;
  const jag = 0.72 + 0.28 * ridged2(x * 0.006 + 4.7, z * 0.006 - 2.3) + (noise2(x * 0.016, z * 0.016) - 0.5) * 0.22;
  for (const p of PEAKS) {
    const r = p.r * WORLD_GROW;
    const d = Math.hypot(x - p.x, z - p.z);
    if (d < r) {
      const t = 1 - d / r;
      const profile = Math.pow(t, p.h > 0 ? 1.55 : 1.3) * jag;
      y += p.h * (p.h > 0 ? 1.22 : 1.08) * profile;
      if (p.h > 0) mountain = Math.max(mountain, t);
    }
  }
  if (mountain > 0.01) {
    const crag = (ridged2(x * 0.012 - 5.1, z * 0.012 + 2.8) - 0.48) * 24;
    y += crag * mountain * mountain;
    y += (noise2(x * 0.035 + 1.3, z * 0.035 - 4.1) - 0.5) * 5.2 * mountain;
  }
  for (const p of PLAINS) {
    const d = Math.hypot(x - p.x, z - p.z);
    if (d < p.r) y = THREE.MathUtils.lerp(y, 2.4, (1 - d / p.r) ** 1.5 * p.flat);
  }
  return Math.max(0.45, y);
}

/* Ponte para biblioteca nativa (NDK): usa o .so quando disponível, senão JS */
let nativeTerrainAvailable = false;
try {
  if (window.NativeBridge && typeof window.NativeBridge.available === 'function' && window.NativeBridge.available()) {
    nativeTerrainAvailable = true;
  }
} catch (e) { nativeTerrainAvailable = false; }
function terrainHeight(x, z) {
  if (nativeTerrainAvailable) {
    try {
      const v = window.NativeBridge.terrainHeight(x, z);
      if (!isNaN(v)) return v;
    } catch (e) { nativeTerrainAvailable = false; }
  }
  return terrainHeightJS(x, z);
}

function slopeAt(x, z, dirX, dirZ, step) {
  const h0 = terrainHeight(x, z);
  const h1 = terrainHeight(x + dirX * step, z + dirZ * step);
  return Math.abs(h1 - h0) / step;
}

/* ---------- Cena ---------- */
const app = document.getElementById('app');
const scene = new THREE.Scene();
const SKY_TOP = 0x274a86;
const SKY_BOTTOM = 0xf0b47c;
const skyTopColor = new THREE.Color(SKY_TOP);
const skyBotColor = new THREE.Color(SKY_BOTTOM);
const nightTopColor = new THREE.Color(0x060a1a);
const nightBotColor = new THREE.Color(0x1a1430);
scene.fog = new THREE.FogExp2(0x6c6a8a, 0.00052);

/* ---------- Névoa baixa (com altura) ----------
   O three só tem névoa por distância. Aqui os pedaços de shader da névoa
   também olham a altura do mundo: perto do chão fica densa, no alto quase
   não existe. Com mist = 0 o resultado é igual ao de antes. */
const fogMistUniform = { value: 0 };
const fogMistHeightUniform = { value: 16 };

THREE.ShaderChunk.fog_pars_vertex = `
#ifdef USE_FOG
	varying float vFogDepth;
	varying float vFogHeight;
#endif`;

THREE.ShaderChunk.fog_vertex = `
#ifdef USE_FOG
	vFogDepth = - mvPosition.z;
	vec4 fogWorldPos = vec4( transformed, 1.0 );
	#ifdef USE_INSTANCING
		fogWorldPos = instanceMatrix * fogWorldPos;
	#endif
	vFogHeight = ( modelMatrix * fogWorldPos ).y;
#endif`;

THREE.ShaderChunk.fog_pars_fragment = `
#ifdef USE_FOG
	uniform vec3 fogColor;
	varying float vFogDepth;
	varying float vFogHeight;
	uniform float fogMist;
	uniform float fogMistHeight;
	#ifdef FOG_EXP2
		uniform float fogDensity;
	#else
		uniform float fogNear;
		uniform float fogFar;
	#endif
#endif`;

THREE.ShaderChunk.fog_fragment = `
#ifdef USE_FOG
	#ifdef FOG_EXP2
		float fogFactor = 1.0 - exp( - fogDensity * fogDensity * vFogDepth * vFogDepth );
	#else
		float fogFactor = smoothstep( fogNear, fogFar, vFogDepth );
	#endif
	float mistBand = exp( - max( vFogHeight, 0.0 ) / max( fogMistHeight, 1.0 ) );
	float mistFactor = ( 1.0 - exp( - fogMist * vFogDepth * mistBand * mistBand ) ) * ( 1.0 - fogFactor );
	gl_FragColor.rgb = mix( gl_FragColor.rgb, fogColor, clamp( fogFactor + mistFactor, 0.0, 1.0 ) );
#endif`;

/* Entrega os valores da névoa para todos os materiais que usam névoa */
let mistApplied = false;
function applyFogMist() {
  const seen = new Set();
  scene.traverse((o) => {
    const list = Array.isArray(o.material) ? o.material : o.material ? [o.material] : [];
    for (const m of list) {
      if (!m || seen.has(m) || m.isShaderMaterial || m.fog === false) continue;
      seen.add(m);
      const prev = m.onBeforeCompile;
      m.onBeforeCompile = (shader, r) => {
        if (prev) prev(shader, r);
        shader.uniforms.fogMist = fogMistUniform;
        shader.uniforms.fogMistHeight = fogMistHeightUniform;
      };
      m.needsUpdate = true;
    }
  });
}

const camera = new THREE.PerspectiveCamera(62, window.innerWidth / window.innerHeight, 0.1, 16000);
const renderer = new THREE.WebGLRenderer({ antialias: !IS_TOUCH, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, pixelCap));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = IS_TOUCH ? THREE.PCFShadowMap : THREE.PCFSoftShadowMap;
renderer.shadowMap.autoUpdate = false;
renderer.shadowMap.needsUpdate = true;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.08;
app.appendChild(renderer.domElement);

/* ---------- Bloom barato ----------
   Só liga à noite, quando lampiões e janelas brilham. O desfoque roda em
   meia resolução para o custo ficar baixo no celular. */
let composer = null;
let bloomPass = null;
let bloomOn = false;
let bloomAllowed = true;

function buildComposer() {
  if (composer) return;
  const size = getViewportSize();
  const rt = new THREE.WebGLRenderTarget(size.width, size.height, {
    type: THREE.HalfFloatType,
    samples: IS_TOUCH ? 0 : 2,
  });
  composer = new EffectComposer(renderer, rt);
  composer.setPixelRatio(renderer.getPixelRatio());
  composer.addPass(new RenderPass(scene, camera));
  bloomPass = new UnrealBloomPass(
    new THREE.Vector2(size.width / 2, size.height / 2),
    0.5,
    0.45,
    0.85
  );
  composer.addPass(bloomPass);
  composer.addPass(new OutputPass());
  composer.setSize(size.width, size.height);
}

/* Céu em degradê: claro no poente, escuro no alto */
const skyMat = new THREE.ShaderMaterial({
  side: THREE.BackSide,
  depthWrite: false,
  fog: false,
  uniforms: {
    top: { value: new THREE.Color(SKY_TOP) },
    bottom: { value: new THREE.Color(SKY_BOTTOM) },
    sunDir: { value: new THREE.Vector3(0, 1, 0) },
    warm: { value: new THREE.Color(0xff8f4a) },
    glow: { value: 0 },
  },
  vertexShader:
    'varying vec3 vP; void main(){ vP = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
  fragmentShader:
    'uniform vec3 top; uniform vec3 bottom; uniform vec3 sunDir; uniform vec3 warm; uniform float glow; varying vec3 vP;' +
    'void main(){ vec3 dir = normalize(vP);' +
    'float h = clamp(dir.y * 1.4 + 0.22, 0.0, 1.0);' +
    'vec3 c = mix(bottom, top, pow(h, 0.75));' +
    /* Dispersão de Rayleigh: a luz do céu cresce perto do sol */
    'float mu = clamp(dot(dir, sunDir), -1.0, 1.0);' +
    'float phase = 0.75 * (1.0 + mu * mu);' +
    'c *= 0.9 + 0.22 * phase;' +
    /* Poente: faixa quente baixa, só com o sol perto do horizonte */
    'float band = pow(max(mu, 0.0), 5.0) * (1.0 - clamp(dir.y * 1.6, 0.0, 1.0));' +
    'c = mix(c, warm, clamp(band * glow, 0.0, 0.9));' +
    'gl_FragColor = vec4(c, 1.0); }',
});
const skyMesh = new THREE.Mesh(new THREE.SphereGeometry(9500, 16, 12), skyMat);
scene.add(skyMesh);

/* Luz: sol baixo e quente, céu azul frio por cima */
const hemi = new THREE.HemisphereLight(0xa9c8ff, 0x3b3450, 0.72);
scene.add(hemi);

const sun = new THREE.DirectionalLight(0xffcf9b, 2.7);
const sunTarget = new THREE.Object3D();
scene.add(sunTarget);
sun.target = sunTarget;
sun.position.set(40, 34, 22);
sun.castShadow = true;
/* Sombra nítida perto sem mapa gigante: 1024 no computador, 256 no celular */
sun.shadow.mapSize.set(IS_TOUCH ? 256 : 1024, IS_TOUCH ? 256 : 1024);
const sunShadowHalf = IS_TOUCH ? (IS_LOW_TIER ? 70 : 100) : 150;
sun.shadow.camera.left = -sunShadowHalf;
sun.shadow.camera.right = sunShadowHalf;
sun.shadow.camera.top = sunShadowHalf;
sun.shadow.camera.bottom = -sunShadowHalf;
sun.shadow.camera.near = 1;
sun.shadow.camera.far = IS_TOUCH ? (IS_LOW_TIER ? 140 : 220) : 1300;
sun.shadow.bias = -0.0004;
sun.shadow.normalBias = 0.045;
scene.add(sun);

/* Luz fria de preenchimento, sem sombra */
const fill = new THREE.DirectionalLight(0x6f8dff, 0.42);
fill.position.set(-30, 22, -26);
scene.add(fill);

/* Lua: luz azul fraca, sem sombra */
const moon = new THREE.DirectionalLight(0xbcd2ff, 0);
moon.position.set(-40, 60, 30);
scene.add(moon);

/* Brilho em degradê suave: usado no sol, na lua e no chão sob os postes */
function makeGlowTexture(size = 128, falloff = 2.4, peak = 1) {
  const cv = document.createElement('canvas');
  cv.width = size;
  cv.height = size;
  const ctx = cv.getContext('2d');
  const img = ctx.createImageData(size, size);
  const half = (size - 1) / 2;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const dx = (x - half) / half;
      const dy = (y - half) / half;
      const dd = Math.min(1, Math.hypot(dx, dy));
      const a = Math.pow(1 - dd, falloff) * peak;
      const i = (y * size + x) * 4;
      img.data[i] = 255;
      img.data[i + 1] = 255;
      img.data[i + 2] = 255;
      img.data[i + 3] = Math.round(a * 255);
    }
  }
  ctx.putImageData(img, 0, 0);
  const tex = new THREE.CanvasTexture(cv);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.ClampToEdgeWrapping;
  tex.wrapT = THREE.ClampToEdgeWrapping;
  return tex;
}
const glowTex = makeGlowTexture(128, 2.4);
const glowTexSoft = makeGlowTexture(128, 1.5);

/* Disco do sol e disco da lua: nascem e se põem no céu */
const sunDisc = new THREE.Mesh(
  new THREE.SphereGeometry(150, 16, 12),
  new THREE.MeshBasicMaterial({ color: new THREE.Color(3.6, 3.15, 2.35), fog: false, depthWrite: false })
);
sunDisc.renderOrder = -2;
scene.add(sunDisc);
const moonDisc = new THREE.Mesh(
  new THREE.SphereGeometry(142, 16, 12),
  new THREE.MeshBasicMaterial({ color: new THREE.Color(4.1, 4.3, 5.0), fog: false, depthWrite: false })
);
moonDisc.renderOrder = -2;
scene.add(moonDisc);
const sunHalo = new THREE.Mesh(
  new THREE.PlaneGeometry(620, 620),
  new THREE.MeshBasicMaterial({
    map: glowTexSoft,
    color: 0xffd08a,
    transparent: true,
    opacity: 0.55,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    fog: false,
  })
);
sunHalo.renderOrder = -3;
scene.add(sunHalo);
const sunGlow = new THREE.Mesh(
  new THREE.PlaneGeometry(1500, 1500),
  new THREE.MeshBasicMaterial({
    map: glowTexSoft,
    color: new THREE.Color(1.8, 1.15, 0.55),
    transparent: true,
    opacity: 0.9,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    fog: false,
  })
);
sunGlow.renderOrder = -4;
scene.add(sunGlow);
const moonGlow = new THREE.Mesh(
  new THREE.PlaneGeometry(900, 900),
  new THREE.MeshBasicMaterial({
    map: glowTexSoft,
    color: new THREE.Color(0.85, 0.95, 1.35),
    transparent: true,
    opacity: 0.5,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    fog: false,
  })
);
moonGlow.renderOrder = -4;
scene.add(moonGlow);

/* Estrelas */
let starsPoints = null;
let starsMat = null;
{
  const count = 420;
  const pos = new Float32Array(count * 3);
  const rnd = mulberry32(7);
  for (let i = 0; i < count; i++) {
    const theta = rnd() * TAU;
    const phi = Math.acos(1 - rnd() * 0.9);
    const r = 7200;
    pos[i * 3] = Math.sin(phi) * Math.cos(theta) * r;
    pos[i * 3 + 1] = Math.cos(phi) * r * 0.55 + 12;
    pos[i * 3 + 2] = Math.sin(phi) * Math.sin(theta) * r;
  }
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  starsMat = new THREE.PointsMaterial({ color: 0xdbe6ff, size: 1.4, sizeAttenuation: true, transparent: true, opacity: 0.45, fog: false });
  starsPoints = new THREE.Points(geo, starsMat);
  scene.add(starsPoints);
}

/* Texturas procedurais pequenas: baratas e com boa leitura no celular */
function makeCanvasTexture(size, draw, repeatX = 1, repeatY = 1) {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d');
  draw(ctx, size);
  const tex = new THREE.CanvasTexture(c);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(repeatX, repeatY);
  tex.anisotropy = IS_TOUCH ? 2 : 4;
  return tex;
}

const texDetail = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#d8d8d8';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 2200; i++) {
    const v = 170 + Math.floor(Math.random() * 85);
    c.fillStyle = `rgba(${v},${v},${v},${0.12 + Math.random() * 0.2})`;
    c.fillRect(Math.random() * s, Math.random() * s, 1 + Math.random() * 3, 1 + Math.random() * 3);
  }
}, 5, 5);

/* Normal map gerado a partir de um desenho em cinza (claro = alto).
   Sem imagem externa: pequeno e barato, bom para o celular. */
function makeNormalFromHeight(size, drawHeight, repeatX = 1, repeatY = 1) {
  const hc = document.createElement('canvas');
  hc.width = size;
  hc.height = size;
  const hctx = hc.getContext('2d');
  drawHeight(hctx, size);
  const src = hctx.getImageData(0, 0, size, size).data;
  const at = (x, y) => src[(((y + size) % size) * size + ((x + size) % size)) * 4] / 255;
  const out = document.createElement('canvas');
  out.width = size;
  out.height = size;
  const octx = out.getContext('2d');
  const img = octx.createImageData(size, size);
  const clamp = (v) => (v < 0 ? 0 : v > 255 ? 255 : v);
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const dx = at(x + 1, y) - at(x - 1, y);
      const dy = at(x, y + 1) - at(x, y - 1);
      const i = (y * size + x) * 4;
      img.data[i] = clamp(128 - dx * 90);
      img.data[i + 1] = clamp(128 - dy * 90);
      img.data[i + 2] = 255;
      img.data[i + 3] = 255;
    }
  }
  octx.putImageData(img, 0, 0);
  const tex = new THREE.CanvasTexture(out);
  tex.colorSpace = THREE.NoColorSpace;
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(repeatX, repeatY);
  tex.anisotropy = IS_TOUCH ? 2 : 4;
  return tex;
}

/* Ondas do mar: relevo leve para o sol bater na água */
const texWaterNormal = makeNormalFromHeight(128, (c, s) => {
  const img = c.createImageData(s, s);
  for (let y = 0; y < s; y++) {
    for (let x = 0; x < s; x++) {
      const u = (x / s) * TAU;
      const v = (y / s) * TAU;
      const h = Math.sin(u * 4 + Math.sin(v * 2) * 1.2) * 0.5 + Math.sin(v * 6 - u * 1.5) * 0.5;
      const g = Math.round(128 + h * 60);
      const i = (y * s + x) * 4;
      img.data[i] = g;
      img.data[i + 1] = g;
      img.data[i + 2] = g;
      img.data[i + 3] = 255;
    }
  }
  c.putImageData(img, 0, 0);
}, 90, 90);

/* Manchas de brilho na água (mapa de rugosidade) */
const texWaterRough = makeCanvasTexture(64, (c, s) => {
  c.fillStyle = '#b4b4b4';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 90; i++) {
    const v = 140 + Math.floor(Math.random() * 90);
    c.fillStyle = `rgba(${v},${v},${v},0.5)`;
    c.beginPath();
    c.arc(Math.random() * s, Math.random() * s, 3 + Math.random() * 12, 0, TAU);
    c.fill();
  }
}, 26, 26);
/* Rugosidade não é cor: fica em espaço linear */
texWaterRough.colorSpace = THREE.NoColorSpace;

/* Telhas em relevo */
const texRoofNormal = makeNormalFromHeight(128, (c, s) => {
  c.fillStyle = '#b0b0b0';
  c.fillRect(0, 0, s, s);
  for (let y = 0; y < s; y += 12) {
    c.fillStyle = '#242424';
    c.fillRect(0, y, s, 2);
    c.fillStyle = 'rgba(255,255,255,0.18)';
    c.fillRect(0, y + 2, s, 2);
  }
}, 2, 2);

/* Palha em relevo */
const texThatchNormal = makeNormalFromHeight(128, (c, s) => {
  c.fillStyle = '#808080';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 420; i++) {
    const x = Math.random() * s;
    const y = Math.random() * s;
    c.strokeStyle = Math.random() > 0.5 ? 'rgba(255,255,255,0.55)' : 'rgba(0,0,0,0.55)';
    c.lineWidth = 1 + Math.random();
    c.beginPath();
    c.moveTo(x, y);
    c.lineTo(x + 1 + Math.random() * 2, y + 7 + Math.random() * 9);
    c.stroke();
  }
}, 2, 3);

const texBark = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#8a8a8a';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 90; i++) {
    const x = Math.random() * s;
    c.strokeStyle = Math.random() > 0.5 ? 'rgba(30,30,30,0.35)' : 'rgba(240,240,240,0.22)';
    c.lineWidth = 1 + Math.random() * 3;
    c.beginPath();
    c.moveTo(x, 0);
    c.bezierCurveTo(x + 4, s * 0.3, x - 5, s * 0.7, x + 2, s);
    c.stroke();
  }
}, 1, 2);

const texRock = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#c2c2c2';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 260; i++) {
    const v = 120 + Math.floor(Math.random() * 100);
    c.fillStyle = `rgba(${v},${v},${v},0.35)`;
    c.beginPath();
    c.arc(Math.random() * s, Math.random() * s, 2 + Math.random() * 9, 0, TAU);
    c.fill();
  }
  c.strokeStyle = 'rgba(40,40,45,0.35)';
  for (let i = 0; i < 10; i++) {
    c.lineWidth = 1 + Math.random() * 2;
    c.beginPath();
    c.moveTo(Math.random() * s, Math.random() * s);
    c.lineTo(Math.random() * s, Math.random() * s);
    c.stroke();
  }
}, 1, 1);

const texWood = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#b4b4b4';
  c.fillRect(0, 0, s, s);
  for (let y = 0; y < s; y += 16) {
    c.fillStyle = y % 32 === 0 ? 'rgba(60,40,20,0.22)' : 'rgba(255,240,210,0.15)';
    c.fillRect(0, y, s, 2);
    for (let x = 0; x < s; x += 24) {
      c.fillStyle = 'rgba(60,40,20,0.16)';
      c.fillRect(x + ((y / 16) % 2) * 12, y + 3, 1, 12);
    }
  }
  for (let i = 0; i < 40; i++) {
    c.strokeStyle = 'rgba(60,40,20,0.18)';
    c.beginPath();
    c.moveTo(0, Math.random() * s);
    c.bezierCurveTo(s * 0.3, Math.random() * s, s * 0.7, Math.random() * s, s, Math.random() * s);
    c.stroke();
  }
}, 2, 1);

const texPlaster = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#dedede';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 1600; i++) {
    const v = 170 + Math.floor(Math.random() * 80);
    c.fillStyle = `rgba(${v},${v},${v},${0.16 + Math.random() * 0.2})`;
    c.fillRect(Math.random() * s, Math.random() * s, 1 + Math.random() * 2, 1 + Math.random() * 2);
  }
  c.strokeStyle = 'rgba(80,75,68,0.22)';
  c.lineWidth = 1;
  for (let i = 0; i < 4; i++) {
    c.beginPath();
    c.moveTo(Math.random() * s, Math.random() * s);
    c.lineTo(Math.random() * s, Math.random() * s);
    c.stroke();
  }
}, 2, 1);

const texRoof = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#c8c8c8';
  c.fillRect(0, 0, s, s);
  for (let y = 0; y < s; y += 12) {
    c.fillStyle = 'rgba(30,30,35,0.3)';
    c.fillRect(0, y, s, 2);
    for (let x = 0; x < s; x += 16) {
      c.fillStyle = (x / 16 + y / 12) % 2 === 0 ? 'rgba(255,255,255,0.2)' : 'rgba(40,40,45,0.12)';
      c.fillRect(x + ((y / 12) % 2) * 8, y + 2, 15, 10);
    }
  }
}, 2, 2);

const texThatch = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#c8b894';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 700; i++) {
    const x = Math.random() * s;
    const y = Math.random() * s;
    c.strokeStyle = Math.random() > 0.5 ? 'rgba(255,245,210,0.3)' : 'rgba(80,60,25,0.3)';
    c.lineWidth = 1;
    c.beginPath();
    c.moveTo(x, y);
    c.lineTo(x + 2 + Math.random() * 5, y + 8 + Math.random() * 10);
    c.stroke();
  }
}, 2, 3);

const texCloth = makeCanvasTexture(64, (c, s) => {
  c.fillStyle = '#d0d0d0';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < s; i += 3) {
    c.fillStyle = i % 6 === 0 ? 'rgba(255,255,255,0.25)' : 'rgba(30,30,35,0.14)';
    c.fillRect(i, 0, 1, s);
    c.fillRect(0, i, s, 1);
  }
}, 2, 2);

const texDirt = makeCanvasTexture(128, (c, s) => {
  c.fillStyle = '#d0c3ad';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 900; i++) {
    const v = 130 + Math.floor(Math.random() * 90);
    c.fillStyle = `rgba(${v},${v - 12},${v - 30},${0.15 + Math.random() * 0.2})`;
    c.fillRect(Math.random() * s, Math.random() * s, 1 + Math.random() * 4, 1 + Math.random() * 3);
  }
}, 20, 2);

/* ---------- Pintura do mapa (textura do chão) ---------- */
function tracePoly(ctx, poly, W, H) {
  const px = (x) => ((x + MAP_W / 2) / MAP_W) * W;
  const py = (z) => ((z + MAP_H / 2) / MAP_H) * H;
  ctx.beginPath();
  poly.forEach(([x, z], i) => (i === 0 ? ctx.moveTo(px(x), py(z)) : ctx.lineTo(px(x), py(z))));
  ctx.closePath();
}

function paintMap() {
  const W = IS_TOUCH ? 2048 : 3072;
  const H = W / 2;
  const canvas = document.createElement('canvas');
  canvas.width = W;
  canvas.height = H;
  const ctx = canvas.getContext('2d');
  const rnd = mulberry32(42);

  ctx.clearRect(0, 0, W, H);

  /* Chão neutro (frestas entre reinos) */
  tracePoly(ctx, CONTINENT, W, H);
  ctx.fillStyle = '#3a4258';
  ctx.fill();

  const px = (x) => ((x + MAP_W / 2) / MAP_W) * W;
  const py = (z) => ((z + MAP_H / 2) / MAP_H) * H;

  for (const region of REGIONS) {
    tracePoly(ctx, region.poly, W, H);
    ctx.fillStyle = region.ground;
    ctx.fill();
    ctx.save();
    ctx.clip();

    /* Manchas grandes: variação de solo e vegetação */
    for (let i = 0; i < 900; i++) {
      const x = rnd() * W;
      const y = rnd() * H;
      ctx.fillStyle = rnd() > 0.5 ? 'rgba(255,255,255,0.045)' : 'rgba(0,0,0,0.075)';
      ctx.beginPath();
      ctx.ellipse(x, y, 10 + rnd() * 70, 5 + rnd() * 34, rnd() * 3, 0, TAU);
      ctx.fill();
    }

    /* Grão fino, tipo terra e pedrinhas */
    for (let i = 0; i < 3600; i++) {
      const x = rnd() * W;
      const y = rnd() * H;
      const v = rnd() > 0.5 ? 'rgba(255,255,255,0.07)' : 'rgba(0,0,0,0.09)';
      ctx.fillStyle = v;
      ctx.fillRect(x, y, 1 + rnd() * 3, 1 + rnd() * 3);
    }

    /* Padrão próprio de cada reino */
    if (region.shape === 'mountain') {
      ctx.strokeStyle = 'rgba(35,42,58,0.24)';
      for (let i = 0; i < 300; i++) {
        ctx.lineWidth = 1 + rnd() * 3;
        ctx.beginPath();
        const x = rnd() * W;
        const y = rnd() * H;
        ctx.moveTo(x, y);
        ctx.lineTo(x + 40 + rnd() * 160, y + 8 + rnd() * 26);
        ctx.stroke();
      }
    } else if (region.shape === 'cloud') {
      ctx.strokeStyle = 'rgba(255,236,180,0.18)';
      for (let i = 0; i < 260; i++) {
        ctx.lineWidth = 2 + rnd() * 4;
        ctx.beginPath();
        const x = rnd() * W;
        const y = rnd() * H;
        ctx.moveTo(x, y);
        ctx.bezierCurveTo(x + 60, y - 16, x + 130, y + 20, x + 210, y - 4);
        ctx.stroke();
      }
    } else if (region.shape === 'oasis') {
      for (let i = 0; i < 220; i++) {
        ctx.fillStyle = rnd() > 0.5 ? 'rgba(20,80,45,0.22)' : 'rgba(130,240,170,0.10)';
        ctx.beginPath();
        ctx.ellipse(rnd() * W, rnd() * H, 12 + rnd() * 44, 7 + rnd() * 25, rnd() * 3, 0, TAU);
        ctx.fill();
      }
    } else if (region.shape === 'vast') {
      ctx.strokeStyle = 'rgba(92,72,35,0.18)';
      for (let i = 0; i < 900; i++) {
        ctx.lineWidth = 1;
        const x = rnd() * W;
        const y = rnd() * H;
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(x + 3 + rnd() * 5, y - 8 - rnd() * 16);
        ctx.stroke();
      }
    } else if (region.shape === 'city') {
      ctx.strokeStyle = 'rgba(28,24,48,0.32)';
      ctx.lineWidth = 2;
      for (let x = 0; x < W; x += 64) {
        ctx.beginPath();
        ctx.moveTo(x, 0);
        ctx.lineTo(x, H);
        ctx.stroke();
      }
      for (let y = 0; y < H; y += 64) {
        ctx.beginPath();
        ctx.moveTo(0, y);
        ctx.lineTo(W, y);
        ctx.stroke();
      }
    } else if (region.shape === 'ruins') {
      ctx.strokeStyle = 'rgba(86,70,44,0.26)';
      ctx.lineWidth = 2;
      for (let y = 0; y < H; y += 54) {
        for (let x = 0; x < W; x += 54) {
          ctx.strokeRect(x + ((y / 54) % 2) * 27, y, 50, 50);
        }
      }
    } else if (region.shape === 'tech') {
      ctx.strokeStyle = 'rgba(120,250,255,0.22)';
      ctx.lineWidth = 2;
      for (let i = 0; i < 130; i++) {
        const x = rnd() * W;
        const y = rnd() * H;
        ctx.beginPath();
        ctx.moveTo(x, y);
        ctx.lineTo(x + 30 + rnd() * 80, y);
        ctx.lineTo(x + 30 + rnd() * 80, y + 30 + rnd() * 80);
        ctx.stroke();
      }
    }

    ctx.restore();
  }

  /* Faixa de areia e espuma na costa */
  tracePoly(ctx, CONTINENT, W, H);
  ctx.strokeStyle = 'rgba(225,205,165,0.38)';
  ctx.lineWidth = 44;
  ctx.stroke();
  ctx.strokeStyle = 'rgba(130,175,255,0.55)';
  ctx.lineWidth = 18;
  ctx.stroke();
  ctx.strokeStyle = '#eef7ff';
  ctx.lineWidth = 5;
  ctx.stroke();

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = IS_TOUCH ? 2 : 4;
  return tex;
}

/* ---------- Continente ---------- */
function shapeFrom(poly) {
  const shape = new THREE.Shape();
  poly.forEach(([x, z], i) => (i === 0 ? shape.moveTo(x, -z) : shape.lineTo(x, -z)));
  shape.closePath();
  return shape;
}

const mapTexture = paintMap();

/* Malha do chão com morros e descidas */
function buildGroundGeometry(step) {
  const b = polyBounds(CONTINENT);
  const nx = Math.round((b.maxX - b.minX) / step);
  const nz = Math.round((b.maxZ - b.minZ) / step);
  const vx = nx + 1;
  const positions = new Float32Array(vx * (nz + 1) * 3);
  const uvs = new Float32Array(vx * (nz + 1) * 2);
  const colors = new Float32Array(vx * (nz + 1) * 3);
  const index = [];
  const jitter = mulberry32(9);

  for (let j = 0; j <= nz; j++) {
    for (let i = 0; i <= nx; i++) {
      const k = j * vx + i;
      const x = b.minX + i * step;
      const z = b.minZ + j * step;
      const y = terrainHeight(x, z);
      positions[k * 3] = x;
      positions[k * 3 + 1] = y;
      positions[k * 3 + 2] = z;
      uvs[k * 2] = (x + MAP_W / 2) / MAP_W;
      uvs[k * 2 + 1] = (MAP_H / 2 - z) / MAP_H;
      const shade =
        0.82 +
        Math.min(Math.max(y, 0), 8) * 0.018 +
        (noise2(x * 0.09, z * 0.09) - 0.5) * 0.16 +
        jitter() * 0.04;
      colors[k * 3] = shade;
      colors[k * 3 + 1] = shade;
      colors[k * 3 + 2] = shade * 1.01;
    }
  }

  for (let j = 0; j < nz; j++) {
    for (let i = 0; i < nx; i++) {
      const x = b.minX + (i + 0.5) * step;
      const z = b.minZ + (j + 0.5) * step;
      if (!pointInPoly(x, z, CONTINENT)) continue;
      const a = j * vx + i;
      const bb = a + 1;
      const c = a + vx;
      const d = c + 1;
      index.push(a, c, bb, bb, c, d);
    }
  }

  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  geo.setAttribute('uv', new THREE.BufferAttribute(uvs, 2));
  geo.setAttribute('color', new THREE.BufferAttribute(colors, 3));
  geo.setIndex(index);
  geo.computeVertexNormals();

  /* Sombreia encostas íngremes: dá volume às montanhas */
  const normals = geo.attributes.normal;
  for (let k = 0; k < vx * (nz + 1); k++) {
    const slope = 1 - normals.getY(k);
    const rock = THREE.MathUtils.clamp(slope * 2.8, 0, 0.45);
    colors[k * 3] *= 1 - rock * 0.95;
    colors[k * 3 + 1] *= 1 - rock * 0.85;
    colors[k * 3 + 2] *= 1 - rock * 0.7;
  }
  geo.attributes.color.needsUpdate = true;
  return geo;
}

const texGroundDetail = texDetail.clone();
texGroundDetail.repeat.set(180, 90);
texGroundDetail.needsUpdate = true;

const ground = new THREE.Mesh(
  buildGroundGeometry(IS_TOUCH ? 10.0 : 8.0),
  new THREE.MeshStandardMaterial({
    map: mapTexture,
    vertexColors: true,
    emissiveMap: mapTexture,
    emissive: 0xffffff,
    emissiveIntensity: 0.07,
    bumpMap: texGroundDetail,
    bumpScale: 1.4,
    roughness: 0.95,
    metalness: 0,
  })
);
ground.receiveShadow = true;
scene.add(ground);

/* Rocha sob o continente */
const rockGeo = new THREE.ExtrudeGeometry(shapeFrom(CONTINENT), { depth: 9, bevelEnabled: false });
rockGeo.rotateX(-Math.PI / 2);
rockGeo.translate(0, -9.02, 0);
const rock = new THREE.Mesh(rockGeo, mat(0x232a3d, { flatShading: true }));
rock.receiveShadow = true;
scene.add(rock);

/* Mar aberto até o horizonte: tapa o buraco nas bordas do campo */
const oceanTex = makeCanvasTexture(256, (c, s) => {
  c.fillStyle = '#6f8fb8';
  c.fillRect(0, 0, s, s);
  for (let i = 0; i < 140; i++) {
    const x = Math.random() * s;
    const y = Math.random() * s;
    const w = 14 + Math.random() * 46;
    c.strokeStyle = Math.random() > 0.5 ? 'rgba(255,255,255,0.16)' : 'rgba(10,35,70,0.18)';
    c.lineWidth = 1 + Math.random() * 2;
    c.beginPath();
    c.ellipse(x, y, w, 2 + Math.random() * 3, 0, 0, TAU);
    c.stroke();
  }
}, 90, 90);
const ocean = new THREE.Mesh(
  new THREE.CircleGeometry(26000, 32),
  new THREE.MeshStandardMaterial({
    color: 0x1b5b82,
    map: oceanTex,
    roughness: 0.32,
    roughnessMap: texWaterRough,
    metalness: 0.25,
    normalMap: texWaterNormal,
    normalScale: new THREE.Vector2(0.5, 0.5),
  })
);
ocean.rotation.x = -Math.PI / 2;
ocean.position.y = -1.35;
/* Oeste: o mar fica 1,5x mais comprido (borda leste no mesmo lugar) */
ocean.scale.x = 1.5;
ocean.position.x = -13000;
scene.add(ocean);

/* O Mar Aberto é dividido em três partes iguais: Silas, Isaac e Guilherme */
/* Noroeste de Isaac, nordeste de Silas e centro-sul de Guilherme:
   o Mar Aberto fica dividido em três partes iguais. */
const SEA_ZONES = [
  { name: 'Isaac', color: 0xfde68a, start: Math.PI * (1 / 6), label: 'Mar de Isaac' },
  { name: 'Silas', color: 0x22d3ee, start: Math.PI * (5 / 6), label: 'Mar de Silas' },
  { name: 'Guilherme', color: 0x8fb3ff, start: Math.PI * 1.5, label: 'Mar de Guilherme' },
];
const SEA_ARC = (Math.PI * 2) / 3;

/* Biomas do continente: cada reino tem um clima, e a selva é uma área própria */
const REGION_BIOMES = {
  Guilherme: { name: 'Montanha nevada', color: '#7f93b8' },
  Lincoln: { name: 'Planalto dourado', color: '#c79a5b' },
  Taracha: { name: 'Oásis e selva', color: '#3f8a5a' },
  Tadeu: { name: 'Planície de capim', color: '#a89a63' },
  Matheus: { name: 'Cidade e campos', color: '#6f6390' },
  Isaac: { name: 'Ruínas e cerrado', color: '#b3a482' },
  Silas: { name: 'Costa tecnológica', color: '#3b8f97' },
};
const JUNGLE = { x: C_TAR[0] + 30, z: C_TAR[1] + 160, r: 135 };
const jungleAt = (x, z) => Math.hypot(x - JUNGLE.x, z - JUNGLE.z) < JUNGLE.r;
const seaZoneMats = [];
for (const zone of SEA_ZONES) {
  const geo = new THREE.RingGeometry(1650, 2050, 16, 1, zone.start, SEA_ARC);
  const m = new THREE.MeshBasicMaterial({
    color: zone.color,
    transparent: true,
    opacity: 0.16,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    side: THREE.DoubleSide,
    fog: false,
  });
  const ring = new THREE.Mesh(geo, m);
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = -1.15;
  scene.add(ring);
  seaZoneMats.push(m);
  /* Boia de marcação no meio de cada parte do mar */
  const a = zone.start + SEA_ARC / 2;
  const bx = Math.cos(a) * 1860;
  const bz = -Math.sin(a) * 1860;
  const buoy = new THREE.Group();
  const body = new THREE.Mesh(new THREE.CylinderGeometry(9, 12, 20, 12), mat(0x2b3245, { flatShading: true }));
  buoy.add(body);
  const lamp = new THREE.Mesh(
    new THREE.CylinderGeometry(4.5, 4.5, 7, 8),
    new THREE.MeshStandardMaterial({ color: zone.color, emissive: zone.color, emissiveIntensity: 2.2, roughness: 0.4 })
  );
  lamp.position.y = 13;
  buoy.add(lamp);
  const mast = new THREE.Mesh(new THREE.CylinderGeometry(0.9, 0.9, 34, 6), mat(0x5c6577, { metalness: 0.4 }));
  mast.position.y = 30;
  buoy.add(mast);
  const flag = new THREE.Mesh(
    new THREE.PlaneGeometry(26, 14, 1, 1),
    new THREE.MeshStandardMaterial({ color: zone.color, emissive: zone.color, emissiveIntensity: 0.6, side: THREE.DoubleSide })
  );
  flag.position.set(13, 42, 0);
  buoy.add(flag);
  buoy.position.set(bx, 0.2, bz);
  scene.add(buoy);
  zone.buoy = buoy;
}

function seaZoneAt(x, z) {
  let a = Math.atan2(-z, x);
  if (a < 0) a += Math.PI * 2;
  for (const zone of SEA_ZONES) {
    let rel = a - zone.start;
    if (rel < 0) rel += Math.PI * 2;
    if (rel < SEA_ARC) return zone;
  }
  return SEA_ZONES[0];
}

await nextPaint();
bootStatus('Montando os enfeites dos reinos…');

/* ---------- Enfeites: árvores, pedregais e marcas de cada reino ---------- */
const bucketMats = {
  trunk: mat(0x5b3a21, { map: texBark }),
  rock: mat(0x686d78, { flatShading: true, map: texRock }),
  pebble: mat(0x7d818b, { flatShading: true, map: texRock }),
  cactus: mat(0x3f9a55, { flatShading: true, map: texCloth }),
  ice: mat(0xbfeaff, { flatShading: true, transparent: true, opacity: 0.9, roughness: 0.15 }),
  lava: mat(0xff5a1f, { emissive: 0xff4500, emissiveIntensity: 2.2 }),
  dead: mat(0x2b2338, { flatShading: true, map: texBark }),
  ember: mat(0xa78bfa, { emissive: 0x8b5cf6, emissiveIntensity: 2 }),
  pillar: mat(0xe6dcc3, { flatShading: true, map: texRock }),
  gold: mat(0xf5d67b, { roughness: 0.35, metalness: 0.5, map: texDetail }),
  coral: mat(0x17a398, { flatShading: true }),
  coral2: mat(0x5fe0d0, { emissive: 0x14b8a6, emissiveIntensity: 0.5 }),
  shell: mat(0x8fe9df, { flatShading: true }),
  fence: mat(0x6d5540, { flatShading: true, roughness: 0.95, map: texWood }),
  iron: mat(0x2b2c36, { flatShading: true, metalness: 0.4, roughness: 0.55 }),
  lampGlass: new THREE.MeshStandardMaterial({
    color: 0xffe6b8,
    emissive: 0xffb469,
    emissiveIntensity: 4.6,
    roughness: 0.35,
  }),
  cloud: mat(0xf4f1ff, { flatShading: true, emissive: 0x2a2f55, emissiveIntensity: 0.2 }),
  water: mat(0x2f8fb0, {
    roughness: 0.12,
    metalness: 0.2,
    transparent: true,
    opacity: 0.86,
    normalMap: texWaterNormal,
    normalScale: new THREE.Vector2(0.35, 0.35),
  }),
  snow: mat(0xf2f7ff, { flatShading: true, roughness: 0.6, map: texDetail }),
  tech: mat(0x3fd0e0, { metalness: 0.6, roughness: 0.3, emissive: 0x0f5c66, emissiveIntensity: 0.5 }),
  glass: mat(0x9be9ff, { transparent: true, opacity: 0.55, roughness: 0.1, metalness: 0.3 }),
  rune: mat(0x2fd39a, { emissive: 0x0f8a63, emissiveIntensity: 1.2, roughness: 0.5 }),
  stone: mat(0xc9bda0, { flatShading: true, map: texRock }),
  aura: mat(0xb39cff, { emissive: 0x7c5cff, emissiveIntensity: 1.8 }),
  grass: mat(0x4f8a3a, { flatShading: true }),
  bush: mat(0x3f7a34, { flatShading: true }),
  tuft: mat(0x6aa34a, { flatShading: true }),
  sack: mat(0x9a7a4a, { flatShading: true, roughness: 0.95, map: texCloth }),
  crate: mat(0x7a5a34, { flatShading: true, roughness: 0.9, map: texWood }),
  barrel: mat(0x6b4a2a, { flatShading: true, roughness: 0.85, map: texWood }),
  stick: mat(0x5a4028, { flatShading: true, map: texBark }),
  clutter: mat(0x7a7a72, { flatShading: true, map: texRock }),
  leafC: mat(0x2f7a45, { flatShading: true }),
  leafD: mat(0x8fb36a, { flatShading: true }),
  leafE: mat(0x5a9a7a, { flatShading: true }),

  /* Casas e objetos de vila, com textura e mais detalhe */
  wall: mat(0xe2d2b4, { map: texPlaster, roughness: 0.95 }),
  wallWarm: mat(0xd2aa7f, { map: texPlaster, roughness: 0.95 }),
  wallCool: mat(0xb7c3cf, { map: texPlaster, roughness: 0.95 }),
  timber: mat(0x5b3d25, { map: texWood, roughness: 0.88 }),
  roofRed: mat(0x9d4636, {
    map: texRoof,
    roughness: 0.9,
    normalMap: texRoofNormal,
    normalScale: new THREE.Vector2(0.75, 0.75),
  }),
  roofSlate: mat(0x46536b, {
    map: texRoof,
    roughness: 0.82,
    normalMap: texRoofNormal,
    normalScale: new THREE.Vector2(0.75, 0.75),
  }),
  roofThatch: mat(0xa9824c, {
    map: texThatch,
    roughness: 1,
    normalMap: texThatchNormal,
    normalScale: new THREE.Vector2(0.9, 0.9),
  }),
  window: new THREE.MeshStandardMaterial({
    color: 0xffe0a8,
    emissive: 0xffa94d,
    emissiveIntensity: 1.6,
    roughness: 0.25,
    map: texDetail,
  }),
  door: mat(0x4a2f1b, { map: texWood, roughness: 0.82 }),
  houseStone: mat(0x777a85, { map: texRock, roughness: 0.95 }),
  chimney: mat(0x686b72, { map: texRock, roughness: 0.95 }),
  basket: mat(0xa77d45, { map: texThatch, roughness: 0.95 }),
  clothRed: mat(0xa6403a, { map: texCloth, roughness: 0.9 }),
  clothBlue: mat(0x3d6795, { map: texCloth, roughness: 0.9 }),
  clothGreen: mat(0x4b7d4f, { map: texCloth, roughness: 0.9 }),
  path: mat(0xcfae86, { map: texDirt, roughness: 1 }),

  /* Interior das casas: paredes e madeira com luz quente própria */
  interiorWall: mat(0xc4ae8c, { map: texPlaster, emissive: 0xffb469, emissiveIntensity: 0.3, roughness: 0.95 }),
  interiorWood: mat(0x6b4a2c, { map: texWood, emissive: 0xffa860, emissiveIntensity: 0.2, roughness: 0.85 }),
  interiorLamp: new THREE.MeshStandardMaterial({
    color: 0xfff0c8,
    emissive: 0xffb45a,
    emissiveIntensity: 2.6,
    roughness: 0.3,
  }),
};

/* Luz "presa" nos cantos: a oclusão é pintada nos vértices uma vez, no
   carregamento, e não custa nada em tempo real. */
for (const key in bucketMats) bucketMats[key].vertexColors = true;

function fillWhiteColor(geo) {
  const n = geo.attributes.position.count;
  const arr = new Float32Array(n * 3).fill(1);
  geo.setAttribute('color', new THREE.BufferAttribute(arr, 3));
  return geo;
}

/* Escurece a base de cada peça: a sombra de contato com o chão fica pintada */
function bakeContactAO(g) {
  g.computeBoundingBox();
  const bb = g.boundingBox;
  const y0 = bb.min.y;
  const h = Math.max(0.4, bb.max.y - y0);
  const pos = g.attributes.position;
  const arr = pos.array;
  const n = pos.count;
  const col = new Float32Array(n * 3);
  for (let i = 0; i < n; i++) {
    const t = Math.min(1, (arr[i * 3 + 1] - y0) / h);
    const k = 0.6 + 0.4 * Math.pow(t, 0.55);
    col[i * 3] = col[i * 3 + 1] = col[i * 3 + 2] = k;
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
}

/* Marca de detalhe: peças pequenas só entram no modelo de perto */
let PROP_DETAIL = 0;

/* Enfeites em blocos com dois níveis de detalhe:
   perto = modelo completo, longe = só as formas grandes. */
const propBuckets = new Map();
const PROP_CHUNK = 760;
const propKey = (key, x, z) => `${key}|${Math.floor(x / PROP_CHUNK)}|${Math.floor(z / PROP_CHUNK)}`;

function bucketFor(key, x, z) {
  const bk = propKey(key, x, z);
  let b = propBuckets.get(bk);
  if (!b) {
    b = {
      near: [],
      far: [],
      x: (Math.floor(x / PROP_CHUNK) + 0.5) * PROP_CHUNK,
      z: (Math.floor(z / PROP_CHUNK) + 0.5) * PROP_CHUNK,
    };
    propBuckets.set(bk, b);
  }
  return b;
}

/* lod 0 = aparece perto e longe; lod 1 = só perto */
function pushGeo(key, geo, x, y, z, s = 1, sy = s, ry = 0, rx = 0, rz = 0, lod = 0) {
  const g = geo.clone();
  const m = new THREE.Matrix4();
  m.compose(
    new THREE.Vector3(x, y, z),
    new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)),
    new THREE.Vector3(s, sy, s)
  );
  g.applyMatrix4(m);
  bakeContactAO(g);
  const bk = bucketFor(key, x, z);
  bk.near.push(g);
  if (lod === 0) bk.far.push(g);
}

/* Versão com escala livre nos três eixos (para paredes, telhados e portas) */
function pushGeoS(key, geo, x, y, z, sx = 1, sy = sx, sz = sx, ry = 0, rx = 0, rz = 0, lod = PROP_DETAIL) {
  const g = geo.clone();
  const m = new THREE.Matrix4();
  m.compose(
    new THREE.Vector3(x, y, z),
    new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)),
    new THREE.Vector3(sx, sy, sz)
  );
  g.applyMatrix4(m);
  bakeContactAO(g);
  const bk = bucketFor(key, x, z);
  bk.near.push(g);
  if (lod === 0) bk.far.push(g);
}

/* Árvores maiores, com tronco e copa sempre visíveis; galhos só de perto */
const TREE_GROW = 1.25;
function makeTree(x, z, s0, rnd, leafKey) {
  const s = s0 * TREE_GROW;
  const y = terrainHeight(x, z);
  const ry = rnd() * TAU;
  const variant = Math.floor(rnd() * 9);
  const tilt = (rnd() - 0.5) * 0.12;
  const D = 1; /* detalhe: só perto */
  if (variant === 0) {
    /* Cone clássico */
    pushGeo('trunk', new THREE.CylinderGeometry(0.15 * s, 0.26 * s, 1.25 * s, 6), x, y + 0.62 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.ConeGeometry(1.02 * s, 1.7 * s, 7), x, y + 1.8 * s, z, 1, 1, ry);
    pushGeo(leafKey, new THREE.ConeGeometry(0.72 * s, 1.2 * s, 7), x, y + 2.6 * s, z, 1, 1, ry + 0.5, 0, 0, D);
  } else if (variant === 1) {
    /* Copa redonda */
    pushGeo('trunk', new THREE.CylinderGeometry(0.16 * s, 0.28 * s, 1.3 * s, 6), x, y + 0.65 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.95 * s, 0), x, y + 2.0 * s, z, 1, 0.75, ry);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.62 * s, 0), x + 0.35 * s, y + 2.4 * s, z - 0.25 * s, 1, 0.7, ry, 0, 0, D);
  } else if (variant === 2) {
    /* Copa baixa e larga */
    pushGeo('trunk', new THREE.CylinderGeometry(0.18 * s, 0.3 * s, 1.0 * s, 6), x, y + 0.5 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(1.05 * s, 0), x, y + 1.6 * s, z, 1, 0.65, ry);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.7 * s, 0), x - 0.4 * s, y + 1.35 * s, z + 0.3 * s, 1, 0.6, ry + 1, 0, 0, D);
  } else if (variant === 3) {
    /* Árvore alta e fina */
    pushGeo('trunk', new THREE.CylinderGeometry(0.1 * s, 0.2 * s, 1.6 * s, 5), x, y + 0.8 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.ConeGeometry(0.55 * s, 2.4 * s, 6), x, y + 2.9 * s, z, 1, 1, ry);
    pushGeo(leafKey, new THREE.ConeGeometry(0.4 * s, 1.6 * s, 6), x, y + 3.9 * s, z, 1, 1, ry + 0.7, 0, 0, D);
  } else if (variant === 4) {
    /* Árvore de copa em camadas (pinheiro) */
    pushGeo('trunk', new THREE.CylinderGeometry(0.12 * s, 0.22 * s, 1.4 * s, 6), x, y + 0.7 * s, z, 1, 1, ry, tilt);
    for (let i = 0; i < 4; i++) {
      pushGeo(leafKey, new THREE.ConeGeometry((1.0 - i * 0.18) * s, 0.9 * s, 7), x, y + (1.5 + i * 0.85) * s, z, 1, 1, ry + i * 0.3, 0, 0, i > 0 ? D : 0);
    }
  } else if (variant === 5) {
    /* Árvore retorcida com galhos */
    pushGeo('trunk', new THREE.CylinderGeometry(0.14 * s, 0.3 * s, 1.1 * s, 6), x, y + 0.55 * s, z, 1, 1, ry, tilt + 0.18);
    pushGeo('trunk', new THREE.CylinderGeometry(0.08 * s, 0.14 * s, 1.0 * s, 5), x + 0.35 * s, y + 1.5 * s, z - 0.2 * s, 1, 1, ry + 0.9, 0.6, 0, D);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.75 * s, 0), x, y + 1.9 * s, z, 1, 0.7, ry);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.5 * s, 0), x + 0.35 * s, y + 2.4 * s, z - 0.2 * s, 1, 0.65, ry, 0, 0, D);
  } else if (variant === 6) {
    /* Árvore seca com tronco grosso */
    pushGeo('trunk', new THREE.CylinderGeometry(0.22 * s, 0.34 * s, 1.3 * s, 6), x, y + 0.65 * s, z, 1, 1, ry, tilt);
    pushGeo('trunk', new THREE.CylinderGeometry(0.06 * s, 0.1 * s, 0.9 * s, 4), x + 0.25 * s, y + 1.6 * s, z + 0.15 * s, 1, 1, ry + 0.5, 0.4, 0, D);
    pushGeo('trunk', new THREE.CylinderGeometry(0.06 * s, 0.1 * s, 0.7 * s, 4), x - 0.2 * s, y + 1.4 * s, z - 0.25 * s, 1, 1, ry + 1.2, -0.5, 0, D);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.45 * s, 0), x + 0.25 * s, y + 2.15 * s, z + 0.15 * s, 1, 0.5, ry);
  } else if (variant === 7) {
    /* Árvore de copa dupla (duas esferas) */
    pushGeo('trunk', new THREE.CylinderGeometry(0.15 * s, 0.26 * s, 1.25 * s, 6), x, y + 0.62 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.85 * s, 0), x - 0.25 * s, y + 2.0 * s, z, 1, 0.7, ry);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.85 * s, 0), x + 0.25 * s, y + 2.0 * s, z, 1, 0.7, ry + 0.6);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.55 * s, 0), x, y + 2.7 * s, z, 1, 0.6, ry + 1.2, 0, 0, D);
  } else {
    /* Árvore em leque (copa larga e baixa) */
    pushGeo('trunk', new THREE.CylinderGeometry(0.18 * s, 0.3 * s, 1.0 * s, 6), x, y + 0.5 * s, z, 1, 1, ry, tilt);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(1.3 * s, 0), x, y + 1.5 * s, z, 1, 0.45, ry);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.9 * s, 0), x - 0.5 * s, y + 1.3 * s, z + 0.4 * s, 1, 0.4, ry + 0.7, 0, 0, D);
    pushGeo(leafKey, new THREE.DodecahedronGeometry(0.9 * s, 0), x + 0.5 * s, y + 1.3 * s, z - 0.4 * s, 1, 0.4, ry + 1.4, 0, 0, D);
  }
  obstacles.push({ x, z, r: Math.max(0.9, 0.95 * s) });
  /* Árvore que se pode cortar: cada uma guarda o seu tempo de descanso */
  treeNodes.push({ x, z, r: Math.max(0.9, 0.95 * s), cooldown: 0 });
}

/* Arbusto */
function makeBush(x, z, s, rnd) {
  const y = terrainHeight(x, z);
  const ry = rnd() * TAU;
  const n = 2 + Math.floor(rnd() * 2);
  for (let i = 0; i < n; i++) {
    const dx = (rnd() - 0.5) * 0.9 * s;
    const dz = (rnd() - 0.5) * 0.9 * s;
    const sc = (0.35 + rnd() * 0.35) * s;
    const key = rnd() < 0.5 ? 'bush' : 'grass';
    pushGeo(key, new THREE.IcosahedronGeometry(sc, 0), x + dx, y + sc * 0.6, z + dz, 1, 0.7, ry + i, 0, 0, i > 0 ? 1 : 0);
  }
}

/* Mato: agora vai para instâncias por bloco, sem física */
const grassChunks = new Map();
const GRASS_CHUNK = 320;
const grassMeshes = [];
const grassDummy = new THREE.Object3D();
let grassGeo = null;

function addGrass(x, z, s, rnd) {
  const cx = Math.floor(x / GRASS_CHUNK);
  const cz = Math.floor(z / GRASS_CHUNK);
  const k = `${cx}|${cz}`;
  let c = grassChunks.get(k);
  if (!c) {
    c = { x: (cx + 0.5) * GRASS_CHUNK, z: (cz + 0.5) * GRASS_CHUNK, items: [] };
    grassChunks.set(k, c);
  }
  c.items.push(x, terrainHeight(x, z), z, rnd() * TAU, s);
}

function buildGrass() {
  const parts = [];
  for (let i = 0; i < 5; i++) {
    const ang = (i / 5) * TAU;
    const g = new THREE.ConeGeometry(0.055, 0.34 + (i % 2) * 0.09, 4);
    g.translate(Math.cos(ang) * 0.17, 0.18, Math.sin(ang) * 0.17);
    parts.push(g);
  }
  grassGeo = mergeGeometries(parts, false);
  parts.forEach((g) => g.dispose());
  if (!grassGeo) return;
  fillWhiteColor(grassGeo);
  const grassDensity = IS_LOW_TIER ? 0.35 : 1;
  for (const [, c] of grassChunks) {
    const n = Math.floor((c.items.length / 5) * grassDensity);
    const mesh = new THREE.InstancedMesh(grassGeo, bucketMats.tuft, n);
    for (let i = 0; i < n; i++) {
      const o = i * 5;
      grassDummy.position.set(c.items[o], c.items[o + 1], c.items[o + 2]);
      grassDummy.rotation.set(0, c.items[o + 3], 0);
      grassDummy.scale.setScalar(c.items[o + 4]);
      grassDummy.updateMatrix();
      mesh.setMatrixAt(i, grassDummy.matrix);
    }
    mesh.instanceMatrix.needsUpdate = true;
    mesh.castShadow = false;
    mesh.receiveShadow = false;
    scene.add(mesh);
    grassMeshes.push({ mesh, x: c.x, z: c.z });
  }
  grassChunks.clear();
}

/* Pedregal: grupo de pedras soltas com topo próprio para se poder saltar em cima */
function makeRockPile(x, z, s, rnd) {
  const y = terrainHeight(x, z);
  const n = 2 + Math.floor(rnd() * 2);
  let top = 0;
  let widest = 0;
  for (let i = 0; i < n; i++) {
    const dx = (rnd() - 0.5) * 2.2 * s;
    const dz = (rnd() - 0.5) * 2.2 * s;
    const sc = (0.36 + rnd() * 0.54) * s;
    pushGeo(
      i % 3 === 0 ? 'pebble' : 'rock',
      new THREE.IcosahedronGeometry(1, 0),
      x + dx,
      y + sc * 0.45,
      z + dz,
      sc,
      sc * 0.75,
      rnd() * TAU,
      rnd() * 0.4,
      0,
      i === 0 ? 0 : 1
    );
    if (i === 0) {
      top = y + sc * 0.9;
      widest = sc * 0.85;
    }
  }
  obstacles.push({ x, z, r: Math.max(0.7, widest), top });
}

/* Enfeite típico do reino */
function makeSignature(shape, x, z, s, rnd) {
  const y = terrainHeight(x, z);
  const ry = rnd() * TAU;

  if (shape === 'mountain') {
    /* Guilherme: maciço rochoso com neve e picos secundários */
    const h = 3.2 * s;
    pushGeo('rock', new THREE.ConeGeometry(1.25 * s, h, 7), x, y + h / 2, z, 1, 1, ry);
    pushGeo('snow', new THREE.ConeGeometry(0.56 * s, h * 0.38, 7), x, y + h * 0.84, z, 1, 1, ry);
    pushGeo('rock', new THREE.ConeGeometry(0.66 * s, h * 0.72, 6), x + 1.15 * s, y + h * 0.35, z + 0.4 * s, 1, 1, ry + 0.8);
    pushGeo('snow', new THREE.ConeGeometry(0.28 * s, h * 0.22, 6), x + 1.15 * s, y + h * 0.7, z + 0.4 * s, 1, 1, ry + 0.8);
    pushGeo('rock', new THREE.DodecahedronGeometry(0.58 * s, 0), x + 0.9 * s, y + 0.26 * s, z + 0.3 * s, 1, 1, ry);
    pushGeo('rock', new THREE.DodecahedronGeometry(0.42 * s, 0), x - 1.1 * s, y + 0.2 * s, z - 0.2 * s, 1, 1, ry + 1.4);
    pushGeo('ice', new THREE.BoxGeometry(0.5 * s, 0.16 * s, 0.34 * s), x - 0.8 * s, y + 0.08 * s, z + 0.7 * s, 1, 1, ry, 0, 0.18);
  } else if (shape === 'cloud') {
    /* Lincoln: nuvens divinas e disco do poente */
    for (let i = 0; i < 3; i++) {
      pushGeo(
        'cloud',
        new THREE.SphereGeometry((0.6 + rnd() * 0.5) * s, 8, 6),
        x + (rnd() - 0.5) * 2.4 * s,
        y + (2.6 + rnd() * 1.8) * s,
        z + (rnd() - 0.5) * 2.4 * s,
        1,
        0.62,
        rnd() * TAU
      );
    }
    /* Altar do poente: colunas, arquitrave e raios dourados */
    for (let i = 0; i < 4; i++) {
      const a = (i / 4) * TAU + Math.PI / 4;
      pushGeo('pillar', new THREE.CylinderGeometry(0.18 * s, 0.25 * s, 1.85 * s, 8), x + Math.cos(a) * 0.7 * s, y + 0.92 * s, z + Math.sin(a) * 0.7 * s, 1, 1, a);
      pushGeo('gold', new THREE.BoxGeometry(0.5 * s, 0.1 * s, 0.5 * s), x + Math.cos(a) * 0.7 * s, y + 1.87 * s, z + Math.sin(a) * 0.7 * s, 1, 1, a);
    }
    pushGeo('pillar', new THREE.BoxGeometry(1.8 * s, 0.16 * s, 0.3 * s), x, y + 1.98 * s, z, 1, 1, ry);
    pushGeo('pillar', new THREE.BoxGeometry(0.3 * s, 0.16 * s, 1.8 * s), x, y + 1.98 * s, z, 1, 1, ry);
    pushGeo('gold', new THREE.CircleGeometry(0.44 * s, 16), x, y + 2.04 * s, z, 1, 1, ry, -Math.PI / 2);
    pushGeo('gold', new THREE.SphereGeometry(0.16 * s, 8, 6), x, y + 2.2 * s, z, 1, 1, ry);
  } else if (shape === 'vast') {
    /* Tadeu: capim alto e monólitos soltos */
    for (let i = 0; i < 7; i++) {
      const a = (i / 7) * TAU + rnd();
      const r = 0.5 * s + rnd() * 0.6 * s;
      pushGeo(
        'fence',
        new THREE.ConeGeometry(0.07 * s, (0.8 + rnd() * 0.5) * s, 4),
        x + Math.cos(a) * r,
        y + 0.4 * s,
        z + Math.sin(a) * r,
        1,
        1,
        a,
        0,
        (rnd() - 0.5) * 0.3
      );
    }
    pushGeo('stone', new THREE.BoxGeometry(0.7 * s, 1.9 * s, 0.55 * s), x, y + 0.95 * s, z, 1, 1, ry, 0.04, 0.03);
    pushGeo('stone', new THREE.BoxGeometry(1.0 * s, 0.18 * s, 0.8 * s), x, y + 1.98 * s, z, 1, 1, ry, 0.04, 0.03);
    pushGeo('rune', new THREE.BoxGeometry(0.16 * s, 0.7 * s, 0.02 * s), x, y + 1.2 * s, z + 0.3 * s, 1, 1, ry);
    pushGeo('rune', new THREE.BoxGeometry(0.5 * s, 0.12 * s, 0.02 * s), x, y + 1.35 * s, z + 0.3 * s, 1, 1, ry);
    pushGeo('rock', new THREE.DodecahedronGeometry(0.55 * s, 0), x - 1.2 * s, y + 0.3 * s, z + 0.6 * s, 1, 1, ry);
  } else if (shape === 'oasis') {
    /* Taracha: água, palmeira e pedra com runa */
    pushGeo('water', new THREE.CircleGeometry(1.5 * s, 20), x, y + 0.14, z, 1, 1, ry, -Math.PI / 2);
    const px = x + 1.6 * s;
    const pz = z + 0.4 * s;
    pushGeo('trunk', new THREE.CylinderGeometry(0.13 * s, 0.2 * s, 2 * s, 6), px, y + 1 * s, pz, 1, 1, ry, 0, 0.16);
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * TAU;
      pushGeo(
        'leafA_2',
        new THREE.ConeGeometry(0.24 * s, 1.5 * s, 4),
        px + Math.cos(a) * 0.75 * s,
        y + 2.1 * s,
        pz + Math.sin(a) * 0.75 * s,
        1,
        1,
        a,
        0,
        1.15
      );
    }
    pushGeo('rune', new THREE.BoxGeometry(0.5 * s, 1.2 * s, 0.26 * s), x - 1.6 * s, y + 0.6 * s, z - 0.6 * s, 1, 1, ry);
    /* Borda de pedra, juncos e segunda palmeira */
    for (let i = 0; i < 9; i++) {
      const a = (i / 9) * TAU;
      pushGeo('stone', new THREE.DodecahedronGeometry(0.22 * s, 0), x + Math.cos(a) * 1.55 * s, y + 0.15 * s, z + Math.sin(a) * 1.55 * s, 1, 0.8, a);
    }
    for (let i = 0; i < 7; i++) {
      const a = (i / 7) * TAU + 0.3;
      pushGeo('tuft', new THREE.ConeGeometry(0.05 * s, 0.7 * s, 3), x + Math.cos(a) * 1.35 * s, y + 0.35 * s, z + Math.sin(a) * 1.35 * s, 1, 1, a);
    }
    const p2x = x - 1.4 * s;
    const p2z = z + 0.7 * s;
    pushGeo('trunk', new THREE.CylinderGeometry(0.1 * s, 0.16 * s, 1.7 * s, 6), p2x, y + 0.85 * s, p2z, 1, 1, ry + 1, 0, -0.14);
    for (let i = 0; i < 4; i++) {
      const a = (i / 4) * TAU + 0.4;
      pushGeo('leafA_2', new THREE.ConeGeometry(0.2 * s, 1.2 * s, 4), p2x + Math.cos(a) * 0.6 * s, y + 1.85 * s, p2z + Math.sin(a) * 0.6 * s, 1, 1, a, 0, 1.1);
    }
  } else if (shape === 'city') {
    /* Matheus: prédio com janelas acesas e aura */
    const h = (2.2 + rnd() * 1.6) * s;
    pushGeo('stone', new THREE.BoxGeometry(1.3 * s, h, 1.3 * s), x, y + h / 2, z, 1, 1, ry);
    pushGeo('houseStone', new THREE.BoxGeometry(1.5 * s, 0.18 * s, 1.5 * s), x, y + h, z, 1, 1, ry);
    pushGeo('window', new THREE.BoxGeometry(1.34 * s, 0.12 * s, 0.3 * s), x, y + h * 0.62, z, 1, 1, ry);
    pushGeo('window', new THREE.BoxGeometry(0.3 * s, 0.5 * s, 0.04 * s), x, y + h * 0.35, z + 0.66 * s, 1, 1, ry);
    pushGeo('window', new THREE.BoxGeometry(0.04 * s, 0.5 * s, 0.3 * s), x + 0.66 * s, y + h * 0.35, z, 1, 1, ry);
    pushGeo('door', new THREE.BoxGeometry(0.44 * s, 0.8 * s, 0.06 * s), x, y + 0.4 * s, z - 0.66 * s, 1, 1, ry);
    pushGeo('iron', new THREE.CylinderGeometry(0.04 * s, 0.04 * s, 0.7 * s, 5), x, y + h + 0.5 * s, z, 1, 1, 0);
    pushGeo('aura', new THREE.SphereGeometry(0.2 * s, 8, 8), x, y + h + 0.9 * s, z, 1, 1, ry);
  } else if (shape === 'ruins') {
    /* Isaac: colunas quebradas e ouro */
    pushGeo('pillar', new THREE.CylinderGeometry(0.26 * s, 0.3 * s, 2.1 * s, 10), x, y + 1.05 * s, z, 1, 1, ry);
    pushGeo('houseStone', new THREE.BoxGeometry(0.72 * s, 0.22 * s, 0.72 * s), x, y + 0.11 * s, z, 1, 1, ry);
    pushGeo('gold', new THREE.BoxGeometry(0.84 * s, 0.16 * s, 0.84 * s), x, y + 2.16 * s, z, 1, 1, ry);
    pushGeo('gold', new THREE.BoxGeometry(0.6 * s, 0.1 * s, 0.6 * s), x, y + 2.28 * s, z, 1, 1, ry + 0.4);
    pushGeo('pillar', new THREE.CylinderGeometry(0.24 * s, 0.28 * s, 1.2 * s, 9), x + 1.3 * s, y + 0.6 * s, z + 0.5 * s, 1, 1, ry, 0.1, 0.16);
    pushGeo('pillar', new THREE.BoxGeometry(0.5 * s, 0.3 * s, 0.5 * s), x - 1.2 * s, y + 0.15 * s, z - 0.4 * s, 1, 1, ry);
    pushGeo('pillar', new THREE.BoxGeometry(2.8 * s, 0.24 * s, 0.42 * s), x, y + 2.0 * s, z - 0.2 * s, 1, 1, ry);
    pushGeo('gold', new THREE.BoxGeometry(0.34 * s, 0.34 * s, 0.1 * s), x - 1.2 * s, y + 1.1 * s, z - 0.4 * s, 1, 1, ry + 0.3);
  } else if (shape === 'tech') {
    /* Silas: torre de metal com luz e ouro */
    const h = 2.4 * s;
    pushGeo('iron', new THREE.CylinderGeometry(0.1 * s, 0.3 * s, h, 7), x, y + h / 2, z, 1, 1, ry);
    pushGeo('houseStone', new THREE.CylinderGeometry(0.55 * s, 0.65 * s, 0.18 * s, 8), x, y + 0.09 * s, z, 1, 1, ry);
    pushGeo('tech', new THREE.BoxGeometry(0.9 * s, 0.16 * s, 0.9 * s), x, y + h, z, 1, 1, ry);
    pushGeo('tech', new THREE.TorusGeometry(0.55 * s, 0.05 * s, 5, 18), x, y + h * 0.72 * s, z, 1, 1, ry, -Math.PI / 2);
    pushGeo('glass', new THREE.BoxGeometry(0.5 * s, 0.6 * s, 0.5 * s), x, y + h + 0.4 * s, z, 1, 1, ry);
    pushGeo('tech', new THREE.BoxGeometry(0.22 * s, 0.7 * s, 0.12 * s), x + 0.35 * s, y + h * 0.4 * s, z + 0.1 * s, 1, 1, ry + 0.4);
    pushGeo('gold', new THREE.CylinderGeometry(0.35 * s, 0.35 * s, 0.1 * s, 12), x + 0.9 * s, y + 0.12, z + 0.4 * s, 1, 1, ry);
    pushGeo('iron', new THREE.CylinderGeometry(0.05 * s, 0.05 * s, 1.5 * s, 5), x - 0.8 * s, y + 0.75 * s, z - 0.5 * s, 1, 1, 0);
    pushGeo('tech', new THREE.BoxGeometry(0.18 * s, 0.18 * s, 0.18 * s), x - 0.8 * s, y + 1.52 * s, z - 0.5 * s, 1, 1, 0.3);
  } else {
    makeTree(x, z, s * 1.1, rnd, 'leafA_0');
  }
  /* Objetos extras pelo chão de cada reino */
  const clutterRoll = rnd();
  if (clutterRoll < 0.34) {
    pushGeo('sack', new THREE.SphereGeometry(0.32 * s, 6, 5), x + 1.1 * s, y + 0.32 * s, z - 0.5 * s, 1, 0.85, ry);
  } else if (clutterRoll < 0.67) {
    pushGeo('crate', new THREE.BoxGeometry(0.55 * s, 0.55 * s, 0.55 * s), x - 0.9 * s, y + 0.28 * s, z + 0.6 * s, 1, 1, ry + 0.4);
  } else {
    pushGeo('barrel', new THREE.CylinderGeometry(0.28 * s, 0.28 * s, 0.65 * s, 8), x + 0.7 * s, y + 0.32 * s, z + 0.7 * s, 1, 1, ry);
  }
  pushGeo('stick', new THREE.CylinderGeometry(0.04 * s, 0.04 * s, 0.9 * s, 5), x - 0.4 * s, y + 0.45 * s, z - 0.6 * s, 1, 1, ry + 0.8, Math.PI / 2);
}

/* Junta tudo em poucos objetos: menos desenho, mais velocidade no celular */
const propChunkMeshes = [];
let NEAR_LOD = IS_LOW_TIER ? 520 : (IS_TOUCH ? 640 : 720);
let FAR_LOD = IS_LOW_TIER ? 1000 : (IS_TOUCH ? 1300 : 1500);
let grassRange = IS_LOW_TIER ? 240 : (IS_TOUCH ? 360 : 400);

/* Alguns formatos têm índice e outros não: iguala antes de juntar */
function mergeProps(list) {
  if (!list.length) return null;
  const allIndexed = list.every((g) => g.index);
  const anyIndexed = list.some((g) => g.index);
  if (anyIndexed && !allIndexed) {
    const conv = list.map((g) => (g.index ? g.toNonIndexed() : g));
    const merged = mergeGeometries(conv, false);
    conv.forEach((g, i) => {
      if (list[i].index) g.dispose();
    });
    return merged;
  }
  return mergeGeometries(list, false);
}

function flushProps() {
  for (const [bucket, data] of propBuckets) {
    const key = bucket.split('|')[0];
    const material = bucketMats[key] || bucketMats.rock;
    const noShadow = key === 'grass' || key === 'bush' || key === 'tuft' || key === 'mat' || key === 'clutter';

    /* Modelo de longe: só as formas grandes, sem sombra */
    if (data.far.length) {
      const far = mergeProps(data.far);
      if (far) {
        const mesh = new THREE.Mesh(far, material);
        mesh.name = `prop-far-${key}`;
        mesh.castShadow = false;
        mesh.receiveShadow = false;
        mesh.matrixAutoUpdate = false;
        mesh.visible = false;
        scene.add(mesh);
        propChunkMeshes.push({ mesh, x: data.x, z: data.z, near: false });
      }
    }

    /* Modelo de perto: completo, com sombra */
    const near = mergeProps(data.near);
    data.near.forEach((g) => g.dispose());
    data.far.length = 0;
    if (!near) continue;
    const mesh = new THREE.Mesh(near, material);
    mesh.name = `prop-near-${key}`;
    mesh.castShadow = !noShadow;
    mesh.receiveShadow = true;
    mesh.matrixAutoUpdate = false;
    scene.add(mesh);
    propChunkMeshes.push({ mesh, x: data.x, z: data.z, near: true });
  }
  propBuckets.clear();
}

/* Troca de nível e descarte por distância: mantém os FPS altos */
function updatePropLOD() {
  const px = state.pos.x;
  const pz = state.pos.z;
  for (const c of propChunkMeshes) {
    const d = Math.hypot(c.x - px, c.z - pz);
    if (c.near) c.mesh.visible = d < NEAR_LOD;
    else c.mesh.visible = d >= NEAR_LOD && d < FAR_LOD;
  }
  for (const g of grassMeshes) {
    g.mesh.visible = Math.hypot(g.x - px, g.z - pz) < grassRange;
  }
}

await nextPaint();
bootStatus('Acendendo os guardiões…');

/* ---------- Guardião de cada reino ---------- */
function createGuardian(color) {
  const g = new THREE.Group();
  const robeMat = mat(color, { flatShading: true, roughness: 0.7 });
  const robe = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.92, 2.1, 10), robeMat);
  robe.position.y = 1.05;
  robe.castShadow = true;
  g.add(robe);

  const head = new THREE.Mesh(new THREE.SphereGeometry(0.28, 12, 10), mat(0xf3e8d8));
  head.position.y = 2.16;
  head.castShadow = true;
  g.add(head);

  const hood = new THREE.Mesh(new THREE.ConeGeometry(0.44, 0.85, 10, 1, true), robeMat);
  hood.position.y = 2.2;
  g.add(hood);

  const orbMat = new THREE.MeshStandardMaterial({
    color: 0xfff3c0,
    emissive: color,
    emissiveIntensity: 2.4,
    roughness: 0.2,
  });
  const orb = new THREE.Mesh(new THREE.SphereGeometry(0.19, 12, 10), orbMat);
  orb.position.y = 2.9;
  g.add(orb);

  const ring = new THREE.Mesh(
    new THREE.TorusGeometry(1.15, 0.05, 6, 30),
    new THREE.MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 1.4, roughness: 0.4 })
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = 0.06;
  g.add(ring);

  g.userData = { orb, orbMat, ring };
  return g;
}

/* ---------- Itens que se pode recolher ---------- */
const RESOURCES = {
  madeira: { name: 'Madeira', color: 0xb0793c, geo: new THREE.BoxGeometry(0.62, 0.2, 0.2) },
  pedra: { name: 'Pedra', color: 0xa9b1c2, geo: new THREE.DodecahedronGeometry(0.3, 0) },
  fibra: { name: 'Fibra', color: 0x74d97a, geo: new THREE.ConeGeometry(0.18, 0.62, 5) },
};
const resMats = {};
for (const [key, def] of Object.entries(RESOURCES)) {
  resMats[key] = new THREE.MeshStandardMaterial({
    color: def.color,
    emissive: def.color,
    emissiveIntensity: 0.35,
    roughness: 0.6,
  });
}

const items = [];
const itemMeshes = new Map();
const itemDummy = new THREE.Object3D();

function spawnItem(type, x, z) {
  const y = terrainHeight(x, z) + 0.5;
  items.push({
    type,
    x,
    z,
    baseY: y,
    rot: Math.random() * TAU,
    phase: Math.random() * TAU,
    collected: false,
    idx: -1,
  });
}

/* Recursos em InstancedMesh, separados por bloco: o three pode descartar
   o bloco inteiro quando ele está fora da vista */
const ITEM_CHUNK = 760;
function initItemMeshes() {
  const groups = new Map();
  for (const it of items) {
    if (!RESOURCES[it.type]) continue;
    const key = `${it.type}|${Math.floor(it.x / ITEM_CHUNK)}|${Math.floor(it.z / ITEM_CHUNK)}`;
    let g = groups.get(key);
    if (!g) groups.set(key, (g = []));
    g.push(it);
  }
  for (const [key, list] of groups) {
    const type = key.slice(0, key.indexOf('|'));
    const mesh = new THREE.InstancedMesh(RESOURCES[type].geo, resMats[type], list.length);
    mesh.castShadow = false;
    mesh.receiveShadow = false;
    list.forEach((it, index) => {
      it.idx = index;
      it.meshKey = key;
      itemDummy.position.set(it.x, it.baseY, it.z);
      itemDummy.rotation.set(0, it.rot, 0);
      itemDummy.scale.setScalar(1);
      itemDummy.updateMatrix();
      mesh.setMatrixAt(index, itemDummy.matrix);
    });
    mesh.instanceMatrix.needsUpdate = true;
    mesh.computeBoundingSphere();
    itemMeshes.set(key, mesh);
    scene.add(mesh);
  }
}

function placeItemInstance(it, y = it.baseY, rotation = it.rot, scale = 1, flush = true) {
  const mesh = itemMeshes.get(it.meshKey);
  if (!mesh || it.idx < 0) return;
  itemDummy.position.set(it.x, y, it.z);
  itemDummy.rotation.set(0, rotation, 0);
  itemDummy.scale.setScalar(scale);
  itemDummy.updateMatrix();
  mesh.setMatrixAt(it.idx, itemDummy.matrix);
  if (flush) mesh.instanceMatrix.needsUpdate = true;
}

/* O balanço dos itens roda a 15 quadros por segundo e envia o buffer uma vez
   por bloco, em vez de reenviar tudo a cada quadro */
const itemTouched = new Set();
let itemAnimTimer = 0;
function updateItemInstances(t, dt) {
  itemAnimTimer += dt;
  if (itemAnimTimer < 0.066) return;
  itemAnimTimer = 0;
  itemTouched.clear();
  for (const it of items) {
    if (it.collected) continue;
    if (Math.abs(it.x - state.pos.x) > 110 || Math.abs(it.z - state.pos.z) > 110) continue;
    placeItemInstance(it, it.baseY + Math.sin(t * 2.2 + it.phase) * 0.12, it.rot + t * 1.2, 1, false);
    itemTouched.add(it.meshKey);
  }
  for (const key of itemTouched) {
    const mesh = itemMeshes.get(key);
    if (mesh) mesh.instanceMatrix.needsUpdate = true;
  }
}

/* ---------- Reinos: cristais, guardiões, fragmentos e enfeites ---------- */
const crystalGeo = new THREE.OctahedronGeometry(1.05, 0);
const fragGeo = new THREE.OctahedronGeometry(0.32, 0);

const kingdoms = [];
const guardians = [];
const fragments = [];
const obstacles = [];
const treeNodes = [];
const knights = [];
const villageStreetList = [];
const lamps = [];
/* Portas das casas: malha própria para poderem abrir */
const doorSpots = [];
const doorTween = [];
let doorMesh = null;
const doorDummy = new THREE.Object3D();

/* Grade espacial dos obstáculos: física rápida com milhares de objetos */
const obstacleGrid = new Map();
const OB_CELL = 8;
function indexObstacle(o) {
  o.cx = Math.floor(o.x / OB_CELL);
  o.cz = Math.floor(o.z / OB_CELL);
  const k = `${o.cx}|${o.cz}`;
  const arr = obstacleGrid.get(k);
  if (arr) arr.push(o);
  else obstacleGrid.set(k, [o]);
}
function buildObstacleGrid() {
  obstacleGrid.clear();
  for (const o of obstacles) indexObstacle(o);
}
function obstacleBlocked(x, z, feetY) {
  const cx = Math.floor(x / OB_CELL);
  const cz = Math.floor(z / OB_CELL);
  for (let a = -1; a <= 1; a++) {
    for (let b = -1; b <= 1; b++) {
      const arr = obstacleGrid.get(`${cx + a}|${cz + b}`);
      if (!arr) continue;
      for (let i = 0; i < arr.length; i++) {
        const o = arr[i];
        if (Math.hypot(x - o.x, z - o.z) >= o.r) continue;
        if (o.top && feetY >= o.top - 0.4) continue;
        return true;
      }
    }
  }
  return false;
}
function supportY(x, z, feetY) {
  let best = terrainHeight(x, z);
  const cx = Math.floor(x / OB_CELL);
  const cz = Math.floor(z / OB_CELL);
  for (let a = -1; a <= 1; a++) {
    for (let b = -1; b <= 1; b++) {
      const arr = obstacleGrid.get(`${cx + a}|${cz + b}`);
      if (!arr) continue;
      for (let i = 0; i < arr.length; i++) {
        const o = arr[i];
        if (!o.top) continue;
        if (o.top > best && o.top <= feetY + 0.6 && Math.hypot(x - o.x, z - o.z) < o.r) best = o.top;
      }
    }
  }
  return best;
}

REGIONS.forEach((cfg, i) => {
  const rnd = mulberry32(200 + i * 31);
  const bounds = polyBounds(cfg.poly);

  /* Cristal no ponto de maior folga do reino */
  let [cx, cz] = centroid(cfg.poly);
  let bestScore = -Infinity;
  for (let x = bounds.minX; x <= bounds.maxX; x += 4) {
    for (let z = bounds.minZ; z <= bounds.maxZ; z += 4) {
      if (!pointInPoly(x, z, cfg.poly)) continue;
      const d = distToEdges(x, z, cfg.poly);
      if (d > bestScore) {
        bestScore = d;
        cx = x;
        cz = z;
      }
    }
  }

  /* Guardião: longe do cristal e no meio do reino */
  let gx = cx + 10;
  let gz = cz + 10;
  bestScore = -Infinity;
  for (let x = bounds.minX; x <= bounds.maxX; x += 5) {
    for (let z = bounds.minZ; z <= bounds.maxZ; z += 5) {
      if (!pointInPoly(x, z, cfg.poly)) continue;
      const d = distToEdges(x, z, cfg.poly);
      if (d < 3.5) continue;
      const score = Math.min(Math.hypot(x - cx, z - cz), 34) + Math.min(d, 8);
      if (score > bestScore) {
        bestScore = score;
        gx = x;
        gz = z;
      }
    }
  }

  /* Folhas verdes com um leve tom do reino: floresta mais natural */
  const leafBase = new THREE.Color(cfg.color).lerp(new THREE.Color(0x3f7a34), 0.55);
  bucketMats[`leafA_${i}`] = mat(leafBase.clone().offsetHSL(0, 0.06, 0.12).getHex(), { flatShading: true });
  bucketMats[`leafB_${i}`] = mat(leafBase.clone().offsetHSL(0.02, 0.12, 0.2).getHex(), { flatShading: true });

  const crystalY = terrainHeight(cx, cz);
  const group = new THREE.Group();
  group.position.set(cx, crystalY, cz);
  scene.add(group);

  const pedestal = new THREE.Mesh(
    new THREE.CylinderGeometry(0.9, 1.15, 0.75, 8),
    mat(0x3a3f58, { flatShading: true })
  );
  pedestal.position.y = 0.37;
  pedestal.castShadow = true;
  pedestal.receiveShadow = true;
  group.add(pedestal);

  const crystalMat = new THREE.MeshStandardMaterial({
    color: cfg.color,
    emissive: cfg.color,
    emissiveIntensity: 0.6,
    roughness: 0.15,
    metalness: 0.15,
    transparent: true,
    opacity: 0.93,
  });
  const crystal = new THREE.Mesh(crystalGeo, crystalMat);
  crystal.scale.set(1, 1.5, 1);
  crystal.position.y = 2.75;
  crystal.castShadow = true;
  group.add(crystal);

  const beam = new THREE.Mesh(
    new THREE.CylinderGeometry(0.5, 0.95, 10, 14, 1, true),
    new THREE.MeshBasicMaterial({
      color: cfg.color,
      transparent: true,
      opacity: 0.2,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
      side: THREE.DoubleSide,
    })
  );
  beam.position.y = 5.2;
  group.add(beam);

  /* Brilho visual via beam, sem point light real */

  const ring = new THREE.Mesh(
    new THREE.TorusGeometry(1.15, 0.07, 8, 36),
    new THREE.MeshStandardMaterial({ color: cfg.color, emissive: cfg.color, emissiveIntensity: 2, roughness: 0.3 })
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.y = 0.8;
  ring.visible = false;
  group.add(ring);

  /* Guardião */
  const guardianY = terrainHeight(gx, gz);
  const guardianMesh = createGuardian(cfg.color);
  guardianMesh.position.set(gx, guardianY, gz);
  guardianMesh.rotation.y = rnd() * TAU;
  scene.add(guardianMesh);

  const guardian = {
    name: cfg.name,
    title: cfg.title,
    regionIndex: i,
    color: cfg.color,
    story: cfg.story,
    x: gx,
    z: gz,
    y: guardianY,
    mesh: guardianMesh,
    spoken: false,
    index: i,
  };
  guardians.push(guardian);

  /* Árvores (5x), pedregais e enfeites (2x) por reino */
  const placed = [];
  /* Grade de ocupação: evita comparar com todos os pontos já postos */
  const gridCell = 8;
  const grid = new Map();
  const gridKey = (x, z) => `${Math.floor(x / gridCell)}|${Math.floor(z / gridCell)}`;
  function gridBusy(x, z, gap) {
    const span = Math.ceil(gap / gridCell);
    const gx0 = Math.floor(x / gridCell);
    const gz0 = Math.floor(z / gridCell);
    for (let a = -span; a <= span; a++) {
      for (let b = -span; b <= span; b++) {
        const list = grid.get(`${gx0 + a}|${gz0 + b}`);
        if (!list) continue;
        for (let k = 0; k < list.length; k += 2) {
          if (Math.hypot(x - list[k], z - list[k + 1]) < gap) return true;
        }
      }
    }
    return false;
  }
  function gridPut(x, z) {
    const k = gridKey(x, z);
    const list = grid.get(k);
    if (list) list.push(x, z);
    else grid.set(k, [x, z]);
  }
  function placeMany(count, gap, kind, cb) {
    let done = 0;
    let attempts = 0;
    const maxTries = count * 40 + 2000;
    while (done < count && attempts < maxTries) {
      attempts++;
      const x = bounds.minX + rnd() * (bounds.maxX - bounds.minX);
      const z = bounds.minZ + rnd() * (bounds.maxZ - bounds.minZ);
      if (!pointInPoly(x, z, cfg.poly)) continue;
      if (distToEdges(x, z, cfg.poly) < 2.4) continue;
      if (Math.hypot(x - cx, z - cz) < 5.5) continue;
      if (Math.hypot(x - gx, z - gz) < 4.5) continue;
      if (gridBusy(x, z, gap)) continue;
      gridPut(x, z);
      placed.push({ x, z, kind });
      cb(x, z, done);
      done++;
    }
  }

  placeMany(3375, 2.0, 'tree', (x, z) =>
    makeTree(x, z, 0.8 + rnd() * 0.7, rnd, rnd() < 0.5 ? `leafA_${i}` : `leafB_${i}`)
  );

  /* Selva de verdade: árvores altas e copas fechadas no sul de Taracha */
  if (cfg.name === 'Taracha') {
    let jungleTrees = 0;
    let jungleTries = 0;
    while (jungleTrees < 650 && jungleTries < 20000) {
      jungleTries++;
      const ang = rnd() * TAU;
      const rr = Math.sqrt(rnd()) * JUNGLE.r;
      const x = JUNGLE.x + Math.cos(ang) * rr;
      const z = JUNGLE.z + Math.sin(ang) * rr;
      if (!pointInPoly(x, z, cfg.poly)) continue;
      if (distToEdges(x, z, cfg.poly) < 3) continue;
      makeTree(x, z, 1.8 + rnd() * 0.9, rnd, rnd() < 0.5 ? `leafA_${i}` : `leafB_${i}`);
      jungleTrees++;
    }
  }
  placeMany(900, 1.75, 'rock', (x, z) => makeRockPile(x, z, 0.75 + rnd() * 0.75, rnd));
  placeMany(450, 2.0, 'sign', (x, z) => makeSignature(cfg.shape, x, z, 0.8 + rnd() * 0.45, rnd));
  placeMany(900, 1.75, 'bush', (x, z) => makeBush(x, z, 0.7 + rnd() * 0.5, rnd));

  /* Mato baixinho: instanciado e sem física */
  placeMany(360, 2.2, 'tuft', (x, z) => addGrass(x, z, 0.9 + rnd() * 0.4, rnd));

  for (const p of placed) {
    if (p.kind === 'tree' || p.kind === 'rock' || p.kind === 'tuft') continue;
    const r = p.kind === 'sign' ? 1.1 : 0.7;
    obstacles.push({ x: p.x, z: p.z, r });
  }
  obstacles.push({ x: cx, z: cz, r: 1.15 }, { x: gx, z: gz, r: 0.95 });

  /* Itens espalhados junto às árvores e às pedras */
  const resSpots = [];
  let resTries = 0;
  while (resSpots.length < 600 && resTries < 60000) {
    resTries++;
    const base = placed[Math.floor(rnd() * placed.length)];
    if (!base) break;
    const ang = rnd() * TAU;
    const rad = 1.3 + rnd() * 2.4;
    const x = base.x + Math.cos(ang) * rad;
    const z = base.z + Math.sin(ang) * rad;
    if (!pointInPoly(x, z, cfg.poly)) continue;
    if (distToEdges(x, z, cfg.poly) < 1.5) continue;
    if (resSpots.some(([px, pz]) => Math.hypot(x - px, z - pz) < 2.4)) continue;
    const roll = rnd();
    const type = base.kind === 'rock' ? (roll < 0.7 ? 'pedra' : 'fibra') : roll < 0.65 ? 'madeira' : 'fibra';
    spawnItem(type, x, z);
    resSpots.push([x, z]);
  }

  /* Três fragmentos por reino */
  const frags = [];
  let attempts = 0;
  while (frags.length < 3 && attempts < 2000) {
    attempts++;
    const x = bounds.minX + rnd() * (bounds.maxX - bounds.minX);
    const z = bounds.minZ + rnd() * (bounds.maxZ - bounds.minZ);
    if (!pointInPoly(x, z, cfg.poly)) continue;
    if (distToEdges(x, z, cfg.poly) < 2.8) continue;
    if (Math.hypot(x - cx, z - cz) < 8) continue;
    if (Math.hypot(x - gx, z - gz) < 6) continue;
    if (frags.some(([fx, fz]) => Math.hypot(x - fx, z - fz) < 9)) continue;
    if (placed.some((p) => Math.hypot(x - p.x, z - p.z) < 2)) continue;

    const mesh = new THREE.Mesh(
      fragGeo,
      new THREE.MeshStandardMaterial({
        color: 0xfff6cf,
        emissive: cfg.color,
        emissiveIntensity: 1.5,
        roughness: 0.2,
        metalness: 0.2,
      })
    );
    const fy = terrainHeight(x, z) + 1.1;
    mesh.position.set(x, fy, z);
    mesh.castShadow = true;
    scene.add(mesh);
    fragments.push({ mesh, x, z, baseY: fy, regionIndex: i, collected: false });
    frags.push([x, z]);
  }

  kingdoms.push({
    ...cfg,
    index: i,
    x: cx,
    z: cz,
    y: crystalY,
    group,
    crystal,
    crystalMat,
    beam,
    ring,
    guardian,
    fragTotal: frags.length,
    fragsDone: 0,
    collected: false,
    ringPulse: 0,
  });
});

/* ---------- Vilarejos e pessoas (NPCs) ---------- */
const NPC_DATA = [
  { name: 'Aldo', role: 'pastor de cabras' },
  { name: 'Bia', role: 'guia de trilhas' },
  { name: 'Caio', role: 'lenhador' },
  { name: 'Dora', role: 'curandeira' },
  { name: 'Elmo', role: 'vigia do poente' },
  { name: 'Fia', role: 'pescadora do oásis' },
  { name: 'Gus', role: 'escriba' },
  { name: 'Helena', role: 'acendedora de lampiões' },
  { name: 'Ivo', role: 'ferreiro' },
  { name: 'Jade', role: 'pilota de torre' },
  { name: 'Kael', role: 'guarda urbano' },
  { name: 'Lia', role: 'cartógrafa' },
  { name: 'Miro', role: 'mensageiro' },
  { name: 'Nara', role: 'cozinheira' },
  { name: 'Oto', role: 'porteiro do templo' },
  { name: 'Pia', role: 'tecelã' },
  { name: 'Quim', role: 'condutor de caravanas' },
  { name: 'Rosa', role: 'jardineira' },
  { name: 'Saul', role: 'fogueiro' },
  { name: 'Teca', role: 'construtora' },
  { name: 'Ugo', role: 'contador de histórias' },
  { name: 'Vera', role: 'pastora de ovelhas' },
  { name: 'Yara', role: 'ceramista' },
  { name: 'Zeno', role: 'músico' },
  { name: 'Anísio', role: 'batedor' },
  { name: 'Bruna', role: 'padeira' },
  { name: 'Ciro', role: 'pedreiro' },
  { name: 'Dália', role: 'herborista' },
  { name: 'Elias', role: 'barqueiro' },
  { name: 'Fênix', role: 'aprendiz de mago' },
];

/* Conversas por reino: o jogador pergunta, o morador responde, até a tréplica */
const REGION_DIALOGUES = {
  Guilherme: {
    branches: [
      {
        q: 'Como são estas montanhas?',
        a: 'São as mais altas dos Sete Reinos. O gelo do topo não derrete nem no verão.',
        follow: [
          {
            q: 'Qual pico devo subir?',
            a: 'O Pico do Guilherme. Siga a trilha de pedra e leve botas firmes.',
            follow: [
              { q: 'O guardião fica lá em cima?', a: 'Fica. Ele espera perto do cristal, acima da linha das nuvens.' },
            ],
          },
        ],
      },
      {
        q: 'O que você faz por aqui?',
        a: 'Guio viajantes e recolho lenha antes que a noite esfrie.',
        follow: [
          {
            q: 'O que devo levar comigo?',
            a: 'Tocha, comida e roupa pesada. O vento da serra corta como faca.',
            follow: [
              { q: 'Onde encontro madeira?', a: 'Nos bosques baixos, perto do vale. Não suba sem provisões.' },
            ],
          },
        ],
      },
    ],
  },
  Lincoln: {
    branches: [
      {
        q: 'Por que o céu daqui é dourado?',
        a: 'O sol se põe devagar sobre o planalto. A luz fica presa nas nuvens até a manhã.',
        follow: [
          {
            q: 'Posso tocar as nuvens?',
            a: 'Elas descem baixo nas manhãs frias. Parecem algodão, mas molham tudo.',
            follow: [
              { q: 'O cristal fica onde?', a: 'No alto do planalto. O guardião o protege perto dos pilares dourados.' },
            ],
          },
        ],
      },
      {
        q: 'Como vive o povo de Lincoln?',
        a: 'Colhemos trigo, criamos ovelhas e acendemos velas quando o poente chega.',
        follow: [
          {
            q: 'Precisa de ajuda?',
            a: 'Sempre. Leve água aos pastores e espante os corvos do celeiro.',
            follow: [
              { q: 'Onde acho fibra?', a: 'Nos capinzais altos, atrás das casas. Os arbustos guardam muita fibra.' },
            ],
          },
        ],
      },
    ],
  },
  Taracha: {
    branches: [
      {
        q: 'A água do oásis é segura?',
        a: 'É doce e limpa. As runas antigas mantêm a fonte viva.',
        follow: [
          {
            q: 'Quem gravou as runas?',
            a: 'Os primeiros guardiões. Dizem que cada símbolo guarda uma memória.',
            follow: [
              { q: 'Há tesouros no oásis?', a: 'Há fragmentos entre as pedras. Não pise nas bordas, elas cedem.' },
            ],
          },
        ],
      },
      {
        q: 'O que planta aqui?',
        a: 'Tâmaras, trigo e ervas de cura. A sombra das palmeiras é o nosso mercado.',
        follow: [
          {
            q: 'Quem cuida das palmeiras?',
            a: 'Nós mesmos. Cada família tem a sua árvore e a sua colheita.',
            follow: [
              { q: 'Onde fica o guardião?', a: 'Perto da fonte grande, do outro lado das pedras com runas.' },
            ],
          },
        ],
      },
    ],
  },
  Tadeu: {
    branches: [
      {
        q: 'Por que esta planície é tão vazia?',
        a: 'Aqui o vento manda. As casas ficam longe umas das outras para não brigar com ele.',
        follow: [
          {
            q: 'O que cresce no capim?',
            a: 'Fibra forte e capim alto. Os animais se escondem ali quando o sol aperta.',
            follow: [
              { q: 'Onde está o cristal?', a: 'No monólito central. Siga as pedras marcadas e chegue antes do anoitecer.' },
            ],
          },
        ],
      },
      {
        q: 'O que você faz o dia todo?',
        a: 'Cuido do gado e observo o horizonte. Nunca se sabe o que vem do mar.',
        follow: [
          {
            q: 'Vem algo do mar?',
            a: 'Às vezes, viajantes perdidos. Hoje, talvez você seja um deles.',
            follow: [
              { q: 'Como atravesso a planície?', a: 'Siga as estradas de terra. À noite, acenda a tocha e não saia delas.' },
            ],
          },
        ],
      },
    ],
  },
  Matheus: {
    branches: [
      {
        q: 'Por que as luzes nunca apagam?',
        a: 'A aura da cidade alimenta os lampiões. Enquanto houver gente, há luz.',
        follow: [
          {
            q: 'O que é a aura?',
            a: 'É a energia que nasce do encontro de todos. Quanto mais unidos, mais forte ela fica.',
            follow: [
              { q: 'Onde fica o centro?', a: 'Na praça dos lampiões. O guardião observa de cima do arco de pedra.' },
            ],
          },
        ],
      },
      {
        q: 'Como funciona o mercado?',
        a: 'Trocamos metal, tecido e comida. Ninguém sai daqui de mãos vazias.',
        follow: [
          {
            q: 'Preciso de ferramentas?',
            a: 'Um ferreiro bom vale mais que uma espada. Procure o Ivo perto da forja.',
            follow: [
              { q: 'Onde acho pedra?', a: 'Nas ruínas ao norte da praça. Cuidado com os buracos fundos.' },
            ],
          },
        ],
      },
    ],
  },
  Isaac: {
    branches: [
      {
        q: 'O que se estuda nas ruínas?',
        a: 'A história dos sete reinos. Cada livro conta uma parte que os outros esqueceram.',
        follow: [
          {
            q: 'Ainda há livros lá?',
            a: 'Alguns. O pó guarda mais do que os ladrões levaram.',
            follow: [
              { q: 'Posso ler os livros?', a: 'Pode. Mas leia em voz baixa: o guardião não gosta de quem rasga páginas.' },
            ],
          },
        ],
      },
      {
        q: 'Por que os pilares estão quebrados?',
        a: 'Uma tempestade antiga derrubou metade do templo. A outra metade ainda resiste.',
        follow: [
          {
            q: 'Quem reconstruiu?',
            a: 'Ninguém. Aprendemos a viver com as ruínas, não a esconder o passado.',
            follow: [
              { q: 'Onde está o cristal?', a: 'No altar entre as colunas. O ouro no chão marca o caminho.' },
            ],
          },
        ],
      },
    ],
  },
  Silas: {
    branches: [
      {
        q: 'Como as torres funcionam?',
        a: 'Elas captam a luz do amanhecer e a transformam em energia para a cidade.',
        follow: [
          {
            q: 'Quem construiu as torres?',
            a: 'Os engenheiros de Silas, com metal trazido das ilhas do sul.',
            follow: [
              { q: 'O cristal fica em uma torre?', a: 'Na torre central, sob a cúpula de vidro. O guardião espera no elevador.' },
            ],
          },
        ],
      },
      {
        q: 'O que posso comprar aqui?',
        a: 'Cabos, lentes e ferramentas finas. Ouro compra quase tudo, menos confiança.',
        follow: [
          {
            q: 'A cidade é segura?',
            a: 'De dia, sim. De noite, ande pelas ruas iluminadas e não entre nos becos.',
            follow: [
              { q: 'Onde encontro metal?', a: 'Atrás das oficinas, nas pilhas de sucata. Pegue só o que não estiver preso.' },
            ],
          },
        ],
      },
    ],
  },
};

/* Mais conversas por reino: cada morador tem perguntas próprias */
const EXTRA_DIALOGUES = {
  Guilherme: [
    {
      q: 'Onde posso descansar?',
      a: 'Nas casas de pedra do Grande Vilarejo. A lareira fica acesa até tarde.',
      follow: [
        {
          q: 'Quem mora no vilarejo?',
          a: 'Lenhadores, guias e pastores de cabras. Todos conhecem a trilha do cristal.',
          follow: [{ q: 'É seguro à noite?', a: 'É, se você andar perto dos lampiões. Longe deles, o vento esconde os passos.' }],
        },
      ],
    },
    {
      q: 'Que animais vivem nas encostas?',
      a: 'Cabras, ovelhas e alguns bois. Eles sobem mais rápido do que a gente.',
      follow: [
        {
          q: 'Eles se assustam?',
          a: 'Não. Eles olham para você, perdem o interesse e voltam a comer.',
          follow: [{ q: 'Posso chegar perto?', a: 'Pode. Ande devagar e não corra atrás deles.' }],
        },
      ],
    },
  ],
  Lincoln: [
    {
      q: 'Onde ficam as casas?',
      a: 'No Grande Vilarejo, no Médio e no Pequeno. Os telhados de palha guardam o calor da tarde.',
      follow: [
        {
          q: 'Como chego ao vilarejo médio?',
          a: 'Siga a estrada de terra para o sul. Ela passa por três lampiões e uma carroça velha.',
          follow: [{ q: 'Há animais no caminho?', a: 'Galinhas soltas e alguma vaca. Nenhuma delas faz mal a ninguém.' }],
        },
      ],
    },
    {
      q: 'O que se vê do alto?',
      a: 'O continente inteiro no fim da tarde. O mar muda de cor quando o sol desce.',
      follow: [
        {
          q: 'O mar tem dono?',
          a: 'O Mar Aberto foi dividido em três: Silas, Isaac e Guilherme. Cada um tem a sua parte.',
          follow: [{ q: 'Dá para navegar?', a: 'Dá. As boias marcam onde começa cada parte do mar.' }],
        },
      ],
    },
  ],
  Taracha: [
    {
      q: 'Onde compro tâmaras?',
      a: 'No Grande Vilarejo, perto do poço. As barracas abrem quando o sol fica forte.',
      follow: [
        {
          q: 'Quem cuida do poço?',
          a: 'A vila inteira. Cada família leva o seu balde e deixa o lugar limpo.',
          follow: [{ q: 'A água é doce?', a: 'Sim. É a água mais doce das Sete Terras.' }],
        },
      ],
    },
    {
      q: 'Que bichos andam por aqui?',
      a: 'Ovelhas magras e galinhas de penas claras. Elas procuram sombra nas palmeiras.',
      follow: [
        {
          q: 'Elas olham para os viajantes?',
          a: 'Sempre. Param, olham, e depois esquecem que você existe.',
          follow: [{ q: 'Posso levar uma?', a: 'Não. Elas têm dono, e o dono tem paciência curta.' }],
        },
      ],
    },
  ],
  Tadeu: [
    {
      q: 'Onde há um vilarejo perto?',
      a: 'Há três neste reino: grande, médio e pequeno. O grande tem poço, forja e carroça.',
      follow: [
        {
          q: 'Como acho o médio?',
          a: 'Siga as pegadas do gado. Elas sempre passam por lá.',
          follow: [{ q: 'É longe?', a: 'Não muito. Se ouvir lampião balançando, você chegou.' }],
        },
      ],
    },
    {
      q: 'Por que o capim é tão alto?',
      a: 'Porque o vento traz semente e a chuva quase não vem. O capim aprendeu a se virar.',
      follow: [
        {
          q: 'Tem bicho escondido?',
          a: 'Galinhas, sempre. Elas somem no mato e aparecem do outro lado da estrada.',
          follow: [{ q: 'O mato atrapalha o passo?', a: 'Não. O mato é leve; dá para atravessar sem parar.' }],
        },
      ],
    },
  ],
  Matheus: [
    {
      q: 'Quantos vilarejos tem esta cidade?',
      a: 'Três: um grande, um médio e um pequeno. As casas altas ficam no grande.',
      follow: [
        {
          q: 'As casas são diferentes?',
          a: 'Sim. Cada reino constrói do seu jeito: pedra, madeira, palha ou metal.',
          follow: [{ q: 'Todas têm luz?', a: 'Todas. À noite, as janelas e as portas ficam acesas até o amanhecer.' }],
        },
      ],
    },
    {
      q: 'Onde fica o mercado grande?',
      a: 'Na praça central do Grande Vilarejo. Vá pelo caminho dos lampiões.',
      follow: [
        {
          q: 'Vendem animais?',
          a: 'Vendem ovelhas e galinhas. As vacas ficam no pasto, atrás das casas.',
          follow: [{ q: 'Elas andam soltas?', a: 'Soltas e calmas. Só olham para quem passa.' }],
        },
      ],
    },
  ],
  Isaac: [
    {
      q: 'Onde ficam os livros?',
      a: 'No Médio Vilarejo, numa casa de telhado vermelho. A porta fica sempre aberta.',
      follow: [
        {
          q: 'Posso entrar?',
          a: 'Pode olhar da porta. Lá dentro há mesa, cama, estante e uma lareira acesa.',
          follow: [{ q: 'Quem acende a lareira?', a: 'Os moradores. Uma casa sem luz é uma casa vazia.' }],
        },
      ],
    },
    {
      q: 'O que os antigos escreveram sobre o mar?',
      a: 'Que o mar era um só, até ser dividido em três partes iguais.',
      follow: [
        {
          q: 'E hoje?',
          a: 'Hoje cada parte tem um dono: Silas, Isaac e Guilherme.',
          follow: [{ q: 'Há disputa?', a: 'Não. As boias marcam a divisa e todos respeitam.' }],
        },
      ],
    },
  ],
  Silas: [
    {
      q: 'Onde ficam as oficinas?',
      a: 'No Grande Vilarejo. As casas de metal ficam perto das torres.',
      follow: [
        {
          q: 'As casas são quentes?',
          a: 'Não. O metal esquenta de dia e devolve o calor de noite.',
          follow: [{ q: 'Tem luz dentro?', a: 'Tem. Lâmpadas de vidro ficam acesas até o sol nascer.' }],
        },
      ],
    },
    {
      q: 'Como funciona a parte do mar de Silas?',
      a: 'É a terça parte do Mar Aberto. As boias de luz marcam até onde vai.',
      follow: [
        {
          q: 'Quem cuida dela?',
          a: 'Os barqueiros da costa. Eles conhecem cada onda daquela água.',
          follow: [{ q: 'Posso pescar lá?', a: 'Pode. Só não passe das boias sem avisar o vigia.' }],
        },
      ],
    },
  ],
};
for (const key of Object.keys(EXTRA_DIALOGUES)) {
  if (REGION_DIALOGUES[key]) REGION_DIALOGUES[key].branches.push(...EXTRA_DIALOGUES[key]);
}

const npcs = [];
const villages = [];

const unitBox = new THREE.BoxGeometry(1, 1, 1);
const gableGeo = (() => {
  const g = new THREE.BufferGeometry();
  const p = new Float32Array([
    -0.5, 0, 0.5, 0.5, 0, 0.5, 0, 1, 0.5,
    0.5, 0, -0.5, -0.5, 0, -0.5, 0, 1, -0.5,
  ]);
  const uv = new Float32Array([0, 0, 1, 0, 0.5, 1, 0, 0, 1, 0, 0.5, 1]);
  g.setAttribute('position', new THREE.BufferAttribute(p, 3));
  g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  g.setIndex([0, 1, 2, 3, 4, 5]);
  g.computeVertexNormals();
  return g;
})();

function housePush(key, geo, x, y, z, ry, lx, ly, lz, sx = 1, sy = 1, sz = 1, lry = 0, lrx = 0, lrz = 0) {
  const c = Math.cos(ry);
  const s = Math.sin(ry);
  pushGeoS(key, geo, x + lx * c + lz * s, y + ly, z - lx * s + lz * c, sx, sy, sz, ry + lry, lrx, lrz);
}

/* Estilos de casa por reino: cada vila tem a sua cara */
const HOUSE_STYLES = {
  Guilherme: { walls: ['wallCool', 'wall'], roofs: ['roofSlate', 'roofRed'], trim: 'houseStone', flowers: true },
  Lincoln: { walls: ['wallWarm', 'wall'], roofs: ['roofThatch', 'roofRed'], trim: 'timber', flowers: true },
  Taracha: { walls: ['wallWarm'], roofs: ['roofThatch'], trim: 'houseStone', flowers: true },
  Tadeu: { walls: ['wall', 'wallWarm'], roofs: ['roofThatch', 'roofSlate'], trim: 'timber', flowers: false },
  Matheus: { walls: ['wallCool', 'wall'], roofs: ['roofSlate'], trim: 'houseStone', flowers: true },
  Isaac: { walls: ['wall', 'wallWarm'], roofs: ['roofRed', 'roofSlate'], trim: 'pillar', flowers: true },
  Silas: { walls: ['wallCool'], roofs: ['roofSlate'], trim: 'iron', flowers: false },
};

function makeHouse(x, z, ry, rnd, styleName = 'Tadeu', size = 'medium') {
  const y = terrainHeight(x, z);
  const style = HOUSE_STYLES[styleName] || HOUSE_STYLES.Tadeu;
  const big = size === 'large';
  const small = size === 'small';
  const w = (small ? 3.2 : big ? 5.4 : 4.2) + rnd() * (small ? 0.5 : big ? 1.6 : 1.0);
  const d = (small ? 2.7 : big ? 4.0 : 3.2) + rnd() * (small ? 0.4 : big ? 1.1 : 0.7);
  const floors = small ? 1 : big ? 2 : rnd() < 0.4 ? 2 : 1;
  const h = (2.3 + rnd() * 0.4) * floors;
  const top = 0.4 + h;
  const wallKey = style.walls[Math.floor(rnd() * style.walls.length)];
  const roofKey = style.roofs[Math.floor(rnd() * style.roofs.length)];
  const trimKey = style.trim;

  /* Fundação */
  housePush('houseStone', unitBox, x, y, z, ry, 0, 0.2, 0, w + 0.35, 0.4, d + 0.35);

  /* Paredes com vão de porta: o interior fica à vista */
  housePush(wallKey, unitBox, x, y, z, ry, 0, 0.4 + h / 2, -d / 2 + 0.1, w, h, 0.2);
  housePush(wallKey, unitBox, x, y, z, ry, -w / 2 + 0.1, 0.4 + h / 2, 0, 0.2, h, d);
  housePush(wallKey, unitBox, x, y, z, ry, w / 2 - 0.1, 0.4 + h / 2, 0, 0.2, h, d);
  const frontSeg = (w - 1.15) / 2;
  housePush(wallKey, unitBox, x, y, z, ry, -(0.55 + frontSeg / 2), 0.4 + h / 2, d / 2 - 0.1, frontSeg, h, 0.2);
  housePush(wallKey, unitBox, x, y, z, ry, 0.55 + frontSeg / 2, 0.4 + h / 2, d / 2 - 0.1, frontSeg, h, 0.2);
  housePush(wallKey, unitBox, x, y, z, ry, 0, 0.4 + 2.0 + (h - 2.0) / 2, d / 2 - 0.1, 1.15, Math.max(0.25, h - 2.0), 0.2);
  for (const f of [1, 2]) {
    if (h > f * 1.9) housePush(trimKey, unitBox, x, y, z, ry, 0, 0.4 + f * 0.95, d / 2 + 0.02, w, 0.08, 0.07, 0, 0, 0, 1);
  }

  /* Forro interno iluminado, assoalho e painéis de dentro */
  const inW = w - 0.36;
  const inD = d - 0.36;
  housePush('interiorWall', unitBox, x, y, z, ry, 0, 0.4 + h - 0.12, 0, inW, 0.12, inD, 0, 0, 0, 1);
  housePush('interiorWall', unitBox, x, y, z, ry, 0, 0.44 + 0.05, 0, inW, 0.1, inD, 0, 0, 0, 1);
  housePush('interiorWall', unitBox, x, y, z, ry, 0, 0.4 + h / 2, -d / 2 + 0.24, inW, h - 0.4, 0.1, 0, 0, 0, 1);
  housePush('interiorWall', unitBox, x, y, z, ry, -w / 2 + 0.24, 0.4 + h / 2, 0, 0.1, h - 0.4, inD, 0, 0, 0, 1);
  housePush('interiorWall', unitBox, x, y, z, ry, w / 2 - 0.24, 0.4 + h / 2, 0, 0.1, h - 0.4, inD, 0, 0, 0, 1);
  housePush('interiorWall', unitBox, x, y, z, ry, 0, 0.4 + h / 2, d / 2 - 0.24, inW, h - 0.4, 0.1, 0, 0, 0, 1);
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      housePush('timber', unitBox, x, y, z, ry, sx * (w / 2 - 0.03), 0.4 + h / 2, sz * (d / 2 - 0.03), 0.16, h, 0.16);
    }
  }
  for (let f = 1; f < floors; f++) {
    housePush('timber', unitBox, x, y, z, ry, 0, 0.4 + (h / floors) * f, d / 2 + 0.02, w, 0.15, 0.08);
    housePush('timber', unitBox, x, y, z, ry, 0, 0.4 + (h / floors) * f, -d / 2 - 0.02, w, 0.15, 0.08);
  }
  housePush(trimKey, unitBox, x, y, z, ry, 0, top - 0.08, d / 2 + 0.02, w + 0.08, 0.16, 0.1);
  housePush(trimKey, unitBox, x, y, z, ry, 0, top - 0.08, -d / 2 - 0.02, w + 0.08, 0.16, 0.1);

  /* Telhado de duas águas, cumeeira e calhas */
  const ridgeH = 1.15 + rnd() * 0.4;
  const half = w / 2 + 0.55;
  const slopeLen = Math.hypot(half, ridgeH) + 0.12;
  const pitch = Math.atan2(ridgeH, half);
  for (const sign of [-1, 1]) {
    housePush(roofKey, unitBox, x, y, z, ry, (sign * half) / 2, top + ridgeH / 2, 0, slopeLen, 0.16, d + 0.95, 0, 0, -sign * pitch);
  }
  housePush('timber', unitBox, x, y, z, ry, 0, top + ridgeH, 0, 0.18, 0.16, d + 1.0);
  housePush(wallKey, gableGeo, x, y, z, ry, 0, top, d / 2 - 0.01, w * 0.98, ridgeH, 0.12);
  housePush(wallKey, gableGeo, x, y, z, ry, 0, top, -d / 2 + 0.01, w * 0.98, ridgeH, 0.12, Math.PI);

  /* Chaminé */
  housePush('chimney', unitBox, x, y, z, ry, w * 0.3, top + ridgeH * 0.55, -d * 0.18, 0.46, 1.25, 0.46);
  housePush('houseStone', unitBox, x, y, z, ry, w * 0.3, top + ridgeH * 0.55 + 0.66, -d * 0.18, 0.6, 0.16, 0.6);

  /* Porta com moldura, maçaneta e degrau */
  const doorZ = d / 2 + 0.055;
  /* Porta: vai numa malha própria, com gonzo, para poder abrir */
  housePush('timber', unitBox, x, y, z, ry, 0, 1.28, doorZ - 0.02, 1.02, 1.72, 0.12);
  {
    const hz = doorZ + 0.04;
    const c0 = Math.cos(ry);
    const s0 = Math.sin(ry);
    doorSpots.push({
      x: x - 0.38 * c0 + hz * s0,
      z: z + 0.38 * s0 + hz * c0,
      y: y + 1.18,
      ry,
      open: 0,
      target: 0,
      idx: -1,
    });
  }
  housePush('gold', new THREE.SphereGeometry(0.045, 6, 5), x, y, z, ry, 0.27, 1.16, doorZ + 0.11);
  housePush('houseStone', unitBox, x, y, z, ry, 0, 0.19, doorZ + 0.32, 1.35, 0.18, 0.7);

  /* Janelas com moldura, vidro quente e venezianas */
  for (let f = 0; f < floors; f++) {
    const wy = 0.4 + (h / floors) * (f + 0.58);
    for (const side of [-1, 1]) {
      const wx = side * w * 0.29;
      housePush('timber', unitBox, x, y, z, ry, wx, wy, doorZ - 0.01, 0.72, 0.82, 0.07);
      housePush('window', unitBox, x, y, z, ry, wx, wy, doorZ + 0.03, 0.52, 0.62, 0.05);
      housePush('timber', unitBox, x, y, z, ry, wx, wy, doorZ + 0.055, 0.035, 0.62, 0.03);
      housePush('timber', unitBox, x, y, z, ry, wx, wy, doorZ + 0.055, 0.52, 0.035, 0.03);
      if (f === 0) {
        housePush('clothRed', unitBox, x, y, z, ry, wx - side * 0.44, wy, doorZ + 0.02, 0.18, 0.72, 0.05);
        housePush('clothRed', unitBox, x, y, z, ry, wx + side * 0.44, wy, doorZ + 0.02, 0.18, 0.72, 0.05);
      }
    }
    housePush('timber', unitBox, x, y, z, ry, w / 2 + 0.02, wy, 0, 0.07, 0.82, 0.72, Math.PI / 2);
    housePush('window', unitBox, x, y, z, ry, w / 2 + 0.06, wy, 0, 0.05, 0.62, 0.52, Math.PI / 2);
  }

  /* Alpendre sobre a porta */
  housePush('timber', unitBox, x, y, z, ry, -0.78, 1.25, d / 2 + 0.55, 0.13, 1.7, 0.13);
  housePush('timber', unitBox, x, y, z, ry, 0.78, 1.25, d / 2 + 0.55, 0.13, 1.7, 0.13);
  housePush(roofKey, unitBox, x, y, z, ry, 0, 2.14, d / 2 + 0.43, 2.05, 0.1, 1.18, 0, -0.16);

  /* Flores e vasos na frente */
  if (rnd() < 0.65) {
    housePush('basket', new THREE.CylinderGeometry(0.16, 0.12, 0.22, 7), x, y, z, ry, -w * 0.29, 1.12, doorZ + 0.16);
    housePush('leafD', new THREE.SphereGeometry(0.16, 6, 5), x, y, z, ry, -w * 0.29, 1.26, doorZ + 0.16, 1, 0.8, 1);
  }

  /* Mobília: mesa, bancos, cama, estante, tapete, lareira e lampião */
  PROP_DETAIL = 1;
  const iw = w / 2 - 0.55;
  const id = d / 2 - 0.55;
  housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.35, 0.4 + 1.02, id * 0.25, 1.25, 0.1, 0.78, 0, 0, 0, 1);
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.35 + sx * 0.5, 0.4 + 0.72, id * 0.25 + sz * 0.28, 0.09, 0.62, 0.09, 0, 0, 0, 1);
    }
  }
  housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.35, 0.4 + 1.2, id * 0.25, 0.24, 0.22, 0.24, 0, 0, 0, 1);
  for (const sx of [-1, 1]) {
    housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.35 + sx * 0.95, 0.4 + 0.66, id * 0.25, 0.34, 0.34, 0.34, 0, 0, 0, 1);
    housePush('clothBlue', unitBox, x, y, z, ry, -iw * 0.35 + sx * 0.95, 0.4 + 0.86, id * 0.25 - 0.2, 0.36, 0.42, 0.06, 0, 0, 0, 1);
  }
  /* Cama */
  housePush('interiorWood', unitBox, x, y, z, ry, iw * 0.55, 0.4 + 0.45, -id * 0.55, 0.95, 0.22, 1.75, 0, 0, 0, 1);
  housePush('clothRed', unitBox, x, y, z, ry, iw * 0.55, 0.4 + 0.6, -id * 0.55, 0.9, 0.16, 1.7, 0, 0, 0, 1);
  housePush('wall', unitBox, x, y, z, ry, iw * 0.55, 0.4 + 0.72, -id * 0.55 - 0.72, 0.6, 0.14, 0.3, 0, 0, 0, 1);
  housePush('clothBlue', unitBox, x, y, z, ry, iw * 0.55, 0.4 + 0.68, -id * 0.55 + 0.55, 0.92, 0.1, 0.55, 0, 0, 0, 1);
  /* Estante e potes */
  housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.85, 0.4 + 0.85, -id * 0.6, 0.65, 1.5, 0.3, 0, 0, 0, 1);
  for (let s = 0; s < 3; s++) {
    housePush('interiorWood', unitBox, x, y, z, ry, -iw * 0.85, 0.4 + 0.4 + s * 0.45, -id * 0.6 + 0.02, 0.62, 0.06, 0.36, 0, 0, 0, 1);
    housePush('basket', new THREE.CylinderGeometry(0.1, 0.08, 0.2, 6), x, y, z, ry, -iw * 0.85 + (s - 1) * 0.16, 0.4 + 0.52 + s * 0.45, -id * 0.6 + 0.04, 1, 1, 1, 0, 0, 0, 1);
  }
  /* Tapete */
  housePush('clothGreen', unitBox, x, y, z, ry, 0.1, 0.4 + 0.07, 0.2, 1.5, 0.04, 1.1, 0, 0, 0, 1);
  /* Lareira acesa */
  housePush('houseStone', unitBox, x, y, z, ry, iw * 0.15, 0.4 + 0.55, -id * 0.92, 1.0, 1.1, 0.42, 0, 0, 0, 1);
  housePush('lava', unitBox, x, y, z, ry, iw * 0.15, 0.4 + 0.42, -id * 0.72, 0.55, 0.42, 0.2, 0, 0, 0, 1);
  housePush('interiorLamp', new THREE.SphereGeometry(0.17, 8, 6), x, y, z, ry, 0, 0.4 + h - 0.55, 0, 1, 1, 1, 0, 0, 0, 1);
  housePush('iron', new THREE.CylinderGeometry(0.02, 0.02, 0.3, 4), x, y, z, ry, 0, 0.4 + h - 0.32, 0, 1, 1, 1, 0, 0, 0, 1);
  PROP_DETAIL = 0;

  villages.push({ x, z, ry, w, d, h, size });
  obstacles.push({ x, z, r: Math.max(w, d) * 0.56 });
}

/* Materiais e geometrias compartilhados: muitos moradores sem muitos desenhos */
const npcSkinMats = [0xf2c9a0, 0xe2b083, 0xc98d5e, 0x9c6845].map((c) => mat(c, { roughness: 0.72 }));
const npcTunicMats = [0xc084fc, 0x60a5fa, 0x34d399, 0xfbbf24, 0xf87171, 0x2dd4bf, 0xf472b6, 0xa3e635, 0xf59e0b, 0x93c5fd].map((c) =>
  mat(c, { roughness: 0.86, map: texCloth })
);
const npcPantsMats = [0x2d3a56, 0x4b3f2f, 0x3f3f46, 0x5b4636].map((c) => mat(c, { roughness: 0.9, map: texCloth }));
const npcHairMats = [0x2b1d14, 0x4a2e1b, 0x7a5a3a, 0x1f1f24, 0xb0894f, 0x8a3b22].map((c) =>
  mat(c, { roughness: 0.95 })
);
const npcAccentMats = [0xef4444, 0xf5d67b, 0x2f7a45, 0x6d5540].map((c) => mat(c, { roughness: 0.8, map: texCloth }));
const npcLeatherMat = mat(0x4a3020, { roughness: 0.9, map: texWood });
const npcStrawMat = mat(0xb39354, { roughness: 1, map: texThatch });
const npcEyeMat = mat(0x17171b, { roughness: 0.35 });
const npcToolMat = mat(0x5a4028, { roughness: 0.9, map: texWood });
const npcIronMat = mat(0x4a4f5c, { roughness: 0.6, metalness: 0.35 });

const npcGeo = {};
npcGeo.body = mergeGeometries([
  new THREE.CylinderGeometry(0.23, 0.35, 0.7, 8),
  new THREE.SphereGeometry(0.16, 8, 6).translate(-0.28, 0.27, 0),
  new THREE.SphereGeometry(0.16, 8, 6).translate(0.28, 0.27, 0),
]);
npcGeo.belt = new THREE.CylinderGeometry(0.3, 0.3, 0.09, 8);
npcGeo.skirt = new THREE.CylinderGeometry(0.33, 0.46, 0.38, 8);
npcGeo.head = mergeGeometries([
  new THREE.SphereGeometry(0.23, 12, 10),
  new THREE.SphereGeometry(0.055, 6, 5).translate(-0.225, 0.01, 0),
  new THREE.SphereGeometry(0.055, 6, 5).translate(0.225, 0.01, 0),
]);
npcGeo.hair = mergeGeometries([
  new THREE.SphereGeometry(0.245, 12, 8, 0, TAU, 0, Math.PI * 0.58),
  new THREE.SphereGeometry(0.11, 8, 6).translate(0, -0.06, -0.2),
]);
npcGeo.eyes = mergeGeometries([
  new THREE.BoxGeometry(0.065, 0.025, 0.02).translate(-0.08, 0.025, 0.215),
  new THREE.BoxGeometry(0.065, 0.025, 0.02).translate(0.08, 0.025, 0.215),
]);
npcGeo.arm = new THREE.CylinderGeometry(0.072, 0.062, 0.44, 6);
npcGeo.hand = new THREE.SphereGeometry(0.075, 7, 6);
npcGeo.leg = mergeGeometries([
  new THREE.CylinderGeometry(0.09, 0.075, 0.53, 6).translate(0, -0.27, 0),
  new THREE.BoxGeometry(0.16, 0.12, 0.28).translate(0, -0.56, 0.055),
]);
npcGeo.tool = mergeGeometries([
  new THREE.CylinderGeometry(0.025, 0.03, 0.78, 5).translate(0, -0.3, 0),
  new THREE.BoxGeometry(0.18, 0.08, 0.08).translate(0, -0.7, 0),
]);
npcGeo.basket = mergeGeometries([
  new THREE.CylinderGeometry(0.16, 0.12, 0.2, 8),
  new THREE.TorusGeometry(0.13, 0.02, 4, 10, Math.PI).translate(0, 0.1, 0),
]);

function makeNPC(x, z, data, rnd, vx, vz, regionPoly) {
  const y = terrainHeight(x, z);
  const g = new THREE.Group();
  const bodyGroup = new THREE.Group();
  g.add(bodyGroup);

  const tunic = npcTunicMats[Math.floor(rnd() * npcTunicMats.length)];
  const pants = npcPantsMats[Math.floor(rnd() * npcPantsMats.length)];
  const skin = npcSkinMats[Math.floor(rnd() * npcSkinMats.length)];
  const hairMat = npcHairMats[Math.floor(rnd() * npcHairMats.length)];
  const accent = npcAccentMats[Math.floor(rnd() * npcAccentMats.length)];

  const torso = new THREE.Mesh(npcGeo.body, tunic);
  torso.position.y = 0.97;
  torso.castShadow = true;
  bodyGroup.add(torso);

  const belt = new THREE.Mesh(npcGeo.belt, accent);
  belt.position.y = 0.65;
  bodyGroup.add(belt);

  if (rnd() < 0.5) {
    const skirt = new THREE.Mesh(npcGeo.skirt, tunic);
    skirt.position.y = 0.5;
    skirt.castShadow = true;
    bodyGroup.add(skirt);
  }

  const headGroup = new THREE.Group();
  headGroup.position.y = 1.52;
  bodyGroup.add(headGroup);
  const head = new THREE.Mesh(npcGeo.head, skin);
  head.castShadow = true;
  headGroup.add(head);
  const hair = new THREE.Mesh(npcGeo.hair, hairMat);
  hair.position.y = 0.035;
  headGroup.add(hair);
  const eyes = new THREE.Mesh(npcGeo.eyes, npcEyeMat);
  headGroup.add(eyes);

  if (rnd() < 0.38) {
    const brim = new THREE.Mesh(new THREE.CylinderGeometry(0.34, 0.36, 0.045, 12), npcStrawMat);
    brim.position.y = 0.17;
    headGroup.add(brim);
    const crown = new THREE.Mesh(new THREE.CylinderGeometry(0.2, 0.24, 0.24, 10), npcStrawMat);
    crown.position.y = 0.29;
    headGroup.add(crown);
  }

  const armL = new THREE.Group();
  const armR = new THREE.Group();
  armL.position.set(-0.37, 1.3, 0);
  armR.position.set(0.37, 1.3, 0);
  for (const arm of [armL, armR]) {
    const sleeve = new THREE.Mesh(npcGeo.arm, tunic);
    sleeve.position.y = -0.2;
    sleeve.castShadow = true;
    arm.add(sleeve);
    const hand = new THREE.Mesh(npcGeo.hand, skin);
    hand.position.y = -0.45;
    arm.add(hand);
    bodyGroup.add(arm);
  }

  const legL = new THREE.Group();
  const legR = new THREE.Group();
  legL.position.set(-0.14, 0.62, 0);
  legR.position.set(0.14, 0.62, 0);
  for (const leg of [legL, legR]) {
    const mesh = new THREE.Mesh(npcGeo.leg, pants);
    mesh.castShadow = true;
    leg.add(mesh);
    g.add(leg);
  }

  let tool = null;
  if (rnd() < 0.5) {
    tool = new THREE.Mesh(npcGeo.tool, rnd() < 0.6 ? npcToolMat : npcIronMat);
    tool.position.set(0, -0.42, 0.04);
    tool.rotation.x = 0.25;
    armR.add(tool);
  } else if (rnd() < 0.35) {
    const basket = new THREE.Mesh(npcGeo.basket, accent);
    basket.position.set(-0.28, 0.72, 0.12);
    bodyGroup.add(basket);
  }

  g.position.set(x, y, z);
  g.scale.setScalar(0.94 + rnd() * 0.14);
  g.visible = false;
  scene.add(g);
  const npc = {
    name: data.name,
    role: data.role,
    x,
    z,
    y,
    homeX: x,
    homeZ: z,
    villageX: vx,
    villageZ: vz,
    regionPoly,
    mesh: g,
    bodyGroup,
    headGroup,
    armL,
    armR,
    legL,
    legR,
    tool,
    mode: 'idle',
    timer: 0.4 + rnd() * 3,
    phase: rnd() * TAU,
    speed: 1.1 + rnd() * 0.9,
    facing: rnd() * TAU,
    targetX: x,
    targetZ: z,
    talked: false,
    talking: false,
    merchant: Boolean(data.merchant),
  };
  npcs.push(npc);
  return npc;
}

function pickNPCTarget(n) {
  for (let tries = 0; tries < 10; tries++) {
    const a = Math.random() * TAU;
    const r = 2.5 + Math.random() * 5.5;
    const tx = n.homeX + Math.cos(a) * r;
    const tz = n.homeZ + Math.sin(a) * r;
    if (!walkable(tx, tz)) continue;
    if (!pointInPoly(tx, tz, n.regionPoly)) continue;
    if (distToEdges(tx, tz, n.regionPoly) < 2.2) continue;
    if (obstacleBlocked(tx, tz, terrainHeight(tx, tz))) continue;
    n.targetX = tx;
    n.targetZ = tz;
    n.mode = 'walk';
    n.timer = 7;
    return;
  }
  n.mode = 'idle';
  n.timer = 1.2 + Math.random() * 2;
}

function updateNPCs(dt, t) {
  for (const n of npcs) {
    const pd = Math.hypot(state.pos.x - n.x, state.pos.z - n.z);
    const visible = pd < 120;
    n.mesh.visible = visible;
    if (!visible && !n.talking) continue;

    if (n.talking) {
      n.facing = Math.atan2(state.pos.x - n.x, state.pos.z - n.z);
      n.bodyGroup.position.y = Math.sin(t * 2.2 + n.phase) * 0.015;
      n.armR.rotation.x = -0.45 + Math.sin(t * 2.6 + n.phase) * 0.18;
      n.armL.rotation.x = 0.1;
      n.headGroup.rotation.y = Math.sin(t * 0.9 + n.phase) * 0.08;
    } else if (n.mode === 'walk') {
      const dx = n.targetX - n.x;
      const dz = n.targetZ - n.z;
      const d = Math.hypot(dx, dz);
      n.timer -= dt;
      if (d < 0.25 || n.timer <= 0) {
        n.mode = Math.random() < 0.38 ? 'work' : 'idle';
        n.timer = 1.5 + Math.random() * 3.2;
      } else {
        const step = Math.min(d, n.speed * dt);
        n.x += (dx / d) * step;
        n.z += (dz / d) * step;
        n.y = terrainHeight(n.x, n.z);
        n.facing = Math.atan2(dx, dz);
        n.phase += dt * 7.5;
        const sw = Math.sin(n.phase) * 0.62;
        n.legL.rotation.x = sw;
        n.legR.rotation.x = -sw;
        n.armL.rotation.x = -sw * 0.7;
        n.armR.rotation.x = sw * 0.7;
        n.bodyGroup.position.y = Math.abs(Math.sin(n.phase)) * 0.035;
        n.headGroup.rotation.y = 0;
      }
    } else if (n.mode === 'work') {
      n.timer -= dt;
      const w = Math.sin(t * 6.5 + n.phase);
      n.armR.rotation.x = -0.7 + w * 0.75;
      n.armL.rotation.x = -0.2 - w * 0.25;
      n.bodyGroup.position.y = Math.abs(w) * 0.025;
      n.legL.rotation.x = 0;
      n.legR.rotation.x = 0;
      n.headGroup.rotation.y = Math.sin(t * 1.2 + n.phase) * 0.12;
      if (n.timer <= 0) {
        n.mode = 'idle';
        n.timer = 1.2 + Math.random() * 2.6;
      }
    } else {
      n.timer -= dt;
      n.bodyGroup.position.y = Math.sin(t * 1.7 + n.phase) * 0.012;
      n.armL.rotation.x = Math.sin(t * 1.4 + n.phase) * 0.06;
      n.armR.rotation.x = -Math.sin(t * 1.4 + n.phase) * 0.06;
      n.legL.rotation.x = 0;
      n.legR.rotation.x = 0;
      n.headGroup.rotation.y = Math.sin(t * 0.55 + n.phase) * 0.28;
      if (n.timer <= 0) pickNPCTarget(n);
    }

    n.mesh.position.set(n.x, n.y, n.z);
    n.mesh.rotation.y = n.facing;
  }
}

/* ---------- Animais: galinha, vaca e ovelha andam e olham para o jogador ---------- */
const animals = [];
const animalMat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.92, flatShading: true });

function tintGeo(geo, color) {
  const g = geo.index ? geo.toNonIndexed() : geo.clone();
  const n = g.attributes.position.count;
  const arr = new Float32Array(n * 3);
  const c = new THREE.Color(color);
  for (let i = 0; i < n; i++) {
    arr[i * 3] = c.r;
    arr[i * 3 + 1] = c.g;
    arr[i * 3 + 2] = c.b;
  }
  g.setAttribute('color', new THREE.BufferAttribute(arr, 3));
  return g;
}

function mergeTinted(parts) {
  const geo = mergeGeometries(parts, false);
  parts.forEach((p) => p.dispose());
  return geo;
}

/* Modelos com mais polígonos: 2,5x o detalhe anterior */
const animalGeo = {};
{
  /* Vaca */
  const body = [];
  body.push(tintGeo(new THREE.SphereGeometry(0.52, 14, 10).scale(1.55, 1.0, 0.95).translate(0, 0.86, 0), 0x6b4a34));
  body.push(tintGeo(new THREE.SphereGeometry(0.34, 12, 8).scale(1.2, 0.8, 0.9).translate(-0.6, 0.96, 0.34), 0xe8ddc4));
  body.push(tintGeo(new THREE.SphereGeometry(0.2, 10, 8).translate(0.72, 1.0, 0), 0x5a3c2a));
  body.push(tintGeo(new THREE.CylinderGeometry(0.05, 0.04, 0.72, 6).translate(0.86, 1.24, 0), 0x6b4a34));
  body.push(tintGeo(new THREE.ConeGeometry(0.12, 0.2, 7).translate(0.95, 1.5, 0), 0x3a2a1e));
  for (const sx of [-0.44, 0.44]) {
    for (const sz of [-0.26, 0.26]) {
      body.push(tintGeo(new THREE.CylinderGeometry(0.09, 0.07, 0.72, 7).translate(sx, 0.36, sz), 0x5f4130));
      body.push(tintGeo(new THREE.BoxGeometry(0.17, 0.09, 0.2).translate(sx, 0.05, sz + 0.03), 0x2e241c));
    }
  }
  body.push(tintGeo(new THREE.SphereGeometry(0.2, 10, 7).translate(0.15, 0.5, 0), 0xe0a9a0));
  animalGeo.cow = { body: mergeTinted(body), color: 0xffffff };
  const head = [];
  head.push(tintGeo(new THREE.SphereGeometry(0.28, 12, 10).scale(1.05, 1, 0.95).translate(0, 0, 0), 0x6b4a34));
  head.push(tintGeo(new THREE.SphereGeometry(0.19, 10, 8).scale(1.1, 0.85, 0.9).translate(0.24, -0.06, 0), 0xd8b8a4));
  head.push(tintGeo(new THREE.SphereGeometry(0.05, 6, 5).translate(0.42, -0.06, 0), 0x3d2b22));
  for (const sz of [-1, 1]) {
    head.push(tintGeo(new THREE.SphereGeometry(0.09, 8, 6).scale(0.6, 0.5, 1.1).translate(-0.02, 0.1, sz * 0.27), 0x5a3c2a));
    head.push(tintGeo(new THREE.ConeGeometry(0.06, 0.24, 6).translate(0.02, 0.24, sz * 0.19), 0xe8ddc4));
    head.push(tintGeo(new THREE.SphereGeometry(0.045, 6, 5).translate(0.16, 0.06, sz * 0.2), 0x1b1714));
  }
  animalGeo.cow.head = mergeTinted(head);

  /* Ovelha */
  const sbody = [];
  sbody.push(tintGeo(new THREE.IcosahedronGeometry(0.5, 1).scale(1.35, 0.95, 0.95).translate(0, 0.7, 0), 0xeae6dc));
  const wool = [[-0.3, 0.95, 0.2], [0.25, 0.98, -0.15], [0.05, 1.02, 0.28], [-0.15, 0.78, -0.28]];
  for (const [wx, wy, wz] of wool) sbody.push(tintGeo(new THREE.IcosahedronGeometry(0.21, 0).translate(wx, wy, wz), 0xf2efe7));
  for (const sx of [-0.36, 0.36]) {
    for (const sz of [-0.2, 0.2]) {
      sbody.push(tintGeo(new THREE.CylinderGeometry(0.05, 0.045, 0.5, 6).translate(sx, 0.28, sz), 0x3f3a38));
      sbody.push(tintGeo(new THREE.BoxGeometry(0.11, 0.07, 0.13).translate(sx, 0.04, sz + 0.02), 0x24211f));
    }
  }
  sbody.push(tintGeo(new THREE.ConeGeometry(0.09, 0.22, 6).translate(0.62, 0.78, 0), 0xeae6dc));
  animalGeo.sheep = { body: mergeTinted(sbody), color: 0xffffff };
  const shead = [];
  shead.push(tintGeo(new THREE.SphereGeometry(0.19, 12, 10).scale(1.25, 0.95, 0.9), 0x4a423c));
  shead.push(tintGeo(new THREE.SphereGeometry(0.1, 8, 6).scale(1.1, 0.8, 0.9).translate(0.19, -0.04, 0), 0x3a332e));
  for (const sz of [-1, 1]) {
    shead.push(tintGeo(new THREE.SphereGeometry(0.1, 8, 6).scale(0.5, 0.9, 1.2).translate(-0.03, 0.03, sz * 0.17), 0x4a423c));
    shead.push(tintGeo(new THREE.SphereGeometry(0.035, 6, 5).translate(0.13, 0.04, sz * 0.12), 0x120f0e));
  }
  animalGeo.sheep.head = mergeTinted(shead);

  /* Galinha */
  const cbody = [];
  cbody.push(tintGeo(new THREE.SphereGeometry(0.24, 12, 9).scale(1.25, 1.0, 0.95).translate(0, 0.3, 0), 0xc9772f));
  cbody.push(tintGeo(new THREE.SphereGeometry(0.12, 10, 8).scale(1.4, 0.5, 1.0).translate(-0.08, 0.36, 0.16), 0xb46a28));
  cbody.push(tintGeo(new THREE.SphereGeometry(0.12, 10, 8).scale(1.4, 0.5, 1.0).translate(-0.08, 0.36, -0.16), 0xb46a28));
  for (let i = 0; i < 4; i++) {
    cbody.push(tintGeo(new THREE.ConeGeometry(0.05, 0.28, 5).rotateZ(-0.9).translate(-0.3 - i * 0.03, 0.36 + i * 0.05, -0.04 + i * 0.04), i % 2 ? 0x8f5522 : 0xd08a3b));
  }
  for (const sx of [-0.07, 0.07]) {
    cbody.push(tintGeo(new THREE.CylinderGeometry(0.018, 0.018, 0.2, 5).translate(sx, 0.1, 0), 0xd9a03a));
    for (const sz of [-1, 1]) {
      cbody.push(tintGeo(new THREE.BoxGeometry(0.06, 0.02, 0.03).translate(sx, 0.01, sz * 0.03), 0xad7a25));
    }
  }
  animalGeo.chicken = { body: mergeTinted(cbody), color: 0xffffff };
  const chead = [];
  chead.push(tintGeo(new THREE.SphereGeometry(0.105, 12, 9), 0xd9a03a));
  chead.push(tintGeo(new THREE.ConeGeometry(0.035, 0.11, 6).rotateZ(-Math.PI / 2).translate(0.1, -0.01, 0), 0xe8952c));
  for (let i = 0; i < 3; i++) {
    chead.push(tintGeo(new THREE.SphereGeometry(0.03, 6, 5).translate(-0.02 + i * 0.02, 0.09, 0), 0xb03a2e));
  }
  for (const sz of [-1, 1]) {
    chead.push(tintGeo(new THREE.SphereGeometry(0.022, 6, 5).translate(0.04, 0.035, sz * 0.07), 0x171310));
  }
  animalGeo.chicken.head = mergeTinted(chead);

  /* Veado: pernas longas, pescoço alto e galhada */
  const dbody = [];
  dbody.push(tintGeo(new THREE.SphereGeometry(0.42, 12, 9).scale(1.35, 1.0, 0.9).translate(0, 1.12, 0), 0x8a5a35));
  dbody.push(tintGeo(new THREE.SphereGeometry(0.18, 8, 6).scale(1.3, 1.0, 1.0).translate(-0.62, 1.2, 0), 0xe4d2b4));
  for (const sx of [-0.38, 0.38]) {
    for (const sz of [-0.2, 0.2]) {
      dbody.push(tintGeo(new THREE.CylinderGeometry(0.045, 0.035, 1.0, 5).translate(sx, 0.55, sz), 0x7a4e2e));
      dbody.push(tintGeo(new THREE.BoxGeometry(0.1, 0.06, 0.13).translate(sx, 0.03, sz + 0.03), 0x3b2a1e));
    }
  }
  dbody.push(tintGeo(new THREE.ConeGeometry(0.07, 0.24, 5).translate(-0.75, 1.2, 0), 0xe4d2b4));
  animalGeo.deer = { body: mergeTinted(dbody) };
  const dhead = [];
  dhead.push(tintGeo(new THREE.CylinderGeometry(0.09, 0.12, 0.55, 6).translate(-0.16, -0.16, 0), 0x8a5a35));
  dhead.push(tintGeo(new THREE.SphereGeometry(0.15, 10, 8).scale(1.4, 0.9, 0.85).translate(0.1, 0.08, 0), 0x8a5a35));
  dhead.push(tintGeo(new THREE.SphereGeometry(0.07, 7, 6).translate(0.26, 0.02, 0), 0x4a2f1e));
  for (const sz of [-1, 1]) {
    dhead.push(tintGeo(new THREE.ConeGeometry(0.05, 0.26, 5).rotateX(sz * 0.5).translate(-0.02, 0.24, sz * 0.1), 0x5c3b23));
    dhead.push(tintGeo(new THREE.ConeGeometry(0.03, 0.22, 4).rotateX(sz * 0.8).translate(-0.02, 0.4, sz * 0.16), 0x5c3b23));
    dhead.push(tintGeo(new THREE.SphereGeometry(0.03, 6, 5).translate(0.2, 0.12, sz * 0.07), 0x171310));
  }
  animalGeo.deer.head = mergeTinted(dhead);

  /* Javali: corpo escuro, focinho e presas */
  const bbody = [];
  bbody.push(tintGeo(new THREE.SphereGeometry(0.46, 12, 9).scale(1.3, 0.95, 0.95).translate(0, 0.72, 0), 0x4a3b32));
  bbody.push(tintGeo(new THREE.SphereGeometry(0.26, 10, 8).scale(1.1, 0.9, 0.95).translate(0.56, 0.86, 0), 0x3a2e27));
  for (const sx of [-0.34, 0.34]) {
    for (const sz of [-0.1, 0.1]) {
      bbody.push(tintGeo(new THREE.CylinderGeometry(0.07, 0.06, 0.42, 5).translate(sx, 0.22, sz), 0x332821));
    }
  }
  bbody.push(tintGeo(new THREE.ConeGeometry(0.05, 0.2, 4).translate(-0.66, 0.9, 0), 0x332821));
  animalGeo.boar = { body: mergeTinted(bbody) };
  const bhead = [];
  bhead.push(tintGeo(new THREE.SphereGeometry(0.22, 10, 8).scale(1.1, 0.95, 0.9), 0x4a3b32));
  bhead.push(tintGeo(new THREE.CylinderGeometry(0.1, 0.12, 0.18, 8).rotateZ(Math.PI / 2).translate(0.24, -0.03, 0), 0x2e2420));
  for (const sz of [-1, 1]) {
    bhead.push(tintGeo(new THREE.ConeGeometry(0.03, 0.14, 4).rotateZ(-0.5).translate(0.24, 0.02, sz * 0.08), 0xe8e0cc));
    bhead.push(tintGeo(new THREE.ConeGeometry(0.06, 0.12, 5).translate(-0.04, 0.2, sz * 0.12), 0x332821));
    bhead.push(tintGeo(new THREE.SphereGeometry(0.025, 6, 5).translate(0.13, 0.07, sz * 0.1), 0x100d0b));
  }
  animalGeo.boar.head = mergeTinted(bhead);

  /* Coelho: pequeno, orelhas compridas */
  const rbody = [];
  rbody.push(tintGeo(new THREE.SphereGeometry(0.2, 10, 8).scale(1.25, 1.0, 0.95).translate(0, 0.24, 0), 0xb9a389));
  rbody.push(tintGeo(new THREE.SphereGeometry(0.08, 7, 6).translate(-0.24, 0.26, 0), 0xf0e8db));
  for (const sx of [-0.1, 0.1]) {
    for (const sz of [-0.07, 0.07]) {
      rbody.push(tintGeo(new THREE.CylinderGeometry(0.028, 0.025, 0.12, 5).translate(sx, 0.07, sz), 0xa08a72));
    }
  }
  animalGeo.rabbit = { body: mergeTinted(rbody) };
  const rhead = [];
  rhead.push(tintGeo(new THREE.SphereGeometry(0.11, 10, 8).scale(1.05, 0.95, 0.95), 0xb9a389));
  for (const sz of [-1, 1]) {
    rhead.push(tintGeo(new THREE.CapsuleGeometry(0.035, 0.18, 3, 6).rotateX(sz * 0.2).translate(-0.01, 0.19, sz * 0.045), 0xc7b49a));
    rhead.push(tintGeo(new THREE.SphereGeometry(0.018, 5, 4).translate(0.07, 0.04, sz * 0.05), 0x171310));
  }
  rhead.push(tintGeo(new THREE.SphereGeometry(0.025, 5, 4).translate(0.11, -0.01, 0), 0xd98f8f));
  animalGeo.rabbit.head = mergeTinted(rhead);
}

const ANIMAL_INFO = {
  cow: { height: 1.55, headY: 1.05, headX: 0.78, speed: 1.25, body: 1.0 },
  sheep: { height: 1.05, headY: 0.82, headX: 0.5, speed: 1.5, body: 1.0 },
  chicken: { height: 0.55, headY: 0.5, headX: 0.2, speed: 1.9, body: 1.0 },
  deer: { height: 1.55, headY: 1.42, headX: 0.62, speed: 1.8, body: 1.0 },
  boar: { height: 1.1, headY: 0.86, headX: 0.56, speed: 1.35, body: 1.0 },
  rabbit: { height: 0.42, headY: 0.35, headX: 0.2, speed: 1.7, body: 1.0 },
};

function makeAnimal(kind, x, z, rnd, poly) {
  const info = ANIMAL_INFO[kind];
  const geo = animalGeo[kind];
  const g = new THREE.Group();
  const body = new THREE.Mesh(geo.body, animalMat);
  body.castShadow = true;
  body.receiveShadow = false;
  g.add(body);
  const headGroup = new THREE.Group();
  headGroup.position.set(info.headX, info.headY, 0);
  const head = new THREE.Mesh(geo.head, animalMat);
  headGroup.add(head);
  g.add(headGroup);
  const y = terrainHeight(x, z);
  g.position.set(x, y, z);
  const baseScale = { cow: 1.25, sheep: 1.0, chicken: 0.9, deer: 1.15, boar: 1.05, rabbit: 0.9 }[kind] || 1;
  const scale = baseScale * (0.9 + rnd() * 0.25);
  g.scale.setScalar(scale);
  g.visible = false;
  scene.add(g);
  const a = {
    kind,
    x,
    z,
    y,
    homeX: x,
    homeZ: z,
    poly,
    mesh: g,
    headGroup,
    body,
    facing: rnd() * TAU,
    targetX: x,
    targetZ: z,
    mode: 'idle',
    timer: 0.5 + rnd() * 3,
    lookTimer: 0,
    cooldown: 0,
    phase: rnd() * TAU,
    speed: info.speed * (0.8 + rnd() * 0.4),
    scale,
  };
  animals.push(a);
  return a;
}

function spawnVillageAnimals(vx, vz, kind, count, rnd, poly) {
  const kinds = kind === 'large' ? ['cow', 'sheep', 'chicken', 'chicken'] : kind === 'medium' ? ['sheep', 'chicken', 'cow'] : ['chicken', 'sheep'];
  for (let i = 0; i < count; i++) {
    const species = kinds[Math.floor(rnd() * kinds.length)];
    let ax = vx;
    let az = vz;
    let ok = false;
    for (let t = 0; t < 40; t++) {
      const ang = rnd() * TAU;
      const r = 4 + Math.sqrt(rnd()) * (kind === 'large' ? 26 : 15);
      ax = vx + Math.cos(ang) * r;
      az = vz + Math.sin(ang) * r;
      if (!pointInPoly(ax, az, poly)) continue;
      if (distToEdges(ax, az, poly) < 3) continue;
      ok = true;
      break;
    }
    if (!ok) continue;
    makeAnimal(species, ax, az, rnd, poly);
  }
}

/* Animais selvagens: cervos, javalis e coelhos vivem fora das vilas também */
function spawnWildAnimals(cfg, seed, count = 28) {
  const rnd = mulberry32(seed);
  const bounds = polyBounds(cfg.poly);
  const kinds = ['deer', 'boar', 'rabbit', 'deer', 'rabbit', 'boar'];
  let done = 0;
  let tries = 0;
  while (done < count && tries < 5000) {
    tries++;
    const x = bounds.minX + rnd() * (bounds.maxX - bounds.minX);
    const z = bounds.minZ + rnd() * (bounds.maxZ - bounds.minZ);
    if (!pointInPoly(x, z, cfg.poly)) continue;
    if (distToEdges(x, z, cfg.poly) < 5) continue;
    if (obstacleBlocked(x, z, terrainHeight(x, z))) continue;
    let nearVillage = false;
    for (const v of villageCenters) {
      if (Math.hypot(x - v.x, z - v.z) < v.radius + 12) {
        nearVillage = true;
        break;
      }
    }
    if (nearVillage) continue;
    makeAnimal(kinds[Math.floor(rnd() * kinds.length)], x, z, rnd, cfg.poly);
    done++;
  }
}

function updateAnimals(dt, t) {
  const px = state.pos.x;
  const pz = state.pos.z;
  for (const a of animals) {
    const d = Math.hypot(px - a.x, pz - a.z);
    a.mesh.visible = d < 160;
    if (!a.mesh.visible) continue;
    if (a.cooldown > 0) a.cooldown -= dt;

    /* Nota o jogador, olha para ele e depois ignora */
    if (a.lookTimer > 0) {
      a.lookTimer -= dt;
      const want = Math.atan2(px - a.x, pz - a.z);
      let diff = want - a.facing;
      diff = Math.atan2(Math.sin(diff), Math.cos(diff));
      a.facing += diff * Math.min(1, dt * 3.2);
      a.headGroup.rotation.y = THREE.MathUtils.clamp(diff, -0.7, 0.7);
      a.body.position.y = Math.sin(t * 1.6 + a.phase) * 0.012;
      if (a.lookTimer <= 0) {
        a.headGroup.rotation.y = 0;
        a.mode = 'walk';
        a.timer = 2;
        a.cooldown = 14 + Math.random() * 8;
      }
    } else if (d < 15 && a.cooldown <= 0) {
      a.lookTimer = 2.6 + Math.random() * 2.2;
      a.mode = 'look';
    } else if (a.mode === 'walk') {
      const dx = a.targetX - a.x;
      const dz = a.targetZ - a.z;
      const dist = Math.hypot(dx, dz);
      a.timer -= dt;
      if (dist < 0.4 || a.timer <= 0) {
        a.mode = 'idle';
        a.timer = 1.5 + Math.random() * 3.5;
      } else {
        const step = Math.min(dist, a.speed * dt);
        a.x += (dx / dist) * step;
        a.z += (dz / dist) * step;
        a.facing = Math.atan2(dx, dz);
        a.phase += dt * 6;
        a.body.position.y = Math.abs(Math.sin(a.phase)) * 0.03;
        a.body.rotation.z = Math.sin(a.phase) * 0.03;
      }
    } else {
      a.timer -= dt;
      a.body.position.y = Math.sin(t * 1.8 + a.phase) * 0.01;
      a.body.rotation.z = 0;
      if (a.kind === 'chicken') a.headGroup.rotation.x = Math.max(0, Math.sin(t * 2.2 + a.phase)) * 0.5;
      if (a.timer <= 0) {
        const ang = Math.random() * TAU;
        const r = 2 + Math.random() * 7;
        const tx = a.homeX + Math.cos(ang) * r;
        const tz = a.homeZ + Math.sin(ang) * r;
        if (pointInPoly(tx, tz, a.poly) && distToEdges(tx, tz, a.poly) > 2.5) {
          a.targetX = tx;
          a.targetZ = tz;
          a.mode = 'walk';
          a.timer = 9;
        } else {
          a.timer = 1.5;
        }
      }
    }
    a.y = terrainHeight(a.x, a.z);
    a.mesh.position.set(a.x, a.y, a.z);
    /* O modelo olha para +X: gira 90° para andar de frente, não de lado */
    a.mesh.rotation.y = a.facing - Math.PI / 2;
  }
}

await nextPaint();
bootStatus('Construindo vilas e capitais…');

/* ---------- Vilarejos: grande, médio e pequeno em cada reino ---------- */
const VILLAGE_KINDS = [
  { kind: 'large', label: 'Grande Vilarejo', houses: 18, radius: 27, npcs: 14, structures: 30, animals: 9 },
  { kind: 'medium', label: 'Médio Vilarejo', houses: 10, radius: 16, npcs: 8, structures: 8, animals: 6 },
  { kind: 'small', label: 'Pequeno Vilarejo', houses: 5, radius: 10, npcs: 4, structures: 4, animals: 3 },
];
const villageCenters = [];

/* ---------- Capital: castelo, muralha e cavaleiros ---------- */
const boxGeo = (w, h, d) => new THREE.BoxGeometry(w, h, d);

function makeCastle(x, z, rnd) {
  const y = terrainHeight(x, z);
  const half = 7.4;
  const wallH = 3.8;
  const gate = 2.6;

  /* Pátio de pedra */
  pushGeo('houseStone', new THREE.CylinderGeometry(half + 1.1, half + 1.1, 0.28, 28), x, y + 0.14, z);

  /* Muralha: norte, leste e oeste fechados; sul com portão no meio */
  pushGeo('houseStone', boxGeo(half * 2, wallH, 0.8), x, y + wallH / 2, z - half);
  pushGeo('houseStone', boxGeo(0.8, wallH, half * 2), x - half, y + wallH / 2, z);
  pushGeo('houseStone', boxGeo(0.8, wallH, half * 2), x + half, y + wallH / 2, z);
  const sideLen = half - gate / 2;
  pushGeo('houseStone', boxGeo(sideLen, wallH, 0.8), x - (gate / 2 + sideLen / 2), y + wallH / 2, z + half);
  pushGeo('houseStone', boxGeo(sideLen, wallH, 0.8), x + (gate / 2 + sideLen / 2), y + wallH / 2, z + half);

  /* Ameias no alto dos muros */
  for (let i = -6; i <= 6; i++) {
    const px = x + i * 1.12;
    const pz = z + i * 1.12;
    pushGeo('houseStone', boxGeo(0.58, 0.6, 0.92), px, y + wallH + 0.3, z - half);
    if (Math.abs(px - x) > gate / 2) pushGeo('houseStone', boxGeo(0.58, 0.6, 0.92), px, y + wallH + 0.3, z + half);
    pushGeo('houseStone', boxGeo(0.92, 0.6, 0.58), x - half, y + wallH + 0.3, pz);
    pushGeo('houseStone', boxGeo(0.92, 0.6, 0.58), x + half, y + wallH + 0.3, pz);
  }

  /* Muros como obstáculos: o portão fica livre */
  for (let i = -6; i <= 6; i += 1) {
    const px = x + i * 1.12;
    const pz = z + i * 1.12;
    obstacles.push({ x: px, z: z - half, r: 0.72 });
    obstacles.push({ x: x - half, z: pz, r: 0.72 });
    obstacles.push({ x: x + half, z: pz, r: 0.72 });
    if (Math.abs(px - x) > gate / 2) obstacles.push({ x: px, z: z + half, r: 0.72 });
  }

  /* Quatro torres com telhado, janela e ponteiro dourado */
  for (const sx of [-1, 1]) {
    for (const sz of [-1, 1]) {
      const tx = x + sx * half;
      const tz = z + sz * half;
      pushGeo('houseStone', new THREE.CylinderGeometry(1.5, 1.75, wallH + 3, 10), tx, y + (wallH + 3) / 2, tz);
      pushGeo('roofSlate', new THREE.ConeGeometry(2.05, 2.3, 10), tx, y + wallH + 4.15, tz);
      pushGeo('window', boxGeo(0.14, 0.72, 0.44), tx + sx * 1.32, y + wallH + 1.5, tz);
      pushGeo('gold', new THREE.ConeGeometry(0.1, 0.7, 5), tx, y + wallH + 5.6, tz);
      obstacles.push({ x: tx, z: tz, r: 1.7 });
    }
  }

  /* Torre central (keep) */
  pushGeo('houseStone', boxGeo(5.2, 8.4, 5.2), x, y + 4.2, z);
  pushGeo('houseStone', boxGeo(5.9, 0.5, 5.9), x, y + 8.5, z);
  for (let i = 0; i < 3; i++) {
    pushGeo('window', boxGeo(0.5, 0.9, 0.14), x - 1.4 + i * 1.4, y + 5.6, z - 2.66);
  }
  pushGeo('roofSlate', new THREE.ConeGeometry(4.3, 3.5, 4), x, y + 10.5, z, 1, 1, Math.PI / 4);
  pushGeo('iron', new THREE.CylinderGeometry(0.05, 0.05, 3.2, 5), x, y + 13.5, z);
  pushGeo('clothRed', new THREE.PlaneGeometry(1.7, 1.05), x + 0.86, y + 14.3, z);
  pushGeo('door', boxGeo(1.7, 2.5, 0.2), x, y + 1.25, z + 2.66);
  obstacles.push({ x, z, r: 3.1 });

  /* Entrada do castelo */
  pushGeo('houseStone', boxGeo(gate + 1.6, 0.3, 2.0), x, y + 0.15, z + half + 0.7);
  pushGeo('timber', boxGeo(0.28, 3.0, 0.3), x - gate / 2, y + 1.5, z + half + 0.55);
  pushGeo('timber', boxGeo(0.28, 3.0, 0.3), x + gate / 2, y + 1.5, z + half + 0.55);
  pushGeo('timber', boxGeo(gate + 0.6, 0.3, 0.34), x, y + 3.0, z + half + 0.55);
  lampPost(x - gate / 2 - 0.9, z + half + 1.3, rnd);
  lampPost(x + gate / 2 + 0.9, z + half + 1.3, rnd);

  /* Bandeiras nas esquinas */
  for (const sx of [-1, 1]) {
    pushGeo('iron', new THREE.CylinderGeometry(0.04, 0.04, 2.4, 5), x + sx * 1.9, y + 9.6, z - 2.1);
    pushGeo('clothBlue', new THREE.PlaneGeometry(1.0, 0.65), x + sx * 1.9 + 0.5, y + 10.3, z - 2.1);
  }
}

/* Cavaleiro montado: patrulha a praça da capital */
const horseCoatMat = mat(0x5a3b26, { roughness: 0.9 });
const horseManeMat = mat(0x2d1f15, { roughness: 0.95 });
const knightArmorMat = mat(0x9aa3b5, { roughness: 0.45, metalness: 0.35 });
const knightCapeMat = mat(0xa6403a, { roughness: 0.8, map: texCloth });

function makeKnight(x, z, rnd, cx, cz, orbit, color) {
  const g = new THREE.Group();
  const horse = new THREE.Group();
  g.add(horse);

  const body = new THREE.Mesh(new THREE.SphereGeometry(0.52, 12, 9), horseCoatMat);
  body.scale.set(1.55, 0.95, 0.82);
  body.position.y = 1.18;
  body.castShadow = true;
  horse.add(body);

  const neck = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.26, 0.85, 7), horseCoatMat);
  neck.position.set(0.72, 1.6, 0);
  neck.rotation.z = -0.42;
  horse.add(neck);

  const head = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.32, 0.28), horseCoatMat);
  head.position.set(1.02, 1.95, 0);
  horse.add(head);
  const mane = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.7, 0.12), horseManeMat);
  mane.position.set(0.55, 1.72, 0);
  horse.add(mane);

  for (const sx of [-0.5, 0.5]) {
    for (const sz of [-0.24, 0.24]) {
      const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.075, 0.06, 0.95, 6), horseCoatMat);
      leg.position.set(sx, 0.48, sz);
      leg.castShadow = true;
      horse.add(leg);
    }
  }
  const tail = new THREE.Mesh(new THREE.ConeGeometry(0.11, 0.8, 6), horseManeMat);
  tail.position.set(-0.82, 1.2, 0);
  tail.rotation.z = Math.PI / 2.3;
  horse.add(tail);

  /* Cavaleiro com elmo, capa e lança */
  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(0.19, 0.34, 5, 8), knightArmorMat);
  torso.position.set(0, 1.95, 0);
  torso.castShadow = true;
  g.add(torso);
  const cape = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.85, 0.1), knightCapeMat);
  cape.position.set(-0.2, 1.72, 0);
  cape.rotation.z = 0.16;
  g.add(cape);
  const rhead = new THREE.Mesh(new THREE.SphereGeometry(0.16, 10, 8), knightArmorMat);
  rhead.position.set(0, 2.3, 0);
  g.add(rhead);
  const plume = new THREE.Mesh(new THREE.ConeGeometry(0.06, 0.34, 5), knightCapeMat);
  plume.position.set(0, 2.55, 0);
  g.add(plume);
  const lance = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.034, 2.6, 5), npcToolMat || knightArmorMat);
  lance.position.set(0.5, 2.1, 0.18);
  lance.rotation.z = -0.24;
  g.add(lance);
  const shield = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.42, 0.34), knightCapeMat);
  shield.position.set(-0.28, 1.95, 0.24);
  g.add(shield);

  g.position.set(x, terrainHeight(x, z), z);
  g.scale.setScalar(0.95 + rnd() * 0.1);
  scene.add(g);
  knights.push({
    mesh: g,
    cx,
    cz,
    orbit,
    angle: rnd() * TAU,
    speed: 0.16 + rnd() * 0.08,
    phase: rnd() * TAU,
    color,
  });
}

function updateKnights(dt, t) {
  for (const k of knights) {
    k.angle += k.speed * dt;
    const x = k.cx + Math.cos(k.angle) * k.orbit;
    const z = k.cz + Math.sin(k.angle) * k.orbit;
    k.mesh.position.set(x, terrainHeight(x, z), z);
    k.mesh.rotation.y = -k.angle + Math.PI / 2;
    k.mesh.position.y += Math.abs(Math.sin(t * 2.4 + k.phase)) * 0.06;
    k.mesh.visible = Math.hypot(state.pos.x - x, state.pos.z - z) < 150;
  }
}

function villageSpot(cfg, i, rnd, radius) {
  const bounds = polyBounds(cfg.poly);
  let bestX = 0;
  let bestZ = 0;
  let best = -Infinity;
  for (let t = 0; t < 160; t++) {
    const x = bounds.minX + rnd() * (bounds.maxX - bounds.minX);
    const z = bounds.minZ + rnd() * (bounds.maxZ - bounds.minZ);
    if (!pointInPoly(x, z, cfg.poly)) continue;
    const edge = distToEdges(x, z, cfg.poly);
    if (edge < radius * 0.6 + 4) continue;
    if (Math.hypot(x - kingdoms[i].x, z - kingdoms[i].z) < radius * 0.5 + 8) continue;
    if (Math.hypot(x - guardians[i].x, z - guardians[i].z) < radius * 0.5 + 6) continue;
    let score = Math.min(edge, 30);
    let tooClose = false;
    for (const v of villageCenters) {
      const d = Math.hypot(x - v.x, z - v.z);
      if (d < (radius + v.radius) * 0.9) {
        tooClose = true;
        break;
      }
      score += Math.min(d, 60) * 0.35;
    }
    if (tooClose) continue;
    if (score > best) {
      best = score;
      bestX = x;
      bestZ = z;
    }
    if (best > 45) break;
  }
  return [bestX, bestZ];
}

REGIONS.forEach((cfg, i) => {
  const rnd = mulberry32(5000 + i * 97);
  VILLAGE_KINDS.forEach((vk, vIndex) => {
    const [vx, vz] = villageSpot(cfg, i, rnd, vk.radius);
    if (!vx && !vz) return;
    villageCenters.push({ x: vx, z: vz, radius: vk.radius, kind: vk.kind, region: cfg.name });
    const isCapital = vk.kind === 'large';

    /* Ruas internas: um anel em volta da praça e quatro ruas em cruz */
    const streetR = isCapital ? 10.6 : 6.4;
    const ringPts = [];
    for (let a = 0; a <= 30; a++) {
      const ang = (a / 30) * TAU;
      ringPts.push([vx + Math.cos(ang) * streetR, vz + Math.sin(ang) * streetR]);
    }
    villageStreetList.push(ringPts);
    for (let k = 0; k < 4; k++) {
      const ang = (k / 4) * TAU + Math.PI / 4;
      const pts = [];
      for (let s = 0; s <= 8; s++) {
        const r = streetR + ((vk.radius * 1.02 - streetR) * s) / 8;
        pts.push([vx + Math.cos(ang) * r, vz + Math.sin(ang) * r]);
      }
      villageStreetList.push(pts);
    }

    /* A vila grande é a capital: castelo no centro e cavaleiros na praça */
    if (isCapital) {
      makeCastle(vx, vz, rnd);
      for (let k = 0; k < 4; k++) makeKnight(vx, vz, rnd, vx, vz, 12.4 + k * 1.1, cfg.color);
    }

    /* Casas em anéis: as fachadas ficam alinhadas e as ruas passam entre elas */
    const houseSpots = [];
    const ringPlan = [
      { r: vk.radius * 0.56, share: 0.4 },
      { r: vk.radius * 0.77, share: 0.34 },
      { r: vk.radius * 0.97, share: 0.26 },
    ];
    let housesBuilt = 0;
    for (let ring = 0; ring < ringPlan.length && housesBuilt < vk.houses; ring++) {
      const plan = ringPlan[ring];
      const want = Math.min(vk.houses - housesBuilt, Math.max(3, Math.round(vk.houses * plan.share)));
      for (let h = 0; h < want && housesBuilt < vk.houses; h++) {
        for (let attempt = 0; attempt < 6; attempt++) {
          const ang = (h / want) * TAU + ring * 0.42 + (rnd() - 0.5) * 0.12;
          const r = plan.r + (rnd() - 0.5) * vk.radius * 0.07;
          const hx = vx + Math.cos(ang) * r;
          const hz = vz + Math.sin(ang) * r;
          if (!pointInPoly(hx, hz, cfg.poly)) continue;
          if (distToEdges(hx, hz, cfg.poly) < 6) continue;
          if (Math.hypot(hx - kingdoms[i].x, hz - kingdoms[i].z) < 12) continue;
          if (Math.hypot(hx - guardians[i].x, hz - guardians[i].z) < 10) continue;
          if (Math.hypot(hx - vx, hz - vz) < (isCapital ? 11.2 : 5.4)) continue;
          if (houseSpots.some(([px, pz]) => Math.hypot(hx - px, hz - pz) < 6.2)) continue;
          houseSpots.push([hx, hz]);
          const face = Math.atan2(vx - hx, vz - hz);
          const hsize = vk.kind === 'large' ? (rnd() < 0.25 ? 'large' : rnd() < 0.6 ? 'medium' : 'small') : vk.kind === 'medium' ? (rnd() < 0.3 ? 'medium' : 'small') : 'small';
          makeHouse(hx, hz, face, rnd, cfg.name, hsize);
          housesBuilt++;
          break;
        }
      }
    }

    /* Moradores */
    for (let n = 0; n < vk.npcs; n++) {
      let nx = vx;
      let nz = vz;
      let okSpot = false;
      for (let triesNpc = 0; triesNpc < 90; triesNpc++) {
        const ang = rnd() * TAU;
        const r = 3.5 + Math.sqrt(rnd()) * vk.radius * 0.85;
        nx = vx + Math.cos(ang) * r;
        nz = vz + Math.sin(ang) * r;
        if (!pointInPoly(nx, nz, cfg.poly)) continue;
        if (distToEdges(nx, nz, cfg.poly) < 3.5) continue;
        if (Math.hypot(nx - kingdoms[i].x, nz - kingdoms[i].z) < 5) continue;
        if (Math.hypot(nx - guardians[i].x, nz - guardians[i].z) < 4) continue;
        if (houseSpots.some(([px, pz]) => Math.hypot(nx - px, nz - pz) < 4.8)) continue;
        okSpot = true;
        break;
      }
      if (!okSpot) continue;
      const dataIdx = (i * 5 + n + vIndex * 3) % NPC_DATA.length;
      const npcData = { ...NPC_DATA[dataIdx], merchant: (isCapital || vk.kind === 'medium') && n === 0 };
      makeNPC(nx, nz, npcData, rnd, vx, vz, cfg.poly);
    }

    /* Estruturas da vila: cercas, caixotes, lampiões, bancos e carroça */
    for (let f = 0; f < vk.structures; f++) {
      const ang = (f / vk.structures) * TAU + rnd() * 0.35;
      const r = 7.5 + Math.sqrt(rnd()) * vk.radius * 0.8;
      const fx = vx + Math.cos(ang) * r;
      const fz = vz + Math.sin(ang) * r;
      if (!pointInPoly(fx, fz, cfg.poly)) continue;
      if (distToEdges(fx, fz, cfg.poly) < 3) continue;
      if (houseSpots.some(([px, pz]) => Math.hypot(fx - px, fz - pz) < 4)) continue;
      const kind = rnd();
      if (kind < 0.34) {
        fencePiece(fx, fz, ang + Math.PI / 2, rnd() < 0.5 ? 'ok' : 'broken', rnd);
      } else if (kind < 0.55) {
        pushGeo('crate', new THREE.BoxGeometry(0.6, 0.6, 0.6), fx, terrainHeight(fx, fz) + 0.3, fz, 1, 1, rnd() * TAU);
        pushGeo('barrel', new THREE.CylinderGeometry(0.28, 0.28, 0.65, 8), fx + 0.7, terrainHeight(fx, fz) + 0.32, fz + 0.3, 1, 1, rnd() * TAU);
      } else if (kind < 0.8) {
        lampPost(fx, fz, rnd);
      } else if (kind < 0.9) {
        pushGeo('basket', new THREE.CylinderGeometry(0.3, 0.24, 0.38, 8), fx, terrainHeight(fx, fz) + 0.19, fz, 1, 1, rnd() * TAU);
      } else {
        /* Carroça ou banco de madeira */
        const fy = terrainHeight(fx, fz);
        if (rnd() < 0.5) {
          pushGeo('timber', new THREE.BoxGeometry(1.9, 0.18, 0.95), fx, fy + 0.55, fz, 1, 1, ang);
          pushGeo('timber', new THREE.CylinderGeometry(0.42, 0.42, 0.1, 10), fx - 0.8, fy + 0.42, fz + 0.6, 1, 1, 0, 0, Math.PI / 2);
          pushGeo('timber', new THREE.CylinderGeometry(0.42, 0.42, 0.1, 10), fx - 0.8, fy + 0.42, fz - 0.6, 1, 1, 0, 0, Math.PI / 2);
          obstacles.push({ x: fx, z: fz, r: 1.0 });
        } else {
          pushGeo('timber', new THREE.BoxGeometry(1.4, 0.12, 0.4), fx, fy + 0.45, fz, 1, 1, ang);
          pushGeo('timber', new THREE.BoxGeometry(0.12, 0.45, 0.36), fx - 0.55, fy + 0.22, fz, 1, 1, ang);
          pushGeo('timber', new THREE.BoxGeometry(0.12, 0.45, 0.36), fx + 0.55, fy + 0.22, fz, 1, 1, ang);
        }
      }
    }

    /* Poço central nas vilas médias (a capital tem o castelo no centro) */
    if (vk.kind === 'medium') {
      const wellY = terrainHeight(vx, vz);
      pushGeo('houseStone', new THREE.CylinderGeometry(1.1, 1.2, 0.6, 12), vx, wellY + 0.3, vz, 1, 1, 0);
      pushGeo('water', new THREE.CircleGeometry(0.85, 20), vx, wellY + 0.62, vz, 1, 1, 0, -Math.PI / 2);
      pushGeo('timber', new THREE.BoxGeometry(0.16, 2.1, 0.16), vx - 1.1, wellY + 1.4, vz, 1, 1, 0);
      pushGeo('timber', new THREE.BoxGeometry(0.16, 2.1, 0.16), vx + 1.1, wellY + 1.4, vz, 1, 1, 0);
      pushGeo('roofRed', new THREE.ConeGeometry(1.55, 0.55, 4), vx, wellY + 2.65, vz, 1, 1, Math.PI / 4);
      pushGeo('stick', new THREE.CylinderGeometry(0.035, 0.035, 1.9, 5), vx, wellY + 2.25, vz, 1, 1, 0, 0, Math.PI / 2);
      pushGeo('basket', new THREE.CylinderGeometry(0.18, 0.14, 0.24, 7), vx, wellY + 1.55, vz, 1, 1, 0);
      obstacles.push({ x: vx, z: vz, r: 1.2 });
    }

    /* Cavaleiros também patrulham a entrada da capital */
    if (isCapital) {
      for (let k = 0; k < 2; k++) makeKnight(vx, vz, rnd, vx, vz, 20 + k * 1.5, cfg.color);
    }

    /* Animais da vila: galinhas, vacas e ovelhas */
    spawnVillageAnimals(vx, vz, vk.kind, vk.animals, rnd, cfg.poly);
  });

  /* Depois da última vila do reino, solta os animais selvagens no mapa */
  spawnWildAnimals(cfg, 800 + i * 41);
});

/* Pontos de teleporte próximos aos guardiões */
const teleportPoints = guardians.map((g, i) => {
  const ang = (i / guardians.length) * TAU;
  const off = 6;
  let tx = g.x + Math.cos(ang) * off;
  let tz = g.z + Math.sin(ang) * off;
  if (!walkable(tx, tz)) {
    tx = g.x;
    tz = g.z;
  }
  return { name: g.name, x: tx, z: tz, guardianIndex: i };
});

/* Ponto de partida em Tadeu, longe do guardião e do cristal */
const startRegion = kingdoms[3];
const startBounds = polyBounds(startRegion.poly);
let startX = startRegion.x;
let startZ = startRegion.z;
let startScore = -Infinity;
for (let x = startBounds.minX; x <= startBounds.maxX; x += 4) {
  for (let z = startBounds.minZ; z <= startBounds.maxZ; z += 4) {
    if (!pointInPoly(x, z, startRegion.poly)) continue;
    const d = distToEdges(x, z, startRegion.poly);
    if (d < 4) continue;
    if (Math.hypot(x - startRegion.x, z - startRegion.z) < 6) continue;
    const score =
      Math.min(Math.hypot(x - startRegion.guardian.x, z - startRegion.guardian.z), 40) + Math.min(d, 6);
    if (slopeAt(x, z, 1, 0, 0.9) > 0.8) continue;
    if (score > startScore) {
      startScore = score;
      startX = x;
      startZ = z;
    }
  }
}

/* ---------- Estradinhas de terra entre os reinos ---------- */

function makeRoute(a, b, wobble, seed) {
  const rnd = mulberry32(seed);
  const len = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
  const n = Math.max(6, Math.round(len / 6));
  const nx = -(b[1] - a[1]) / len;
  const nz = (b[0] - a[0]) / len;
  const phase = rnd() * TAU;
  const pts = [];
  for (let i = 0; i <= n; i++) {
    const t = i / n;
    const w = Math.sin(t * Math.PI) * wobble * Math.sin(t * 6.3 + phase);
    pts.push([a[0] + (b[0] - a[0]) * t + nx * w, a[1] + (b[1] - a[1]) * t + nz * w]);
  }
  return pts;
}

const pathVerts = [];
const pathCols = [];
const pathIdx = [];
let pvCount = 0;
const PATH_HALF = 2.1;

function addRibbon(pts) {
  for (let i = 0; i < pts.length; i++) {
    const [x, z] = pts[i];
    const [px, pz] = pts[Math.max(0, i - 1)];
    const [qx, qz] = pts[Math.min(pts.length - 1, i + 1)];
    let dx = qx - px;
    let dz = qz - pz;
    const l = Math.hypot(dx, dz) || 1;
    dx /= l;
    dz /= l;
    for (const s of [-1, 1]) {
      const vx = x - dz * PATH_HALF * s;
      const vz = z + dx * PATH_HALF * s;
      pathVerts.push(vx, terrainHeight(vx, vz) + 0.08, vz);
      const shade = 0.88 + Math.sin(i * 1.7) * 0.06;
      pathCols.push(shade, shade * 0.95, shade * 0.86);
    }
    if (i > 0) {
      const a = pvCount - 2;
      const b = pvCount - 1;
      const c = pvCount;
      const d = pvCount + 1;
      pathIdx.push(a, c, b, b, c, d);
    }
    pvCount += 2;
  }
}

function fencePiece(x, z, ang, kind, rnd) {
  const y = terrainHeight(x, z);
  const dirX = Math.sin(ang);
  const dirZ = Math.cos(ang);
  const len = 2.8;

  if (kind === 'fallen') {
    pushGeo('fence', new THREE.BoxGeometry(len, 0.16, 0.16), x, y + 0.14, z, 1, 1, ang, 0, 0.05);
    pushGeo('fence', new THREE.BoxGeometry(len * 0.9, 0.14, 0.14), x + dirX * 0.3, y + 0.3, z + dirZ * 0.3, 1, 1, ang + 0.25);
    return;
  }

  const p1x = x - dirX * (len / 2);
  const p1z = z - dirZ * (len / 2);
  const p2x = x + dirX * (len / 2);
  const p2z = z + dirZ * (len / 2);

  if (kind !== 'half') {
    pushGeo('fence', new THREE.BoxGeometry(0.16, kind === 'broken' ? 0.9 : 1.3, 0.16), p1x, y + (kind === 'broken' ? 0.45 : 0.65), p1z, 1, 1, ang, 0, kind === 'broken' ? 0.4 : 0.03);
    pushGeo('fence', new THREE.BoxGeometry(0.16, 1.3, 0.16), p2x, y + 0.65, p2z, 1, 1, ang, 0, -0.05);
    pushGeo('fence', new THREE.BoxGeometry(len, 0.12, 0.1), x, y + 0.9, z, 1, 1, ang);
  }
  if (kind === 'ok') pushGeo('fence', new THREE.BoxGeometry(len, 0.12, 0.1), x, y + 0.52, z, 1, 1, ang);
  if (kind === 'broken') {
    pushGeo('fence', new THREE.BoxGeometry(len * 0.45, 0.1, 0.1), x + dirX * 0.7, y + 0.5, z + dirZ * 0.7, 1, 1, ang + 0.35, 0, 0.12);
  }
  obstacles.push({ x, z, r: 0.7 });
}

function lampPost(x, z, rnd) {
  const y = terrainHeight(x, z);
  pushGeo('iron', new THREE.CylinderGeometry(0.09, 0.14, 3.2, 6), x, y + 1.6, z, 1, 1, rnd() * TAU);
  pushGeo('iron', new THREE.BoxGeometry(0.5, 0.12, 0.5), x, y + 3.24, z, 1, 1, 0);
  pushGeo('lampGlass', new THREE.BoxGeometry(0.34, 0.46, 0.34), x, y + 3.52, z, 1, 1, 0);
  pushGeo('iron', new THREE.ConeGeometry(0.3, 0.22, 4), x, y + 3.85, z, 1, 1, Math.PI / 4, 0, 0, 1);
  lamps.push({ x, z, y: y + 3.55 });
  obstacles.push({ x, z, r: 0.35 });
}

/* Serra no horizonte: uma só malha, sem neblina, para o olho ler distância */
let farRidge = null;
let farRidgeMat = null;
function buildFarRidge() {
  const parts = [];
  const R = 2300;
  for (let i = 0; i < 26; i++) {
    const a = (i / 26) * TAU + (i % 3) * 0.05;
    const h = 240 + ((i * 37) % 11) * 36;
    const w = 620 + ((i * 53) % 7) * 130;
    const g = new THREE.ConeGeometry(w, h, 4, 1);
    g.rotateY(a + 0.4);
    g.translate(Math.cos(a) * R, h * 0.5 - 40, Math.sin(a) * R);
    parts.push(g);
  }
  const merged = mergeGeometries(parts, false);
  parts.forEach((g) => g.dispose());
  if (!merged) return;
  farRidgeMat = new THREE.MeshBasicMaterial({ color: 0x3a4a6a, fog: false, side: THREE.DoubleSide });
  farRidge = new THREE.Mesh(merged, farRidgeMat);
  farRidge.frustumCulled = false;
  farRidge.renderOrder = -1;
  scene.add(farRidge);
}

/* Halo dos postes: um só objeto de pontos, barato e virado para a câmera */
let lampGlowMat = null;
function buildLampGlows() {
  if (!lamps.length) return;
  const pos = new Float32Array(lamps.length * 3);
  lamps.forEach((l, i) => {
    pos[i * 3] = l.x;
    pos[i * 3 + 1] = l.y;
    pos[i * 3 + 2] = l.z;
  });
  const geo = new THREE.BufferGeometry();
  geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  lampGlowMat = new THREE.PointsMaterial({
    map: glowTexSoft,
    color: 0xffc98a,
    size: 9.2,
    sizeAttenuation: true,
    transparent: true,
    opacity: 0.5,
    blending: THREE.AdditiveBlending,
    depthWrite: false,
    fog: false,
  });
  const pts = new THREE.Points(geo, lampGlowMat);
  pts.frustumCulled = false;
  pts.renderOrder = 3;
  scene.add(pts);
}

/* Luz real dos lampiões: cada poste acende o chão, o personagem e as paredes.
   A luz alcança LAMP_RANGE metros. Fora disso ela não chega em nada, então o
   resultado na tela é o mesmo de manter uma luz acesa em todos os postes do
   mapa, sem pagar por poste que está longe. */
const LAMP_RANGE = 34;
const LAMP_SLOTS = IS_TOUCH ? (IS_LOW_TIER ? 4 : 8) : 14;
const lampLights = [];
function buildLampLights() {
  if (!lamps.length) return;
  for (let i = 0; i < LAMP_SLOTS; i++) {
    const light = new THREE.PointLight(0xffb168, 0, LAMP_RANGE, 2);
    light.castShadow = false;
    scene.add(light);
    lampLights.push(light);
  }
}
function updateLampLights(nightAmount) {
  if (!lampLights.length) return;
  const cx = camera.position.x;
  const cz = camera.position.z;
  const near = [];
  for (const l of lamps) {
    const d = Math.hypot(l.x - cx, l.z - cz);
    if (d < LAMP_RANGE + 8) near.push({ l, d });
  }
  near.sort((a, b) => a.d - b.d);
  for (let i = 0; i < lampLights.length; i++) {
    const light = lampLights[i];
    const e = near[i];
    if (!e || nightAmount < 0.02) {
      light.intensity = 0;
      continue;
    }
    light.position.set(e.l.x, e.l.y - 0.25, e.l.z);
    /* some devagar perto do fim do alcance, para não piscar ao andar */
    const fade = THREE.MathUtils.clamp((LAMP_RANGE + 8 - e.d) / 10, 0, 1);
    light.intensity = (2.4 + nightAmount * 24) * fade;
  }
}

/* Portas: uma malha só para todas, com gonzo e abertura animada */
function writeDoor(d) {
  const a = d.ry + d.open * 1.9;
  doorDummy.position.set(d.x + 0.38 * Math.cos(a), d.y, d.z - 0.38 * Math.sin(a));
  doorDummy.rotation.set(0, a, 0);
  doorDummy.scale.set(1, 1, 1);
  doorDummy.updateMatrix();
  doorMesh.setMatrixAt(d.idx, doorDummy.matrix);
  doorMesh.instanceMatrix.needsUpdate = true;
}

function buildDoors() {
  if (!doorSpots.length) return;
  const geo = fillWhiteColor(new THREE.BoxGeometry(0.76, 1.52, 0.09));
  doorMesh = new THREE.InstancedMesh(geo, bucketMats.door, doorSpots.length);
  doorMesh.castShadow = true;
  doorMesh.receiveShadow = true;
  doorMesh.frustumCulled = false;
  doorSpots.forEach((d, i) => {
    d.idx = i;
    writeDoor(d);
  });
  scene.add(doorMesh);
}

function toggleDoor(d) {
  d.target = d.target > 0 ? 0 : 1;
  if (!doorTween.includes(d)) doorTween.push(d);
}

function updateDoors(dt) {
  if (!doorMesh) return;
  for (let i = doorTween.length - 1; i >= 0; i--) {
    const d = doorTween[i];
    d.open += (d.target - d.open) * Math.min(1, dt * 5);
    if (Math.abs(d.target - d.open) < 0.01) {
      d.open = d.target;
      doorTween.splice(i, 1);
    }
    writeDoor(d);
  }
}

function furnish(pts, seed) {
  const rnd = mulberry32(seed);
  for (let i = 2; i < pts.length - 2; i++) {
    const [x, z] = pts[i];
    const [px, pz] = pts[i - 1];
    const [qx, qz] = pts[i + 1];
    let dx = qx - px;
    let dz = qz - pz;
    const l = Math.hypot(dx, dz) || 1;
    dx /= l;
    dz /= l;
    const side = i % 2 === 0 ? 1 : -1;
    const off = 3 + rnd() * 0.9;
    const fx = x - dz * off * side;
    const fz = z + dx * off * side;
    if (distToEdges(fx, fz, CONTINENT) < 2) continue;
    const ang = Math.atan2(dx, dz);
    const roll = rnd();

    if (i % 4 === 0) {
      lampPost(fx, fz, rnd);
    } else if (roll < 0.4) {
      const r2 = rnd();
      const kind = r2 < 0.3 ? 'ok' : r2 < 0.54 ? 'broken' : r2 < 0.78 ? 'fallen' : 'half';
      fencePiece(fx, fz, ang, kind, rnd);
    } else if (roll < 0.58) {
      makeRockPile(fx, fz, 0.5 + rnd() * 0.5, rnd);
      obstacles.push({ x: fx, z: fz, r: 0.65 });
    } else if (roll < 0.72) {
      /* sacos perdidos */
      pushGeo('sack', new THREE.SphereGeometry(0.3, 6, 5), fx, terrainHeight(fx, fz) + 0.3, fz, 1, 0.9, rnd() * TAU);
      pushGeo('sack', new THREE.SphereGeometry(0.25, 6, 5), fx + 0.35, terrainHeight(fx, fz) + 0.25, fz + 0.2, 1, 0.9, rnd() * TAU);
    } else if (roll < 0.84) {
      pushGeo('crate', new THREE.BoxGeometry(0.5, 0.5, 0.5), fx, terrainHeight(fx, fz) + 0.25, fz, 1, 1, rnd() * TAU);
    } else {
      pushGeo('barrel', new THREE.CylinderGeometry(0.26, 0.26, 0.6, 8), fx, terrainHeight(fx, fz) + 0.3, fz, 1, 1, rnd() * TAU);
    }
  }
}

const routeList = [];
for (let i = 0; i < kingdoms.length; i++) {
  const a = kingdoms[i];
  const b = kingdoms[(i + 1) % kingdoms.length];
  routeList.push(makeRoute([a.x, a.z], [b.x, b.z], 12, 500 + i * 7));
}
for (const k of kingdoms) {
  routeList.push(makeRoute([k.x, k.z], [k.guardian.x, k.guardian.z], 4, 900 + k.index * 5));
}
routeList.forEach((pts, i) => {
  addRibbon(pts);
  furnish(pts, 1300 + i * 13);
});

/* Ruas internas das vilas e capitais */
for (const pts of villageStreetList) addRibbon(pts);

if (pathIdx.length) {
  const pathGeo = new THREE.BufferGeometry();
  pathGeo.setAttribute('position', new THREE.Float32BufferAttribute(pathVerts, 3));
  pathGeo.setAttribute('color', new THREE.Float32BufferAttribute(pathCols, 3));
  pathGeo.setIndex(pathIdx);
  pathGeo.computeVertexNormals();
  const pathMesh = new THREE.Mesh(
    pathGeo,
    new THREE.MeshStandardMaterial({
      color: 0xcfae86,
      map: texDirt,
      vertexColors: true,
      roughness: 1,
      metalness: 0,
      side: THREE.DoubleSide,
      polygonOffset: true,
      polygonOffsetFactor: -2,
      polygonOffsetUnits: -2,
    })
  );
  pathMesh.receiveShadow = true;
  scene.add(pathMesh);
}

/* Mato do continente: 15x mais, sem física e instanciado */
{
  const rnd = mulberry32(777);
  const gb = polyBounds(CONTINENT);
  let tries = 0;
  let placedClutter = 0;
  while (placedClutter < 54000 && tries < 400000) {
    tries++;
    const x = gb.minX + rnd() * (gb.maxX - gb.minX);
    const z = gb.minZ + rnd() * (gb.maxZ - gb.minZ);
    if (!pointInPoly(x, z, CONTINENT)) continue;
    if (distToEdges(x, z, CONTINENT) < 2) continue;
    const r = rnd();
    if (r < 0.94) {
      addGrass(x, z, 0.8 + rnd() * 0.5, rnd);
    } else if (r < 0.985) {
      makeBush(x, z, 0.6 + rnd() * 0.5, rnd);
    } else {
      pushGeo('clutter', new THREE.DodecahedronGeometry(0.25 + rnd() * 0.25, 0), x, terrainHeight(x, z) + 0.15, z, 1, 0.7, rnd() * TAU, 0, 0, 1);
    }
    placedClutter++;
  }
}

/* Grade das árvores: acha a mais próxima sem varrer o continente inteiro */
const treeGrid = new Map();
const TREE_CELL = 12;
function buildTreeGrid() {
  for (const n of treeNodes) {
    const k = `${Math.floor(n.x / TREE_CELL)}|${Math.floor(n.z / TREE_CELL)}`;
    const arr = treeGrid.get(k);
    if (arr) arr.push(n);
    else treeGrid.set(k, [n]);
  }
}
function nearestTree() {
  const cx = Math.floor(state.pos.x / TREE_CELL);
  const cz = Math.floor(state.pos.z / TREE_CELL);
  let best = null;
  let bestD = 3.0;
  for (let a = -1; a <= 1; a++) {
    for (let b = -1; b <= 1; b++) {
      const arr = treeGrid.get(`${cx + a}|${cz + b}`);
      if (!arr) continue;
      for (const n of arr) {
        if (n.cooldown > 0) continue;
        const d = Math.hypot(state.pos.x - n.x, state.pos.z - n.z);
        if (d < bestD) {
          bestD = d;
          best = n;
        }
      }
    }
  }
  return best;
}

/* Junta todos os enfeites em poucas malhas */
flushProps();
buildGrass();
initItemMeshes();
buildObstacleGrid();
buildTreeGrid();
/* discos dos postes removidos a pedido: só a luz real e a cabeça brilhante ficam */
buildLampLights();
buildFarRidge();
buildDoors();

await nextPaint();
bootStatus('Preparando o viajante…');

/* ---------- Jogador ---------- */
const player = new THREE.Group();
const rig = new THREE.Group();
player.add(rig);
scene.add(player);

const skinMat = mat(0xf2c9a0, { roughness: 0.7 });
const tunicMat = mat(0x3b82f6, { roughness: 0.7 });
const pantsMat = mat(0x2d3a56, { roughness: 0.8 });
const hairMat = mat(0x2b1d14, { roughness: 0.9 });
const scarfMat = mat(0xef4444, { roughness: 0.7 });

function addPart(parent, geo, material, x, y, z) {
  const m = new THREE.Mesh(geo, material);
  m.position.set(x, y, z);
  m.castShadow = true;
  parent.add(m);
  return m;
}

addPart(rig, new THREE.CapsuleGeometry(0.34, 0.6, 6, 14), tunicMat, 0, 1.05, 0);
addPart(rig, new THREE.SphereGeometry(0.27, 16, 14), skinMat, 0, 1.72, 0);
addPart(rig, new THREE.SphereGeometry(0.285, 16, 10, 0, TAU, 0, Math.PI * 0.55), hairMat, 0, 1.77, 0).rotation.x = -0.15;
addPart(rig, new THREE.TorusGeometry(0.3, 0.09, 8, 20), scarfMat, 0, 1.5, 0).rotation.x = Math.PI / 2;
addPart(rig, new THREE.ConeGeometry(0.12, 0.5, 6), scarfMat, 0.34, 1.22, 0).rotation.z = 0.5;

const legL = new THREE.Group();
const legR = new THREE.Group();
legL.position.set(0.17, 0.62, 0);
legR.position.set(-0.17, 0.62, 0);
addPart(legL, new THREE.BoxGeometry(0.2, 0.56, 0.22), pantsMat, 0, -0.28, 0);
addPart(legR, new THREE.BoxGeometry(0.2, 0.56, 0.22), pantsMat, 0, -0.28, 0);
rig.add(legL, legR);

const armL = new THREE.Group();
const armR = new THREE.Group();
armL.position.set(0.45, 1.4, 0);
armR.position.set(-0.45, 1.4, 0);
addPart(armL, new THREE.CapsuleGeometry(0.1, 0.38, 4, 8), tunicMat, 0, -0.26, 0);
addPart(armR, new THREE.CapsuleGeometry(0.1, 0.38, 4, 8), tunicMat, 0, -0.26, 0);
addPart(armL, new THREE.SphereGeometry(0.1, 8, 8), skinMat, 0, -0.52, 0);
addPart(armR, new THREE.SphereGeometry(0.1, 8, 8), skinMat, 0, -0.52, 0);
rig.add(armL, armR);

/* Machado na mão: aparece quando o jogador cria o machado */
const heldAxe = new THREE.Group();
heldAxe.position.set(0, -0.56, 0.06);
heldAxe.rotation.x = -0.35;
const axeHandle = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.045, 0.9, 6), mat(0x5a4028, { map: texWood }));
axeHandle.position.y = -0.28;
axeHandle.castShadow = true;
heldAxe.add(axeHandle);
const axeHead = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.2, 0.08), mat(0x9aa3b5, { metalness: 0.4, roughness: 0.5 }));
axeHead.position.set(0.13, -0.68, 0);
axeHead.rotation.z = 0.1;
heldAxe.add(axeHead);
heldAxe.visible = false;
armR.add(heldAxe);

function refreshTool() {
  heldAxe.visible = Boolean(crafted.machado);
}

/* ---------- Estado ---------- */
const state = {
  pos: new THREE.Vector3(startX, terrainHeight(startX, startZ), startZ),
  vy: 0,
  onGround: true,
  phase: 0,
  speed: 0,
  facing: Math.PI,
  thirdPerson: false,
  collected: 0,
  fragments: 0,
  spoken: 0,
  active: false,
  paused: false,
  finished: false,
};

function walkable(x, z) {
  return pointInPoly(x, z, CONTINENT) && distToEdges(x, z, CONTINENT) > 1.2;
}

/* ---------- Entrada ---------- */
const keys = new Set();
const joy = { active: false, id: null, x: 0, z: 0 };

function tryJump() {
  if (state.active && !state.paused && state.onGround) {
    state.vy = JUMP_V;
    state.onGround = false;
    playJump();
  }
}

window.addEventListener('keydown', (e) => {
  const k = e.key.toLowerCase();
  keys.add(k);
  if (k === ' ' || k.startsWith('arrow')) e.preventDefault();
  if (k === ' ') tryJump();
  if (k === 'i') toggleBag();
  if (k === 'v') toggleView();
  if (k === 'e') {
    if (!dialogEl.classList.contains('hidden')) closeDialog();
    else if (nearGuardian) openDialog(nearGuardian);
    else if (nearNPC) openNPCDialog(nearNPC);
    else if (nearTree) chopTree(nearTree);
    else if (nearDoor) toggleDoor(nearDoor);
  }
  if (k === 'c') toggleCraft();
});
window.addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase()));
window.addEventListener('blur', () => keys.clear());

/* Câmera */
let camYaw = 0;
let camPitch = 0;
let camDist = 15;
let camHeight = 7;
const camPos = new THREE.Vector3(0, 8, 16);
const camTarget = new THREE.Vector3();
let drag = null;

renderer.domElement.addEventListener('pointerdown', (e) => {
  drag = { id: e.pointerId, x: e.clientX, y: e.clientY };
  try {
    renderer.domElement.setPointerCapture(e.pointerId);
  } catch {
    /* toque simulado */
  }
});
renderer.domElement.addEventListener('pointermove', (e) => {
  if (!drag || e.pointerId !== drag.id) return;
  camYaw -= (e.clientX - drag.x) * (IS_TOUCH ? 0.0075 : 0.006);
  if (state.thirdPerson) camHeight = THREE.MathUtils.clamp(camHeight + (e.clientY - drag.y) * 0.02, 2.8, 13);
  else camPitch = THREE.MathUtils.clamp(camPitch - (e.clientY - drag.y) * 0.005, -1.15, 1.05);
  drag.x = e.clientX;
  drag.y = e.clientY;
});
const endDrag = (e) => {
  if (drag && e.pointerId === drag.id) drag = null;
};
renderer.domElement.addEventListener('pointerup', endDrag);
renderer.domElement.addEventListener('pointercancel', endDrag);
renderer.domElement.addEventListener(
  'wheel',
  (e) => {
    camDist = THREE.MathUtils.clamp(camDist + e.deltaY * 0.01, 8, 28);
  },
  { passive: true }
);

/* Joystick virtual */
const joyEl = document.getElementById('joystick');
const knobEl = document.getElementById('knob');

function setJoyFromEvent(e) {
  const rect = joyEl.getBoundingClientRect();
  let dx = e.clientX - (rect.left + rect.width / 2);
  let dy = e.clientY - (rect.top + rect.height / 2);
  const max = rect.width / 2 - 12;
  const len = Math.hypot(dx, dy);
  if (len > max) {
    dx = (dx / len) * max;
    dy = (dy / len) * max;
  }
  joy.x = dx / max;
  joy.z = dy / max;
  knobEl.style.transform = `translate(${dx}px, ${dy}px)`;
}

joyEl.addEventListener('pointerdown', (e) => {
  e.preventDefault();
  joy.active = true;
  joy.id = e.pointerId;
  try {
    joyEl.setPointerCapture(e.pointerId);
  } catch {
    /* toque simulado */
  }
  setJoyFromEvent(e);
});
joyEl.addEventListener('pointermove', (e) => {
  if (joy.active && e.pointerId === joy.id) setJoyFromEvent(e);
});
const releaseJoy = (e) => {
  if (!joy.active || e.pointerId !== joy.id) return;
  joy.active = false;
  joy.x = 0;
  joy.z = 0;
  knobEl.style.transform = 'translate(0px, 0px)';
};
joyEl.addEventListener('pointerup', releaseJoy);
joyEl.addEventListener('pointercancel', releaseJoy);

const jumpBtn = document.getElementById('jump');
jumpBtn.addEventListener('pointerdown', (e) => {
  e.preventDefault();
  tryJump();
});

/* ---------- HUD ---------- */
const listEl = document.getElementById('list');
const countEl = document.getElementById('count');
const countFragEl = document.getElementById('count2');
const countGuardEl = document.getElementById('count3');
const winEl = document.getElementById('win');
const winTextEl = document.getElementById('winText');
const promptEl = document.getElementById('prompt');
const talkBtn = document.getElementById('talk');
const arrowEl = document.getElementById('arrow');
const targetEl = document.getElementById('target');

kingdoms.forEach((k) => {
  const hex = `#${k.color.toString(16).padStart(6, '0')}`;
  const li = document.createElement('li');
  li.innerHTML =
    `<span class="dot" style="background:${hex};color:${hex}"></span>` +
    `<span class="rname">${k.name}</span>` +
    `<span class="frag">0/${k.fragTotal}</span>` +
    `<span class="check">✓</span>`;
  listEl.appendChild(li);
  k.hudItem = li;
  k.fragEl = li.querySelector('.frag');
});

function lockLandscape() {
  try {
    if (screen.orientation && typeof screen.orientation.lock === 'function') {
      screen.orientation.lock('landscape').catch(() => {});
    }
  } catch {
    /* navegador não permite travar */
  }
}

lockLandscape();

document.getElementById('againBtn').addEventListener('click', () => location.reload());

/* ---------- Inventário e artesanato ---------- */
const inv = { madeira: 0, pedra: 0, fibra: 0 };
const crafted = { botas: false, cajado: false, tocha: false, machado: false, picareta: false };
const wallet = { coins: 10 };

const RECIPES = [
  {
    id: 'botas',
    name: 'Botas de corredor',
    need: { fibra: 3, madeira: 2 },
    effect: 'Anda 30% mais rápido.',
  },
  {
    id: 'cajado',
    name: 'Cajado de pedra',
    need: { madeira: 2, pedra: 3 },
    effect: 'Alcança cristais e guardiões de mais longe.',
  },
  {
    id: 'tocha',
    name: 'Tocha',
    need: { madeira: 1, fibra: 2 },
    effect: 'Acende uma luz que anda com você.',
  },
  {
    id: 'machado',
    name: 'Machado de lenhador',
    need: { madeira: 3, pedra: 2 },
    effect: 'Cada árvore rende +2 madeira.',
  },
  {
    id: 'picareta',
    name: 'Picareta de pedra',
    need: { madeira: 2, pedra: 3 },
    effect: 'Cada pedra rende +1 pedra.',
  },
];

const bagEl = document.getElementById('bagPanel');
const craftEl = document.getElementById('craftPanel');
const shopEl = document.getElementById('shopPanel');
const invGridEl = document.getElementById('invGrid');
const recipeListEl = document.getElementById('recipeList');
const shopListEl = document.getElementById('shopList');
const shopTitleEl = document.getElementById('shopTitle');
const shopCoinsEl = document.getElementById('shopCoins');
const bagBtn = document.getElementById('bagBtn');
const craftBtn = document.getElementById('craftBtn');
const viewBtn = document.getElementById('viewBtn');
const coinCountEl = document.getElementById('coinCount');
const mapModeBtn = document.getElementById('mapModeBtn');
const shopBtn = document.getElementById('shopBtn');
const toastsEl = document.getElementById('toasts');
let shopNpc = null;
let mapMode = 'reinos';

const invSlots = {};
for (const [key, def] of Object.entries(RESOURCES)) {
  const slot = document.createElement('div');
  slot.className = 'slot';
  slot.innerHTML = `<span class="swatch" style="background:#${def.color.toString(16).padStart(6, '0')}"></span><span class="sname">${def.name}</span><span class="snum">0</span>`;
  invGridEl.appendChild(slot);
  invSlots[key] = slot.querySelector('.snum');
}

function canCraft(recipe) {
  return Object.entries(recipe.need).every(([k, n]) => inv[k] >= n);
}

function refreshBag() {
  for (const key of Object.keys(inv)) invSlots[key].textContent = String(inv[key]);
  if (coinCountEl) coinCountEl.textContent = String(wallet.coins);
  refreshQuests();
}

function refreshCraft() {
  recipeListEl.innerHTML = '';
  for (const r of RECIPES) {
    const row = document.createElement('div');
    row.className = 'recipe';
    const need = Object.entries(r.need)
      .map(([k, n]) => `${n} ${RESOURCES[k].name.toLowerCase()}`)
      .join(' + ');
    const done = crafted[r.id];
    row.innerHTML =
      `<div class="rinfo"><b>${r.name}</b><span>${need}</span><span class="reff">${r.effect}</span></div>` +
      `<button type="button" class="rbtn" ${done ? 'disabled' : ''}>${done ? 'Feito' : 'Criar'}</button>`;
    const btn = row.querySelector('.rbtn');
    btn.disabled = done || !canCraft(r);
    btn.addEventListener('click', () => craftItem(r.id));
    recipeListEl.appendChild(row);
  }
  refreshBuilds();
}

/* ---------- Conquistas ---------- */
const ACH = {
  firstCrystal: 'Primeiro cristal',
  allCrystals: 'Todos os 7 cristais',
  firstFrag: 'Primeiro fragmento',
  allFrags: 'Todos os 21 fragmentos',
  firstGuardian: 'Primeiro guardião',
  allGuardians: 'Todos os 7 guardiões',
  firstCraft: 'Primeiro item criado',
  allCrafts: 'Todos os itens criados',
  allRealms: 'Visitou os 7 reinos',
  builder: 'Primeira construção',
};
const achievements = {};

function unlock(id) {
  if (achievements[id]) return;
  achievements[id] = true;
  toast(`Conquista: ${ACH[id]}`);
  saveProgress();
}

/* ---------- Missões ---------- */
const questListEl = document.getElementById('questList');
const QUESTS = [
  { id: 'q1', text: 'Recolha 5 madeiras', reward: 8, done: () => inv.madeira >= 5 },
  { id: 'q2', text: 'Fale com o guardião de Guilherme', reward: 12, done: () => guardians[0] && guardians[0].spoken },
  { id: 'q3', text: 'Ache 3 fragmentos', reward: 10, done: () => state.fragments >= 3 },
  { id: 'q4', text: 'Crie uma tocha', reward: 10, done: () => crafted.tocha },
  { id: 'q5', text: 'Visite todos os 7 reinos', reward: 25, done: () => visitedRealms.size >= 7 },
  { id: 'q6', text: 'Corte 3 árvores', reward: 10, done: () => treesChopped >= 3 },
  { id: 'q7', text: 'Compre algo numa loja', reward: 8, done: () => shopBought > 0 },
];
const visitedRealms = new Set();
const questClaimed = {};
let treesChopped = 0;
let shopBought = 0;

function addCoins(n) {
  wallet.coins += n;
  if (coinCountEl) coinCountEl.textContent = String(wallet.coins);
}

function claimQuest(q) {
  if (!q || questClaimed[q.id] || !q.done()) return;
  questClaimed[q.id] = true;
  addCoins(q.reward);
  toast(`+${q.reward} moedas`);
  refreshBag();
  saveProgress();
}

function refreshQuests() {
  if (!questListEl) return;
  questListEl.innerHTML = '';
  for (const q of QUESTS) {
    const d = q.done();
    const claimed = questClaimed[q.id];
    const row = document.createElement('div');
    row.className = 'recipe';
    row.innerHTML =
      `<div class="rinfo"><b>${q.text}</b><span>Recompensa: ${q.reward} moedas</span></div>` +
      `<button type="button" class="rbtn" ${d && !claimed ? '' : 'disabled'}>${claimed ? 'Resgatado' : d ? 'Resgatar' : '...'}</button>`;
    const btn = row.querySelector('.rbtn');
    if (d && !claimed) btn.addEventListener('click', () => claimQuest(q));
    questListEl.appendChild(row);
    if (d && !achievements['q_' + q.id]) {
      achievements['q_' + q.id] = true;
    }
  }
}

/* ---------- Construção ---------- */
const buildListEl = document.getElementById('buildList');
const BUILDS = [
  { id: 'cerca', name: 'Cerca', need: { madeira: 2 }, place: (x, z, y) => {
    pushGeo('fence', new THREE.BoxGeometry(2.8, 0.16, 0.16), x, y + 0.14, z, 1, 1, 0);
    flushProps();
  } },
  { id: 'lamp', name: 'Lampião', need: { madeira: 1, pedra: 1 }, place: (x, z, y) => {
    lampPost(x, z, Math.random);
    flushProps();
  } },
  { id: 'pedra', name: 'Pedra', need: { pedra: 2 }, place: (x, z, y) => {
    makeRockPile(x, z, 0.8, Math.random);
    flushProps();
  } },
];
const placedBuilds = [];

function canBuild(b) {
  return Object.entries(b.need).every(([k, n]) => inv[k] >= n);
}

function refreshBuilds() {
  if (!buildListEl) return;
  buildListEl.innerHTML = '';
  for (const b of BUILDS) {
    const row = document.createElement('div');
    row.className = 'recipe';
    const need = Object.entries(b.need).map(([k, n]) => `${n} ${RESOURCES[k].name.toLowerCase()}`).join(' + ');
    row.innerHTML = `<div class="rinfo"><b>${b.name}</b><span>${need}</span></div><button type="button" class="rbtn" ${canBuild(b) ? '' : 'disabled'}>Colocar</button>`;
    const btn = row.querySelector('.rbtn');
    btn.disabled = !canBuild(b);
    btn.addEventListener('click', () => placeBuild(b.id));
    buildListEl.appendChild(row);
  }
}

function placeBuild(id) {
  const b = BUILDS.find((x) => x.id === id);
  if (!b || !canBuild(b)) return;
  for (const [k, n] of Object.entries(b.need)) inv[k] -= n;
  const fwd2 = new THREE.Vector3(-Math.sin(state.facing), 0, -Math.cos(state.facing));
  const x = state.pos.x + fwd2.x * 3;
  const z = state.pos.z + fwd2.z * 3;
  if (!walkable(x, z)) { toast('Lugar inválido'); return; }
  const y = terrainHeight(x, z);
  b.place(x, z, y);
  placedBuilds.push({ id, x, z });
  const ob = { x, z, r: 0.7 };
  obstacles.push(ob);
  indexObstacle(ob);
  unlock('builder');
  toast(`Colocado: ${b.name}`);
  refreshBag();
  refreshCraft();
  saveProgress();
}

function toast(text) {
  const el = document.createElement('div');
  el.className = 'toast';
  el.textContent = text;
  toastsEl.appendChild(el);
  setTimeout(() => el.classList.add('out'), 1400);
  setTimeout(() => el.remove(), 2000);
}

let torchLight = null;

function craftItem(id) {
  const r = RECIPES.find((x) => x.id === id);
  if (!r || crafted[id] || !canCraft(r)) return;
  for (const [k, n] of Object.entries(r.need)) inv[k] -= n;
  crafted[id] = true;
  const craftedCount = Object.values(crafted).filter(Boolean).length;
  if (craftedCount === 1) unlock('firstCraft');
  if (craftedCount === Object.keys(crafted).length) unlock('allCrafts');
  if (id === 'tocha') {
    /* Tocha: sem point light real, brilho visual apenas */
    torchLight = null;
  }
  toast(`Criado: ${r.name}`);
  refreshBag();
  refreshCraft();
  refreshTool();
  saveProgress();
}

function toggleBag(force) {
  const open = force === undefined ? bagEl.classList.contains('hidden') : force;
  bagEl.classList.toggle('hidden', !open);
  if (open) {
    toggleCraft(false);
    closeShop();
    state.paused = true;
    refreshBag();
  } else {
    state.paused = !dialogEl.classList.contains('hidden');
  }
}

function toggleCraft(force) {
  const open = force === undefined ? craftEl.classList.contains('hidden') : force;
  craftEl.classList.toggle('hidden', !open);
  if (open) {
    toggleBag(false);
    closeShop();
    state.paused = true;
    refreshCraft();
  } else {
    state.paused = !dialogEl.classList.contains('hidden');
  }
}

bagBtn.addEventListener('click', () => toggleBag());
craftBtn.addEventListener('click', () => toggleCraft());
document.getElementById('bagClose').addEventListener('click', () => toggleBag(false));
document.getElementById('craftClose').addEventListener('click', () => toggleCraft(false));
bagEl.addEventListener('pointerdown', (e) => {
  if (e.target === bagEl) toggleBag(false);
});
craftEl.addEventListener('pointerdown', (e) => {
  if (e.target === craftEl) toggleCraft(false);
});

document.getElementById('bagBtn').addEventListener('pointerdown', (e) => e.stopPropagation());

/* ---------- Loja ---------- */
const SHOP_ITEMS = [
  { id: 'madeira', name: 'Madeira', price: 3, amount: 3 },
  { id: 'pedra', name: 'Pedra', price: 3, amount: 3 },
  { id: 'fibra', name: 'Fibra', price: 2, amount: 3 },
  { id: 'tocha', name: 'Tocha pronta', price: 9, amount: 1 },
];

function refreshShop() {
  if (!shopListEl) return;
  shopCoinsEl.textContent = `${wallet.coins} moedas`;
  shopListEl.innerHTML = '';
  for (const s of SHOP_ITEMS) {
    const row = document.createElement('div');
    row.className = 'recipe';
    const already = s.id === 'tocha' && crafted.tocha;
    row.innerHTML =
      `<div class="rinfo"><b>${s.name}</b><span>${s.amount} unidade${s.amount > 1 ? 's' : ''}</span><span class="reff">${s.price} moedas</span></div>` +
      `<button type="button" class="rbtn" ${already ? 'disabled' : ''}>${already ? 'Já tem' : 'Comprar'}</button>`;
    const btn = row.querySelector('.rbtn');
    btn.disabled = already || wallet.coins < s.price;
    btn.addEventListener('click', () => buyItem(s));
    shopListEl.appendChild(row);
  }
}

function buyItem(s) {
  if (wallet.coins < s.price || (s.id === 'tocha' && crafted.tocha)) return;
  wallet.coins -= s.price;
  if (s.id === 'tocha') crafted.tocha = true;
  else inv[s.id] += s.amount;
  shopBought++;
  addCoins(0);
  toast(`Comprou: ${s.name}`);
  refreshShop();
  refreshBag();
  refreshCraft();
  saveProgress();
}

function openShop(npc) {
  shopNpc = npc || null;
  shopTitleEl.textContent = npc ? `Loja de ${npc.name}` : 'Loja';
  shopEl.classList.remove('hidden');
  state.paused = true;
  refreshShop();
}

function closeShop() {
  if (!shopEl) return;
  shopEl.classList.add('hidden');
  shopNpc = null;
  state.paused = !dialogEl.classList.contains('hidden');
}

shopBtn.addEventListener('click', () => openShop(shopNpc));
shopEl.addEventListener('pointerdown', (e) => {
  if (e.target === shopEl) closeShop();
});
document.getElementById('shopClose').addEventListener('click', closeShop);

function toggleView() {
  state.thirdPerson = !state.thirdPerson;
  camPitch = 0;
  refreshViewBtn();
}

function refreshViewBtn() {
  viewBtn.textContent = state.thirdPerson ? '3ª pessoa' : '1ª pessoa';
  rig.visible = state.thirdPerson;
}

viewBtn.addEventListener('click', toggleView);
refreshViewBtn();
refreshTool();
refreshQuests();
refreshCraft();
refreshBag();

document.getElementById('photoBtn').addEventListener('click', async () => {
  try {
    const url = renderer.domElement.toDataURL('image/png');
    const a = document.createElement('a');
    a.href = url;
    a.download = `sete-reinos-${Date.now()}.png`;
    a.click();
    toast('Foto salva');
  } catch {
    toast('Não foi possível salvar a foto');
  }
});

const collectRadius = () => 1.9 + (crafted.cajado ? 0.9 : 0);
const treeCooldowns = new Set();

/* Cortar árvore: madeira na hora, com descanso para a árvore não virar torneira */
function chopTree(node) {
  if (!node || node.cooldown > 0) return;
  const amount = 2 + (crafted.machado ? 2 : 0);
  inv.madeira += amount;
  treesChopped++;
  node.cooldown = 45;
  treeCooldowns.add(node);
  spawnBurst(node.x, node.z, 0xb0793c, terrainHeight(node.x, node.z) + 1.3);
  playTone(300, 0.12, 0.08, 'square');
  toast(`+${amount} Madeira`);
  refreshBag();
  saveProgress();
}

/* ---------- Guardiões: conversa ---------- */
const dialogEl = document.getElementById('dialog');
const dialogNameEl = document.getElementById('dialogName');
const dialogLogEl = document.getElementById('dialogLog');
const dialogChoicesEl = document.getElementById('dialogChoices');
const dialogCloseBtn = document.getElementById('dialogClose');
let nearGuardian = null;
let nearNPC = null;
let dialogNPC = null;
let dialogDepth = 0;
/* O toque que abre a caixa de diálogo não pode fechá-la no mesmo instante */
let dialogOpenedAt = 0;

function dialogMsg(kind, text) {
  const el = document.createElement('div');
  el.className = `dlg-msg ${kind}`;
  el.textContent = text;
  dialogLogEl.appendChild(el);
  dialogLogEl.scrollTop = dialogLogEl.scrollHeight;
}

function renderDialogChoices(branches) {
  dialogChoicesEl.innerHTML = '';
  for (const node of branches) {
    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'choiceBtn';
    btn.textContent = node.q;
    btn.addEventListener('click', () => chooseDialog(node));
    dialogChoicesEl.appendChild(btn);
  }
}

function chooseDialog(node) {
  dialogMsg('player', node.q);
  dialogMsg('npc', `${dialogNPC ? dialogNPC.name + ': ' : ''}${node.a}`);
  dialogDepth++;
  /* Fala inicial, réplica e, no máximo, tréplica */
  if (dialogDepth >= 3 || !node.follow || !node.follow.length) {
    dialogChoicesEl.innerHTML = '';
    dialogCloseBtn.classList.remove('hidden');
    dialogCloseBtn.textContent = 'Encerrar conversa';
  } else {
    renderDialogChoices(node.follow);
  }
}

function openDialog(g) {
  if (!g) return;
  state.paused = true;
  dialogNPC = null;
  dialogDepth = 0;
  dialogNameEl.textContent = `${g.name} · ${g.title}`;
  dialogLogEl.innerHTML = '';
  dialogChoicesEl.innerHTML = '';
  shopBtn.classList.add('hidden');
  dialogMsg('npc', g.story);
  dialogCloseBtn.classList.remove('hidden');
  dialogCloseBtn.textContent = 'Continuar';
  dialogOpenedAt = performance.now();
  dialogEl.classList.remove('hidden');
  if (!g.spoken) {
    g.spoken = true;
    state.spoken++;
    addCoins(3);
    countGuardEl.textContent = String(state.spoken);
    if (state.spoken === 1) unlock('firstGuardian');
    if (state.spoken === guardians.length) unlock('allGuardians');
    saveProgress();
    g.mesh.userData.orbMat.emissiveIntensity = 0.35;
    g.mesh.userData.orbMat.color.setHex(0xb9c2d8);
    checkWin();
  }
}

function closeDialog() {
  dialogEl.classList.add('hidden');
  shopBtn.classList.add('hidden');
  closeShop();
  if (dialogNPC) dialogNPC.talking = false;
  dialogNPC = null;
  dialogDepth = 0;
  dialogChoicesEl.innerHTML = '';
  dialogLogEl.innerHTML = '';
  dialogCloseBtn.classList.remove('hidden');
  dialogCloseBtn.textContent = 'Continuar';
  state.paused = false;
}

dialogCloseBtn.addEventListener('click', closeDialog);
dialogEl.addEventListener('pointerdown', (e) => {
  if (e.target === dialogEl && performance.now() - dialogOpenedAt > 400) closeDialog();
});

function openNPCDialog(n) {
  if (!n) return;
  state.paused = true;
  dialogNPC = n;
  n.talked = true;
  n.talking = true;
  dialogDepth = 0;
  dialogNameEl.textContent = `${n.name} · ${n.role}`;
  dialogLogEl.innerHTML = '';
  dialogChoicesEl.innerHTML = '';
  dialogCloseBtn.classList.add('hidden');
  shopBtn.classList.toggle('hidden', !n.merchant);
  dialogMsg('npc', `Olá, viajante. Sou ${n.name}, ${n.role} deste reino. O que você quer saber?`);
  const region = REGIONS.find((r) => pointInPoly(n.x, n.z, r.poly)) || REGIONS[0];
  const convo = REGION_DIALOGUES[region.name] || REGION_DIALOGUES.Tadeu;
  const branches = convo.branches.concat([
    {
      q: `Como é ser ${n.role}?`,
      a: `${n.name} pensa um pouco. "Em ${region.name}, ${n.role} é trabalho de todo dia. A gente aprende com quem veio antes."`,
      follow: [
        {
          q: 'E o que precisa hoje?',
          a: 'Água no poço, lenha na lareira e alguém que escute as histórias do reino.',
          follow: [{ q: 'Como ajudo?', a: 'Fique perto das casas acesas e converse com os vizinhos. Já ajuda.' }],
        },
      ],
    },
  ]);
  renderDialogChoices(branches);
  dialogOpenedAt = performance.now();
  dialogEl.classList.remove('hidden');
}

talkBtn.addEventListener('click', (e) => {
  if (nearGuardian) openDialog(nearGuardian);
  else if (nearNPC) openNPCDialog(nearNPC);
  else if (nearTree) chopTree(nearTree);
  else if (nearDoor) toggleDoor(nearDoor);
});

await nextPaint();
bootStatus('Desenhando o mapa…');

/* ---------- Minimapa ---------- */
const mm = document.getElementById('minimap');
const MM_W = 512;
const MM_H = 512;
mm.width = MM_W;
mm.height = MM_H;
const mctx = mm.getContext('2d');
const CONT_BOUNDS = polyBounds(CONTINENT);
const MM_PAD = 24;
const MM_SCALE = Math.min(
  (MM_W - MM_PAD * 2) / (CONT_BOUNDS.maxX - CONT_BOUNDS.minX),
  (MM_H - MM_PAD * 2) / (CONT_BOUNDS.maxZ - CONT_BOUNDS.minZ)
);
const MM_OX = (MM_W - (CONT_BOUNDS.maxX - CONT_BOUNDS.minX) * MM_SCALE) / 2;
const MM_OY = (MM_H - (CONT_BOUNDS.maxZ - CONT_BOUNDS.minZ) * MM_SCALE) / 2;
const mmX = (x) => MM_OX + (x - CONT_BOUNDS.minX) * MM_SCALE;
const mmY = (z) => MM_OY + (z - CONT_BOUNDS.minZ) * MM_SCALE;

function tracePolyMM(ctx, poly) {
  ctx.beginPath();
  poly.forEach(([x, z], i) => (i === 0 ? ctx.moveTo(mmX(x), mmY(z)) : ctx.lineTo(mmX(x), mmY(z))));
  ctx.closePath();
}

const mmStatic = document.createElement('canvas');
mmStatic.width = MM_W;
mmStatic.height = MM_H;
{
  const c = mmStatic.getContext('2d');
  tracePolyMM(c, CONTINENT);
  c.fillStyle = '#233049';
  c.fill();
  for (const r of REGIONS) {
    tracePolyMM(c, r.poly);
    c.fillStyle = r.ground;
    c.globalAlpha = 0.9;
    c.fill();
    c.globalAlpha = 1;
    c.strokeStyle = 'rgba(159,192,255,0.75)';
    c.lineWidth = 3;
    c.stroke();
  }
  tracePolyMM(c, CONTINENT);
  c.strokeStyle = '#e2edff';
  c.lineWidth = 4;
  c.stroke();
}

/* Mapa dos biomas: mesmas formas, outra leitura do continente */
const mmBiomeStatic = document.createElement('canvas');
mmBiomeStatic.width = MM_W;
mmBiomeStatic.height = MM_H;
{
  const c = mmBiomeStatic.getContext('2d');
  tracePolyMM(c, CONTINENT);
  c.fillStyle = '#1d3345';
  c.fill();
  for (const r of REGIONS) {
    const biome = REGION_BIOMES[r.name];
    tracePolyMM(c, r.poly);
    c.fillStyle = biome ? biome.color : r.ground;
    c.globalAlpha = 0.92;
    c.fill();
    c.globalAlpha = 1;
    c.strokeStyle = 'rgba(230,240,255,0.55)';
    c.lineWidth = 2;
    c.stroke();
  }
  /* Selva: área própria dentro de Taracha */
  c.beginPath();
  c.arc(mmX(JUNGLE.x), mmY(JUNGLE.z), JUNGLE.r * MM_SCALE, 0, TAU);
  c.fillStyle = 'rgba(16,82,45,0.85)';
  c.fill();
  c.strokeStyle = 'rgba(150,230,170,0.6)';
  c.lineWidth = 2;
  c.stroke();
  /* Mar Aberto em três partes */
  for (const zone of SEA_ZONES) {
    c.beginPath();
    c.arc(MM_W / 2, MM_H / 2, MM_W * 0.47, -zone.start - SEA_ARC, -zone.start);
    c.strokeStyle = `#${zone.color.toString(16).padStart(6, '0')}`;
    c.globalAlpha = 0.5;
    c.lineWidth = 3;
    c.stroke();
    c.globalAlpha = 1;
  }
  tracePolyMM(c, CONTINENT);
  c.strokeStyle = '#e2edff';
  c.lineWidth = 4;
  c.stroke();
}

mapModeBtn.addEventListener('click', () => {
  mapMode = mapMode === 'reinos' ? 'biomas' : 'reinos';
  mapModeBtn.textContent = `Mapa: ${mapMode === 'reinos' ? 'Reinos' : 'Biomas'}`;
  toast(mapMode === 'biomas' ? 'Mapa dos biomas' : 'Mapa dos reinos');
  drawMinimap();
});

const REGION_CENTERS = REGIONS.map((r) => ({ name: r.name, c: centroid(r.poly) }));

function drawMinimap() {
  const big = mm.classList.contains('expanded');
  mctx.clearRect(0, 0, MM_W, MM_H);
  mctx.drawImage(mapMode === 'biomas' ? mmBiomeStatic : mmStatic, 0, 0);

  for (const f of fragments) {
    if (f.collected) continue;
    mctx.fillStyle = 'rgba(255,246,207,0.9)';
    mctx.beginPath();
    mctx.arc(mmX(f.x), mmY(f.z), big ? 5 : 3.4, 0, TAU);
    mctx.fill();
  }

  for (const g of guardians) {
    mctx.fillStyle = g.spoken ? 'rgba(150,165,200,0.6)' : '#dfe8ff';
    mctx.fillRect(mmX(g.x) - 3, mmY(g.z) - 3, 6, 6);
  }

  /* Pontos de teleporte */
  for (const tp of teleportPoints) {
    const tx = mmX(tp.x);
    const ty = mmY(tp.z);
    mctx.fillStyle = '#ff8a3d';
    mctx.beginPath();
    mctx.arc(tx, ty, big ? 8 : 5, 0, TAU);
    mctx.fill();
    mctx.strokeStyle = '#ffffff';
    mctx.lineWidth = 2;
    mctx.stroke();
    if (big) {
      mctx.font = '600 12px system-ui, sans-serif';
      mctx.textAlign = 'center';
      mctx.textBaseline = 'top';
      mctx.lineWidth = 3;
      mctx.strokeStyle = 'rgba(6,10,26,0.85)';
      mctx.strokeText('TP', tx, ty + 10);
      mctx.fillStyle = '#ffe6c8';
      mctx.fillText('TP', tx, ty + 10);
    }
  }

  for (const k of kingdoms) {
    if (k.collected) continue;
    mctx.fillStyle = `#${k.color.toString(16).padStart(6, '0')}`;
    mctx.beginPath();
    mctx.arc(mmX(k.x), mmY(k.z), 7, 0, TAU);
    mctx.fill();
    mctx.strokeStyle = 'rgba(0,0,0,0.5)';
    mctx.lineWidth = 2;
    mctx.stroke();
  }

  if (big) {
    mctx.font = '600 17px system-ui, sans-serif';
    mctx.textAlign = 'center';
    mctx.textBaseline = 'middle';
    for (const r of REGION_CENTERS) {
      const x = mmX(r.c[0]);
      const y = mmY(r.c[1]);
      const label = mapMode === 'biomas' ? REGION_BIOMES[r.name].name : r.name;
      mctx.lineWidth = 4;
      mctx.strokeStyle = 'rgba(6,10,26,0.85)';
      mctx.strokeText(label, x, y);
      mctx.fillStyle = '#eef3ff';
      mctx.fillText(label, x, y);
    }
    if (mapMode === 'biomas') {
      const jx = mmX(JUNGLE.x);
      const jy = mmY(JUNGLE.z);
      mctx.font = '700 15px system-ui, sans-serif';
      mctx.lineWidth = 4;
      mctx.strokeStyle = 'rgba(6,26,14,0.9)';
      mctx.strokeText('Selva', jx, jy);
      mctx.fillStyle = '#b9f5c8';
      mctx.fillText('Selva', jx, jy);
      mctx.font = '600 17px system-ui, sans-serif';
    }
    /* Legenda dos pontos de teleporte */
    mctx.font = '600 14px system-ui, sans-serif';
    mctx.textAlign = 'left';
    mctx.textBaseline = 'top';
    mctx.fillStyle = '#ff8a3d';
    mctx.beginPath();
    mctx.arc(18, 18, 7, 0, TAU);
    mctx.fill();
    mctx.strokeStyle = '#ffffff';
    mctx.lineWidth = 2;
    mctx.stroke();
    mctx.fillStyle = '#eef3ff';
    mctx.fillText('Pontos de teleporte (toque para ir)', 32, 10);
  }

  const px = mmX(state.pos.x);
  const py = mmY(state.pos.z);
  mctx.fillStyle = '#ffffff';
  mctx.beginPath();
  mctx.arc(px, py, 7, 0, TAU);
  mctx.fill();
  mctx.strokeStyle = '#ff6b35';
  mctx.lineWidth = 3;
  mctx.beginPath();
  mctx.moveTo(px, py);
  mctx.lineTo(px - Math.sin(state.facing) * 16, py - Math.cos(state.facing) * 16);
  mctx.stroke();
}

/* Toque no minimapa: expande; no expandido, toque em TP teletransporta */
mm.addEventListener('click', (e) => {
  if (!mm.classList.contains('expanded')) {
    mm.classList.add('expanded');
    drawMinimap();
    return;
  }
  const rect = mm.getBoundingClientRect();
  const scaleX = MM_W / rect.width;
  const scaleY = MM_H / rect.height;
  const cx = (e.clientX - rect.left) * scaleX;
  const cy = (e.clientY - rect.top) * scaleY;
  let hit = null;
  for (const tp of teleportPoints) {
    const d = Math.hypot(cx - mmX(tp.x), cy - mmY(tp.z));
    if (d < 16) { hit = tp; break; }
  }
  if (hit) {
    const y = terrainHeight(hit.x, hit.z);
    state.pos.set(hit.x, y, hit.z);
    state.vy = 0;
    state.onGround = true;
    toast(`Teleportado para ${hit.name}`);
    mm.classList.remove('expanded');
    drawMinimap();
  } else {
    mm.classList.remove('expanded');
    drawMinimap();
  }
});

/* ---------- Coleta ---------- */
const bursts = [];
const burstGeo = new THREE.SphereGeometry(0.2, 8, 6);

function spawnBurst(x, z, color, y = 2.6) {
  const b = new THREE.Mesh(
    burstGeo,
    new THREE.MeshBasicMaterial({ color, transparent: true, opacity: 0.9 })
  );
  b.position.set(x, y, z);
  scene.add(b);
  bursts.push({ mesh: b, life: 0, max: 0.7 });
}

function collect(k) {
  k.collected = true;
  k.crystal.visible = false;
  k.beam.visible = false;
  k.ring.visible = true;
  k.ringPulse = 0;
  k.hudItem.classList.add('done');
  spawnBurst(k.x, k.z, k.color);
  playCollect(k.color);
  state.collected++;
  addCoins(5);
  countEl.textContent = String(state.collected);
  if (state.collected === 1) unlock('firstCrystal');
  if (state.collected === kingdoms.length) unlock('allCrystals');
  saveProgress();
  checkWin();
}

function collectFragment(f) {
  f.collected = true;
  f.mesh.visible = false;
  spawnBurst(f.x, f.z, 0xfff6cf, 1.1);
  playTone(740, 0.1, 0.08);
  state.fragments++;
  addCoins(2);
  countFragEl.textContent = String(state.fragments);
  if (state.fragments === 1) unlock('firstFrag');
  if (state.fragments === TOTAL_FRAGMENTS) unlock('allFrags');
  saveProgress();
  const k = kingdoms[f.regionIndex];
  k.fragsDone++;
  k.fragEl.textContent = `${k.fragsDone}/${k.fragTotal}`;
}

function checkWin() {
  if (state.finished) return;
  if (state.collected < kingdoms.length || state.spoken < guardians.length) return;
  state.finished = true;
  state.active = false;
  const all = state.fragments === TOTAL_FRAGMENTS;
  winTextEl.textContent = all
    ? `Você recolheu os 7 cristais, falou com os 7 guardiões e achou todos os ${TOTAL_FRAGMENTS} fragmentos. O continente brilha de novo.`
    : `Você recolheu os 7 cristais e falou com os 7 guardiões (${state.fragments}/${TOTAL_FRAGMENTS} fragmentos). Volte para achar o resto do continente.`;
  setTimeout(() => winEl.classList.remove('hidden'), 700);
}

/* ---------- Loop ---------- */
/* ---------- Som minimalista (Web Audio) ---------- */
let audioCtx = null;
let windNode = null;
let ambientOsc = null;
let footTimer = 0;
let lastRealmSound = '';

function ensureAudio() {
  if (!soundOn) return;
  if (audioCtx) return;
  try {
    audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  } catch {
    audioCtx = null;
    return;
  }
  /* Vento: ruído filtrado */
  const bufSize = audioCtx.sampleRate * 2;
  const buf = audioCtx.createBuffer(1, bufSize, audioCtx.sampleRate);
  const data = buf.getChannelData(0);
  let last = 0;
  for (let i = 0; i < bufSize; i++) {
    const w = Math.random() * 2 - 1;
    data[i] = (last + 0.02 * w) / 1.02;
    last = data[i];
    data[i] *= 3.5;
  }
  const src = audioCtx.createBufferSource();
  src.buffer = buf;
  src.loop = true;
  const filter = audioCtx.createBiquadFilter();
  filter.type = 'lowpass';
  filter.frequency.value = 420;
  const g = audioCtx.createGain();
  g.gain.value = 0.05;
  src.connect(filter);
  filter.connect(g);
  g.connect(audioCtx.destination);
  src.start();
  windNode = { src, gain: g };
}

function playTone(freq, dur, vol = 0.12, type = 'sine') {
  if (!audioCtx) return;
  const o = audioCtx.createOscillator();
  const g = audioCtx.createGain();
  o.type = type;
  o.frequency.value = freq;
  g.gain.setValueAtTime(vol, audioCtx.currentTime);
  g.gain.exponentialRampToValueAtTime(0.0001, audioCtx.currentTime + dur);
  o.connect(g);
  g.connect(audioCtx.destination);
  o.start();
  o.stop(audioCtx.currentTime + dur);
}

function playFootstep() {
  if (!audioCtx) return;
  playTone(90 + Math.random() * 40, 0.08, 0.05, 'square');
}

function playCollect(color) {
  playTone(660, 0.12, 0.1);
  setTimeout(() => playTone(880, 0.1, 0.08), 80);
}

function playJump() {
  playTone(220, 0.15, 0.07, 'triangle');
}

function setAmbientForRealm(name) {
  if (!audioCtx || lastRealmSound === name) return;
  lastRealmSound = name;
  if (ambientOsc) {
    try { ambientOsc.stop(); } catch {}
    ambientOsc = null;
  }
  const freqs = {
    Guilherme: 110,
    Lincoln: 146.8,
    Taracha: 130.8,
    Tadeu: 98,
    Matheus: 164.8,
    Isaac: 123.5,
    Silas: 196,
  };
  const f = freqs[name] || 110;
  const o = audioCtx.createOscillator();
  const g = audioCtx.createGain();
  o.type = 'sine';
  o.frequency.value = f;
  g.gain.value = 0.025;
  o.connect(g);
  g.connect(audioCtx.destination);
  o.start();
  ambientOsc = o;
}

const clock = new THREE.Clock();
const fwd = new THREE.Vector3();
const right = new THREE.Vector3();
const moveDir = new THREE.Vector3();
const sunDir = new THREE.Vector3(1, 0.2, -0.32);

function getViewportSize() {
  if (window.innerHeight > window.innerWidth) {
    return { width: window.innerHeight, height: window.innerWidth };
  }
  return { width: window.innerWidth, height: window.innerHeight };
}

function resize() {
  const size = getViewportSize();
  camera.aspect = size.width / size.height;
  camera.updateProjectionMatrix();
  renderer.setSize(size.width, size.height);
  if (composer) composer.setSize(size.width, size.height);
}
window.addEventListener('resize', resize);

let mmTimer = 0;
let lastPrompt = '';
let lastTarget = '';
let nearDoor = null;
let nearTree = null;

/* Se o aparelho for fraco, baixa a qualidade para o jogo não travar */
let perfTime = 0;
let perfFrames = 0;
/* FPS mostrado no canto do mapa */
let fpsTime = 0;
let fpsFrames = 0;
let perfReduced = false;
let shadowsLive = true;
let sunTimer = 0;
let dayPhase = 0.35;
let lampNightBoost = 1;
let lampTimer = 0;
let biomeTimer = 0;
let lodTimer = 0;
let frameParity = 0;
/* Ritmo fixo: um limite de quadros deixa o jogo mais macio que o máximo instável */
let fpsLimit = IS_TOUCH ? 30 : 60;
try {
  const lim = localStorage.getItem('sete-reinos-limite');
  if (lim === '30' || lim === '60') fpsLimit = Number(lim);
} catch {}
let qualityMode = 'auto';
try {
  const q = localStorage.getItem('sete-reinos-qualidade');
  if (q === 'auto' || q === 'high' || q === 'low') qualityMode = q;
} catch {}
let perfLevel = 0;
try {
  const pl = localStorage.getItem('sete-reinos-perf');
  if (pl === '1' || pl === '2') perfLevel = Number(pl);
} catch {}
if (perfLevel >= 1) perfReduced = true;
function applyPerfLevel() {
  if (qualityMode === 'high') { perfLevel = 0; perfReduced = false; }
  if (qualityMode === 'low') { perfLevel = 2; perfReduced = true; }
  if (perfLevel >= 1) {
    pixelCap = Math.min(pixelCap, IS_TOUCH ? 1 : 1.2);
    applyPixelRatio();
    NEAR_LOD = Math.min(NEAR_LOD, IS_TOUCH ? 560 : 820);
    FAR_LOD = Math.min(FAR_LOD, IS_TOUCH ? 1100 : 1300);
    grassRange = Math.min(grassRange, IS_TOUCH ? 280 : 340);
    bloomAllowed = false;
    bloomOn = false;
  }
  if (perfLevel >= 2) {
    shadowsLive = false;
    bloomAllowed = false;
    bloomOn = false;
  }
}
applyPerfLevel();
let nextFrameAt = 0;

/* Estado exposto para testes */
window.__sete = {
  state,
  view: () => ({
    yaw: camYaw,
    pitch: camPitch,
    thirdPerson: state.thirdPerson,
    x: state.pos.x,
    y: state.pos.y,
    z: state.pos.z,
    shadows: renderer.shadowMap.enabled,
    lamps: lamps.length,
    lampLights: lampLights.length,
    lampNear: lampLights.length
      ? { x: +lampLights[0].position.x.toFixed(1), z: +lampLights[0].position.z.toFixed(1), i: +lampLights[0].intensity.toFixed(2) }
      : null,
    doors: doorSpots.length,
    animals: animals.length,
    villages: villageCenters.length,
    obstacles: obstacles.length,
    calls: renderer.info.render.calls,
    tris: renderer.info.render.triangles,
    sun: +sun.intensity.toFixed(2),
    day: +dayPhase.toFixed(2),
    bloom: bloomOn,
    bloomStrength: bloomPass ? +bloomPass.strength.toFixed(2) : 0,
    fogMist: +fogMistUniform.value.toFixed(5),
  }),
  setDay: (d) => {
    dayPhase = d;
  },
  doorAt: (i) => {
    const d = doorSpots[i];
    return d ? { x: +d.x.toFixed(1), z: +d.z.toFixed(1), open: +d.open.toFixed(2) } : null;
  },
  openDoor: (i) => {
    if (doorSpots[i]) toggleDoor(doorSpots[i]);
  },
  setYaw: (y) => {
    camYaw = y;
  },
  goTo: (x, z) => {
    state.pos.set(x, terrainHeight(x, z) + 1.2, z);
    state.vy = 0;
    state.onGround = false;
  },
  villages: () => villageCenters.map((v) => ({ x: v.x, z: v.z, kind: v.kind, region: v.region })),
  houses: () => villages.map((h) => ({ x: h.x, z: h.z, ry: h.ry, w: h.w, d: h.d, size: h.size })),
  debugProps: () => {
    const counts = {};
    for (const c of propChunkMeshes) counts[c.mesh.name] = (counts[c.mesh.name] || 0) + 1;
    const leaf = Object.keys(bucketMats)
      .filter((k) => k.startsWith('leafA'))
      .map((k) => `${k}:${bucketMats[k].color.getHexString()}`);
    return { counts, leaf };
  },
  animalsNear: () => {
    const list = [];
    for (const a of animals) {
      const d = Math.hypot(a.x - state.pos.x, a.z - state.pos.z);
      if (d < 90) list.push({ kind: a.kind, d: Math.round(d), mode: a.mode, look: +a.lookTimer.toFixed(1), x: Math.round(a.x), z: Math.round(a.z) });
    }
    return list;
  },
};

const biomeEl = document.getElementById('biome');
const clockEl = document.getElementById('clock');
let clockTimer = 0;
/* As luzes reais dos lampiões ficam em lampLights (criadas em buildLampLights) */

function animate() {
  requestAnimationFrame(animate);
  const nowMs = performance.now();
  if (nowMs < nextFrameAt) return;
  nextFrameAt = Math.max(nowMs, nextFrameAt + 1000 / fpsLimit);
  if (!mistApplied) {
    mistApplied = true;
    applyFogMist();
  }
  const dt = Math.min(clock.getDelta(), 0.05);
  const t = clock.elapsedTime;

  for (const k of kingdoms) {
    if (!k.collected) {
      k.crystal.rotation.y += dt * 1.5;
      k.crystal.position.y = 2.75 + Math.sin(t * 2 + k.index) * 0.18;
      if (state.active && Math.hypot(state.pos.x - k.x, state.pos.z - k.z) < 2.4 + (crafted.cajado ? 1 : 0))
        collect(k);
    } else {
      k.ringPulse += dt;
      const s = 1 + Math.sin(k.ringPulse * 3) * 0.06;
      k.ring.scale.set(s, s, 1);
      k.ring.rotation.z += dt * 0.4;
    }
  }

  for (const f of fragments) {
    if (f.collected) continue;
    f.mesh.rotation.y += dt * 2;
    f.mesh.position.y = 1.1 + Math.sin(t * 2.4 + f.x) * 0.16;
    if (state.active && Math.hypot(state.pos.x - f.x, state.pos.z - f.z) < 1.6) collectFragment(f);
  }

  for (const g of guardians) {
    g.mesh.position.y = g.y;
    g.mesh.userData.orb.position.y = 2.9 + Math.sin(t * 1.6 + g.index) * 0.12;
    g.mesh.userData.orb.rotation.y += dt * 0.8;
    g.mesh.userData.ring.rotation.z += dt * 0.3;
  }

  if (!state.paused) updateItemInstances(t, dt);
  for (const it of items) {
    if (it.collected) continue;
    if (state.active && Math.hypot(state.pos.x - it.x, state.pos.z - it.z) < collectRadius() * 0.85) {
      it.collected = true;
      placeItemInstance(it, it.baseY, it.rot, 0);
      inv[it.type]++;
      if (it.type === 'pedra' && crafted.picareta) inv.pedra++;
      spawnBurst(it.x, it.z, RESOURCES[it.type].color, it.baseY);
      playTone(520, 0.08, 0.06);
      toast(`+1 ${RESOURCES[it.type].name}`);
    }
  }

  let moving = false;
  if (state.active && !state.paused) {
    let ix =
      (keys.has('d') || keys.has('arrowright') ? 1 : 0) -
      (keys.has('a') || keys.has('arrowleft') ? 1 : 0) +
      joy.x;
    let iz =
      (keys.has('w') || keys.has('arrowup') ? 1 : 0) -
      (keys.has('s') || keys.has('arrowdown') ? 1 : 0) -
      joy.z;
    const mag = Math.hypot(ix, iz);
    if (mag > 1) {
      ix /= mag;
      iz /= mag;
    }

    fwd.set(-Math.sin(camYaw), 0, -Math.cos(camYaw));
    right.set(Math.cos(camYaw), 0, -Math.sin(camYaw));
    moveDir.set(0, 0, 0).addScaledVector(fwd, iz).addScaledVector(right, ix);
    const moveLen = moveDir.length();

    if (moveLen > 0.05) {
      moving = true;
      const speed = WALK_SPEED * (crafted.botas ? 1.3 : 1) * Math.min(moveLen, 1);
      const stepX = moveDir.x * speed * dt;
      const stepZ = moveDir.z * speed * dt;
      const gy = terrainHeight(state.pos.x, state.pos.z);
      const feet = state.pos.y;

      const tryMove = (nx, nz) => {
        if (!walkable(nx, nz)) return false;
        const nh = terrainHeight(nx, nz);
        const dist = Math.hypot(nx - state.pos.x, nz - state.pos.z) || 0.0001;
        if (nh - gy > dist * 1.5 + 0.3) return false;
        /* A física para no corpo do objeto; em cima do objeto é livre */
        if (obstacleBlocked(nx, nz, feet)) return false;
        return true;
      };

      if (tryMove(state.pos.x + stepX, state.pos.z)) state.pos.x += stepX;
      if (tryMove(state.pos.x, state.pos.z + stepZ)) state.pos.z += stepZ;

      const targetFacing = Math.atan2(moveDir.x, moveDir.z);
      let diff = targetFacing - state.facing;
      diff = Math.atan2(Math.sin(diff), Math.cos(diff));
      state.facing += diff * Math.min(1, dt * 12);
    }
  }

  /* Chão e plataformas: dá para pular e ficar em cima das pedras */
  {
    const gy = supportY(state.pos.x, state.pos.z, state.pos.y);
    if (state.onGround) {
      if (gy < state.pos.y - 0.45) {
        state.onGround = false;
        state.vy = 0;
      } else if (gy > state.pos.y + 0.6) {
        /* degrau alto: não sobe andando */
      } else {
        state.pos.y = gy;
      }
    }
    if (!state.onGround) {
      state.vy -= GRAVITY * dt;
      state.pos.y += state.vy * dt;
      if (state.vy <= 0 && state.pos.y <= gy) {
        state.pos.y = gy;
        state.vy = 0;
        state.onGround = true;
      }
    }
  }

  /* Gente e bicho pensam em metade dos quadros: ninguém percebe e sobra CPU */
  frameParity ^= 1;
  if (frameParity === 0) {
    updateNPCs(dt * 2, t);
    updateAnimals(dt * 2, t);
    updateKnights(dt * 2, t);
  }

  /* Árvores cortadas voltam a dar madeira depois de um tempo */
  for (const n of treeCooldowns) {
    n.cooldown -= dt;
    if (n.cooldown <= 0) treeCooldowns.delete(n);
  }

  lodTimer += dt;
  if (lodTimer > 0.3) {
    lodTimer = 0;
    updatePropLOD();
  }

  /* Guardião, pessoa ou porta próxima */
  nearGuardian = null;
  nearNPC = null;
  nearDoor = null;
  nearTree = null;
  if (state.active) {
    let bd = 5 + (crafted.cajado ? 2 : 0);
    for (const g of guardians) {
      const d = Math.hypot(state.pos.x - g.x, state.pos.z - g.z);
      if (d < bd) {
        bd = d;
        nearGuardian = g;
      }
    }
    if (!nearGuardian) {
      let bn = 4.4;
      for (const n of npcs) {
        const d = Math.hypot(state.pos.x - n.x, state.pos.z - n.z);
        if (d < bn) {
          bn = d;
          nearNPC = n;
        }
      }
    }
    if (!nearGuardian && !nearNPC) {
      let bdd = 3.4;
      for (const d of doorSpots) {
        const dd = Math.hypot(state.pos.x - d.x - 0.38 * Math.cos(d.ry), state.pos.z - d.z + 0.38 * Math.sin(d.ry));
        if (dd < bdd) {
          bdd = dd;
          nearDoor = d;
        }
      }
    }
    if (!nearGuardian && !nearNPC && !nearDoor) nearTree = nearestTree();
  }
  const promptText = nearGuardian
    ? `Falar com ${nearGuardian.name}`
    : nearNPC
    ? `Falar com ${nearNPC.name}`
    : nearTree
    ? crafted.machado
      ? 'Cortar árvore (machado)'
      : 'Cortar árvore'
    : nearDoor
    ? nearDoor.target > 0
      ? 'Fechar a porta'
      : 'Abrir a porta'
    : '';
  if (promptText !== lastPrompt) {
    lastPrompt = promptText;
    promptEl.textContent = promptText ? `${promptText}${IS_TOUCH ? '' : ' — tecla E'}` : '';
    promptEl.classList.toggle('show', Boolean(promptText));
    talkBtn.classList.toggle('show', Boolean(promptText));
    talkBtn.textContent = nearDoor ? (nearDoor.target > 0 ? 'Fechar' : 'Abrir') : nearTree ? 'Coletar' : 'Falar';
  }

  /* Bússola para o cristal mais perto */
  let nearest = null;
  let nd = Infinity;
  for (const k of kingdoms) {
    if (k.collected) continue;
    const d = Math.hypot(state.pos.x - k.x, state.pos.z - k.z);
    if (d < nd) {
      nd = d;
      nearest = k;
    }
  }
  if (nearest) {
    const dx = nearest.x - state.pos.x;
    const dz = nearest.z - state.pos.z;
    const sx = dx * Math.cos(camYaw) + dz * -Math.sin(camYaw);
    const sy = dx * -Math.sin(camYaw) + dz * -Math.cos(camYaw);
    const deg = (Math.atan2(sx, sy) * 180) / Math.PI;
    arrowEl.style.transform = `rotate(${deg.toFixed(0)}deg)`;
    const label = `${nearest.name} · ${Math.round(nd)}m`;
    if (label !== lastTarget) {
      lastTarget = label;
      targetEl.textContent = label;
    }
  } else if (lastTarget !== 'Cristais completos') {
    lastTarget = 'Cristais completos';
    targetEl.textContent = lastTarget;
  }

  state.speed = THREE.MathUtils.lerp(state.speed, moving ? 1 : 0, Math.min(1, dt * 10));
  if (moving) state.phase += dt * 11;
  if (moving && state.onGround) {
    footTimer -= dt;
    if (footTimer <= 0) {
      footTimer = crafted.botas ? 0.26 : 0.34;
      playFootstep();
    }
  }

  player.position.copy(state.pos);
  player.rotation.y = state.facing;

  const sw = Math.sin(state.phase * state.speed);
  legL.rotation.x = sw * 0.7;
  legR.rotation.x = -sw * 0.7;
  armL.rotation.x = -sw * 0.55;
  armR.rotation.x = sw * 0.55;
  rig.position.y = state.onGround ? Math.abs(Math.sin(state.phase)) * 0.07 * state.speed : 0;
  const squash = state.onGround ? 1 : 1.04;
  rig.scale.set(1 / Math.sqrt(squash), squash, 1 / Math.sqrt(squash));

  if (!state.active && !state.finished) camYaw += dt * 0.05;

  if (state.thirdPerson) {
    const portrait = camera.aspect < 1;
    const dist = camDist * (portrait ? 1.3 : 1);
    const height = camHeight * (portrait ? 1.1 : 1);
    camTarget.set(state.pos.x, state.pos.y + 1.5, state.pos.z);
    const cosP = dist / Math.hypot(dist, height);
    let wantX = camTarget.x + Math.sin(camYaw) * dist * cosP;
    let wantZ = camTarget.z + Math.cos(camYaw) * dist * cosP;
    const wantY = camTarget.y + height;
    /* Não deixa a câmera entrar dentro de casas e muros */
    for (let s = 0.3; s <= 1; s += 0.1) {
      const sx = camTarget.x + (wantX - camTarget.x) * s;
      const sz = camTarget.z + (wantZ - camTarget.z) * s;
      const sy = camTarget.y + (wantY - camTarget.y) * s;
      if (obstacleBlocked(sx, sz, sy)) {
        const safe = Math.max(0.28, s - 0.12);
        wantX = camTarget.x + (wantX - camTarget.x) * safe;
        wantZ = camTarget.z + (wantZ - camTarget.z) * safe;
        break;
      }
    }
    const k = 1 - Math.exp(-dt * 7);
    camPos.x += (wantX - camPos.x) * k;
    camPos.y += (wantY - camPos.y) * k;
    camPos.z += (wantZ - camPos.z) * k;
    const minY = terrainHeight(camPos.x, camPos.z) + 1.2;
    if (camPos.y < minY) camPos.y = minY;
    camera.position.copy(camPos);
    camera.lookAt(camTarget);
  } else {
    /* Primeira pessoa */
    const eye = state.pos.y + 1.68 + Math.abs(Math.sin(state.phase)) * 0.04 * state.speed;
    camera.position.set(state.pos.x, eye, state.pos.z);
    const cp = Math.cos(camPitch);
    camTarget.set(
      state.pos.x - Math.sin(camYaw) * cp,
      eye + Math.sin(camPitch),
      state.pos.z - Math.cos(camYaw) * cp
    );
    camera.lookAt(camTarget);
  }

  /* Ciclo dia/noite: o sol nasce a leste, sobe e se põe a oeste; a lua faz o inverso */
  dayPhase = (dayPhase + dt / 420) % 1;
  const sunAng = (dayPhase - 0.25) * TAU;
  const alt = Math.sin(sunAng);
  const dayFactor = THREE.MathUtils.clamp((alt + 0.12) / 1.12, 0, 1);
  sunDir.set(Math.cos(sunAng), alt, -0.32).normalize();
  sun.intensity = dayFactor * 2.9;
  sun.color.setHSL(0.075 + (1 - dayFactor) * 0.03, 0.6, 0.55 + dayFactor * 0.18);
  moon.intensity = THREE.MathUtils.clamp(-alt * 1.7, 0, 1) * 0.5;
  fill.intensity = 0.26 + dayFactor * 0.16;
  sunTimer += dt;
  if (sunTimer > 0.18) {
    sunTimer = 0;
    const elev = Math.max(sunDir.y, 0.05);
    sunTarget.position.set(state.pos.x, state.pos.y, state.pos.z);
    sun.position.set(state.pos.x + sunDir.x * 420, state.pos.y + elev * 420, state.pos.z + sunDir.z * 420);
    moon.position.set(state.pos.x - sunDir.x * 300, state.pos.y + 260, state.pos.z - sunDir.z * 300);
    /* Sombras em 5 atualizações por segundo: grande economia no celular */
    if (shadowsLive) renderer.shadowMap.needsUpdate = true;
    if (farRidge) {
      farRidge.position.set(state.pos.x, 0, state.pos.z);
      farRidgeMat.color.copy(scene.fog.color).multiplyScalar(0.72);
    }
  }
  const skyR = 6200;
  sunDisc.position.set(state.pos.x + sunDir.x * skyR, state.pos.y + sunDir.y * skyR, state.pos.z + sunDir.z * skyR);
  sunDisc.visible = sunDir.y > -0.12;
  sunHalo.position.copy(sunDisc.position);
  sunHalo.lookAt(camera.position);
  sunHalo.visible = sunDisc.visible;
  sunGlow.position.copy(sunDisc.position);
  sunGlow.lookAt(camera.position);
  sunGlow.visible = sunDisc.visible;
  moonDisc.position.set(state.pos.x - sunDir.x * skyR, state.pos.y - sunDir.y * skyR, state.pos.z - sunDir.z * skyR);
  moonDisc.visible = -sunDir.y > -0.12;
  moonGlow.position.copy(moonDisc.position);
  moonGlow.lookAt(camera.position);
  moonGlow.visible = moonDisc.visible;
  hemi.intensity = 0.34 + dayFactor * 0.66;
  /* Exposição acompanha o sol: dia mais vivo, noite com a mesma luz de antes */
  renderer.toneMappingExposure = 1.08 + dayFactor * 0.12;
  const topColor = skyMat.uniforms.top.value;
  const botColor = skyMat.uniforms.bottom.value;
  topColor.copy(nightTopColor).lerp(skyTopColor, dayFactor);
  botColor.copy(nightBotColor).lerp(skyBotColor, dayFactor);
  /* Sol no shader do céu: dispersão e poente acompanham a hora */
  skyMat.uniforms.sunDir.value.copy(sunDir);
  skyMat.uniforms.glow.value =
    THREE.MathUtils.clamp(1 - alt * 2.4, 0, 1) * THREE.MathUtils.smoothstep(alt, -0.22, 0.06);
  scene.fog.color.copy(topColor).lerp(botColor, 0.4);
  if (starsPoints) starsMat.opacity = (1 - dayFactor) * 0.75;
  /* tocha: sem point light real */
  /* lampiões e janelas mais fortes à noite */
  lampNightBoost = 1.4 - dayFactor * 0.6;
  const nightAmount = 1 - dayFactor;
  /* Névoa baixa: mais densa à noite e de madrugada, quase nada ao meio-dia */
  fogMistUniform.value = (IS_LOW_TIER ? 0.00045 : 0.00035) + 0.0009 * nightAmount;
  /* Bloom: entra quando as luzes acesas dominam a cena */
  bloomOn = bloomAllowed && nightAmount > 0.12;
  if (bloomPass) {
    const k = THREE.MathUtils.smoothstep(nightAmount, 0.1, 0.55);
    bloomPass.strength = 0.55 * k;
    bloomPass.enabled = bloomPass.strength > 0.01;
  }
  bucketMats.lampGlass.emissiveIntensity = 1.2 + nightAmount * 2.6;
  bucketMats.window.emissiveIntensity = 0.8 + nightAmount * 2.0;
  bucketMats.interiorLamp.emissiveIntensity = 1.0 + nightAmount * 2.2;
  bucketMats.interiorWall.emissiveIntensity = 0.14 + nightAmount * 0.5;
  bucketMats.interiorWood.emissiveIntensity = 0.1 + nightAmount * 0.32;

  /* Relógio AM/PM */
  clockTimer += dt;
  if (clockTimer > 0.5 && clockEl) {
    clockTimer = 0;
    const totalMinutes = Math.floor(dayPhase * 24 * 60);
    let h = Math.floor(totalMinutes / 60);
    const m = totalMinutes % 60;
    const ampm = h >= 12 ? 'PM' : 'AM';
    h = h % 12;
    if (h === 0) h = 12;
    clockEl.textContent = `${h}:${String(m).padStart(2, '0')} ${ampm}`;
  }

  for (let i = bursts.length - 1; i >= 0; i--) {
    const b = bursts[i];
    b.life += dt;
    const p = b.life / b.max;
    b.mesh.scale.setScalar(1 + p * 14);
    b.mesh.material.opacity = Math.max(0, 0.8 * (1 - p));
    if (p >= 1) {
      scene.remove(b.mesh);
      b.mesh.material.dispose();
      bursts.splice(i, 1);
    }
  }

  if (lampGlowMat) lampGlowMat.opacity = 0.16 + (1 - dayFactor) * 0.74;
  lampTimer += dt;
  if (lampTimer > 0.1) {
    lampTimer = 0;
    updateLampLights(nightAmount);
  }
  updateDoors(dt);

  /* Nome do reino onde o jogador está */
  biomeTimer += dt;
  if (biomeTimer > 0.4) {
    biomeTimer = 0;
    let cur = null;
    for (const r of REGIONS) {
      if (pointInPoly(state.pos.x, state.pos.z, r.poly)) {
        cur = r;
        break;
      }
    }
    const label = cur ? `${cur.name} — ${cur.title}` : `Mar Aberto — ${seaZoneAt(state.pos.x, state.pos.z).label}`;
    if (biomeEl.textContent !== label) biomeEl.textContent = label;
    if (cur) {
      setAmbientForRealm(cur.name);
      visitedRealms.add(cur.name);
      if (visitedRealms.size >= 7) unlock('allRealms');
    }
  }

  fpsTime += dt;
  fpsFrames++;
  if (fpsTime > 0.5) {
    const f = fpsFrames / fpsTime;
    if (fpsEl) {
      const show = showFps && state.active && !state.finished;
      fpsEl.style.display = show ? 'block' : 'none';
      if (show) fpsEl.textContent = `${Math.round(f)} FPS`;
      fpsEl.style.color = f >= 50 ? '#a6f2bd' : f >= 30 ? '#ffd76a' : '#ff9d9d';
    }
    fpsTime = 0;
    fpsFrames = 0;
  }

  perfTime += dt;
  perfFrames++;
  if (perfTime > 4 && qualityMode === 'auto') {
    const fps = perfFrames / perfTime;
    const limit = fpsLimit;
    /* Queda automática: só age se o FPS ficar bem abaixo do limite por tempo */
    if (!perfReduced && fps < limit * 0.82) {
      perfReduced = true;
      perfLevel = 1;
      pixelCap = Math.min(pixelCap, IS_TOUCH ? 1 : 1.2);
      applyPixelRatio();
      NEAR_LOD = Math.min(NEAR_LOD, IS_TOUCH ? 560 : 820);
      FAR_LOD = Math.min(FAR_LOD, IS_TOUCH ? 1100 : 1300);
      grassRange = Math.min(grassRange, IS_TOUCH ? 280 : 340);
      bloomAllowed = false;
      bloomOn = false;
      lodTimer = 1;
      try { localStorage.setItem('sete-reinos-perf', '1'); } catch {}
    } else if (perfReduced && perfLevel < 2 && fps < limit * 0.75) {
      perfLevel = 2;
      pixelCap = Math.min(pixelCap, 1);
      applyPixelRatio();
      shadowsLive = false;
      bloomAllowed = false;
      bloomOn = false;
      NEAR_LOD = Math.min(NEAR_LOD, IS_TOUCH ? 520 : 800);
      FAR_LOD = Math.min(FAR_LOD, IS_TOUCH ? 1000 : 1200);
      grassRange = Math.min(grassRange, IS_TOUCH ? 260 : 320);
      lodTimer = 1;
      try { localStorage.setItem('sete-reinos-perf', '2'); } catch {}
    }
    perfTime = 0;
    perfFrames = 0;
  }

  mmTimer += dt;
  if (mmTimer > 0.45) {
    mmTimer = 0;
    drawMinimap();
  }

  if (bloomOn) {
    buildComposer();
    composer.render();
  } else {
    renderer.render(scene, camera);
  }
}

await nextPaint();
bootStatus('Quase pronto…');

/* ---------- Salvar / carregar progresso ---------- */
function saveProgress() {
  try {
    const data = {
      inv,
      crafted,
      coins: wallet.coins,
      questClaimed,
      treesChopped,
      shopBought,
      collected: kingdoms.map((k) => k.collected),
      spoken: guardians.map((g) => g.spoken),
      fragments: fragments.map((f) => f.collected),
      items: items.map((it) => it.collected),
      placedBuilds,
      pos: { x: state.pos.x, y: state.pos.y, z: state.pos.z },
      facing: state.facing,
      thirdPerson: state.thirdPerson,
      achievements,
      visited: Array.from(visitedRealms),
      dayPhase,
    };
    localStorage.setItem('sete-reinos-save-v45', JSON.stringify(data));
  } catch {}
}

function loadProgress() {
  try {
    const raw = localStorage.getItem('sete-reinos-save-v45');
    if (!raw) return;
    const data = JSON.parse(raw);
    if (data.inv) Object.assign(inv, data.inv);
    if (data.crafted) Object.assign(crafted, data.crafted);
    if (typeof data.coins === 'number') wallet.coins = data.coins;
    if (data.questClaimed) Object.assign(questClaimed, data.questClaimed);
    if (typeof data.treesChopped === 'number') treesChopped = data.treesChopped;
    if (typeof data.shopBought === 'number') shopBought = data.shopBought;
    if (data.collected) {
      data.collected.forEach((c, i) => {
        if (!c) return;
        const k = kingdoms[i];
        if (!k || k.collected) return;
        k.collected = true;
        k.crystal.visible = false;
        k.beam.visible = false;
        k.ring.visible = true;
        k.hudItem.classList.add('done');
        state.collected++;
      });
    }
    if (data.spoken) {
      data.spoken.forEach((s, i) => {
        if (!s) return;
        const g = guardians[i];
        if (!g || g.spoken) return;
        g.spoken = true;
        state.spoken++;
        g.mesh.userData.orbMat.emissiveIntensity = 0.35;
        g.mesh.userData.orbMat.color.setHex(0xb9c2d8);
      });
    }
    if (data.fragments) {
      data.fragments.forEach((c, i) => {
        if (!c) return;
        const f = fragments[i];
        if (!f || f.collected) return;
        f.collected = true;
        f.mesh.visible = false;
        state.fragments++;
        const k = kingdoms[f.regionIndex];
        k.fragsDone++;
        k.fragEl.textContent = `${k.fragsDone}/${k.fragTotal}`;
      });
    }
    if (data.items) {
      data.items.forEach((c, i) => {
        if (!c) return;
        const it = items[i];
        if (!it || it.collected) return;
        it.collected = true;
        placeItemInstance(it, it.baseY, it.rot, 0);
      });
    }
    if (data.placedBuilds) {
      for (const pb of data.placedBuilds) {
        const b = BUILDS.find((x) => x.id === pb.id);
        if (!b) continue;
        const y = terrainHeight(pb.x, pb.z);
        b.place(pb.x, pb.z, y);
        placedBuilds.push(pb);
        const ob = { x: pb.x, z: pb.z, r: 0.7 };
        obstacles.push(ob);
        indexObstacle(ob);
      }
    }
    if (data.pos) {
      state.pos.set(data.pos.x, data.pos.y, data.pos.z);
    }
    if (typeof data.facing === 'number') state.facing = data.facing;
    if (typeof data.thirdPerson === 'boolean') {
      state.thirdPerson = data.thirdPerson;
      refreshViewBtn();
    }
    if (data.achievements) Object.assign(achievements, data.achievements);
    if (data.visited) data.visited.forEach((v) => visitedRealms.add(v));
    if (typeof data.dayPhase === 'number') dayPhase = data.dayPhase;
    countEl.textContent = String(state.collected);
    countFragEl.textContent = String(state.fragments);
    countGuardEl.textContent = String(state.spoken);
  } catch {}
}

/* autosave periódico */
setInterval(saveProgress, 15000);

loadProgress();
refreshBag();
refreshCraft();
refreshTool();
if (coinCountEl) coinCountEl.textContent = String(wallet.coins);

/* ---------- Preferências do jogador ---------- */
let soundOn = true;
let showFps = true;
try {
  soundOn = localStorage.getItem('sete-reinos-som') !== '0';
  showFps = localStorage.getItem('sete-reinos-fps') !== '0';
} catch {
  /* navegador sem armazenamento */
}

/* ---------- Telas: menu, carregamento, configurações e sobre ---------- */
const bootEl = document.getElementById('bootScreen');
const menuEl = document.getElementById('mainMenu');
const loadEl = document.getElementById('loadingScreen');
const loadFillEl = document.getElementById('loadFill');
const loadPercentEl = document.getElementById('loadPercent');
const loadStatusEl = document.getElementById('loadStatus');
const subEl = document.getElementById('subScreen');
const subTitleEl = document.getElementById('subTitle');
const subBodyEl = document.getElementById('subBody');
const fpsEl = document.getElementById('fps');
const VERSION = '5.4.0';

function setLoad(pct, status) {
  const p = Math.max(0, Math.min(100, Math.round(pct)));
  if (loadFillEl) loadFillEl.style.width = `${p}%`;
  if (loadPercentEl) loadPercentEl.textContent = `${p}%`;
  if (status && loadStatusEl && loadStatusEl.textContent !== status) loadStatusEl.textContent = status;
}

function showSub(title, html) {
  subTitleEl.textContent = title;
  subBodyEl.innerHTML = html;
  subEl.classList.remove('hidden');
}

function hideSub() {
  subEl.classList.add('hidden');
}

const SETTINGS_HTML =
  '<div class="set-row"><span>Som</span><button id="setSom" type="button">Ligado</button></div>' +
  '<div class="set-row"><span>Mostrar FPS</span><button id="setFps" type="button">Ligado</button></div>' +
  '<div class="set-row"><span>Limite de FPS</span><button id="setLimit" type="button">30</button></div>' +
  '<div class="set-row"><span>Nitidez</span><button id="setSharp" type="button">1</button></div>' +
  '<div class="set-row"><span>Qualidade</span><button id="setQual" type="button">Auto</button></div>' +
  '<p>O jogo abre em primeira pessoa. Use o botão de visão para olhar em terceira pessoa.</p>' +
  '<p>No celular: direcional para andar, Salto para pular e arraste a tela para olhar. Perto de pessoas e árvores aparece o botão Falar/Coletar.</p>';

function paintSettings() {
  const som = subBodyEl.querySelector('#setSom');
  const fpss = subBodyEl.querySelector('#setFps');
  const lim = subBodyEl.querySelector('#setLimit');
  const shp = subBodyEl.querySelector('#setSharp');
  const qua = subBodyEl.querySelector('#setQual');
  if (lim) lim.textContent = String(fpsLimit);
  if (shp) shp.textContent = String(pixelCap);
  if (qua) qua.textContent = qualityMode === 'auto' ? 'Auto' : qualityMode === 'high' ? 'Alta' : 'Baixa';
  if (!som || !fpss) return;
  som.textContent = soundOn ? 'Ligado' : 'Desligado';
  som.classList.toggle('off', !soundOn);
  fpss.textContent = showFps ? 'Ligado' : 'Desligado';
  fpss.classList.toggle('off', !showFps);
}

function openSettings() {
  showSub('Configurações', SETTINGS_HTML);
  paintSettings();
  subBodyEl.querySelector('#setSom').addEventListener('click', () => {
    soundOn = !soundOn;
    try {
      localStorage.setItem('sete-reinos-som', soundOn ? '1' : '0');
    } catch {}
    if (!soundOn) {
      try {
        if (windNode) windNode.gain.gain.value = 0;
        if (ambientOsc) ambientOsc.stop();
        ambientOsc = null;
      } catch {}
      lastRealmSound = '';
    } else {
      ensureAudio();
      if (windNode) windNode.gain.gain.value = 0.05;
    }
    paintSettings();
  });
  subBodyEl.querySelector('#setFps').addEventListener('click', () => {
    showFps = !showFps;
    try {
      localStorage.setItem('sete-reinos-fps', showFps ? '1' : '0');
    } catch {}
    paintSettings();
  });
  const limitBtn = subBodyEl.querySelector('#setLimit');
  if (limitBtn)
    limitBtn.addEventListener('click', () => {
      fpsLimit = fpsLimit === 30 ? 60 : 30;
      try {
        localStorage.setItem('sete-reinos-limite', String(fpsLimit));
      } catch {}
      paintSettings();
    });
  const sharpBtn = subBodyEl.querySelector('#setSharp');
  if (sharpBtn)
    sharpBtn.addEventListener('click', () => {
      const opts = IS_TOUCH ? [1, 1.25, 1.5] : [1, 1.5];
      const i = opts.indexOf(pixelCap);
      pixelCap = opts[(i + 1) % opts.length];
      try {
        localStorage.setItem('sete-reinos-nitidez', String(pixelCap));
      } catch {}
      applyPixelRatio();
      paintSettings();
    });
  const qualBtn = subBodyEl.querySelector('#setQual');
  if (qualBtn)
    qualBtn.addEventListener('click', () => {
      qualityMode = qualityMode === 'auto' ? 'high' : qualityMode === 'high' ? 'low' : 'auto';
      try {
        localStorage.setItem('sete-reinos-qualidade', qualityMode);
      } catch {}
      /* Limpa o nível salvo ao trocar de modo */
      try { localStorage.removeItem('sete-reinos-perf'); } catch {}
      location.reload();
    });
}

function openAbout() {
  showSub(
    'Sobre',
    '<p><b>Sete Reinos</b> é um jogo 3D de aventura. Você viaja por sete reinos, recolhe cristais,' +
      ' conversa com os guardiões e junta os fragmentos escondidos no continente.</p>' +
      '<p>Cada reino tem vilas com ruas, uma capital com castelo e cavaleiros, uma loja e animais selvagens.' +
      ' No sul de Taracha fica uma selva de árvores altas.</p>' +
      `<p>Versão ${VERSION} · feito por <b>ideiaslab</b><br />` +
      '<a href="https://www.ideiaslab.com.br" target="_blank" rel="noopener">ideiaslab.com.br</a></p>' +
      '<p>O progresso é salvo no aparelho. Atualizar o jogo por cima mantém o save.</p>'
  );
}

function quitGame() {
  try {
    if (window.SeteReinosApp && typeof window.SeteReinosApp.sair === 'function') {
      window.SeteReinosApp.sair();
      return;
    }
  } catch {}
  try {
    window.close();
  } catch {}
  setTimeout(() => {
    showSub(
      'Sair do Jogo',
      '<p>O navegador não deixa o jogo fechar a própria aba. Feche a aba para sair.</p>' +
        '<p>No celular, use o botão Voltar do aparelho.</p>' +
        '<p><b>Até logo!</b></p>'
    );
  }, 400);
}

/* ---------- Pré-carga: deixa o continente pronto antes de jogar ---------- */
function warmView(x, z, yaw) {
  state.pos.set(x, terrainHeight(x, z) + 1.2, z);
  updatePropLOD();
  const eye = state.pos.y + 1.6;
  camera.position.set(x, eye, z);
  camera.lookAt(x - Math.sin(yaw) * 8, eye - 0.5, z - Math.cos(yaw) * 8);
  camera.updateMatrixWorld(true);
  renderer.shadowMap.needsUpdate = true;
  if (composer && bloomOn) composer.render();
  else renderer.render(scene, camera);
}

async function preloadContinente() {
  const startPos = state.pos.clone();
  const startPhase = dayPhase;
  const villas = villageCenters.slice();
  const passos = [
    [
      'Preparando a névoa',
      () => {
        mistApplied = true;
        applyFogMist();
      },
    ],
    [
      'Compilando os materiais',
      () => {
        camera.position.set(startPos.x, startPos.y + 1.6, startPos.z);
        camera.lookAt(startPos.x, startPos.y + 1.6, startPos.z - 10);
        renderer.compile(scene, camera);
      },
    ],
    [
      'Carregando o terreno',
      () => {
        for (let i = 0; i < 8; i++) {
          const a = (i / 8) * TAU;
          warmView(startPos.x + Math.cos(a) * 120, startPos.z + Math.sin(a) * 120, a + Math.PI);
        }
      },
    ],
    [
      'Carregando as vilas',
      () => {
        for (const v of villas) warmView(v.x + 26, v.z + 26, Math.PI * 0.75);
      },
    ],
    [
      'Carregando os reinos',
      () => {
        for (const k of kingdoms) warmView(k.x + 18, k.z + 18, Math.PI * 0.75);
      },
    ],
    [
      'Carregando a selva',
      () => {
        warmView(JUNGLE.x, JUNGLE.z + JUNGLE.r * 0.5, Math.PI);
      },
    ],
    [
      'Acordando os animais',
      () => {
        for (let i = 0; i < 4; i++) {
          updateAnimals(0.05, i * 0.7);
          updateKnights(0.05, i * 0.7);
          updateNPCs(0.05, i * 0.7);
        }
      },
    ],
    [
      'Preparando as sombras',
      () => {
        renderer.shadowMap.needsUpdate = true;
        warmView(startPos.x, startPos.z, camYaw);
      },
    ],
    [
      'Preparando o brilho da noite',
      () => {
        dayPhase = 0.86;
        bloomOn = true;
        buildComposer();
        if (villas[0]) warmView(villas[0].x + 20, villas[0].z + 20, Math.PI * 0.75);
        else warmView(startPos.x, startPos.z, camYaw);
      },
    ],
    [
      'Desenhando o mapa',
      () => {
        mapMode = 'reinos';
        drawMinimap();
        mapMode = 'biomas';
        drawMinimap();
        mapMode = 'reinos';
        if (mapModeBtn) mapModeBtn.textContent = 'Mapa: Reinos';
      },
    ],
    [
      'Voltando para o ponto de partida',
      () => {
        dayPhase = startPhase;
        state.pos.copy(startPos);
        state.vy = 0;
        state.onGround = true;
        warmView(startPos.x, startPos.z, camYaw);
      },
    ],
  ];

  for (let i = 0; i < passos.length; i++) {
    setLoad((i / passos.length) * 97, `${passos[i][0]}…`);
    await nextPaint();
    try {
      passos[i][1]();
    } catch (e) {
      console.warn('pré-carga:', passos[i][0], e);
    }
    await nextPaint();
  }
  setLoad(100, 'Pronto');
  await nextPaint();

  state.pos.copy(startPos);
  state.vy = 0;
  state.onGround = true;
  dayPhase = startPhase;
  bloomOn = false;
  camYaw = 0;
  camHeight = 7;
  camDist = 15;
  state.active = true;
  loadEl.classList.add('hidden');
  document.body.classList.remove('booting');
  lockLandscape();
  animate();
}

let gameStarted = false;

function startGame() {
  if (gameStarted) return;
  gameStarted = true;
  hideSub();
  ensureAudio();
  lockLandscape();
  menuEl.classList.add('hidden');
  loadEl.classList.remove('hidden');
  setLoad(0, 'Preparando…');
  preloadContinente().catch((e) => {
    console.warn('pré-carga falhou', e);
    loadEl.classList.add('hidden');
    document.body.classList.remove('booting');
    state.active = true;
    animate();
  });
}

document.getElementById('playBtn').addEventListener('click', startGame);
document.getElementById('settingsBtn').addEventListener('click', openSettings);
document.getElementById('aboutBtn').addEventListener('click', openAbout);
document.getElementById('quitBtn').addEventListener('click', quitGame);
document.getElementById('subClose').addEventListener('click', hideSub);
if (fpsEl) fpsEl.style.display = 'none';

/* O mundo está montado: troca a tela de abertura pelo menu */
bootEl.classList.add('hidden');
menuEl.classList.remove('hidden');
}

bootGame().catch((e) => {
  console.error('falha ao iniciar o jogo', e);
  const t = document.getElementById('bootText');
  if (t) t.textContent = 'Não consegui iniciar o jogo. Abra de novo.';
});
