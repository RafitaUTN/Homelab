import re
with open('/app/.next/static/chunks/3311.1d5cdf94f76ddbaa.js') as f:
    c = f.read()
for m in re.findall(r'className:"([^"]*)"', c):
    if any(x in m.lower() for x in ['percent','stat','metric','mb-2','text-xs']):
        if len(m) < 50:
            print(m)
