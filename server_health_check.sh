#!/bin/bash
# ============================================================
# SERVER HEALTH CHECK SCRIPT
# Enterprise Production Safe Monitoring
# Dynamic Services + Dynamic Ports Detection
# Read-Only | No Changes Performed
# ============================================================

set -uo pipefail

########################################
# LOCK FILE
########################################
LOCK_FILE="/tmp/server_health_check.lock"

if [ -f "$LOCK_FILE" ]; then
  echo "Script already running"
  exit 1
fi

trap "rm -f $LOCK_FILE" EXIT
touch "$LOCK_FILE"

########################################
# DEPENDENCY CHECK
########################################
REQUIRED_CMDS=("ss" "df" "free" "ps" "awk" "systemctl" "timeout")

for cmd in "${REQUIRED_CMDS[@]}"
do
  command -v $cmd >/dev/null 2>&1 || {
    echo "ERROR: $cmd not installed"
    exit 1
  }
done

########################################
# CONFIGURATION
########################################
CPU_THRESHOLD=80
RAM_THRESHOLD=80
DISK_THRESHOLD=85

LOG_FILE="/var/log/server_health_check.log"
REPORT_FILE="/tmp/server_health_report_$(date +%Y%m%d_%H%M%S).txt"

touch "$LOG_FILE" 2>/dev/null

########################################
# COLORS
########################################
if [ ! -t 1 ]; then
  RED=''
  GREEN=''
  YELLOW=''
  BLUE=''
  CYAN=''
  WHITE=''
  BOLD=''
  NC=''
else
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  CYAN='\033[0;36m'
  WHITE='\033[1;37m'
  BOLD='\033[1m'
  NC='\033[0m'
fi

########################################
# HELPER FUNCTIONS
########################################
print_line() {
  echo -e "${CYAN}=======================================================${NC}"
}

log_and_print() {
  echo -e "$1"
  echo -e "$1" | sed 's/\x1b\[[0-9;]*m//g' >> "$REPORT_FILE"
}

status_ok() {
  log_and_print "${GREEN}[OK]${NC} $1"
}

status_warn() {
  log_and_print "${YELLOW}[WARN]${NC} $1"
}

status_fail() {
  log_and_print "${RED}[FAIL]${NC} $1"
}

########################################
# SYSTEM INFO
########################################
system_info() {

print_line
log_and_print "SYSTEM INFORMATION"
print_line

HOSTNAME=$(hostname)
OS=$(grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"')
KERNEL=$(uname -r)
UPTIME=$(uptime -p)
PRIVATE_IP=$(hostname -I | awk '{print $1}')
ENVIRONMENT=$(uname -a)

log_and_print "Hostname     : $HOSTNAME"
log_and_print "OS           : $OS"
log_and_print "Kernel       : $KERNEL"
log_and_print "Uptime       : $UPTIME"
log_and_print "Private IP   : $PRIVATE_IP"
log_and_print "Environment  : $ENVIRONMENT"

}

########################################
# CPU CHECK
########################################
cpu_check() {

print_line
log_and_print "CPU CHECK"
print_line

CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | tr -d '%id,')

if [ -z "$CPU_IDLE" ]; then
  CPU_IDLE=$(vmstat 1 1 | tail -1 | awk '{print $15}')
fi

CPU_USED=$(echo "100 - $CPU_IDLE" | bc)

CPU_INT=${CPU_USED%.*}

if [ "$CPU_INT" -ge "$CPU_THRESHOLD" ]; then
  status_fail "CPU Usage High: ${CPU_USED}%"
elif [ "$CPU_INT" -ge 60 ]; then
  status_warn "CPU Usage Moderate: ${CPU_USED}%"
else
  status_ok "CPU Usage Normal: ${CPU_USED}%"
fi

log_and_print ""
log_and_print "Top CPU Processes:"

timeout 5 ps -eo pid,cmd,%cpu,%mem --sort=-%cpu | head -10 >> "$REPORT_FILE"

}

