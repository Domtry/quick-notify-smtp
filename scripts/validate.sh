#!/bin/bash
# =============================================================================
# Quick-Notify SMTP - Script de validation post-déploiement
# =============================================================================
# Usage: ./validate.sh [smtp_host] [domain]
# =============================================================================

set -euo pipefail

SMTP_HOST="${1:-localhost}"
DOMAIN="${2:-example.com}"
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
PASS=0
FAIL=0
WARN=0

pass() { echo -e "${GREEN}[PASS]${NC} $1"; ((PASS++)); }
fail() { echo -e "${RED}[FAIL]${NC} $1"; ((FAIL++)); }
warn() { echo -e "${YELLOW}[WARN]${NC} $1"; ((WARN++)); }
info() { echo -e "       $1"; }

echo "=================================================================="
echo " Quick-Notify SMTP Validation"
echo " Host: $SMTP_HOST"
echo " Domain: $DOMAIN"
echo " Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "=================================================================="
echo ""

# ============================================================================
# 1. SYSTEM CHECKS
# ============================================================================
echo "--- 1. System Checks ---"

# Check OS
if grep -q "Ubuntu 24.04" /etc/os-release 2>/dev/null; then
    pass "OS: Ubuntu 24.04 LTS"
else
    warn "OS: Not Ubuntu 24.04 LTS (may still work)"
fi

# Check hostname
HOSTNAME=$(hostname -f 2>/dev/null || hostname)
if [ -n "$HOSTNAME" ]; then
    pass "Hostname: $HOSTNAME"
else
    fail "Hostname not set"
fi

# Check timezone
TZ=$(timedatectl 2>/dev/null | grep "Time zone" | awk '{print $3}' || cat /etc/timezone 2>/dev/null || echo "unknown")
info "Timezone: $TZ"

# Check NTP sync
if timedatectl 2>/dev/null | grep -q "synchronized: yes"; then
    pass "NTP synchronized"
else
    warn "NTP not synchronized"
fi

# Check memory
MEM_GB=$(free -g | awk '/^Mem:/{print $2}')
if [ "$MEM_GB" -ge 2 ]; then
    pass "Memory: ${MEM_GB}GB"
else
    warn "Memory: ${MEM_GB}GB (minimum 2GB recommended)"
fi

# Check disk
DISK_AVAIL=$(df -BG / | awk 'NR==2{print $4}' | tr -d 'G')
if [ "$DISK_AVAIL" -ge 10 ]; then
    pass "Disk available: ${DISK_AVAIL}GB"
else
    warn "Disk available: ${DISK_AVAIL}GB (low)"
fi

echo ""

# ============================================================================
# 2. SERVICES
# ============================================================================
echo "--- 2. Services ---"

SERVICES=("postfix" "rspamd" "redis-server" "opendkim" "opendmarc" "fail2ban" "node_exporter" "postfix_exporter")

for svc in "${SERVICES[@]}"; do
    if systemctl is-active --quiet "$svc" 2>/dev/null; then
        pass "Service $svc is running"
    else
        fail "Service $svc is NOT running"
    fi
done

echo ""

# ============================================================================
# 3. PORTS
# ============================================================================
echo "--- 3. Ports ---"

declare -A PORTS=(
    ["SMTP"]="25"
    ["Submission"]="587"
    ["SMTPS"]="465"
    ["Redis"]="6379"
    ["Node Exporter"]="9100"
    ["Postfix Exporter"]="9125"
    ["Rspamd Proxy"]="11332"
    ["Rspamd Controller"]="11334"
)

for name in "${!PORTS[@]}"; do
    port="${PORTS[$name]}"
    if ss -tlnp 2>/dev/null | grep -q ":${port} "; then
        pass "Port $port ($name) is listening"
    else
        fail "Port $port ($name) is NOT listening"
    fi
done

echo ""

# ============================================================================
# 4. POSTFIX CHECKS
# ============================================================================
echo "--- 4. Postfix ---"

