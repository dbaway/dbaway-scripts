#!/bin/bash
# DBA Way #03 - LAB ONLY. Certificate and mirroring endpoint (port 5022) on both containers.
# Usage: SA_PASSWORD='<sa password>' CERT_PASSWORD='<another strong password>' bash 00_endpoints.sh
set -euo pipefail
D=/var/opt/mssql/data
q() { docker exec -i "$1" /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$SA_PASSWORD" -b -Q "$2"; }
for n in sql1 sql2; do q $n "CREATE MASTER KEY ENCRYPTION BY PASSWORD = '$CERT_PASSWORD'"; done
q sql1 "CREATE CERTIFICATE ag_cert WITH SUBJECT = 'ag lab';
        BACKUP CERTIFICATE ag_cert TO FILE = '$D/ag_cert.cer' WITH PRIVATE KEY (FILE = '$D/ag_cert.pvk', ENCRYPTION BY PASSWORD = '$CERT_PASSWORD')"
tmp=$(mktemp -d)
for f in cer pvk; do
  docker cp sql1:$D/ag_cert.$f "$tmp/"; docker cp "$tmp/ag_cert.$f" sql2:$D/; docker exec -u 0 sql2 chown mssql $D/ag_cert.$f
done
rm -r "$tmp"
q sql2 "CREATE CERTIFICATE ag_cert FROM FILE = '$D/ag_cert.cer' WITH PRIVATE KEY (FILE = '$D/ag_cert.pvk', DECRYPTION BY PASSWORD = '$CERT_PASSWORD')"
for n in sql1 sql2; do
  q $n "CREATE ENDPOINT Hadr_endpoint STATE = STARTED AS TCP (LISTENER_PORT = 5022)
        FOR DATABASE_MIRRORING (ROLE = ALL, AUTHENTICATION = CERTIFICATE ag_cert, ENCRYPTION = REQUIRED ALGORITHM AES)"
done
