# Azure FortiGate Hub-Spoke Lab (Bicep)

This repository contains a **Clean Slate**, simplified implementation of the Azure FortiGate Hub-Spoke Lab using **Azure Bicep** and **PowerShell**.

## Features
*   **Infrastructure as Code**: All resources defined in modular Bicep files (`bicep/`).
*   **Configuration**: Single source of truth in `config/lab.json`.
*   **Automation**: One-click deployment via `Deploy-Lab.ps1`.
*   **No Dependency Hell**: Uses `az` CLI and standard Bicep; no complex script parsing.

## Prerequisites
*   [Azure CLI](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli) installed and logged in (`az login`).
*   PowerShell 5.1 or Core.

## Quick Start

1.  **Edit Configuration** (Optional):
    *   Open `config/lab.json` to change region, VM sizes, or resource names.

2.  **Deploy**:
    ```powershell
    .\Deploy-Lab.ps1
    ```
    *   The script will automatically prompt for an Admin Password (securely) if not found in `lab.json`.
    *   It creates the Resource Group and deploys all resources.

3.  **Access**:
    *   Upon success, the script outputs the **FortiGate Public IP**, **FQDN**, and **Login URL**.
    *   Default Admin User: See `lab.json` (default: `fgtadmin`).
    *   Default Password: See `lab.json` (default: `LabNet!2025xY`).

## Architecture
*   **Hub VNet**: `10.200.0.0/16`
    *   Contains FortiGate (WAN/LAN).
*   **Spoke VNet**: `10.201.0.0/16`
    *   Contains Workload VM (`vm-spoke-01`).
    *   Peered to Hub.
    *   UDR routing `0.0.0.0/0` -> FortiGate LAN IP.

## SSL VPN Access
To connect to the lab from your laptop:
1.  **Configure**: Run `scripts\Configure-Fgt-Vpn.ps1` (or apply `vpn_config_commands.txt` manually).
2.  **Connect**: Use FortiClient.
    *   **Gateway**: `https://<FGT-IP>:8443`
    *   **User**: `vpnuser` / `VpnUser123!`
    *   **Client IP**: `10.210.1.x` (Split Tunneling active for `10.200.0.0/16` and `10.201.0.0/16`)

## Credentials Reference

| Resource | Username | Default Password | Notes |
| :--- | :--- | :--- | :--- |
| **FortiGate VM** | `fgtadmin` | `LabNet!2025xY` | Configured in `lab.json` |
| **Spoke VM (Ubuntu)** | `azureuser` | `LabNet!2025xY` | Shared admin password |
| **VPN User** | `vpnuser` | `VpnUser123!` | Local user on FortiGate |


## Folder Structure
*   `bicep/`: Bicep modules (`main.bicep`, `modules/`).
*   `config/`: Configuration files (`lab.json`).
*   `Deploy-Lab.ps1`: Main automation script.
