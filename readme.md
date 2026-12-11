# PEMBAGIAN SUBNET
| segmen | kebutuhan host | prefix | network address | broadcast address | pool dhcp |
| --- | --- | --- | --- | --- | --- |
| Rhodesisland | 220 | /24 | 192.196.0.0 | 192.196.0.255 | 192.196.0.10-192.196.0.254 |
| Ursus | 150 | /24 | 192.196.1.0 | 192.196.1.255 | 192.196.1.10-192.196.1.254 |
| Laterano | 75 | /25 | 192.196.2.0 | 192.196.2.127 | 192.196.2.10-192.196.2.126 |
| Yan | 20 | /27 | 192.196.2.128 | 192.196.2.159 | 192.196.2.140-192.196.2.158 |
| Backbone | ≥ 2^(n+1) interface, n = jumlah MikroTik di topologi = ≥16| /27 | 192.196.2.160 | 192.196.2.191 | - |
| Link R1 - R2 | 2 | /30 | 192.196.2.192 | 192.196.2.195 | - |
| Link R1 - R3 | 2 | /30 | 192.196.2.196 | 192.196.2.199 | - |
| Link R2 - R3 | 2 | /30 | 192.196.2.200 | 192.196.2.203 | - |

## konfigurasi IP interface router (R1,R2,R3)
```bash
/system identity set name=R1
/ip address
add address=192.196.0.1/24 interface=ether1 comment="LAN-RhodesIsland"
add address=192.196.2.193/30 interface=ether2 comment="Link-R1-R2"
add address=192.196.2.197/30 interface=ether3 comment="Link-R1-R3"
add address=192.196.2.161/27 interface=ether5 comment="Backbone"
```
```bash
/system identity set name=R2
/ip address
add address=192.196.2.194/30 interface=ether2 comment="Link-R1-R2"
add address=192.196.2.201/30 interface=ether3 comment="Link-R2-R3"
add address=192.196.1.1/24 interface=ether4 comment="LAN-Ursus"
add address=192.196.2.162/27 interface=ether5 comment="Backbone"
```
```bash
/system identity set name=R3
/ip address
add address=192.196.2.129/27 interface=ether1 comment="LAN-Yan"
add address=192.196.2.202/30 interface=ether2 comment="Link-R2-R3"
add address=192.196.2.198/30 interface=ether3 comment="Link-R1-R3"
add address=192.196.2.1/25 interface=ether4 comment="LAN-Laterano"
add address=192.196.2.163/27 interface=ether5 comment="Backbone"
```
```bash
/ping 192.196.2.161
/ping 192.196.2.162
/ping 192.196.2.163
```

## konfigurasi DHCP & static lease SRV-Yan
R1 - rhodesisland
```bash
/ip pool add name=pool-rhodes ranges=192.196.0.10-192.196.0.254
/ip dhcp-server add name=dhcp-rhodes interface=ether1 address-pool=pool-rhodes disabled=no
/ip dhcp-server network add address=192.196.0.0/24 gateway=192.196.0.1 comment="LAN RhodesIsland"
```
R2 - ursus
```bash
/ip pool add name=pool-ursus ranges=192.196.1.10-192.196.1.254
/ip dhcp-server add name=dhcp-ursus interface=ether4 address-pool=pool-ursus disabled=no
/ip dhcp-server network add address=192.196.1.0/24 gateway=192.196.1.1 comment="LAN Ursus"
```
R3 - yan & laterano
```bash
/ip pool
add name=pool-yan ranges=192.196.2.135-192.196.2.158
add name=pool-laterano ranges=192.196.2.10-192.196.2.126

/ip dhcp-server
add name=dhcp-yan interface=ether1 address-pool=pool-yan disabled=no
add name=dhcp-laterano interface=ether4 address-pool=pool-laterano disabled=no

/ip dhcp-server network
add address=192.196.2.128/27 gateway=192.196.2.129 comment="LAN Yan"
add address=192.196.2.0/25 gateway=192.196.2.1 comment="LAN Laterano"

# sesuaikan mac-address SRV-Yan
# ip link show eth0
/ip dhcp-server lease add address=192.196.2.130 mac-address=02:42:76:e3:1d:00 server=dhcp-yan comment="Static Lease SRV-Yan"
```

