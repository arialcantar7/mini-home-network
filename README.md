# Mini Home Network with VLAN Segmentation

## 1. Project Overview

This project simulates a small home network using Linux network namespaces, virtual Ethernet interfaces, a VLAN-aware Linux bridge, a router, and firewall rules.

The purpose is to demonstrate network segmentation and how firewall policies can control communication between different groups of devices.

## 2. Network Architecture

The network contains two VLANs:

| VLAN | Purpose | Subnet |
|---|---|---|
| VLAN 10 | IoT Devices | 192.168.10.0/24 |
| VLAN 20 | Secure PCs | 192.168.20.0/24 |

### Network Devices

| Device | IP Address | VLAN |
|---|---|---|
| IoT-1 | 192.168.10.10 | 10 |
| IoT-2 | 192.168.10.11 | 10 |
| PC-1 | 192.168.20.10 | 20 |
| PC-2 | 192.168.20.11 | 20 |
| Router VLAN 10 | 192.168.10.1 | 10 |
| Router VLAN 20 | 192.168.20.1 | 20 |

## 3. Technologies Used

- Linux network namespaces
- Virtual Ethernet (veth) pairs
- VLAN-aware Linux bridge
- Inter-VLAN routing
- Linux iptables firewall
- Bash scripting

## 4. Firewall Policy

The router uses a default-deny forwarding policy.

- VLAN 20 PCs can initiate connections to VLAN 10 IoT devices.
- VLAN 10 IoT devices cannot initiate connections to VLAN 20 PCs.
- Established and related return traffic is allowed.
- Other forwarded traffic is blocked by default.

This policy provides an additional layer of protection for personal computers against potentially insecure IoT devices.

## 5. Testing and Results

The project includes an automated testing script.

| Test | Expected Result | Actual Result |
|---|---|---|
| IoT-1 to IoT-2 | Success | Success |
| PC-1 to PC-2 | Success | Success |
| PC-1 to IoT-1 | Success | Success |
| IoT-1 to PC-1 | Blocked | Blocked |

**Final test results: 4 passed, 0 failed.**

Firewall packet counters also confirmed that traffic was accepted or dropped according to the configured rules.

## 6. Running the Project

### Requirements

- Linux environment
- Root privileges
- iproute2
- iptables
- iputils-ping

### Create the Network

```bash
sudo bash scripts/setup.sh
```

### Run the Tests

```bash
sudo bash scripts/test.sh
```

## 7. Project Structure

```text
mini-home-network/
├── README.md
└── scripts/
    ├── setup.sh
    └── test.sh
```

## 8. Conclusion

This project demonstrates how VLAN segmentation separates devices into different logical networks and how inter-VLAN routing and firewall rules control communication between them.

The final implementation successfully allows trusted personal computers to initiate connections to IoT devices while preventing IoT devices from initiating connections to personal computers.