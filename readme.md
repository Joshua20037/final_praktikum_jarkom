# Dokumentasi Konfigurasi Jaringan — Bagian A (Final Praktikum Jarkom)

Dokumentasi ini berisi panduan lengkap serta penjelasan setiap bagian dan command untuk membangun topologi jaringan multi-router MikroTik (R1, R2, R3) dengan routing dinamis OSPF, layanan DHCP, akses internet via NAT, server DNS (BIND) & Web (NGINX) di **SRV-Yan**, kebijakan Firewall, hingga backup konfigurasi.

---

## 1. Pembagian Subnet (VLSM)

Subnetting dilakukan menggunakan metode **VLSM (Variable Length Subnet Mask)** agar alokasi IP sesuai dengan kebutuhan jumlah host tiap segmen dan tidak terjadi pemborosan alamat IP.

| Segmen | Kebutuhan Host | Prefix | Network Address | Broadcast Address | Pool DHCP |
| --- | --- | --- | --- | --- | --- |
| Rhodesisland | 220 | `/24` | `192.196.0.0` | `192.196.0.255` | `192.196.0.10-192.196.0.254` |
| Ursus | 150 | `/24` | `192.196.1.0` | `192.196.1.255` | `192.196.1.10-192.196.1.254` |
| Laterano | 75 | `/25` | `192.196.2.0` | `192.196.2.127` | `192.196.2.10-192.196.2.126` |
| Yan | 20 | `/27` | `192.196.2.128` | `192.196.2.159` | `192.196.2.140-192.196.2.158` |
| Backbone | ≥ 2^(n+1) interface, n = jumlah MikroTik di topologi = ≥16 | `/27` | `192.196.2.160` | `192.196.2.191` | `-` |
| Link R1 - R2 | 2 | `/30` | `192.196.2.192` | `192.196.2.195` | `-` |
| Link R1 - R3 | 2 | `/30` | `192.196.2.196` | `192.196.2.199` | `-` |
| Link R2 - R3 | 2 | `/30` | `192.196.2.200` | `192.196.2.203` | `-` |

### Penjelasan Tabel Subnet:
- **Rhodesisland (`/24`) & Ursus (`/24`)**: Memiliki kapasitas hingga `254` host usable ($2^8 - 2$), mencukupi untuk kebutuhan 220 dan 150 host.
- **Laterano (`/25`)**: Memiliki kapasitas `126` host usable ($2^7 - 2$), cukup untuk kebutuhan 75 host.
- **Yan (`/27`)**: Memiliki kapasitas `30` host usable ($2^5 - 2$), cukup untuk kebutuhan 20 host termasuk server `SRV-Yan`.
- **Backbone (`/27`)**: Menyediakan `30` IP usable untuk segmen penghubung antar router (tanpa DHCP).
- **Link Point-to-Point (`/30`)**: Menyediakan tepat `2` IP usable ($2^2 - 2$) untuk koneksi langsung antar dua router (`R1-R2`, `R1-R3`, `R2-R3`).
- **Pool DHCP**: IP awal pada setiap segmen LAN (misal `.1` untuk gateway dan `.2–.9` / `.130`) dicadangkan agar tidak dibagikan secara acak oleh DHCP Server.

---

## 2. Konfigurasi IP Interface Router (R1, R2, R3)

Bagian ini bertujuan memberi identitas pada masing-masing router MikroTik serta menetapkan alamat IP pada setiap interface yang terhubung ke LAN, link Point-to-Point (PtP), dan jaringan Backbone.

### R1
```bash
/system identity set name=R1
/ip address
add address=192.196.0.1/24 interface=ether1 comment="LAN-RhodesIsland"
add address=192.196.2.193/30 interface=ether2 comment="Link-R1-R2"
add address=192.196.2.197/30 interface=ether3 comment="Link-R1-R3"
add address=192.196.2.161/27 interface=ether5 comment="Backbone"
```