## dynamic routing OSPF - ptp (point to point)
R1
```bash
/routing ospf instance add name=ospf1 version=2 router-id=1.1.1.1
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="link ke R2"
add area=backbone interfaces=ether3 type=ptp comment="link ke R3"
add area=backbone interfaces=ether1 passive comment="LAN RhodesIsland"
add area=backbone interfaces=ether5 passive comment="Backbone"
```
R2
```bash
/routing ospf instance add name=ospf1 version=2 router-id=2.2.2.2
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="link ke R1"
add area=backbone interfaces=ether3 type=ptp comment="link ke R3"
add area=backbone interfaces=ether4 passive comment="LAN Ursus"
add area=backbone interfaces=ether5 passive comment="Backbone"
```
R3
```bash
/routing ospf instance add name=ospf1 version=2 router-id=3.3.3.3
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="link ke R2"
add area=backbone interfaces=ether3 type=ptp comment="link ke R1"
add area=backbone interfaces=ether1 passive comment="LAN Yan"
add area=backbone interfaces=ether4 passive comment="LAN Laterano"
add area=backbone interfaces=ether5 passive comment="Backbone"
```
```bash
/ip route print #check DAo

# run dhcp on client
udhcpc -i eth0
# expected lease for yan: 192.196.2.130

# check ping to other 3 clients
ip -br addr

# example for bagian A:
rhodes
192.196.0.253

ursus
192.196.1.254

laterano
192.196.2.126

yan
192.196.2.130
```

## Uplink NAT1, Masquerade, & Redistribusi Default Route OSPF

R1
```bash
# Aktifkan DHCP client pada ether4
/ip dhcp-client add interface=ether4 disabled=no comment="uplink ke Node NAT"

# Konfigurasi NAT masquerade
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT internet via ether4"

# Sebarkan default route R1 ke R2 dan R3 melalui OSPF
/routing ospf instance set [find name=ospf1] originate-default=if-installed
```
validate
```bash
# validate in R2 & R3 -> DAo 0.0.0.0/0 gateway R1
/ip route print
# ping from client
ping 8.8.8.8
```

## konfigurasi DNS Server (BIND) & Web Server (NGINX) - SRV-Yan

`/etc/bind/named.conf.options`
```
options {
    directory "/var/cache/bind";
    forwarders {
        1.1.1.1;
        8.8.8.8;
    };
    dnssec-validation auto;
    allow-query { any; };
    listen-on { any; };
};
```
`/etc/bind/named.conf.local`
```
zone "netics.org" {
    type master;
    file "/etc/bind/db.netics.org";
};
```

```bash
mkdir -p /var/cache/bind
chown -R named:named /var/cache/bind /etc/bind

cat << 'EOF' > /etc/bind/named.conf
include "/etc/bind/named.conf.options";
include "/etc/bind/named.conf.local";
EOF
```

`/etc/bind/db.netics.org`
```
$TTL    604800
@       IN      SOA     ns1.netics.org. admin.netics.org. (
                              2         ; Serial
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      ns1.netics.org.
ns1     IN      A       192.196.2.130
www     IN      A       192.196.2.130
```
konfigurasi NGINX
`/var/www/html/index.html`
```
 isi dengan kode dari index.html bagian A
```

```bash
cat << 'EOF' > /etc/nginx/http.d/default.conf
server {
    listen 80;
    server_name www.netics.org netics.org _;

    root /var/www/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
EOF
```

running DNS service & nginx
```bash
chown -R root:named /etc/bind
chmod 750 /etc/bind
chmod 640 /etc/bind/*
mkdir -p /var/cache/bind
chown -R named:named /var/cache/bind
chmod 755 /var/cache/bind

named -u named -c /etc/bind/named.conf
nginx
# nginx -s reload
# named -c /etc/bind/named.conf
```

