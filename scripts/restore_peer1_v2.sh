#!/bin/bash
# Copy peer1.conf to container
docker cp /vagrant/peer1.conf wireguard:/config/peer1/peer1.conf

# Restore server peer1 public key (already done, but ensure)
docker exec wireguard sed -i 's/PublicKey = yZu855RqYatbTFG1+b79NIO\/Aa4KC9g2ik51v7wEVmE=/PublicKey = 1V922ucfUFv7bkpYdtxJTCFc9A4vb9T\/hVh2EQCp0U8=/' /config/wg_confs/wg0.conf

# Restart
docker exec wireguard wg-quick down wg0 2>/dev/null
docker exec wireguard wg-quick up wg0

echo "Server restored"

# Regenerate QR
docker exec wireguard qrencode -t png -o /config/peer1/peer1.png < /config/peer1/peer1.conf
docker cp wireguard:/config/peer1/peer1.png /vagrant/peer1.png
echo "QR regenerated and copied to /vagrant/peer1.png"
