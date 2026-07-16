const fs = require('fs');
const content = fs.readFileSync('/app/.next/server/pages/index.js', 'utf8');
// Find module 56989 definition
const pos = content.indexOf('56989');
if (pos >= 0) {
  const start = Math.max(0, pos - 50);
  const end = Math.min(content.length, pos + 500);
  console.log('Module 56989 context:', content.substring(start, end));
} else {
  console.log('Module 56989 not found directly');
}
// Search for StatsDocker related code
['StatsDocker','statsDocker','containerStats','ContainerStats','dockerStats','DockerStats'].forEach(s => {
  const p = content.indexOf(s);
  if (p >= 0) {
    console.log('\nFound', s, 'at', p, ':', content.substring(Math.max(0,p-30), p+100));
  }
});
