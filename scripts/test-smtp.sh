#!/bin/bash
# =============================================================================
# Quick-Notify SMTP - Test d'envoi SMTP complet
# =============================================================================
# Usage: ./test-smtp.sh [host] [port] [from] [to]
# =============================================================================

set -euo pipefail

HOST="${1:-localhost}"
PORT="${2:-587}"
FROM="${3:-test@example.com}"
TO="${4:-check-auth@verifier.port25.com}"

echo "=================================================================="
echo " Quick-Notify SMTP Sending Test"
echo " Host: ${HOST}:${PORT}"
echo " From: $FROM"
echo " To: $TO"
echo "=================================================================="
echo ""

# Test with swaks if available
if command -v swaks >/dev/null 2>&1; then
    echo "Using swaks for test..."
    swaks \
        --to "$TO" \
        --from "$FROM" \
        --server "$HOST" \
        --port "$PORT" \
        --auth-user "${FROM}" \
        --auth-password "dummy" \
        --auth \
        --tls \
        --header "Subject: Quick-Notify Test $(date)" \
        --header "X-QuickNotify: test-$(date +%s)" \
        --body "This is a test email from Quick-Notify SMTP infrastructure."
    
    echo ""
    echo "Test email sent successfully!"
    echo "Check $TO for delivery."
else
    echo "swaks not found. Install with: apt install swaks"
    echo ""
    echo "Alternative test with openssl:"
    echo "  (not implemented in this script)"
fi
