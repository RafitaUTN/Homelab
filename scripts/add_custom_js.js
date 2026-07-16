const fs = require('fs');
let content = fs.readFileSync('/app/.next/server/pages/index.js', 'utf8');

// Find the custom.css link in the rendered HTML and add custom.js after it
// The custom.css link looks like: href="/api/config/custom.css"
const searchStr = 'href=\"/api/config/custom.css\"';
const replaceStr = 'href=\"/api/config/custom.css\"/><script defer src=\"/api/config/custom.js\"></script>';

if (content.includes(searchStr)) {
  content = content.replace(searchStr, replaceStr);
  fs.writeFileSync('/app/.next/server/pages/index.js', content, 'utf8');
  console.log('SUCCESS: Added custom.js script to index page');
} else {
  console.log('ERROR: Could not find custom.css reference in index.js');
}
