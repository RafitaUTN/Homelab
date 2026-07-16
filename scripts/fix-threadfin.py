#!/usr/bin/env python3
"""
Threadfin Auto-Configuration Script
- Extracts all unique channels from the parsed M3U
- Creates proper filter entries for all groups
- Creates proper mapping entries for all channels
- Assigns consecutive channel numbers
- Restarts Threadfin to apply changes
"""

import json
import re
import os
import subprocess
import sys
import time

SETTINGS_PATH = "/opt/homelab/volumes/threadfin/settings.json"
M3U_PATH = "/opt/homelab/volumes/threadfin/data/M1PM2XRTQ5LUS1NYPO8I.m3u"
THREADFIN_M3U = "/opt/homelab/volumes/threadfin/data/threadfin.m3u"

def parse_m3u_channels(m3u_path):
    """
    Parse the M3U file and extract all unique channels.
    A channel is identified by its tvg-name (multiple streams can share the same name).
    """
    channels = []
    current = None
    
    with open(m3u_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if line.startswith("#EXTINF:"):
                current = parse_extinf(line)
            elif line.startswith("http") and current:
                if "url" not in current:
                    current["url"] = line
                channels.append(current)
                current = None
    
    return channels

def parse_extinf(line):
    """Extract tvg-id, tvg-name, tvg-logo, group-title, and display name from #EXTINF line."""
    channel = {}
    
    # Extract tvg-id
    m = re.search(r'tvg-id="([^"]*)"', line)
    if m:
        channel["tvg_id"] = m.group(1)
    
    # Extract tvg-name
    m = re.search(r'tvg-name="([^"]*)"', line)
    if m:
        channel["tvg_name"] = m.group(1)
    else:
        channel["tvg_name"] = ""
    
    # Extract tvg-chno
    m = re.search(r'tvg-chno="([^"]*)"', line)
    if m:
        channel["tvg_chno"] = m.group(1)
    else:
        channel["tvg_chno"] = ""
    
    # Extract tvg-logo
    m = re.search(r'tvg-logo="([^"]*)"', line)
    if m:
        channel["tvg_logo"] = m.group(1)
    
    # Extract group-title
    m = re.search(r'group-title="([^"]*)"', line)
    if m:
        channel["group_title"] = m.group(1)
    else:
        channel["group_title"] = "General"
    
    # Extract display name (after last comma)
    idx = line.rfind(",")
    if idx >= 0:
        channel["display_name"] = line[idx+1:].strip()
    else:
        channel["display_name"] = channel.get("tvg_name", "Unknown")
    
    return channel

def get_unique_channels(channels):
    """
    Get unique channels by display_name + group_title combination.
    Returns dict: key = "group_title|display_name", value = first channel entry
    """
    unique = {}
    for ch in channels:
        key = f"{ch.get('group_title', '')}|{ch.get('display_name', '')}"
        if key not in unique:
            unique[key] = ch
    return unique

def get_groups(channels):
    """Get sorted unique group titles."""
    groups = set()
    for ch in channels:
        g = ch.get("group_title", "General")
        if g:
            groups.add(g)
    return sorted(groups)

def build_settings(settings_path, unique_channels, groups):
    """Build the complete settings.json with proper filters and mapping."""
    
    if os.path.exists(settings_path):
        with open(settings_path, "r", encoding="utf-8") as f:
            settings = json.load(f)
    else:
        print(f"ERROR: settings.json not found at {settings_path}")
        sys.exit(1)
    
    # 1. Create filter entries for each group
    # Format: {channel_number: {"filter": "GroupName", "name": "GroupName", "type": "group"}}
    filters = {}
    ch_num = 1000
    for g in groups:
        filters[str(ch_num)] = {
            "filter": g,
            "name": g,
            "type": "group"
        }
        ch_num += 100
    
    settings["filter"] = filters
    print(f"Created {len(filters)} filter entries")
    
    # 2. Create mapping for each unique channel
    # Format: {channel_number: {mapping data}}
    mapping = {}
    ch_num = 1
    for key, ch in unique_channels.items():
        group_title = ch.get("group_title", "General")
        display_name = ch.get("display_name", "Unknown")
        tvg_name = ch.get("tvg_name", display_name)
        tvg_id = ch.get("tvg_id", "")
        tvg_logo = ch.get("tvg_logo", "")
        
        mapping[str(ch_num)] = {
            "name": display_name,
            "tvg-id": tvg_id,
            "tvg-name": tvg_name,
            "logo": tvg_logo,
            "group": group_title,
            "channel": str(ch_num),
            "number": str(ch_num)
        }
        ch_num += 1
    
    settings["mapping"] = mapping
    print(f"Created {len(mapping)} mapping entries")
    
    # 3. Update other settings
    settings["mapping.first.channel"] = 1
    settings["ignoreFilters"] = False
    settings["dummy"] = False
    
    return settings

def write_settings(settings_path, settings):
    """Write settings.json."""
    with open(settings_path, "w", encoding="utf-8") as f:
        json.dump(settings, f, indent=2, ensure_ascii=False)
    print(f"Written settings.json ({len(json.dumps(settings))} bytes)")

def generate_threadfin_m3u(settings, unique_channels):
    """Generate the threadfin.m3u output file with channels mapped."""
    lines = []
    lines.append('#EXTM3U url-tvg="http://172.20.0.80:34400/xmltv/threadfin.xml" x-tvg-url="http://172.20.0.80:34400/xmltv/threadfin.xml"')
    lines.append("")
    
    ch_num = 1
    for key, ch in unique_channels.items():
        group_title = ch.get("group_title", "General")
        display_name = ch.get("display_name", "Unknown")
        tvg_name = ch.get("tvg_name", display_name)
        tvg_id = ch.get("tvg_id", "")
        tvg_logo = ch.get("tvg_logo", "")
        
        extinf = f'#EXTINF:-1 tvg-id="{tvg_id}" tvg-name="{tvg_name}" tvg-chno="{ch_num}" tvg-logo="{tvg_logo}" group-title="{group_title}",{display_name}'
        lines.append(extinf)
        
        # Use the Threadfin proxy URL for each channel
        proxy_url = f"http://172.20.0.80:34400/stream/{ch_num}"
        lines.append(proxy_url)
        lines.append("")
        
        ch_num += 1
    
    content = "\n".join(lines)
    with open(THREADFIN_M3U, "w", encoding="utf-8") as f:
        f.write(content)
    print(f"Generated threadfin.m3u with {len(unique_channels)} channels")

def restart_threadfin():
    """Restart the Threadfin container."""
    result = subprocess.run(
        ["docker", "restart", "threadfin"],
        capture_output=True, text=True, timeout=30
    )
    if result.returncode == 0:
        print("Threadfin container restarted")
    else:
        print(f"Error restarting Threadfin: {result.stderr}")
        sys.exit(1)

def wait_for_threadfin():
    """Wait for Threadfin to become ready."""
    print("Waiting for Threadfin to start...")
    for i in range(30):
        try:
            result = subprocess.run(
                ["curl", "-s", "-o", "/dev/null", "-w", "%{http_code}", "http://127.0.0.1:34400/web/"],
                capture_output=True, text=True, timeout=5
            )
            if result.stdout.strip() == "200":
                print(f"Threadfin ready after {i+1}s")
                return True
        except:
            pass
        time.sleep(1)
    print("WARNING: Threadfin may not be ready yet")
    return False

def verify_output():
    """Verify the generated M3U output."""
    print("\n--- Verification ---")
    
    # Check threadfin.m3u
    try:
        result = subprocess.run(
            ["curl", "-s", "http://127.0.0.1:34400/threadfin/api/playlist.m3u"],
            capture_output=True, text=True, timeout=10
        )
        if result.stdout:
            lines = result.stdout.strip().split("\n")
            channel_count = sum(1 for l in lines if l.startswith("#EXTINF:"))
            print(f"playlist.m3u: {len(lines)} lines, {channel_count} channels")
        else:
            print("playlist.m3u: EMPTY")
    except Exception as e:
        print(f"playlist.m3u: Error - {e}")
    
    # Check the direct M3U
    try:
        result = subprocess.run(
            ["curl", "-s", "http://127.0.0.1:34400/threadfin/api/channels"],
            capture_output=True, text=True, timeout=10
        )
        print(f"channels endpoint: {result.stdout[:200]}")
    except Exception as e:
        print(f"channels: Error - {e}")
    
    # Check Threadfin logs
    try:
        result = subprocess.run(
            ["docker", "logs", "threadfin", "--tail", "20"],
            capture_output=True, text=True, timeout=10
        )
        for line in result.stdout.strip().split("\n"):
            if "streams" in line.lower() or "active" in line.lower() or "filter" in line.lower():
                print(f"LOG: {line.strip()}")
    except Exception as e:
        print(f"logs: Error - {e}")

def main():
    print("=== Threadfin Auto-Configuration ===\n")
    
    # Parse M3U
    print("1. Parsing M3U file...")
    if not os.path.exists(M3U_PATH):
        print(f"ERROR: M3U not found at {M3U_PATH}")
        sys.exit(1)
    
    channels = parse_m3u_channels(M3U_PATH)
    print(f"   Total streams: {len(channels)}")
    
    unique = get_unique_channels(channels)
    print(f"   Unique channels: {len(unique)}")
    
    groups = get_groups(channels)
    print(f"   Groups found: {len(groups)}")
    for g in groups:
        print(f"     - {g}")
    
    # Build and write settings
    print("\n2. Building configuration...")
    settings = build_settings(SETTINGS_PATH, unique, groups)
    
    print("\n3. Writing settings.json...")
    write_settings(SETTINGS_PATH, settings)
    
    # Generate the M3U output
    print("\n4. Generating threadfin.m3u...")
    generate_threadfin_m3u(settings, unique)
    
    # Restart Threadfin
    print("\n5. Restarting Threadfin...")
    restart_threadfin()
    wait_for_threadfin()
    
    # Verify
    print("\n6. Verifying output...")
    verify_output()
    
    print("\n=== Configuration Complete ===")
    print(f"\nSummary:")
    print(f"  - Total streams: {len(channels)}")
    print(f"  - Unique channels mapped: {len(unique)}")
    print(f"  - Groups: {len(groups)}")
    print(f"  - Channel range: 1 - {len(unique)}")
    print(f"\nExpected outputs:")
    print(f"  - M3U: http://172.20.0.80:34400/threadfin/api/playlist.m3u")
    print(f"  - XMLTV: http://172.20.0.80:34400/xmltv/threadfin.xml")

if __name__ == "__main__":
    main()
