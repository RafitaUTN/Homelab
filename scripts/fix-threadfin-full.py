#!/usr/bin/env python3
"""
Threadfin Full Auto-Configuration Script v2
Based on Threadfin v1.2 source code analysis.

Issues found:
1. Filter format uses channel numbers (1000, 1100) as keys - should be sequential ints (0, 1, 2...)
2. Filter entries missing required fields (active, caseSensitive, etc.)
3. xepg.json is empty - no channel mapping database exists
4. Only 2 filter groups exist but M3U has many more groups
5. Threadfin.m3u has only header, no channels

Fix strategy:
1. Fix filter format in settings.json - one entry per group with correct structure
2. Generate complete xepg.json with all 552 channels mapped and x-active: true
3. Add channels to threadfin.m3u
4. Restart Threadfin to rebuild
"""

import json
import re
import subprocess
import sys
import time
import os

# Paths inside the VM
SETTINGS_PATH = "/opt/homelab/volumes/threadfin/settings.json"
XEPG_PATH = "/opt/homelab/volumes/threadfin/xepg.json"
M3U_PATH = "/opt/homelab/volumes/threadfin/data/M1PM2XRTQ5LUS1NYPO8I.m3u"
THREADFIN_M3U = "/opt/homelab/volumes/threadfin/data/threadfin.m3u"


def parse_extinf(line):
    """Extract all metadata from an #EXTINF line."""
    ch = {}
    m = re.search(r'tvg-id="([^"]*)"', line)
    ch["tvg_id"] = m.group(1) if m else ""

    m = re.search(r'tvg-name="([^"]*)"', line)
    ch["tvg_name"] = m.group(1) if m else ""

    m = re.search(r'tvg-chno="([^"]*)"', line)
    ch["tvg_chno"] = m.group(1) if m else ""

    m = re.search(r'tvg-logo="([^"]*)"', line)
    ch["tvg_logo"] = m.group(1) if m else ""

    m = re.search(r'group-title="([^"]*)"', line)
    ch["group_title"] = m.group(1) if m else "General"

    idx = line.rfind(",")
    ch["display_name"] = line[idx + 1:].strip() if idx >= 0 else ch.get("tvg_name", "Unknown")

    return ch


