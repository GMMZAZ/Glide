const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const dir = process.argv[2] || path.join(__dirname,'..','Glide Tabs');
const read = file => fs.readFileSync(path.join(dir,file),'utf8');
const manifest = JSON.parse(read('manifest.json'));
const html = read(manifest.action.default_popup);
const style = html.match(/<link rel="stylesheet" href="([^"]+)"/);
assert(style, 'Falta el enlace a la hoja de estilos');
const css = read(style[1]);
assert.doesNotMatch(css, /<!doctype|<\/?(?:html|head|body|script)\b/i);
for (const selector of [':root','body','header','.switch','.pad','.gain','button']) {
  assert(css.includes(selector), 'Falta el estilo '+selector);
}
assert.equal(css.split('{').length,css.split('}').length);
for (const [,file] of html.matchAll(/src="([^"]+)"/g)) assert(fs.existsSync(path.join(dir,file)));
console.log('OK: estilos base, controles, sensibilidad y archivos del panel');