# Check Postfix config
if postconf -n >/dev/null 2>&1; then
    pass "Postfix configuration is valid"
else
    fail "Postfix configuration has errors"
fi

# Check TLS
if postconf smtpd_tls_security_level 2>/dev/null | grep -q "may\|encrypt"; then
    pass "Postfix TLS enabled"
else
    warn "Postfix TLS not configured"
fi

# Check SASL
if postconf smtpd_sasl_auth_enable 2>/dev/null | grep -q "yes"; then
    pass "Postfix SASL authentication enabled"
else
    warn "Postfix SASL not enabled"
fi

# Check milter
if postconf smtpd_milters 2>/dev/null | grep -q "11332"; then
    pass "Postfix connected to Rspamd milter"
else
    warn "Postfix milter not configured"
fi

# Check queue
QUEUE_SIZE=$(postqueue -p 2>/dev/null | tail -1 | grep -oP '\d+(?= Request)' || echo "0")
info "Queue size: $QUEUE_SIZE messages"

# Check myhostname
MYHOSTNAME=$(postconf myhostname 2>/dev/null | cut -d= -f2 | tr -d ' ')
info "Postfix hostname: $MYHOSTNAME"

echo ""

# ============================================================================
# 5. TLS CHECKS
# ============================================================================
echo "--- 5. TLS ---"

if command -v openssl >/dev/null 2>&1; then
    # Test STARTTLS
    TLS_RESULT=$(echo | timeout 10 openssl s_client -connect "${SMTP_HOST}:587" -starttls smtp 2>/dev/null || echo "FAILED")
    
    if echo "$TLS_RESULT" | grep -q "BEGIN CERTIFICATE"; then
        pass "STARTTLS on port 587 works"
        
        # Check TLS version
        if echo "$TLS_RESULT" | grep -q "TLSv1.3"; then
            pass "TLS version: 1.3"
        elif echo "$TLS_RESULT" | grep -q "TLSv1.2"; then
            pass "TLS version: 1.2"
        else
            warn "TLS version: unknown or outdated"
        fi
        
        # Check cipher
        CIPHER=$(echo "$TLS_RESULT" | grep "Cipher is" | sed 's/.*Cipher is //')
        info "Cipher: ${CIPHER:-unknown}"
    else
        fail "STARTTLS on port 587 failed"
    fi
else
    warn "openssl not available, skipping TLS check"
fi

echo ""

# ============================================================================
# 6. RSPAMD CHECKS
# ============================================================================
echo "--- 6. Rspamd ---"

# Config test
if rspamadm configtest 2>&1 | grep -q "OK"; then
    pass "Rspamd configuration is valid"
else
    fail "Rspamd configuration has errors"
fi

# Check Redis connection
if rspamadm configtest 2>&1 | grep -q "redis"; then
    pass "Rspamd Redis module configured"
else
    warn "Rspamd Redis module not detected"
fi

# Check DKIM signing
if rspamadm configtest 2>&1 | grep -q "dkim_signing"; then
    pass "Rspamd DKIM signing module configured"
else
    warn "Rspamd DKIM signing not detected"
fi

echo ""

# ============================================================================
# 7. DKIM CHECKS
# ============================================================================
echo "--- 7. DKIM ---"

# Check OpenDKIM is running and can sign
if opendkim-testkey -d "$DOMAIN" -s default -vvv 2>&1 | grep -q "key OK"; then
    pass "DKIM key for $DOMAIN is valid"
else
    warn "DKIM key for $DOMAIN check failed"
fi

# Check DNS DKIM record
DKIM_DNS=$(dig TXT "default._domainkey.${DOMAIN}" +short 2>/dev/null || echo "")
if echo "$DKIM_DNS" | grep -q "DKIM1"; then
    pass "DKIM DNS record found"
else
    warn "DKIM DNS record not found in DNS"
fi

echo ""

# ============================================================================
# 8. DNS RECORDS
# ============================================================================
echo "--- 8. DNS Records ---"

