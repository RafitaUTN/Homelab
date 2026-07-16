const fs = require('fs');
const content = fs.readFileSync('/app/.next/server/pages/index.js', 'utf8');

// Find module 94691
const idx = content.indexOf('94691:');
if (idx >= 0) {
  const start = idx;
  const end = Math.min(content.length, start + 1500);
  console.log('Module 94691:', content.substring(start, end));
} else {
  console.log('Module 94691 not found');
}
