#!/bin/bash
docker exec grafana sqlite3 /var/lib/grafana/grafana.db "UPDATE user SET login='admin', email='admin@localhost' WHERE id=1;"
echo "Done. Username reset to admin."
