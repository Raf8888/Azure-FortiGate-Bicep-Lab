param location string
param vnetName string
param addressPrefix string
param subnets object

resource wanNsg 'Microsoft.Network/networkSecurityGroups@2023-04-01' = {
  name: 'nsg-wan'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-HTTPS'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '443'
        }
      }
      {
        name: 'Allow-SSH'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
        }
      }
      {
        name: 'Allow-SSL-VPN'
        properties: {
          priority: 115
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '8443'
        }
      }
      {
        name: 'Allow-ICMP'
        properties: {
          priority: 120
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Icmp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource lanNsg 'Microsoft.Network/networkSecurityGroups@2023-04-01' = {
  name: 'nsg-lan'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-All-Inbound'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource hubVnet 'Microsoft.Network/virtualNetworks@2023-04-01' = {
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
        name: subnets.wan.name
        properties: {
          addressPrefix: subnets.wan.prefix
          networkSecurityGroup: {
            id: wanNsg.id
          }
        }
      }
      {
        name: subnets.lan.name
        properties: {
          addressPrefix: subnets.lan.prefix
          networkSecurityGroup: {
            id: lanNsg.id
          }
        }
      }
    ]
  }
}

output vnetId string = hubVnet.id
output wanSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnets.wan.name)
output lanSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnets.lan.name)