### R2
```bash
/system identity set name=R2
/ip address
add address=192.196.2.194/30 interface=ether2 comment="Link-R1-R2"
add address=192.196.2.201/30 interface=ether3 comment="Link-R2-R3"
add address=192.196.1.1/24 interface=ether4 comment="LAN-Ursus"
add address=192.196.2.162/27 interface=ether5 comment="Backbone"
```

### R3
```bash
/system identity set name=R3
/ip address
add address=192.196.2.129/27 interface=ether1 comment="LAN-Yan"
add address=192.196.2.202/30 interface=ether2 comment="Link-R2-R3"
add address=192.196.2.198/30 interface=ether3 comment="Link-R1-R3"
add address=192.196.2.1/25 interface=ether4 comment="LAN-Laterano"
add address=192.196.2.163/27 interface=ether5 comment="Backbone"
```

### Verifikasi Konektivitas Backbone
```bash
/ping 192.196.2.161
/ping 192.196.2.162
/ping 192.196.2.163
```

### Penjelasan Command:
- `/system identity set name=...`: Mengubah nama host/identitas router (R1, R2, R3) agar mudah dikenali di terminal/Winbox.
- `/ip address add address=<IP>/<Prefix> interface=<iface> comment="..."`: Menetapkan alamat IP statis dan subnet mask ke interface fisik tertentu beserta keterangan (`comment`) agar dokumentasi topologi rapi.
- `/ping <IP>`: Menguji konektivitas Layer 3 antar router pada segmen Backbone (`192.196.2.161` = R1, `192.196.2.162` = R2, `192.196.2.163` = R3) sebelum lanjut ke tahap routing.

---

## 3. Konfigurasi DHCP & Static Lease SRV-Yan

Bagian ini mengaktifkan **DHCP Server** di setiap router agar seluruh client pada segmen LAN mendapatkan IP secara otomatis, sekaligus memberikan **Static Lease** kepada `SRV-Yan` supaya alamat IP-nya tetap (`192.196.2.130`).

### R1 — RhodesIsland
```bash
/ip pool add name=pool-rhodes ranges=192.196.0.10-192.196.0.254
/ip dhcp-server add name=dhcp-rhodes interface=ether1 address-pool=pool-rhodes disabled=no
/ip dhcp-server network add address=192.196.0.0/24 gateway=192.196.0.1 comment="LAN RhodesIsland"
```

### R2 — Ursus
```bash
/ip pool add name=pool-ursus ranges=192.196.1.10-192.196.1.254
/ip dhcp-server add name=dhcp-ursus interface=ether4 address-pool=pool-ursus disabled=no
/ip dhcp-server network add address=192.196.1.0/24 gateway=192.196.1.1 comment="LAN Ursus"
```

### R3 — Yan & Laterano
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

### Penjelasan Command:
- `/ip pool add name=... ranges=...`: Membuat rentang alamat IP (`pool`) yang boleh dipinjamkan ke client. Pada segmen Yan, range dimulai dari `.135` sehingga IP `.130` aman dipakai khusus untuk server.
- `/ip dhcp-server add name=... interface=... address-pool=... disabled=no`: Membuat instance DHCP Server yang mendengarkan permintaan DHCP di interface LAN terkait dan langsung mengaktifkannya (`disabled=no`).
- `/ip dhcp-server network add address=... gateway=...`: Menentukan informasi jaringan (subnet mask dan default gateway) yang dikirimkan bersama IP lease kepada client.
- `ip link show eth0` *(dijalankan di SRV-Yan)*: Melihat alamat MAC (`link/ether`) interface `eth0` milik `SRV-Yan`.
- `/ip dhcp-server lease add address=192.196.2.130 mac-address=... server=dhcp-yan`: Mengikat (static lease) MAC address `SRV-Yan` ke IP `192.196.2.130` sehingga server selalu memperoleh IP yang konsisten setiap kali meminta DHCP.

---

