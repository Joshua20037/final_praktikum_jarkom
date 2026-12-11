# 2026-12-11 17:30:40 by RouterOS 7.24.6
# system id = PXEenhrVG6N
#
/interface ethernet
set [ find default-name=ether1 ] disable-running-check=no
set [ find default-name=ether2 ] disable-running-check=no
set [ find default-name=ether3 ] disable-running-check=no
set [ find default-name=ether4 ] disable-running-check=no
set [ find default-name=ether5 ] disable-running-check=no
/ip pool
add name=pool-rhodes ranges=192.196.0.10-192.196.0.254
/ip dhcp-server
add address-pool=pool-rhodes interface=ether1 name=dhcp-rhodes
/routing ospf instance
add name=ospf1 originate-default=if-installed router-id=1.1.1.1
/routing ospf area
add instance=ospf1 name=backbone
/ip address
add address=192.196.0.1/24 comment=LAN-RhodesIsland interface=ether1 network=\
    192.196.0.0
add address=192.196.2.193/30 comment=Link-R1-R2 interface=ether2 network=\
    192.196.2.192
add address=192.196.2.197/30 comment=Link-R1-R3 interface=ether3 network=\
    192.196.2.196
add address=192.196.2.161/27 comment=Backbone interface=ether5 network=\
    192.196.2.160
/ip dhcp-client
add interface=ether1 name=client1
add comment="uplink ke Node NAT" interface=ether4 name=client2
/ip dhcp-server network
add address=192.196.0.0/24 comment="LAN RhodesIsland" dns-server=\
    192.196.2.130 gateway=192.196.0.1
/ip firewall nat
add action=masquerade chain=srcnat comment="NAT internet via ether4" \
    out-interface=ether4
/routing ospf interface-template
add area=backbone comment="link ke R2" interfaces=ether2 type=ptp
add area=backbone comment="link ke R3" interfaces=ether3 type=ptp
add area=backbone comment="LAN RhodesIsland" interfaces=ether1 passive
add area=backbone comment=Backbone interfaces=ether5 passive
/system identity
set name=R1