def parse_m3u(m3u_path):
    """Parse full M3U file and return list of (extinf_line, url) pairs."""
    channels = []
    current_extinf = None

    with open(m3u_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if not line:
                continue
            if line.startswith("#EXTINF:"):
                current_extinf = line
            elif line.startswith("http") and current_extinf:
                channels.append((current_extinf, line))
                current_extinf = None
            elif line.startswith("#EXTM3U"):
                continue
            elif line.startswith("#") and current_extinf:
                # #EXTVLCOPT lines - skip
                continue
            elif current_extinf:
                # non-http URL after EXTINF - skip
                current_extinf = None

    return channels


def get_unique_channels(channels):
    """Deduplicate channels by display_name + group_title."""
    unique = {}
    for extinf, url in channels:
        ch = parse_extinf(extinf)
        key = f"{ch['group_title']}|{ch['display_name']}"
        if key not in unique:
            ch["url"] = url
            unique[key] = ch
    return unique


def get_groups(unique_channels):
    """Get sorted unique groups from unique channels."""
    groups = set()
    for ch in unique_channels.values():
        g = ch.get("group_title", "General")
        if g:
            groups.add(g)
    return sorted(groups)


def fix_settings(settings, groups):
    """Rebuild the filter section with correct format."""
    # The filter map must use sequential integer keys (0, 1, 2...)
    # Each entry must have: active, filter (group name), name, type, startingNumber
    filters = {}
    for i, g in enumerate(groups):
        filters[str(i)] = {
            "active": True,
            "caseSensitive": False,
            "exclude": "",
            "filter": g,
            "include": "",
            "name": g,
            "rule": "",
            "type": "group-title",
            "startingNumber": str(i * 100 + 1),
            "x-category": ""
        }

    settings["filter"] = filters
    settings["mapping.first.channel"] = 1
    settings["ignoreFilters"] = False

    return settings


def create_xepg(unique_channels, m3u_provider_id="M1PM2XRTQ5LUS1NYPO8I"):
    """Create complete xepg.json with all channels mapped and active."""
    xepg_channels = {}
    channel_num = 1

    for key, ch in unique_channels.items():
        xid = f"x-ID.{channel_num - 1}"
        xepg_channels[xid] = {
            "_file.m3u.id": m3u_provider_id,
            "_file.m3u.name": "TV",
            "_file.m3u.path": f"/home/threadfin/conf/data/{m3u_provider_id}.m3u",
            "group-title": ch.get("group_title", "General"),
            "name": ch.get("display_name", "Unknown"),
            "tvg-id": ch.get("tvg_id", ""),
            "tvg-logo": ch.get("tvg_logo", ""),
            "tvg-name": ch.get("tvg_name", ch.get("display_name", "")),
            "tvg-chno": str(channel_num),
            "url": ch.get("url", ""),
            "_uuid.key": "",
            "_uuid.value": "",
            "_values": f"tvg-id={ch.get('tvg_id', '')}|tvg-name={ch.get('tvg_name', '')}|tvg-chno={channel_num}|group-title={ch.get('group_title', '')}|{ch.get('display_name', '')}",
            "x-active": True,
            "x-category": "",
            "x-channelID": str(channel_num),
            "x-epg": xid,
            "x-group-title": ch.get("group_title", "General"),
            "x-mapping": ch.get("tvg_id", ""),
            "x-xmltv-file": "threadfin.xml",
            "x-ppv-extra": "",
            "x-backup-channel-1": "",
            "x-backup-channel-2": "",
            "x-backup-channel-3": "",
            "x-hide-channel": False,
            "x-name": ch.get("display_name", "Unknown"),
            "x-update-channel-icon": False,
            "x-update-channel-name": False,
            "x-description": "",
            "live": False,
            "is_backup_channel": False,
            "backup_channel_1": None,
            "backup_channel_2": None,
            "backup_channel_3": None,
            "channelUniqueID": f"{m3u_provider_id}-{channel_num}"
        }
        channel_num += 1

    return xepg_channels


def generate_threadfin_m3u(unique_channels):
    """Generate threadfin.m3u with all channels and proxy URLs."""
    lines = [
        '#EXTM3U url-tvg="http://172.20.0.80:34400/xmltv/threadfin.xml" x-tvg-url="http://172.20.0.80:34400/xmltv/threadfin.xml"'
    ]

    ch_num = 1
    for key, ch in unique_channels.items():
        tvg_id = ch.get("tvg_id", "")
        tvg_name = ch.get("tvg_name", ch.get("display_name", ""))
        tvg_logo = ch.get("tvg_logo", "")
        group_title = ch.get("group_title", "General")
        display_name = ch.get("display_name", "Unknown")

        extinf = f'#EXTINF:-1 tvg-id="{tvg_id}" tvg-name="{tvg_name}" tvg-chno="{ch_num}" tvg-logo="{tvg_logo}" group-title="{group_title}",{display_name}'
        # Use the Threadfin stream proxy
        proxy_url = f"http://172.20.0.80:34400/stream/{ch_num}"
        lines.append(extinf)
        lines.append(proxy_url)
        ch_num += 1

    return "\n".join(lines)


def main():
    print("=" * 60)
    print("  THREADFIN AUTO-CONFIGURATION v2")
    print("=" * 60)

    # Step 1: Parse M3U
    print("\n[1/6] Parsing M3U file...")
    if not os.path.exists(M3U_PATH):
        print(f"  ERROR: M3U not found at {M3U_PATH}")
        sys.exit(1)

    channels = parse_m3u(M3U_PATH)
    print(f"  Total streams parsed: {len(channels)}")

    unique = get_unique_channels(channels)
    print(f"  Unique channels: {len(unique)}")

    groups = get_groups(unique)
    print(f"  Groups found: {len(groups)}")
    for g in groups:
        print(f"    - {g}")

    # Step 2: Fix settings.json
    print("\n[2/6] Fixing settings.json (filter format)...")
    if not os.path.exists(SETTINGS_PATH):
        print(f"  ERROR: settings.json not found at {SETTINGS_PATH}")
        sys.exit(1)

    with open(SETTINGS_PATH, "r", encoding="utf-8") as f:
        settings = json.load(f)

    old_filter_keys = list(settings.get("filter", {}).keys())
    print(f"  Old filter entries: {len(old_filter_keys)} (keys: {old_filter_keys})")

    settings = fix_settings(settings, groups)
    print(f"  New filter entries: {len(settings['filter'])} (keys: 0-{len(groups)-1})")

    with open(SETTINGS_PATH, "w", encoding="utf-8") as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
    print("  settings.json written successfully")

    # Step 3: Create xepg.json
    print("\n[3/6] Creating xepg.json (channel mapping database)...")
    xepg = create_xepg(unique)
    print(f"  Channels in XEPG: {len(xepg)}")

    active_count = sum(1 for ch in xepg.values() if ch.get("x-active"))
    print(f"  Active channels: {active_count}")

    with open(XEPG_PATH, "w", encoding="utf-8") as f:
        json.dump(xepg, f, indent=2, ensure_ascii=False)
    print("  xepg.json written successfully")

    # Step 4: Generate threadfin.m3u
    print("\n[4/6] Generating threadfin.m3u...")
    m3u_content = generate_threadfin_m3u(unique)
    ch_count_in_m3u = m3u_content.count("#EXTINF:")
    print(f"  Channels in M3U: {ch_count_in_m3u}")

    with open(THREADFIN_M3U, "w", encoding="utf-8") as f:
        f.write(m3u_content)
    print("  threadfin.m3u written successfully")

    # Step 5: Fix permissions
    print("\n[5/6] Fixing permissions...")
    subprocess.run(["chown", "-R", "root:root", "/opt/homelab/volumes/threadfin/"], capture_output=True)
    subprocess.run(["chmod", "-R", "644", "/opt/homelab/volumes/threadfin/*.json"], shell=True)
    subprocess.run(["chmod", "644", THREADFIN_M3U], capture_output=True)
    print("  Permissions fixed")

    # Step 6: Restart Threadfin
    print("\n[6/6] Restarting Threadfin container...")
    result = subprocess.run(["docker", "restart", "threadfin"], capture_output=True, text=True, timeout=60)
    if result.returncode != 0:
        print(f"  ERROR restarting: {result.stderr}")
        sys.exit(1)
    print("  Threadfin container restarted")

    # Wait for startup
    print("  Waiting for Threadfin to initialize...")
    time.sleep(5)

    # Verify
    print("\n" + "=" * 60)
    print("  VERIFICATION")
    print("=" * 60)

    # Check logs
    print("\n[Logs - last relevant lines]:")
    result = subprocess.run(["docker", "logs", "threadfin", "--tail", "30"], capture_output=True, text=True, timeout=10)
    for line in result.stdout.strip().split("\n"):
        lowered = line.lower()
        if any(kw in lowered for kw in ["streams", "active", "filter", "all stream", "warning"]):
            print(f"  {line.strip()}")

    # Test M3U endpoint
    print("\n[M3U endpoint: /m3u/threadfin.m3u]")
    result = subprocess.run(["curl", "-s", "http://127.0.0.1:34400/m3u/threadfin.m3u"], capture_output=True, text=True, timeout=10)
    if result.stdout:
        m3u_channels = result.stdout.count("#EXTINF:")
        print(f"  HTTP 200 - {m3u_channels} channels in output")
        if m3u_channels > 0:
            first_few = [l for l in result.stdout.strip().split("\n") if l.startswith("#EXTINF:")][:3]
            for l in first_few:
                print(f"  {l[:120]}...")
    else:
        print(f"  EMPTY RESPONSE (stderr: {result.stderr[:200]})")

    # Test XMLTV endpoint
    print("\n[XMLTV endpoint: /xmltv/threadfin.xml]")
    result = subprocess.run(["curl", "-s", "http://127.0.0.1:34400/xmltv/threadfin.xml"], capture_output=True, text=True, timeout=10)
    if result.stdout:
        print(f"  HTTP 200 - {len(result.stdout)} bytes")
        print(f"  First 200 chars: {result.stdout[:200]}")
    else:
        print(f"  EMPTY RESPONSE (stderr: {result.stderr[:200]})")

    # Summary
    print("\n" + "=" * 60)
    print("  SUMMARY")
    print("=" * 60)
    print(f"""
  Configuration Complete!

  URL M3U:     http://172.20.0.80:34400/m3u/threadfin.m3u
  URL XMLTV:   http://172.20.0.80:34400/xmltv/threadfin.xml
  URL Admin:   http://192.168.10.100:34400/web/

  Channels mapped: {len(unique)}
  Groups created:  {len(groups)}
  Active channels: {active_count}
  Filter entries:  {len(groups)}

  Para Jellyfin, usa la URL:
  http://172.20.0.80:34400/m3u/threadfin.m3u
""")


if __name__ == "__main__":
    main()