## 4. Dynamic Routing OSPF — PtP (Point-to-Point)

Bagian ini mengonfigurasi **OSPFv2** (pada RouterOS v7) agar R1, R2, dan R3 saling bertukar tabel routing secara otomatis sehingga seluruh segmen LAN dapat berkomunikasi satu sama lain.

### R1
```bash
/routing ospf instance add name=ospf1 version=2 router-id=1.1.1.1
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="link ke R2"
add area=backbone interfaces=ether3 type=ptp comment="link ke R3"
add area=backbone interfaces=ether1 passive comment="LAN RhodesIsland"
add area=backbone interfaces=ether5 passive comment="Backbone"
```

### R2
```bash
/routing ospf instance add name=ospf1 version=2 router-id=2.2.2.2
/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1
/routing ospf interface-template
add area=backbone interfaces=ether2 type=ptp comment="link ke R1"
add area=backbone interfaces=ether3 type=ptp comment="link ke R3"
add area=backbone interfaces=ether4 passive comment="LAN Ursus"
add area=backbone interfaces=ether5 passive comment="Backbone"
```

### R3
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

### Verifikasi Routing & DHCP Client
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

### Penjelasan Command:
- `/routing ospf instance add name=ospf1 version=2 router-id=...`: Membuat proses/instance OSPFv2 (untuk IPv4) dengan `router-id` unik di tiap router (`1.1.1.1` untuk R1, `2.2.2.2` untuk R2, `3.3.3.3` untuk R3).
- `/routing ospf area add name=backbone area-id=0.0.0.0 instance=ospf1`: Mendefinisikan Area `0.0.0.0` (Backbone Area) sebagai area utama OSPF.
- `/routing ospf interface-template`: Menentukan interface mana saja yang ikut dalam proses OSPF:
  - `type=ptp`: Mengatur tipe jaringan sebagai **Point-to-Point** pada link antar router (`/30`). Mode ini mempercepat konvergensi karena tidak perlu melakukan pemilihan DR/BDR.
  - `passive`: Mengiklankan subnet interface ke dalam OSPF **tanpa** mengirim/menerima paket Hello OSPF di interface tersebut (aman dan hemat traffic untuk segmen LAN client & Backbone).
- `/ip route print`: Menampilkan tabel routing di MikroTik. Pastikan muncul rute dengan flag **`DAo`** (*Dynamic, Active, OSPF*) menuju subnet milik router lain.
- `udhcpc -i eth0`: Menjalankan DHCP client (umumnya pada Alpine Linux / container client) untuk meminta alamat IP dari router.
- `ip -br addr`: Menampilkan ringkasan interface dan alamat IP yang diterima oleh masing-masing client/server (contoh IP hasil lease: Rhodes `192.196.0.253`, Ursus `192.196.1.254`, Laterano `192.196.2.126`, Yan `192.196.2.130`).

---

## 5. Uplink NAT1, Masquerade, & Redistribusi Default Route OSPF

Bagian ini menghubungkan jaringan internal ke internet melalui **R1** (`ether4` yang terhubung ke Node NAT), lalu menyebarkan rute default (`0.0.0.0/0`) ke R2 dan R3 melalui OSPF.

### R1
```bash
# Aktifkan DHCP client pada ether4
/ip dhcp-client add interface=ether4 disabled=no comment="uplink ke Node NAT"

# Konfigurasi NAT masquerade
/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade comment="NAT internet via ether4"

# Sebarkan default route R1 ke R2 dan R3 melalui OSPF
/routing ospf instance set [find name=ospf1] originate-default=if-installed
```

### Validasi
```bash
# validate in R2 & R3 -> DAo 0.0.0.0/0 gateway R1
/ip route print
# ping from client
ping 8.8.8.8
```

