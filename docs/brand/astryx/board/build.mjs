import { build } from 'esbuild';
import { writeFile } from 'node:fs/promises';
const result = await build({
  entryPoints: ['Board.tsx'], outfile: 'board.js', bundle: true, minify: true, write: false,
  loader: { '.svg': 'dataurl' },
  define: { 'process.env.NODE_ENV': '"production"' },
  jsx: 'automatic', target: 'es2022', legalComments: 'inline',
});
const css = result.outputFiles.find(f => f.path.endsWith('.css'))?.text ?? '';
const js = result.outputFiles.find(f => f.path.endsWith('.js'))?.text ?? '';
const app = `<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>uSentry logo options | Astryx</title>
<style>${css.replace(/<\/style/gi, '<\\/style')}</style></head>
<body><main id="board"></main><script>${js.replace(/<\/script/gi, '<\\/script')}</script></body></html>`;
await writeFile('board.html', app);
console.log('wrote board.html', app.length, 'bytes');