## distribusi alamat dns via dhcp

R1
```bash
/ip dhcp-server network set [find address="192.196.0.0/24"] dns-server=192.196.2.130
```
R2
```bash
/ip dhcp-server network set [find address="192.196.1.0/24"] dns-server=192.196.2.130
```
R3
```bash
/ip dhcp-server network set [find address="192.196.2.128/27"] dns-server=192.196.2.130
/ip dhcp-server network set [find address="192.196.2.0/25"] dns-server=192.196.2.130
```

renew ip & dhcp in clients
```bash
ip addr flush dev eth0
udhcpc -i eth0
cat /etc/resolv.conf

nslookup www.netics.org
nslookup google.com
```

## firewall
R3
```bash
/ip firewall filter
add chain=forward connection-state=established,related action=accept comment="F: established, related"
add chain=forward connection-state=invalid action=drop comment="F: invalid"
add chain=forward dst-address=192.196.2.130 protocol=udp dst-port=53 action=accept comment="F: SRV-Yan DNS udp"
add chain=forward dst-address=192.196.2.130 protocol=tcp dst-port=53,80 action=accept comment="F: SRV-Yan DNS tcp, HTTP"
add chain=forward dst-address=192.196.2.130 protocol=icmp action=accept comment="F: SRV-Yan ICMP"
add chain=forward src-address=192.196.0.0/24 dst-address=192.196.2.130 protocol=tcp dst-port=22 action=accept comment="F: SRV-Yan SSH dari RhodesIsland"
add chain=forward dst-address=192.196.2.130 action=drop log=yes log-prefix="DROP-SRVYAN" comment="F: SRV-Yan lainnya"

/ip firewall filter print
```
R2
```bash
/ip firewall filter
add chain=forward connection-state=established,related action=accept comment="F: established, related"
add chain=forward connection-state=invalid action=drop comment="F: invalid"
add chain=forward src-address=192.196.0.0/24 dst-address=192.196.1.0/24 action=accept comment="F: RhodesIsland ke Ursus"
add chain=forward src-address=192.196.2.0/25 dst-address=192.196.1.0/24 action=accept comment="F: Laterano ke Ursus"
add chain=forward in-interface=ether4 dst-address=!192.196.2.130 action=drop log=yes log-prefix="DROP-URSUS" comment="F: Ursus selain SRV-Yan"

/ip firewall filter print
```

`Uji Policy`
policy 1 (seluruh ruang ke svr-yan)
```bash
ping -c 2 192.196.2.130
nslookup www.netics.org
curl -I http://www.netics.org
```
policy 2
```bash (rhodes ke svr-yan)
nc -zv -w 3 192.196.2.130 22

# to activate ssh (svr-yan):
apk add openssh-server openssh-client-default
ssh-keygen -A
/usr/sbin/sshd
passwd

# to deactivate ssh
killall sshd

# check ssh
netstat -tulnp | grep 22
```
policy 3 (ruang selain di atas ke srv-yan)
```bash
# tes dari ruangan selain rhodes ke srv-yan
nc -zv -w 3 192.196.2.130 22 

# tes dari rhodes ke srv-yan di layanan berbeda
nc -zv -w 3 192.196.2.130 42

# both expected fail
```
policy 4 (ursus ke seluruh dst selain srv-yan)
```bash
ping 
# expected fail
```
policy 5 (rhodes & laterano ke ursus)
```bash
ping 192.196.1.254
# ip client ursus
```
check from R2 & R3
```bash
/ip firewall filter print stats
```

## export
R1
```bash
/system backup save name=R1-backup
/export file=R1-export
/file print
```
R2
```bash
/system backup save name=R2-backup
/export file=R2-export
/file print
```
R3
```bash
/system backup save name=R3-backup
/export file=R3-export
/file print
```
