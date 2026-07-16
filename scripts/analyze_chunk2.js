const fs = require('fs');
const content = fs.readFileSync('/app/.next/static/chunks/3311.1d5cdf94f76ddbaa.js', 'utf8');
// Extract strings that look like metric labels
const matches = content.match(/"([A-Z][A-Za-z\s]{1,20})"/g) || [];
const seen = new Set();
for (const m of matches) {
  const val = m.replace(/^"/, '').replace(/"$/, '');
  if (['CPU','MEM','Uptime','Network','Download','Upload','Recibido','Transmitido','Percent'].some(x => val.includes(x))) {
    if (!seen.has(val)) {
      seen.add(val);
      console.log(val);
    }
  }
}
