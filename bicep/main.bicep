targetScope = 'subscription'

@description('Location for all resources.')
param location string
@description('Name of the resource group to create/use.')
param resourceGroupName string
@description('Admin password for VMs. Secure string.')
@secure()
param adminPassword string

// Load configuration from JSON
var lab = loadJsonContent('../config/lab.json')

// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2021-04-01' = {
  name: resourceGroupName
  location: location
}

// Module: Hub Network
module hubNetwork './modules/network-hub.bicep' = {
  scope: rg
  name: 'hubNetworkDeploy'
  params: {
    location: location
    vnetName: lab.hub.vnetName
    addressPrefix: lab.hub.addressPrefix
    subnets: lab.hub.subnets
  }
}

// Module: FortiGate
module fortigate './modules/fortigate.bicep' = {
  scope: rg
  name: 'fortigateDeploy'
  params: {
    location: location
    vmName: lab.fortigate.vmName
    size: lab.fortigate.size
    version: lab.fortigate.version
    adminUsername: lab.fortigate.adminUsername
    adminPassword: adminPassword
    publicIpName: lab.fortigate.publicIpName
    dnsLabelPrefix: lab.fortigate.dnsLabelPrefix
    wanSubnetId: hubNetwork.outputs.wanSubnetId
    lanSubnetId: hubNetwork.outputs.lanSubnetId
  }
}

// Module: Spoke Network
module spokeNetwork './modules/network-spoke.bicep' = {
  scope: rg
  name: 'spokeNetworkDeploy'
  params: {
    location: location
    vnetName: lab.spoke.vnetName
    addressPrefix: lab.spoke.addressPrefix
    subnetName: lab.spoke.subnet.name
    subnetPrefix: lab.spoke.subnet.prefix
    hubVnetId: hubNetwork.outputs.vnetId
    fgtLanIp: fortigate.outputs.lanIp
    adminUsername: lab.spoke.vm.adminUsername
    adminPassword: adminPassword
    vmName: lab.spoke.vm.name
    vmSize: lab.spoke.vm.size
  }
}

// Hub-to-Spoke Peering (Separate resource to avoid circular deps in modules)
module peerHubToSpoke './modules/peering.bicep' = {
  scope: rg
  name: 'hubToSpokePeering'
  params: {
    localVnetName: lab.hub.vnetName
    remoteVnetId: spokeNetwork.outputs.vnetId
    peeringName: 'hub-to-spoke'
  }
  dependsOn: [
    hubNetwork
    spokeNetwork
  ]
}

output fgtPublicIp string = fortigate.outputs.publicIp
output fgtFqdn string = fortigate.outputs.fqdn
output adminUsername string = lab.fortigate.adminUsername
output loginUrl string = 'https://${fortigate.outputs.fqdn}'
