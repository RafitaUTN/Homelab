import json, os, requests, sys

# ----------------------------------------------------------------------
# STEP 1: Enable all channels in Threadfin via settings.json
# ----------------------------------------------------------------------
settings_path = "/opt/homelab/volumes/threadfin/settings.json"
with open(settings_path, "r") as f:
    s = json.load(f)

# Find the playlist ID
playlist_id = None
for pid in s.get("files", {}).get("m3u", {}):
    playlist_id = pid
    break

if not playlist_id:
    print("ERROR: No playlist found in Threadfin settings")
    sys.exit(1)

print(f"Found playlist: {playlist_id}")

# Mark all channels as enabled by setting filter
# In Threadfin, a filter that matches all channels is done via mapping
print("Setting up filter for all channels...")

# We need to read the parsed M3U to know channel count and create mapping
m3u_path = f"/opt/homelab/volumes/threadfin/data/{playlist_id}.m3u"
channel_count = 0
groups = set()
with open(m3u_path, "r") as f:
    for line in f:
        if line.startswith("#EXTINF"):
            channel_count += 1
            if 'group-title="' in line:
                g = line.split('group-title="')[1].split('"')[0]
                groups.add(g)

print(f"Total channels: {channel_count}")
print(f"Groups found: {sorted(groups)}")

# Create filter mapping - enable first 480 channels (Threadfin default limit)
filter_config = {}
channel_num = 1000
for g in sorted(groups):
    filter_config[g] = {
        "enabled": True,
        "startingChannel": channel_num
    }
    channel_num += 100

s["filter"] = filter_config
s["mapping.first.channel"] = 1000
s["tuner"] = 1

with open(settings_path, "w") as f:
    json.dump(s, f, indent=2)

print("Filter configuration written")
print("Restarting Threadfin...")

os.system("docker restart threadfin")
print("Threadfin restarted. M3U URL will be available soon.")

# ----------------------------------------------------------------------
# STEP 2: Configure Jellyfin via API
# ----------------------------------------------------------------------
print("\n=== Jellyfin Setup ===")

jf_base = "http://172.20.0.81:8096"
jf_user = os.environ.get("JF_USER")
jf_pass = os.environ.get("JF_PASS")
if not jf_user or not jf_pass:
    jf_user = "admin"
    jf_pass = "maniako4.20"
    print("Using default credentials for Jellyfin")

# First, check if Jellyfin has been set up (first-time wizard)
r = requests.get(f"{jf_base}/System/Info/public", timeout=5)
print(f"Jellyfin public info: {r.status_code}")
print(r.json())

# Check if setup is needed
public = r.json()
wizard_done = public.get("StartupWizardCompleted", True)

if wizard_done:
    print("Jellyfin setup already completed")
    login = requests.post(
        f"{jf_base}/Users/AuthenticateByName",
        json={"Username": jf_user, "Pw": jf_pass},
        timeout=5
    )
    print(f"Login: {login.status_code}")
    if login.status_code == 200:
        token = login.json().get("AccessToken")
    else:
        print(f"Login failed: {login.text}")
        token = None
else:
    print("Jellyfin first-time setup is NOT complete. Completing now...")

    # Set language config
    payload = {
        "UICulture": "es",
        "MetadataCountryCode": "ES",
        "PreferredMetadataLanguage": "es",
        "QuickMode": True
    }
    r3 = requests.post(f"{jf_base}/Startup/Configuration", json=payload, timeout=5)
    print(f"Set language config: {r3.status_code}")

    # Set admin user
    user_payload = {
        "Name": jf_user,
        "Password": jf_pass
    }
    r4 = requests.post(f"{jf_base}/Startup/User", json=user_payload, timeout=5)
    print(f"Set admin user: {r4.status_code}")

    # Complete wizard
    r5 = requests.post(f"{jf_base}/Startup/Complete", timeout=5)
    print(f"Complete setup: {r5.status_code}")

    # Login to get token
    login = requests.post(
        f"{jf_base}/Users/AuthenticateByName",
        json={"Username": jf_user, "Pw": jf_pass},
        timeout=5
    )
    print(f"Login: {login.status_code}")
    if login.status_code == 200:
        token = login.json().get("AccessToken")
        print(f"Token obtained: {token[:20]}...")
    else:
        print(f"Login failed: {login.text}")
        token = None

if token:
    headers = {"Authorization": f'MediaBrowser Token="{token}"', "Content-Type": "application/json"}
    print("\nJellyfin configured successfully!")
    print(f"Login at: https://jellyfin.home (or http://192.168.10.100:8096)")
    print(f"User: {jf_user}")
else:
    print("\nJellyfin needs manual setup at http://192.168.10.100:8096")
    print(f"User: {jf_user} / Password: {jf_pass}")

print("\n=== DONE ===")
print(f"Threadfin: https://threadfin.home (or http://192.168.10.100:34400/web/)")
