#!/bin/bash
set -u

passed=0
failed=0

test_ping() {
    local name="$1"
    local source="$2"
    local destination="$3"
    local expected="$4"

    echo ""
    echo "Testing: $name"

    if ip netns exec "$source" ping -c 2 -W 2 "$destination" >/dev/null 2>&1; then
        actual="PASS"
    else
        actual="BLOCKED"
    fi

    if [ "$actual" = "$expected" ]; then
        echo "PASS - Expected: $expected, Actual: $actual"
        ((passed+=1))
    else
        echo "FAIL - Expected: $expected, Actual: $actual"
        ((failed+=1))
    fi
}

echo "================================"
echo " MINI HOME NETWORK TEST RESULTS"
echo "================================"

test_ping "IoT internal communication" iot1 192.168.10.11 PASS
test_ping "PC internal communication" pc1 192.168.20.11 PASS
test_ping "PC to IoT communication" pc1 192.168.10.10 PASS
test_ping "IoT to PC communication" iot1 192.168.20.10 BLOCKED

echo ""
echo "Passed: $passed"
echo "Failed: $failed"

echo ""
echo "FIREWALL RULES:"
ip netns exec router iptables -L FORWARD -v -n

[ "$failed" -eq 0 ]
