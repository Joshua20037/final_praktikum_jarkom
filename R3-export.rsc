# 2026-12-11 17:31:05 by RouterOS 7.24.6
# system id = elcnMMwstRM
#
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/ip pool
add name=pool-yan ranges=192.196.2.135-192.196.2.158
add name=pool-laterano ranges=192.196.2.10-192.196.2.126
/ip dhcp-server
add address-pool=pool-yan interface=ether1 name=dhcp-yan
add address-pool=pool-laterano interface=ether4 name=dhcp-laterano
/routing ospf instance
add name=ospf1 router-id=3.3.3.3
/routing ospf area
add instance=ospf1 name=backbone
/ip address
add address=192.196.2.129/27 comment=LAN-Yan interface=ether1 network=\
    192.196.2.128
add address=192.196.2.202/30 comment=Link-R2-R3 interface=ether2 network=\
    192.196.2.200
add address=192.196.2.198/30 comment=Link-R1-R3 interface=ether3 network=\
    192.196.2.196
add address=192.196.2.1/25 comment=LAN-Laterano interface=ether4 network=\
    192.196.2.0
add address=192.196.2.163/27 comment=Backbone interface=ether5 network=\
    192.196.2.160
/ip dhcp-client
add interface=ether1 name=client1
/ip dhcp-server lease
add address=192.196.2.130 comment="Static Lease SRV-Yan" mac-address=\
    02:42:76:E3:1D:00 server=dhcp-yan
/ip dhcp-server network
add address=192.196.2.0/25 comment="LAN Laterano" dns-server=192.196.2.130 \
    gateway=192.196.2.1
add address=192.196.2.128/27 comment="LAN Yan" dns-server=192.196.2.130 \
    gateway=192.196.2.129
/ip firewall filter
add action=accept chain=forward comment="F: established, related" \
    connection-state=established,related
add action=drop chain=forward comment="F: invalid" connection-state=invalid
add action=accept chain=forward comment="F: SRV-Yan DNS udp" dst-address=\
    192.196.2.130 dst-port=53 protocol=udp
add action=accept chain=forward comment="F: SRV-Yan DNS tcp, HTTP" \
    dst-address=192.196.2.130 dst-port=53,80 protocol=tcp
add action=accept chain=forward comment="F: SRV-Yan ICMP" dst-address=\
    192.196.2.130 protocol=icmp
add action=accept chain=forward comment="F: SRV-Yan SSH dari RhodesIsland" \
    dst-address=192.196.2.130 dst-port=22 protocol=tcp src-address=\
    192.196.0.0/24
add action=drop chain=forward comment="F: SRV-Yan lainnya" dst-address=\
    192.196.2.130 log=yes log-prefix=DROP-SRVYAN
/routing ospf interface-template
add area=backbone comment="link ke R2" interfaces=ether2 type=ptp
add area=backbone comment="link ke R1" interfaces=ether3 type=ptp
add area=backbone comment="LAN Yan" interfaces=ether1 passive
add area=backbone comment="LAN Laterano" interfaces=ether4 passive
add area=backbone comment=Backbone interfaces=ether5 passive
/system identity
set name=R3
