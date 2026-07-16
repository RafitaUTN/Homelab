const fs = require('fs');
const filepath = '/app/.next/server/pages/_document.js';
let content = fs.readFileSync(filepath, 'utf8');

// Revert first - find the broken href and restore it
const brokenHref = 'href:"/api/config/custom.css"/><script defer src="/api/config/custom.js"></script><link rel="stylesheet" href="/api/config/custom",as:"style"}),(0,d.jsx)("link",{rel:"stylesheet",href:"/api/config/custom.css"})';
const originalHref = 'href:"/api/config/custom.css",as:"style"}),(0,d.jsx)("link",{rel:"stylesheet",href:"/api/config/custom.css"})';

if (content.includes(brokenHref)) {
  content = content.replace(brokenHref, originalHref);
  console.log('Reverted broken href');
}

// Now add the script tag after the stylesheet link
const searchTarget = 'href:"/api/config/custom.css"})';
const scriptTag = 'href:"/api/config/custom.css"}),(0,d.jsx)("script",{defer:true,src:"/api/config/custom.js"})';

if (content.includes(searchTarget)) {
  // Find the last occurrence (there should be two - one for preload, one for stylesheet)
  // We want to add after the stylesheet one, which is the second occurrence
  const idx = content.lastIndexOf(searchTarget);
  content = content.substring(0, idx + searchTarget.length) + 
            scriptTag.substring(searchTarget.length) + 
            content.substring(idx + searchTarget.length);
  
  fs.writeFileSync(filepath, content, 'utf8');
  console.log('SUCCESS: Added custom.js script tag');
} else {
  console.log('ERROR: Could not find target string');
}

// Verify
const verify = fs.readFileSync(filepath, 'utf8');
if (verify.includes('custom.js')) {
  console.log('VERIFIED: custom.js found in _document.js');
}