# SPF
SPF=$(dig TXT "$DOMAIN" +short 2>/dev/null | grep "v=spf1" | head -1)
if [ -n "$SPF" ]; then
    pass "SPF record found: $SPF"
else
    warn "SPF record not found"
fi

# DMARC
DMARC=$(dig TXT "_dmarc.${DOMAIN}" +short 2>/dev/null | grep "v=DMARC1" | head -1)
if [ -n "$DMARC" ]; then
    pass "DMARC record found: $DMARC"
else
    warn "DMARC record not found"
fi

# PTR
IP=$(dig +short "$SMTP_HOST" 2>/dev/null | head -1)
if [ -n "$IP" ]; then
    PTR=$(dig -x "$IP" +short 2>/dev/null | head -1)
    if [ -n "$PTR" ]; then
        pass "PTR record: $PTR"
    else
        warn "PTR record not found for $IP"
    fi
fi

echo ""

# ============================================================================
# 9. FAIL2BAN
# ============================================================================
echo "--- 9. Fail2Ban ---"

if fail2ban-client status 2>/dev/null | grep -q "Number of jail"; then
    JAILS=$(fail2ban-client status 2>/dev/null | grep -oP '\d+(?= jail)')
    pass "Fail2Ban running with ${JAILS:-?} jails"
    
    # Check specific jails
    for jail in "sshd" "postfix" "postfix-sasl"; do
        if fail2ban-client status "$jail" 2>/dev/null | grep -q "Status"; then
            BANNED=$(fail2ban-client status "$jail" 2>/dev/null | grep -oP '\d+(?= currently banned)')
            info "Jail $jail: ${BANNED:-0} IPs banned"
        else
            warn "Jail $jail not active"
        fi
    done
else
    fail "Fail2Ban not running"
fi

echo ""

# ============================================================================
# 10. MONITORING
# ============================================================================
echo "--- 10. Monitoring ---"

# Node Exporter
if curl -s http://localhost:9100/metrics 2>/dev/null | grep -q "node_cpu_seconds_total"; then
    pass "Node Exporter metrics available"
else
    fail "Node Exporter metrics not available"
fi

# Postfix Exporter
if curl -s http://localhost:9125/metrics 2>/dev/null | grep -q "postfix_up"; then
    pass "Postfix Exporter metrics available"
    
    PF_UP=$(curl -s http://localhost:9125/metrics 2>/dev/null | grep "postfix_up" | grep -oP '[0-9.]+')
    info "Postfix up: ${PF_UP:-unknown}"
else
    fail "Postfix Exporter metrics not available"
fi

echo ""

# ============================================================================
# 11. SMTP TEST
# ============================================================================
echo "--- 11. SMTP Connectivity Test ---"

# Test SMTP connection
if command -v nc >/dev/null 2>&1; then
    SMTP_BANNER=$(echo "QUIT" | timeout 10 nc "$SMTP_HOST" 25 2>/dev/null | head -1)
    if echo "$SMTP_BANNER" | grep -q "220"; then
        pass "SMTP connection successful: $SMTP_BANNER"
    else
        fail "SMTP connection failed: $SMTP_BANNER"
    fi
else
    warn "nc not available, skipping SMTP test"
fi

echo ""

# ============================================================================
# SUMMARY
# ============================================================================
echo "=================================================================="
echo " VALIDATION SUMMARY"
echo "=================================================================="
echo -e " ${GREEN}Passed: $PASS${NC}"
echo -e " ${RED}Failed: $FAIL${NC}"
echo -e " ${YELLOW}Warnings: $WARN${NC}"
echo "=================================================================="

if [ "$FAIL" -gt 0 ]; then
    echo -e "${RED}ACTION REQUIRED: $FAIL checks failed.${NC}"
    exit 1
elif [ "$WARN" -gt 0 ]; then
    echo -e "${YELLOW}Review recommended: $WARN warnings.${NC}"
    exit 0
else
    echo -e "${GREEN}All checks passed! Server is ready for production.${NC}"
    exit 0
fi
