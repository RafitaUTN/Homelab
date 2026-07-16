#!/usr/bin/env python3
import json
print(json.dumps(json.load(open("/opt/homelab/volumes/threadfin/settings.json")).get("filter"), indent=2, ensure_ascii=False))
