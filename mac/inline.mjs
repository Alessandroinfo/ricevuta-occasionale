// Trasforma la build di Vite in un unico index.html autonomo (JS, CSS, icona e font inclusi),
// così l'app si apre da file locale senza server e senza rete.
//   node mac/inline.mjs <cartella-build> <file-output.html>
import fs from "node:fs";
import path from "node:path";

const [dir, out] = process.argv.slice(2);
let html = fs.readFileSync(path.join(dir, "index.html"), "utf8");
const read = rel => fs.readFileSync(path.join(dir, rel.replace(/^\.?\//, "")));
const svgUri = "data:image/svg+xml;base64," + read("favicon.svg").toString("base64");

// Font della firma "scritta": scaricato una volta e incluso nel file.
async function inlineFonts(css) {
  const m = css.match(/@import\s*(?:url\()?["']?(https:\/\/fonts\.googleapis\.com\/[^"')]+)["']?\)?\s*;?/);
  if (!m) return css;
  const ua = { headers: { "User-Agent": "Mozilla/5.0 (Macintosh) AppleWebKit/537.36 Chrome/120 Safari/537.36" } };
  let face = await (await fetch(m[1], ua)).text();
  for (const [, url] of [...face.matchAll(/url\((https:[^)]+)\)/g)]) {
    const buf = Buffer.from(await (await fetch(url, ua)).arrayBuffer());
    face = face.replace(url, "data:font/woff2;base64," + buf.toString("base64"));
  }
  return css.replace(m[0], "") + "\n" + face;
}

for (const [tag, href] of [...html.matchAll(/<link rel="stylesheet"[^>]*href="([^"]+)"[^>]*>/g)]) {
  const css = await inlineFonts(read(href).toString("utf8"));
  html = html.replace(tag, () => `<style>\n${css}\n</style>`);
}
for (const [tag, src] of [...html.matchAll(/<script type="module"[^>]*src="([^"]+)"[^>]*><\/script>/g)]) {
  const js = read(src).toString("utf8").replace(/\.\/favicon\.svg/g, svgUri).replace(/<\/script/gi, "<\\/script");
  html = html.replace(tag, () => `<script type="module">\n${js}\n</script>`);
}
html = html.replace(/href="\.?\/?favicon\.svg"/, `href="${svgUri}"`);
if (/src="\.\/assets|href="\.\/assets|fonts\.googleapis/.test(html)) throw new Error("risorse esterne rimaste nel file");
fs.writeFileSync(out, html);
console.log(`✔ ${out} (${Math.round(html.length / 1024)} KB)`);
