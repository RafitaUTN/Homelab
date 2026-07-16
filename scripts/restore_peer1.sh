#!/bin/bash

# Restore server peer1 public key
docker exec wireguard sed -i 's/PublicKey = yZu855RqYatbTFG1+b79NIO\/Aa4KC9g2ik51v7wEVmE=/PublicKey = 1V922ucfUFv7bkpYdtxJTCFc9A4vb9T\/hVh2EQCp0U8=/' /config/wg_confs/wg0.conf

# Write peer1.conf
docker exec wireguard sh -c "cat > /config/peer1/peer1.conf << 'EOF'
[Interface]
Address = 10.13.13.2
PrivateKey = 6DE60QGdPCk/K5EbIOwpRBIFapVAb8CkcAyDZSNVwWw=
ListenPort = 51820
DNS = 192.168.10.100

[Peer]
PublicKey = 49LWIqfYMYfRudZ4TeHNGfJJLREPZ9C50Upgtf42XFI=
PresharedKey = o9oAprhh47Guf7e5gS2hevUdQKawZOsv+qJG0jhpYUg=
Endpoint = 192.168.10.100:51820
AllowedIPs = 0.0.0.0/0
EOF"

# Generate QR code
docker exec wireguard qrencode -t png -o /config/peer1/peer1.png < /config/peer1/peer1.conf

# Restart WireGuard
docker exec wireguard wg-quick down wg0 2>/dev/null
docker exec wireguard wg-quick up wg0

echo "DONE"
