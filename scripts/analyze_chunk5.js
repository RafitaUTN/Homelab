const fs = require('fs');
const content = fs.readFileSync('/app/.next/server/pages/index.js', 'utf8');
// Find where module 56989 is defined - look for "56989:" pattern near function definitions
const regex = /56989:\([^)]+\)=>/;
const match = content.match(regex);
if (match) {
  console.log('Found module 56989 definition');
  const idx = content.indexOf('56989:');
  const start = idx;
  const end = Math.min(content.length, start + 3000);
  console.log(content.substring(start, end));
} else {
  console.log('Trying alternate approach...');
  // Find all module definitions
  const idx = content.indexOf('56989');
  console.log('56989 first at', idx, ':', content.substring(Math.max(0,idx-10), idx+100));
}
