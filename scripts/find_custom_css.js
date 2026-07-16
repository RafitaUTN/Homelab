const fs = require('fs');
let content = fs.readFileSync('/app/.next/server/pages/index.js', 'utf8');
// Search for custom.css reference
const idx = content.indexOf('custom.css');
if (idx >= 0) {
  const ctx = content.substring(Math.max(0, idx - 100), idx + 100);
  console.log('Context:', ctx);
} else {
  console.log('custom.css not found in index.js');
}
// Also search in the _app chunk
const appChunk = fs.readFileSync('/app/.next/static/chunks/pages/_app-24c2b3b505e9562c.js', 'utf8');
const idx2 = appChunk.indexOf('custom.css');
if (idx2 >= 0) {
  const ctx2 = appChunk.substring(Math.max(0, idx2 - 100), idx2 + 100);
  console.log('\nFound in _app chunk:', ctx2);
}
// Search in the main index chunk
const mainChunk = fs.readFileSync('/app/.next/static/chunks/pages/index-a5941d91a7f6e37f.js', 'utf8');
const idx3 = mainChunk.indexOf('custom.css');
if (idx3 >= 0) {
  const ctx3 = mainChunk.substring(Math.max(0, idx3 - 100), idx3 + 100);
  console.log('\nFound in index chunk:', ctx3);
}
