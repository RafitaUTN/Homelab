const fs = require('fs');
const content = fs.readFileSync('/app/.next/static/chunks/3311.1d5cdf94f76ddbaa.js', 'utf8');
const matches = content.match(/className:"([^"]*)"/g) || [];
const seen = new Set();
for (const m of matches) {
  const val = m.replace(/^className:"/, '').replace(/"$/, '');
  if (['percent','stat','metric','text-xs','mb-2'].some(x => val.toLowerCase().includes(x))) {
    if (val.length < 50 && !seen.has(val)) {
      seen.add(val);
      console.log(val);
    }
  }
}
