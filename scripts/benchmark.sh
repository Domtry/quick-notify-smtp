#!/bin/bash
# =============================================================================
# Quick-Notify SMTP - Test de performance basique
# =============================================================================
# Usage: ./benchmark.sh [smtp_host] [port] [count]
# =============================================================================

set -euo pipefail

SMTP_HOST="${1:-localhost}"
SMTP_PORT="${2:-587}"
COUNT="${3:-100}"
FROM="${4:-test@example.com}"
TO="${5:-test@example.com}"

echo "=================================================================="
echo " Quick-Notify SMTP Performance Test"
echo " Target: ${SMTP_HOST}:${SMTP_PORT}"
echo " Messages: $COUNT"
echo " From: $FROM"
echo " To: $TO"
echo "=================================================================="
echo ""

START_TIME=$(date +%s%N)

for i in $(seq 1 $COUNT); do
    {
        sleep 0.1
        echo "EHLO test"
        sleep 0.1
        echo "MAIL FROM:<${FROM}>"
        sleep 0.1
        echo "RCPT TO:<${TO}>"
        sleep 0.1
        echo "DATA"
        sleep 0.1
        echo "Subject: Test ${i}"
        echo "From: ${FROM}"
        echo "To: ${TO}"
        echo ""
        echo "Test message ${i}"
        echo "."
        sleep 0.1
        echo "QUIT"
    } | nc -w 5 "$SMTP_HOST" "$SMTP_PORT" >/dev/null 2>&1 &
done

wait

END_TIME=$(date +%s%N)
ELAPSED_MS=$(( (END_TIME - START_TIME) / 1000000 ))
ELAPSED_S=$(echo "scale=2; $ELAPSED_MS / 1000" | bc)
RATE=$(echo "scale=2; $COUNT / $ELAPSED_S" | bc)

echo "Results:"
echo "  Total time: ${ELAPSED_S}s"
echo "  Messages: $COUNT"
echo "  Rate: ${RATE} msg/s"
echo "  Avg latency: $((ELAPSED_MS / COUNT))ms"
echo ""

# Check queue
echo "Queue status:"
postqueue -p 2>/dev/null | tail -1 || echo "  (unable to check)"