########################################
# RAM CHECK
########################################
ram_check() {

print_line
log_and_print "RAM CHECK"
print_line

TOTAL_RAM=$(free -m | awk '/Mem:/ {print $2}')
USED_RAM=$(free -m | awk '/Mem:/ {print $3}')

RAM_PERCENT=$(awk "BEGIN {printf \"%.1f\", ($USED_RAM/$TOTAL_RAM)*100}")
RAM_INT=${RAM_PERCENT%.*}

if [ "$RAM_INT" -ge "$RAM_THRESHOLD" ]; then
  status_fail "RAM Usage High: ${RAM_PERCENT}%"
elif [ "$RAM_INT" -ge 60 ]; then
  status_warn "RAM Usage Moderate: ${RAM_PERCENT}%"
else
  status_ok "RAM Usage Normal: ${RAM_PERCENT}%"
fi

}

########################################
# DISK CHECK
########################################
disk_check() {

print_line
log_and_print "DISK CHECK"
print_line

timeout 5 df -h | \
grep -v tmpfs | \
grep -v udev | \
grep -v snapfuse | \
grep -v overlay | \
while read line
do

  usage=$(echo $line | awk '{print $5}' | tr -d '%')

  if [[ "$usage" =~ ^[0-9]+$ ]]; then

    if [ "$usage" -ge "$DISK_THRESHOLD" ]; then
      status_fail "$line"
    elif [ "$usage" -ge 70 ]; then
      status_warn "$line"
    else
      status_ok "$line"
    fi

  fi

done

}

########################################
# DYNAMIC RUNNING SERVICES
########################################
service_check() {

print_line
log_and_print "RUNNING SERVICES"
print_line

timeout 5 systemctl list-units \
--type=service \
--state=running \
--no-pager \
--no-legend 2>/dev/null | \
awk '{print $1}' | while read service
do
  status_ok "$service"
done

log_and_print ""

print_line
log_and_print "INSTALLED SERVICES"
print_line

timeout 5 systemctl list-unit-files \
--type=service \
--no-pager \
--no-legend 2>/dev/null | \
awk '{print $1}' | head -50 | while read service
do
  status_ok "$service"
done

}

########################################
# DYNAMIC PORT CHECK
########################################
port_check() {

print_line
log_and_print "OPEN PORTS & RUNNING PROCESSES"
print_line

timeout 5 ss -tulnp 2>/dev/null | \
grep LISTEN | while read line
do

  PORT=$(echo "$line" | awk '{print $5}' | rev | cut -d':' -f1 | rev)

  PROCESS=$(echo "$line" | awk '{print $7}')

  status_ok "PORT: $PORT | PROCESS: $PROCESS"

done

}

########################################
# NETWORK CHECK
########################################
network_check() {

print_line
log_and_print "NETWORK CHECK"
print_line

timeout 5 ip -br addr >> "$REPORT_FILE"

status_ok "Network interfaces checked"

}

########################################
# SECURITY CHECK
########################################
security_check() {

print_line
log_and_print "SECURITY CHECK"
print_line

if command -v ufw >/dev/null 2>&1; then

  UFW_STATUS=$(ufw status | head -1)

  if echo "$UFW_STATUS" | grep -qi active; then
    status_ok "Firewall active"
  else
    status_warn "Firewall inactive"
  fi

fi

FAILED_LOGINS=$(grep "Failed password" /var/log/auth.log 2>/dev/null | tail -5)

if [ -n "$FAILED_LOGINS" ]; then
  status_warn "Failed SSH login attempts detected"
else
  status_ok "No recent failed SSH logins"
fi

}

########################################
# SUMMARY
########################################
summary() {

print_line
log_and_print "FINAL SUMMARY"
print_line

status_ok "Production-safe health check completed"
log_and_print "Report saved: $REPORT_FILE"

}

########################################
# MAIN
########################################
main() {

echo "======================================="
echo " SERVER HEALTH CHECK"
echo " Enterprise Production Safe Monitoring"
echo "======================================="

echo "SERVER HEALTH CHECK REPORT" > "$REPORT_FILE"
echo "Generated: $(date)" >> "$REPORT_FILE"

system_info
cpu_check
ram_check
disk_check
service_check
port_check
network_check
security_check
summary

}

main "$@"
