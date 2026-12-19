// Use the very same bundled game offline. No file-scheme fetches, server or CDN.
import { readFileSync, readdirSync, writeFileSync, mkdirSync } from 'node:fs'
const read = name => readFileSync('dist/' + name, 'utf8')
const assets = {}
for (const file of readdirSync('dist/images')) {
  const ext = file.split('.').pop()
  assets[file] = 'data:image/' + ext + ';base64,' + readFileSync('dist/images/' + file).toString('base64')
}
const src = read('index.html')
const js = read(src.match(/<script[^>]*src="([^"]+)"/)[1])
const css = read(src.match(/<link rel="stylesheet"[^>]*href="([^"]+)"/)[1])
const html = src.replace(/<link rel="stylesheet"[^>]*>/, () => '<style>' + css + '</style>')
  .replace(/<script[^>]*src="[^"]+"><\/script>/, () => '<script>window.__epArt=' + JSON.stringify(assets) + '</script><script type="module">' + js.replaceAll(/<\/script/gi, '<\\/script') + '</script>')
mkdirSync('release', {recursive:true})
writeFileSync('release/未尽之诗·第九阅览室.html', html)
console.log('独立网页已生成', (Buffer.byteLength(html)/1048576).toFixed(1), 'MiB')
