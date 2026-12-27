import fs from 'node:fs';
import path from 'node:path';

/* Junta JS e CSS no HTML: o APK abre o jogo direto de file:///android_asset */
const dist = 'dist';
const out = 'android/assets';
fs.mkdirSync(out, { recursive: true });

let html = fs.readFileSync(path.join(dist, 'index.html'), 'utf8');

html = html.replace(/<link[^>]+rel="stylesheet"[^>]*>/g, (tag) => {
  const m = tag.match(/href="([^"]+)"/);
  if (!m) return tag;
  const css = fs.readFileSync(path.join(dist, m[1].replace(/^\//, '')), 'utf8');
  return `<style>\n${css}\n</style>`;
});

html = html.replace(/<script[^>]+src="([^"]+)"[^>]*><\/script>/g, (tag, src) => {
  const js = fs.readFileSync(path.join(dist, src.replace(/^\//, '')), 'utf8');
  return `<script type="module">\n${js.replace(/<\/script/gi, '<\\/script')}\n</script>`;
});

html = html.replace(/<script type="module" crossorigin/g, '<script type="module"');

fs.writeFileSync(path.join(out, 'index.html'), html);
const kb = (fs.statSync(path.join(out, 'index.html')).size / 1024).toFixed(0);
console.log(`APK assets prontos: android/assets/index.html (${kb} kB)`);
