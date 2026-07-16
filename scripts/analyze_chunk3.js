const fs = require('fs');
const content = fs.readFileSync('/app/.next/static/chunks/3311.1d5cdf94f76ddbaa.js', 'utf8');
// Look for render structure patterns
const pos = content.indexOf('cpu_percent');
console.log('cpu_percent at position:', pos);
// Get context around cpu_percent
const start = Math.max(0, pos - 300);
const end = Math.min(content.length, pos + 500);
const ctx = content.substring(start, end);
// Print as readable
console.log('Context:', ctx);