### Penjelasan Command:
- `/ip dhcp-client add interface=ether4 disabled=no`: Mengaktifkan DHCP client di interface `ether4` pada R1 agar R1 otomatis mendapat IP, DNS, dan default route dari Node NAT (uplink).
- `/ip firewall nat add chain=srcnat out-interface=ether4 action=masquerade`: Mengaktifkan **Source NAT (Masquerade)** sehingga seluruh paket dari IP privat internal yang keluar lewat `ether4` akan diterjemahkan menggunakan IP milik `ether4` R1 agar bisa mengakses internet.
- `/routing ospf instance set [find name=ospf1] originate-default=if-installed`: Memerintahkan R1 untuk menyebarkan default route (`0.0.0.0/0`) ke R2 dan R3 lewat OSPF **hanya jika** R1 sendiri memiliki default route yang aktif di tabel routing-nya.
- `/ip route print` *(di R2 & R3)*: Memastikan muncul rute `DAo 0.0.0.0/0` dengan gateway mengarah ke R1.
- `ping 8.8.8.8` *(di client)*: Menguji apakah client sudah bisa menjangkau internet (DNS publik Google).

---

## 6. Konfigurasi DNS Server (BIND) & Web Server (NGINX) — SRV-Yan

Bagian ini dijalankan pada node **SRV-Yan** (`192.196.2.130`) untuk menyediakan layanan resolusi domain lokal `netics.org` (menggunakan **BIND9**) sekaligus menyajikan halaman web (menggunakan **NGINX**).

### Konfigurasi Opsi Global BIND (`/etc/bind/named.conf.options`)
```text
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
**Penjelasan:**
- `directory "/var/cache/bind"`: Lokasi direktori kerja/cache milik BIND.
- `forwarders { 1.1.1.1; 8.8.8.8; }`: Jika ada query domain luar (selain domain lokal), BIND akan meneruskannya ke DNS Cloudflare (`1.1.1.1`) dan Google (`8.8.8.8`).
- `dnssec-validation auto`: Mengaktifkan validasi DNSSEC otomatis.
- `allow-query { any; }`: Mengizinkan semua host/client melakukan query DNS ke server ini.
- `listen-on { any; }`: Membuat BIND mendengarkan permintaan DNS di semua interface/IP milik server.

### Konfigurasi Zona Lokal BIND (`/etc/bind/named.conf.local`)
```text
zone "netics.org" {
    type master;
    file "/etc/bind/db.netics.org";
};
```
**Penjelasan:**
- Mendefinisikan `SRV-Yan` sebagai **master** (authoritative DNS) untuk domain `netics.org`, dengan data record tersimpan di `/etc/bind/db.netics.org`.

### Membuat Direktori Cache & File Utama `/etc/bind/named.conf`
```bash
mkdir -p /var/cache/bind
chown -R named:named /var/cache/bind /etc/bind

cat << 'EOF' > /etc/bind/named.conf
include "/etc/bind/named.conf.options";
include "/etc/bind/named.conf.local";
EOF
```
**Penjelasan:**
- `mkdir -p /var/cache/bind`: Membuat folder cache BIND jika belum ada.
- `chown -R named:named ...`: Mengubah kepemilikan direktori ke user/group `named` agar service BIND memiliki hak akses baca/tulis.
- `cat << 'EOF' > /etc/bind/named.conf`: Menulis file konfigurasi utama `named.conf` yang meng-include file options dan local zone.

### File Zona Domain (`/etc/bind/db.netics.org`)
```text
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
**Penjelasan:**
- `$TTL 604800`: Time-To-Live default record selama 7 hari (604800 detik).
- `SOA`: *Start of Authority* yang menyimpan informasi otoritas zona, admin email (`admin.netics.org.`), nomor `Serial` (naikkan tiap kali edit file zona), serta timer Refresh/Retry/Expire.
- `NS`: Menunjuk `ns1.netics.org.` sebagai Name Server utama untuk zona `netics.org`.
- `A` record: Memetakan hostname `ns1.netics.org` dan `www.netics.org` ke alamat IPv4 `192.196.2.130`.

