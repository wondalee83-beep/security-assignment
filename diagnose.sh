#!/bin/bash
# diagnose.sh - Troubleshooting script for Scripting for Server Security Lab
# Run as root: sudo bash /usr/local/bin/diagnose.sh
# Output file: /var/log/diagnose_report.txt

REPORT="/var/log/diagnose_report.txt"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "=============================" > "$REPORT"
echo " SYSTEM DIAGNOSTIC REPORT"   >> "$REPORT"
echo " Generated: $TIMESTAMP"       >> "$REPORT"
echo "=============================" >> "$REPORT"

# SCENARIO 1: Networking
echo "" >> "$REPORT"
echo "[ NETWORK CHECKS ]" >> "$REPORT"

echo "--- IP Addresses ---" >> "$REPORT"
ip a >> "$REPORT" 2>&1

echo "--- Routing Table ---" >> "$REPORT"
ip route >> "$REPORT" 2>&1

echo "--- /etc/resolv.conf ---" >> "$REPORT"
cat /etc/resolv.conf >> "$REPORT" 2>&1

echo "--- resolv.conf permissions ---" >> "$REPORT"
ls -la /etc/resolv.conf >> "$REPORT" 2>&1

echo "--- Ping test (8.8.8.8) ---" >> "$REPORT"
ping -c 2 -W 2 8.8.8.8 >> "$REPORT" 2>&1 && echo "PING: OK" >> "$REPORT" || echo "PING: FAILED" >> "$REPORT"

echo "--- DNS test ---" >> "$REPORT"
nslookup google.com >> "$REPORT" 2>&1 || echo "DNS: FAILED" >> "$REPORT"

if [ -f /etc/netplan/99-broken.yaml ]; then
    echo "--- ALERT: Suspicious netplan file found ---" >> "$REPORT"
    cat /etc/netplan/99-broken.yaml >> "$REPORT"
fi

# SCENARIO 2: Boot / fstab / GRUB
echo "" >> "$REPORT"
echo "[ BOOT CHECKS ]" >> "$REPORT"

echo "--- /etc/fstab ---" >> "$REPORT"
cat /etc/fstab >> "$REPORT" 2>&1

echo "--- Suspicious fstab entries ---" >> "$REPORT"
grep "sda99\|broken" /etc/fstab >> "$REPORT" 2>&1 && echo "ALERT: Bad fstab entry found!" >> "$REPORT" || echo "fstab looks clean" >> "$REPORT"

if [ -f /boot/grub/grub.cfg ]; then
    echo "--- GRUB check ---" >> "$REPORT"
    grep -c "vmlinux" /boot/grub/grub.cfg >> "$REPORT" 2>&1 && echo "ALERT: vmlinux found in grub.cfg (should be vmlinuz)" >> "$REPORT" || echo "GRUB kernel entry looks OK" >> "$REPORT"
fi

# SCENARIO 3: File Permissions
echo "" >> "$REPORT"
echo "[ PERMISSION CHECKS ]" >> "$REPORT"

echo "--- Critical binary permissions ---" >> "$REPORT"
for f in /bin/ls /bin/cat /bin/bash /usr/bin/sudo; do
    ls -la "$f" >> "$REPORT" 2>&1
done

echo "--- /etc/passwd permissions (should be 644) ---" >> "$REPORT"
ls -la /etc/passwd >> "$REPORT" 2>&1
PASSWD_PERM=$(stat -c "%a" /etc/passwd)
[ "$PASSWD_PERM" != "644" ] && echo "ALERT: /etc/passwd has wrong permissions: $PASSWD_PERM" >> "$REPORT" || echo "/etc/passwd: OK" >> "$REPORT"

echo "--- /etc/shadow ownership ---" >> "$REPORT"
ls -la /etc/shadow >> "$REPORT" 2>&1

echo "--- /etc/sudoers permissions (should be 440) ---" >> "$REPORT"
ls -la /etc/sudoers >> "$REPORT" 2>&1
SUDOERS_PERM=$(stat -c "%a" /etc/sudoers)
[ "$SUDOERS_PERM" != "440" ] && echo "ALERT: /etc/sudoers has wrong permissions: $SUDOERS_PERM" >> "$REPORT" || echo "/etc/sudoers: OK" >> "$REPORT"

echo "--- /etc/ssh/sshd_config permissions ---" >> "$REPORT"
ls -la /etc/ssh/sshd_config >> "$REPORT" 2>&1

# SCENARIO 4: Disk Space
echo "" >> "$REPORT"
echo "[ DISK CHECKS ]" >> "$REPORT"

echo "--- Disk usage ---" >> "$REPORT"
df -h >> "$REPORT" 2>&1

echo "--- Large files in /var/log and /tmp ---" >> "$REPORT"
find /var/log /tmp -size +100M -exec ls -lh {} \; >> "$REPORT" 2>&1

echo "--- /etc/logrotate.conf (first 5 lines) ---" >> "$REPORT"
head -5 /etc/logrotate.conf >> "$REPORT" 2>&1

echo "--- /forcefsck flag ---" >> "$REPORT"
[ -f /forcefsck ] && echo "ALERT: /forcefsck exists" >> "$REPORT" || echo "No forcefsck flag" >> "$REPORT"

# SUMMARY
echo "" >> "$REPORT"
echo "=============================" >> "$REPORT"
echo " END OF REPORT"               >> "$REPORT"
echo "=============================" >> "$REPORT"

echo "Diagnostic complete. Report saved to: $REPORT"
cat "$REPORT"

