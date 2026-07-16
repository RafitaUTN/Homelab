const fs = require('fs');

function searchFile(filepath) {
  try {
    const content = fs.readFileSync(filepath, 'utf8');
    const idx = content.indexOf('custom.css');
    if (idx >= 0) {
      const ctx = content.substring(Math.max(0, idx - 150), idx + 150);
      console.log('FOUND in ' + filepath);
      console.log('Context:', ctx, '\n');
      return true;
    }
  } catch(e) {}
  return false;
}

const appChunk = '/app/.next/static/chunks/pages/_app-24c2b3b505e9562c.js';
const indexChunk = '/app/.next/static/chunks/pages/index-a5941d91a7f6e37f.js';
const frameworkChunk = '/app/.next/static/chunks/framework-822448c3a836f0f5.js';
const mainChunk = '/app/.next/static/chunks/main-b5e936807838a5d0.js';

[appChunk, indexChunk, frameworkChunk, mainChunk].forEach(f => {
  if (!searchFile(f)) {
    console.log('NOT in ' + f);
  }
});
