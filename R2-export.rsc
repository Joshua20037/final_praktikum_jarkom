# 2026-12-11 17:30:56 by RouterOS 7.24.6
# system id = q/ZXN9ZKH5D
#
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/ip pool
add name=pool-ursus ranges=192.196.1.10-192.196.1.254
/ip dhcp-server
add address-pool=pool-ursus interface=ether4 name=dhcp-ursus
/routing ospf instance
add name=ospf1 router-id=2.2.2.2
/routing ospf area
add instance=ospf1 name=backbone
/ip address
add address=192.196.2.194/30 comment=Link-R1-R2 interface=ether2 network=\
    192.196.2.192
add address=192.196.2.201/30 comment=Link-R2-R3 interface=ether3 network=\
    192.196.2.200
add address=192.196.1.1/24 comment=LAN-Ursus interface=ether4 network=\
    192.196.1.0
add address=192.196.2.162/27 comment=Backbone interface=ether5 network=\
    192.196.2.160
/ip dhcp-client
# Interface not active
add interface=ether1 name=client1
/ip dhcp-server network
add address=192.196.1.0/24 comment="LAN Ursus" dns-server=192.196.2.130 \
    gateway=192.196.1.1
/ip firewall filter
add action=accept chain=forward comment="F: established, related" \
    connection-state=established,related
add action=drop chain=forward comment="F: invalid" connection-state=invalid
add action=accept chain=forward comment="F: RhodesIsland ke Ursus" \
    dst-address=192.196.1.0/24 src-address=192.196.0.0/24
add action=accept chain=forward comment="F: Laterano ke Ursus" dst-address=\
    192.196.1.0/24 src-address=192.196.2.0/25
add action=drop chain=forward comment="F: Ursus selain SRV-Yan" dst-address=\
    !192.196.2.130 in-interface=ether4 log=yes log-prefix=DROP-URSUS
/routing ospf interface-template
add area=backbone comment="link ke R1" interfaces=ether2 type=ptp
add area=backbone comment="link ke R3" interfaces=ether3 type=ptp
add area=backbone comment="LAN Ursus" interfaces=ether4 passive
add area=backbone comment=Backbone interfaces=ether5 passive
/system identity
set name=R2
