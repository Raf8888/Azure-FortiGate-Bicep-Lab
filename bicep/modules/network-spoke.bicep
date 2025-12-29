param location string
param vnetName string
param addressPrefix string
param subnetName string
param subnetPrefix string
param hubVnetId string
param fgtLanIp string
param adminUsername string
@secure()
param adminPassword string
param vmName string
param vmSize string
param peeringName string = 'hub-to-spoke'

resource rtSpoke 'Microsoft.Network/routeTables@2023-04-01' = {
  name: 'rt-spoke'
  location: location
  properties: {
    routes: [
      {
        name: 'Default'
        properties: {
          addressPrefix: '0.0.0.0/0'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: fgtLanIp
        }
      }
    ]
  }
}

resource spokeVnet 'Microsoft.Network/virtualNetworks@2023-04-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetPrefix
          routeTable: {
            id: rtSpoke.id
          }
        }
      }
    ]
  }
}

// Peerings
resource peeringSpokeToHub 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2023-04-01' = {
  parent: spokeVnet
  name: 'spoke-to-hub'
  properties: {
    remoteVirtualNetwork: {
      id: hubVnetId
    }
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
  }
}

// Note: Hub-to-spoke peering usually requires access to Hub VNet (often in another RG).
// For simplicity in this mono-RG deployment, we deploy it here or in main.
// To avoid circular dependencies in modules if they were separate, we'll return the ID and do peering in main. 
// But since we are in one file scope effectively via main, we can do the reverse here using `existing` reference if needed, 
// OR just do both peerings in main.bicep to rely on resource objects.
// Let's do Spoke-to-Hub here, and Hub-to-Spoke in main.bicep or pass a flag.

resource spokeNic 'Microsoft.Network/networkInterfaces@2023-04-01' = {
  name: 'nic-${vmName}'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: spokeVnet.properties.subnets[0].id
          }
        }
      }
    ]
  }
}

resource spokeVm 'Microsoft.Compute/virtualMachines@2023-03-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: spokeNic.id
        }
      ]
    }
  }
}

output vnetId string = spokeVnet.id
