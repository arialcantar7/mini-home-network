#!/bin/bash
set -e

if [ "$EUID" -ne 0 ]; then
    echo "Please run with sudo."
    exit 1
fi

echo "Cleaning up previous network..."

for ns in iot1 iot2 pc1 pc2 router; do
    ip netns del "$ns" 2>/dev/null || true
done

for dev in v-iot1 v-iot2 v-pc1 v-pc2 v-router10 v-router20; do
    ip link del "$dev" 2>/dev/null || true
done

ip link del br0 2>/dev/null || true

# Allow Linux bridge traffic in Codespaces
sysctl -w net.bridge.bridge-nf-call-iptables=0

echo "Creating VLAN-aware switch..."

ip link add br0 type bridge vlan_filtering 1
ip link set br0 up

# Create device namespaces
for ns in iot1 iot2 pc1 pc2 router; do
    ip netns add "$ns"
done

# Function to connect devices to VLANs
connect_device() {
    local name=$1
    local vlan=$2
    local address=$3

    ip link add "v-$name" type veth peer name "n-$name"
    ip link set "n-$name" netns "$name"
    ip link set "v-$name" master br0

    bridge vlan add dev "v-$name" vid "$vlan" pvid untagged
    bridge vlan del dev "v-$name" vid 1 2>/dev/null || true

    ip link set "v-$name" up

    ip netns exec "$name" ip link set "n-$name" name eth0
    ip netns exec "$name" ip link set lo up
    ip netns exec "$name" ip addr add "$address" dev eth0
    ip netns exec "$name" ip link set eth0 up
}

echo "Creating IoT devices..."
connect_device iot1 10 192.168.10.10/24
connect_device iot2 10 192.168.10.11/24

echo "Creating secure PCs..."
connect_device pc1 20 192.168.20.10/24
connect_device pc2 20 192.168.20.11/24

echo "Creating router..."

ip link add v-router10 type veth peer name r10
ip link add v-router20 type veth peer name r20

ip link set r10 netns router
ip link set r20 netns router

for port in v-router10 v-router20; do
    ip link set "$port" master br0
done

bridge vlan add dev v-router10 vid 10 pvid untagged
bridge vlan add dev v-router20 vid 20 pvid untagged

bridge vlan del dev v-router10 vid 1 2>/dev/null || true
bridge vlan del dev v-router20 vid 1 2>/dev/null || true

ip link set v-router10 up
ip link set v-router20 up

ip netns exec router ip link set lo up
ip netns exec router ip link set r10 up
ip netns exec router ip link set r20 up

ip netns exec router ip addr add 192.168.10.1/24 dev r10
ip netns exec router ip addr add 192.168.20.1/24 dev r20

# Enable routing
ip netns exec router sysctl -w net.ipv4.ip_forward=1

# Configure default gateways
ip netns exec iot1 ip route add default via 192.168.10.1
ip netns exec iot2 ip route add default via 192.168.10.1
ip netns exec pc1 ip route add default via 192.168.20.1
ip netns exec pc2 ip route add default via 192.168.20.1

echo "Configuring firewall..."

ip netns exec router iptables -F FORWARD
ip netns exec router iptables -P FORWARD DROP

ip netns exec router iptables -A FORWARD \
    -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

ip netns exec router iptables -A FORWARD \
    -i r20 -o r10 \
    -s 192.168.20.0/24 -d 192.168.10.0/24 -j ACCEPT

echo "Network successfully created!"
echo "VLAN 10: IoT devices"
echo "VLAN 20: Secure PCs"
echo "Router: 192.168.10.1 / 192.168.20.1"
echo "Firewall: PCs can initiate connections to IoT devices."
echo "Firewall: IoT devices cannot initiate connections to PCs."
