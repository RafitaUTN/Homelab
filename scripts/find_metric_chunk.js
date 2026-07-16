const fs = require('fs');
// The main pages/_app chunk likely contains shared components
const appChunk = fs.readFileSync('/app/.next/static/chunks/pages/_app-24c2b3b505e9562c.js', 'utf8');
// Search for service-block
const pos = appChunk.indexOf('service-block');
if (pos >= 0) {
  console.log('Found in _app chunk at', pos);
  const ctx = appChunk.substring(Math.max(0,pos-200), pos+200);
  console.log('Context:', ctx);
}

// Also search in the main chunk
const mainChunk = fs.readFileSync('/app/.next/static/chunks/pages/index-a5941d91a7f6e37f.js', 'utf8');
const pos2 = mainChunk.indexOf('service-block');
if (pos2 >= 0) {
  console.log('\nFound in index chunk at', pos2);
  const ctx2 = mainChunk.substring(Math.max(0,pos2-200), pos2+100);
  console.log('Context:', ctx2);
}
