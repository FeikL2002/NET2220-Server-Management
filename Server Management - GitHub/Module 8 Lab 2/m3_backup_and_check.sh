#!/bin/bash
# m3_backup_and_check.sh
# Backs up /srv/courselab to S3 under a dated prefix, checks the web service
# and free disk space, prints PASS or FAIL with the reason, and exits 0 or 1.
# Uses the EC2 instance role (LabInstanceProfile). No access keys in this file.

BUCKET="net2220-recovery-lab-4d8b61"
SRC="/srv/courselab"
STAMP=$(date -u +%Y-%m-%dT%H%M%SZ)
PREFIX="linux/backups/$STAMP"
SERVICE="nginx"
MIN_FREE_PCT=10
STATUS=0
REASONS=""

echo "== m3_backup_and_check.sh =="
id; hostname; date

# 1. Back up the course folder (sudo is needed to read /srv/courselab)
if sudo aws s3 cp "$SRC" "s3://$BUCKET/$PREFIX/" --recursive --only-show-errors; then
  echo "Backup:  OK -> s3://$BUCKET/$PREFIX/"
else
  echo "Backup:  FAILED"
  STATUS=1; REASONS="$REASONS backup to S3 failed;"
fi

# 2. Check the web service
if systemctl is-active --quiet "$SERVICE"; then
  echo "Service: $SERVICE is active"
else
  echo "Service: $SERVICE is NOT active"
  STATUS=1; REASONS="$REASONS $SERVICE is not running;"
fi

# 3. Check free disk space on /
USED=$(df --output=pcent / | tail -1 | tr -dc '0-9')
FREE=$((100 - USED))
echo "Disk:    ${FREE}% free on /"
if [ "$FREE" -lt "$MIN_FREE_PCT" ]; then
  STATUS=1; REASONS="$REASONS only ${FREE}% disk free;"
fi

# 4. Result
if [ "$STATUS" -eq 0 ]; then
  echo "RESULT: PASS"
else
  echo "RESULT: FAIL -$REASONS"
fi
exit $STATUS
