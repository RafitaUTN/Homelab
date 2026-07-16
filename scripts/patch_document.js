const fs = require('fs');
const filepath = '/app/.next/server/pages/_document.js';
let content = fs.readFileSync(filepath, 'utf8');

const searchStr = 'custom.css';
if (content.includes(searchStr)) {
  const modified = content.replace(
    /(custom\.css)/g,
    'custom.css"/><script defer src="/api/config/custom.js"></script><script defer src="/api/config/custom'
  );
  
  // That replacement was too aggressive. Let me be more precise.
  // Find the actual custom.css reference and add script after
  const idx = content.indexOf('custom.css');
  const before = content.substring(0, idx + 'custom.css'.length);
  const after = content.substring(idx + 'custom.css'.length);
  const newContent = before + '"/><script defer src="/api/config/custom.js"></script><link rel="stylesheet" href="/api/config/custom' + after;
  
  fs.writeFileSync(filepath, newContent, 'utf8');
  console.log('SUCCESS: Patched _document.js');
  
  // Verify
  const verify = fs.readFileSync(filepath, 'utf8');
  if (verify.includes('custom.js')) {
    console.log('VERIFIED: custom.js is now in _document.js');
  }
} else {
  console.log('ERROR: custom.css not found in _document.js');
}
