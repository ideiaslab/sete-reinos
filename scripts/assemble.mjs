import fs from 'node:fs';
import path from 'node:path';

/* Junta JS e CSS no HTML: o aplicativo abre o jogo direto de file:///android_asset */
const src = process.argv[2] || 'dist';
const outFile = process.argv[3] || 'android/assets/index.html';

let html = fs.readFileSync(path.join(src, 'index.html'), 'utf8');
const read = (p) => fs.readFileSync(path.join(src, p.replace(/^\//, '')), 'utf8');

html = html.replace(/<link[^>]+rel="stylesheet"[^>]*>/g, (tag) => {
  const m = tag.match(/href="([^"]+)"/);
  return m ? `<style>\n${read(m[1])}\n</style>` : tag;
});

html = html.replace(/<script[^>]+src="([^"]+)"[^>]*><\/script>/g, (tag, file) => {
  const js = read(file).replace(/<\/script/gi, '<\\/script');
  return `<script type="module">\n${js}\n</script>`;
});

fs.mkdirSync(path.dirname(outFile), { recursive: true });
fs.writeFileSync(outFile, html);
console.log(`HTML pronto: ${outFile} (${(fs.statSync(outFile).size / 1024).toFixed(0)} kB)`);