### Konten Halaman Web (`/var/www/html/index.html`)
```text
isi dengan kode dari index.html bagian A
```
**Penjelasan:**
- Menyalin isi file [index.html](file:///C:/KULIAH/SMT_3/JARKOM/bagianA_finalPrak/index.html) ke `/var/www/html/index.html` di `SRV-Yan` sebagai halaman utama web `www.netics.org`.

### Konfigurasi Virtual Host NGINX (`/etc/nginx/http.d/default.conf`)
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
**Penjelasan:**
- `listen 80;`: NGINX mendengarkan request HTTP pada port `80`.
- `server_name www.netics.org netics.org _;`: Menangani akses untuk domain `www.netics.org`, `netics.org`, maupun akses langsung via IP (`_`).
- `root /var/www/html; index index.html;`: Menentukan folder root dokumen web dan file index bawaannya.
- `try_files $uri $uri/ =404;`: Mengecek apakah file/direktori yang diminta ada; jika tidak ada, mengembalikan status `404 Not Found`.

### Menjalankan Layanan DNS & NGINX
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
**Penjelasan:**
- `chown -R root:named /etc/bind`, `chmod 750`, `chmod 640`: Mengatur hak akses yang aman agar hanya `root` yang bisa mengubah `/etc/bind` dan user `named` hanya bisa membacanya.
- `chown -R named:named /var/cache/bind` & `chmod 755`: Memberikan hak tulis penuh kepada `named` pada direktori cache.
- `named -u named -c /etc/bind/named.conf`: Menjalankan daemon DNS BIND sebagai user `named` dengan file konfigurasi yang ditentukan.
- `nginx`: Menjalankan web server NGINX di background.
- `# nginx -s reload`: Perintah opsional untuk memuat ulang konfigurasi NGINX tanpa mematikan service.

---

## 7. Distribusi Alamat DNS via DHCP

Bagian ini memperbarui konfigurasi DHCP Network pada R1, R2, dan R3 agar seluruh client otomatis menggunakan `192.196.2.130` (`SRV-Yan`) sebagai DNS server mereka.

### R1
```bash
/ip dhcp-server network set [find address="192.196.0.0/24"] dns-server=192.196.2.130
```

### R2
```bash
/ip dhcp-server network set [find address="192.196.1.0/24"] dns-server=192.196.2.130
```

### R3
```bash
/ip dhcp-server network set [find address="192.196.2.128/27"] dns-server=192.196.2.130
/ip dhcp-server network set [find address="192.196.2.0/25"] dns-server=192.196.2.130
```

### Renew IP & Uji DNS pada Client
```bash
ip addr flush dev eth0
udhcpc -i eth0
cat /etc/resolv.conf

nslookup www.netics.org
nslookup google.com
```

### Penjelasan Command:
- `/ip dhcp-server network set [find address="..."] dns-server=192.196.2.130`: Mengubah entri jaringan DHCP yang sudah ada agar menyertakan IP `SRV-Yan` sebagai `dns-server`.
- `ip addr flush dev eth0`: Menghapus IP lama pada interface `eth0` client.
- `udhcpc -i eth0`: Meminta ulang IP dan konfigurasi DNS terbaru dari DHCP Server.
- `cat /etc/resolv.conf`: Memastikan file resolver client sudah berisi `nameserver 192.196.2.130`.
- `nslookup www.netics.org`: Menguji resolusi domain lokal menuju `192.196.2.130`.
- `nslookup google.com`: Menguji apakah fitur *forwarding* DNS di `SRV-Yan` ke internet (`1.1.1.1` / `8.8.8.8`) berfungsi dengan baik.

---

## 8. Firewall & Uji Policy

Bagian ini menerapkan aturan firewall pada **R3** (melindungi `SRV-Yan`) dan **R2** (mengisolasi segmen `Ursus`), lalu menguji seluruh skenario kebijakan (Policy 1–5). Aturan firewall MikroTik dievaluasi secara berurutan **dari atas ke bawah** (*top-down*).

### Firewall pada R3 (Proteksi SRV-Yan)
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

**Penjelasan Rule R3 (`chain=forward`):**
1. **`established,related` -> `accept`**: Mengizinkan paket balasan dari koneksi yang sudah sah terbentuk.
2. **`invalid` -> `drop`**: Membuang paket rusak atau tidak valid.
3. **UDP port `53` -> `accept`**: Mengizinkan semua ruangan melakukan query DNS (UDP) ke `192.196.2.130`.
4. **TCP port `53,80` -> `accept`**: Mengizinkan akses DNS (TCP) dan Web HTTP (port 80) ke `192.196.2.130`.
5. **`icmp` -> `accept`**: Mengizinkan `ping` ke `192.196.2.130` dari seluruh ruangan.
6. **TCP port `22` dari `192.196.0.0/24` -> `accept`**: Hanya mengizinkan akses **SSH** ke `SRV-Yan` dari segmen **RhodesIsland**.
7. **Traffic lainnya ke `192.196.2.130` -> `drop` (`log=yes`)**: Menolak seluruh layanan/akses lain ke `SRV-Yan` (termasuk SSH dari selain RhodesIsland) dan mencatat log dengan awalan `DROP-SRVYAN`.
8. `/ip firewall filter print`: Menampilkan daftar rule firewall R3 untuk memastikan urutannya sudah benar.

### Firewall pada R2 (Pembatasan Segmen Ursus)
```bash
/ip firewall filter
add chain=forward connection-state=established,related action=accept comment="F: established, related"
add chain=forward connection-state=invalid action=drop comment="F: invalid"
add chain=forward src-address=192.196.0.0/24 dst-address=192.196.1.0/24 action=accept comment="F: RhodesIsland ke Ursus"
add chain=forward src-address=192.196.2.0/25 dst-address=192.196.1.0/24 action=accept comment="F: Laterano ke Ursus"
add chain=forward in-interface=ether4 dst-address=!192.196.2.130 action=drop log=yes log-prefix="DROP-URSUS" comment="F: Ursus selain SRV-Yan"

/ip firewall filter print
```

**Penjelasan Rule R2 (`chain=forward`):**
1. **`established,related` -> `accept`** & **`invalid` -> `drop`**: Standar stateful firewall agar koneksi balasan yang sah tetap berjalan dan paket invalid dibuang.
2. **`192.196.0.0/24` -> `192.196.1.0/24` (`accept`)**: Mengizinkan traffic baru dari **RhodesIsland** menuju **Ursus**.
3. **`192.196.2.0/25` -> `192.196.1.0/24` (`accept`)**: Mengizinkan traffic baru dari **Laterano** menuju **Ursus**.
4. **`in-interface=ether4 dst-address=!192.196.2.130` -> `drop`**: Memblokir seluruh traffic baru yang berasal dari **Ursus** (`ether4`) menuju tujuan mana pun **selain** (`!`) `SRV-Yan` (`192.196.2.130`), disertai logging `DROP-URSUS`.
5. `/ip firewall filter print`: Memverifikasi rule pada R2.

### Uji Policy

#### Policy 1 — Seluruh ruang ke SRV-Yan (ICMP, DNS, HTTP)
```bash
ping -c 2 192.196.2.130
nslookup www.netics.org
curl -I http://www.netics.org
```
- `ping -c 2 192.196.2.130`: Mengirim 2 paket ICMP Echo Request untuk memastikan ping ke `SRV-Yan` berhasil.
- `nslookup www.netics.org`: Memastikan layanan DNS port `53` dapat diakses.
- `curl -I http://www.netics.org`: Mengambil HTTP response header saja (`-I`) untuk memastikan web server port `80` merespons (`200 OK`).

#### Policy 2 — RhodesIsland ke SRV-Yan (SSH)
```bash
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
- `nc -zv -w 3 192.196.2.130 22`: Menguji koneksi TCP port `22` (tanpa mengirim data `-z`, verbose `-v`, timeout 3 detik `-w 3`) dari client RhodesIsland; harus berhasil (`open`).
- `apk add openssh-server openssh-client-default`: Menginstal paket OpenSSH di Alpine Linux (`SRV-Yan`).
- `ssh-keygen -A`: Membuat host key SSH yang dibutuhkan `sshd`.
- `/usr/sbin/sshd`: Menjalankan daemon SSH server.
- `passwd`: Mengatur password user di `SRV-Yan` (opsional jika ingin login SSH penuh).
- `killall sshd`: Mematikan daemon SSH jika pengujian selesai.
- `netstat -tulnp | grep 22`: Memastikan port `22` sedang listening oleh proses `sshd`.

#### Policy 3 — Ruang selain RhodesIsland ke SRV-Yan (SSH) & layanan berbeda dari RhodesIsland
```bash
# tes dari ruangan selain rhodes ke srv-yan
nc -zv -w 3 192.196.2.130 22 

# tes dari rhodes ke srv-yan di layanan berbeda
nc -zv -w 3 192.196.2.130 21

# both expected fail
```
- Menguji koneksi TCP port `22` dari ruangan selain RhodesIsland (Ursus/Laterano); hasilnya harus gagal/timeout karena diblokir firewall R3.
- Untuk baris kedua (`tes dari rhodes ke srv-yan di layanan berbeda`), ganti port `22` ke port layanan lain yang tidak diizinkan (misalnya `21`, `443`, atau `8080`) saat eksekusi untuk memastikan port selain `53`, `80`, dan `22` juga diblokir oleh rule `DROP-SRVYAN`.

#### Policy 4 — Ursus ke seluruh tujuan selain SRV-Yan
```bash
ping 
# expected fail
```
- Jalankan `ping <IP_tujuan_selain_SRV-Yan>` (misal ke client RhodesIsland, Laterano, atau `8.8.8.8`) dari client **Ursus**. Hasilnya harus gagal karena diblokir oleh rule `DROP-URSUS` pada R2.

#### Policy 5 — RhodesIsland & Laterano ke Ursus
```bash
ping 192.196.1.254
# ip client ursus
```
- Melakukan `ping` ke IP client Ursus (`192.196.1.254`) dari client **RhodesIsland** maupun **Laterano**; hasilnya harus berhasil sesuai rule accept di R2.

#### Cek Statistik Hit Firewall di R2 & R3
```bash
/ip firewall filter print stats
```
- Menampilkan jumlah paket (`packets`) dan ukuran data (`bytes`) yang cocok dengan masing-masing rule firewall di R2 dan R3 untuk memverifikasi bahwa rule `accept` maupun `drop` benar-benar bekerja saat pengujian.

---

## 9. Export & Backup Konfigurasi Router

Bagian terakhir digunakan untuk mencadangkan seluruh konfigurasi router MikroTik dalam bentuk file biner (`.backup`) dan skrip teks (`.rsc`).

### R1
```bash
/system backup save name=R1-backup
/export file=R1-export
/file print
```

### R2
```bash
/system backup save name=R2-backup
/export file=R2-export
/file print
```

### R3
```bash
/system backup save name=R3-backup
/export file=R3-export
/file print
```

### Penjelasan Command:
- `/system backup save name=<nama>`: Membuat file backup biner (`.backup`) yang menyimpan seluruh konfigurasi sistem beserta user/password (digunakan untuk restore penuh pada perangkat/router yang sama).
- `/export file=<nama>`: Mengekspor konfigurasi router ke dalam file skrip teks (`.rsc`) yang mudah dibaca, diedit, dan dijalankan ulang di router lain.
- `/file print`: Menampilkan daftar file yang tersimpan di storage internal router untuk memastikan file `.backup` dan `.rsc` sudah berhasil dibuat.
