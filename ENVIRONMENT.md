# 🌐 Environment Dashboard

This document serves as the central reference for the multi-site FortiGate lab environment.

## 🔑 Credentials Reference (Shared)

These credentials are consistent across both sites unless manually changed.

| Resource | Username | Password | Purpose |
| :--- | :--- | :--- | :--- |
| **FortiGate Admin** | `fgtadmin` | `LabNet!2025xY` | Web GUI & SSH Access |
| **Spoke VM (Linux)** | `azureuser` | `LabNet!2025xY` | SSH Access to Workloads |
| **VPN User** | `vpnuser` | `VpnUser123!` | SSL VPN Client Access |

---

## 🏗️ Site A (Main Office)
**Location:** West Europe (`westeurope`)
**Resource Group:** `rg-bicep-lab-01`

### Access Links
*   **FortiGate GUI:** [https://fgt-bicep-lab-64ezfw7fchbcg.westeurope.cloudapp.azure.com](https://fgt-bicep-lab-64ezfw7fchbcg.westeurope.cloudapp.azure.com)
*   **SSL VPN Gateway:** `https://108.142.251.122:8443`

### Network Map
| Description | Address Space | Details |
| :--- | :--- | :--- |
| **Hub VNet** | `10.200.0.0/16` | Contains Firewall |
| - WAN Subnet | `10.200.0.0/24` | FortiGate Port 1 (Public facing) |
| - LAN Subnet | `10.200.1.0/24` | FortiGate Port 2 (Internal) |
| **Spoke VNet** | `10.201.0.0/16` | Peered to Hub |
| - Workload VM | `10.201.1.4` | Access via Jumpbox or VPN |

---

## 🏢 Site B (Branch Office)
**Location:** North Europe (`northeurope`)
**Resource Group:** `rg-bicep-lab-site-b`

### Access Links
*   **FortiGate GUI:** [https://fgt-bicep-lab-vwpsimsa6x4i4.northeurope.cloudapp.azure.com](https://fgt-bicep-lab-vwpsimsa6x4i4.northeurope.cloudapp.azure.com)
*   **SSL VPN Gateway:** N/A (Admin only)

### Network Map
| Description | Address Space | Details |
| :--- | :--- | :--- |
| **Hub VNet** | `10.210.0.0/16` | Contains Firewall |
| - WAN Subnet | `10.210.0.0/24` | FortiGate Port 1 (Public facing) |
| - LAN Subnet | `10.210.1.0/24` | FortiGate Port 2 (Internal) |
| **Spoke VNet** | `10.211.0.0/16` | Peered to Hub |
| - Workload VM | `10.211.1.4` | Access via S2S VPN |

---

## 🔗 Site-to-Site VPN (Connectivity)
An IPsec tunnel connects **Site A** and **Site B**, allowing seamless traffic flow between the private networks.

*   **Tunnel Status:** ✅ UP
*   **Encapsulation:** AES128-SHA256 (DH14)
*   **Connectivity Test:**
    1.  Log into **Site A Spoke VM** (`10.201.1.4`).
    2.  Ping **Site B Spoke VM** (`10.211.1.4`).
    3.  Traffic flows securely over the internet via the IPsec tunnel.

---

## 📐 Architecture Diagram

```mermaid
graph TD
    subgraph "Azure West Europe (Site A)"
        FGT_A[FortiGate A]
        HUB_A[Hub VNet A\n10.200.0.0/16]
        SPOKE_A[Spoke VNet A\n10.201.0.0/16]
        VM_A[Spoke VM A\n10.201.1.4]
        
        HUB_A <--> SPOKE_A
        FGT_A <--> HUB_A
        SPOKE_A --> VM_A
        
        %% S2S VPN
        FGT_A <== IPsec VPN ==> FGT_B
    end

    subgraph "Azure North Europe (Site B)"
        FGT_B[FortiGate B]
        HUB_B[Hub VNet B\n10.210.0.0/16]
        SPOKE_B[Spoke VNet B\n10.211.0.0/16]
        VM_B[Spoke VM B\n10.211.1.4]
        
        HUB_B <--> SPOKE_B
        FGT_B <--> HUB_B
        SPOKE_B --> VM_B
    end

    CLIENT((SSL VPN Client)) -.-> FGT_A
```

---

## 🛡️ Firewall Policies (Current State)

### Site A (Hub)
| ID | Name | Source | Destination | Action | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | `Allow-All` | Any (LAN) | Any (WAN) | ACCEPT | Basic Internet Access |
| **2** | `SSL-VPN-to-LAN` | `SSL_VPN_Group` | Any (LAN) | ACCEPT | Remote Access |
| **3** | `S2S-Inbound` | Site B (VPN) | Any (LAN) | ACCEPT | Branch Traffic In |
| **4** | `S2S-Outbound` | Any (LAN) | Site B (VPN) | ACCEPT | Branch Traffic Out |

### Site B (Branch)
| ID | Name | Source | Destination | Action | Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | `Allow-All` | Any (LAN) | Any (WAN) | ACCEPT | Basic Internet Access |
| **3** | `S2S-Inbound` | Site A (VPN) | Any (LAN) | ACCEPT | HQ Traffic In |
| **4** | `S2S-Outbound` | Any (LAN) | Site A (VPN) | ACCEPT | HQ Traffic Out |

---

## 🛣️ Routing Table (Static)

### Site A (Hub)
| Destination | Gateway | Interface | Description |
| :--- | :--- | :--- | :--- |
| `0.0.0.0/0` | `10.200.0.1` | `port1` (WAN) | Default Internet Route |
| `10.201.0.0/16` | `10.200.1.1` | `port2` (LAN) | Route to **Local Spoke A** |
| `10.210.0.0/16` | N/A | `to_site_b` | Route to **Remote Hub B** (VPN) |
| `10.211.0.0/16` | N/A | `to_site_b` | Route to **Remote Spoke B** (VPN) |

### Site B (Branch)
| Destination | Gateway | Interface | Description |
| :--- | :--- | :--- | :--- |
| `0.0.0.0/0` | `10.210.0.1` | `port1` (WAN) | Default Internet Route |
| `10.211.0.0/16` | `10.210.1.1` | `port2` (LAN) | Route to **Local Spoke B** |
| `10.200.0.0/16` | N/A | `to_site_a` | Route to **Remote Hub A** (VPN) |
| `10.201.0.0/16` | N/A | `to_site_a` | Route to **Remote Spoke A** (VPN) |

