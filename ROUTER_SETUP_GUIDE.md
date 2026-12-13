# Router Setup Guide - Menghubungkan 2 Router dengan 2 Server Berbeda

## Topologi Jaringan

```
Server1 (192.168.1.10) --- Switch1 --- Router1 (Giga0: 192.168.1.1, Giga1: 10.0.0.1)
                                          |
                                          | (Koneksi antar router via Giga1)
                                          |
Server2 (192.168.2.10) --- Switch2 --- Router2 (Giga0: 192.168.2.1, Giga1: 10.0.0.2)
```

## Penjelasan:
- **Server1** berada di jaringan `192.168.1.0/24` (terhubung ke Router1)
- **Server2** berada di jaringan `192.168.2.0/24` (terhubung ke Router2)
- **Router1 dan Router2** saling terhubung via interface Giga1 menggunakan jaringan `10.0.0.0/24`
- Server1 ingin berkomunikasi dengan Server2 (dan sebaliknya) melalui kedua router

---

## 📋 Langkah-Langkah Konfigurasi

### **STEP 1: Setup Perangkat**

#### Pasang di game:
1. **2 Router** (Router1 dan Router2)
2. **2 Switch** (Switch1 dan Switch2)
3. **2 PC/Server** (Server1 dan Server2)

---

### **STEP 2: Konfigurasi Router1**

#### 2.1 Hubungkan Kabel:
- **Fa0 Router1** → **Port manapun di Switch1**
- **Fa1 Router1** → **Fa1 Router2** (koneksi langsung antar router)

#### 2.2 Klik Router1 untuk konfigurasi:

##### **GigabitEthernet0/0 (koneksi ke Switch1 → Server1):**
1. Klik **GigabitEthernet0** di SideFrame
2. Klik **ON** untuk nyalakan router
3. Isi konfigurasi:
   - **IP Address**: `192.168.1.1`
   - **Subnet Mask**: `255.255.255.0`
   - **Bandwidth**: `1000`
4. Klik **SaveApply**

##### **GigabitEthernet0/1 (koneksi ke Router2):**
1. Klik **GigabitEthernet1** di SideFrame
2. Isi konfigurasi:
   - **IP Address**: `10.0.0.1`
   - **Subnet Mask**: `255.255.255.0`
   - **Bandwidth**: `1000`
3. Klik **SaveApply**

##### **Static Route (agar Router1 tahu cara ke jaringan Server2):**
1. Klik **Page 2** untuk masuk ke halaman Static Route
2. Isi konfigurasi:
   - **Network (IPInput)**: `192.168.2.0`
   - **Subnet Mask**: `255.255.255.0`
   - **Next Hop Gateway IP**: `10.0.0.2` (IP Giga1 Router2)
3. Klik **SaveApply**

✅ **Router1 Selesai!**

---

### **STEP 3: Konfigurasi Router2**

#### 3.1 Hubungkan Kabel:
- **Fa0 Router2** → **Port manapun di Switch2**
- **Fa1 Router2** → **Fa1 Router1** (sudah terhubung dari step 2.1)

#### 3.2 Klik Router2 untuk konfigurasi:

##### **GigabitEthernet0/0 (koneksi ke Switch2 → Server2):**
1. Klik **GigabitEthernet0** di SideFrame
2. Klik **ON** untuk nyalakan router
3. Isi konfigurasi:
   - **IP Address**: `192.168.2.1`
   - **Subnet Mask**: `255.255.255.0`
   - **Bandwidth**: `1000`
4. Klik **SaveApply**

##### **GigabitEthernet0/1 (koneksi ke Router1):**
1. Klik **GigabitEthernet1** di SideFrame
2. Isi konfigurasi:
   - **IP Address**: `10.0.0.2`
   - **Subnet Mask**: `255.255.255.0`
   - **Bandwidth**: `1000`
3. Klik **SaveApply**

##### **Static Route (agar Router2 tahu cara ke jaringan Server1):**
1. Klik **Page 2** untuk masuk ke halaman Static Route
2. Isi konfigurasi:
   - **Network (IPInput)**: `192.168.1.0`
   - **Subnet Mask**: `255.255.255.0`
   - **Next Hop Gateway IP**: `10.0.0.1` (IP Giga1 Router1)
3. Klik **SaveApply**

✅ **Router2 Selesai!**

---

### **STEP 4: Konfigurasi Server1**

#### 4.1 Hubungkan Kabel:
- **Fa0 Server1** → **Port manapun di Switch1**

#### 4.2 Klik Server1 untuk konfigurasi:
1. Pilih **Static** (bukan DHCP)
2. Isi konfigurasi:
   - **IP Address**: `192.168.1.10`
   - **Subnet Mask**: `255.255.255.0`
   - **Gateway**: `192.168.1.1` (IP Router1 Giga0)
   - **DNS Server**: `8.8.8.8` (opsional)
3. Klik **SaveApply**

✅ **Server1 Selesai!**

---

### **STEP 5: Konfigurasi Server2**

#### 5.1 Hubungkan Kabel:
- **Fa0 Server2** → **Port manapun di Switch2**

#### 5.2 Klik Server2 untuk konfigurasi:
1. Pilih **Static** (bukan DHCP)
2. Isi konfigurasi:
   - **IP Address**: `192.168.2.10`
   - **Subnet Mask**: `255.255.255.0`
   - **Gateway**: `192.168.2.1` (IP Router2 Giga0)
   - **DNS Server**: `8.8.8.8` (opsional)
3. Klik **SaveApply**

✅ **Server2 Selesai!**

---

## 🧪 Testing Koneksi

### Test 1: Server1 → Router1
1. Buka **Server1**
2. Masuk ke tab **Quick Test**
3. Ping IP: `192.168.1.1`
4. ✅ Harus berhasil (Reply from 192.168.1.1)

### Test 2: Server2 → Router2
1. Buka **Server2**
2. Masuk ke tab **Quick Test**
3. Ping IP: `192.168.2.1`
4. ✅ Harus berhasil (Reply from 192.168.2.1)

### Test 3: Router1 → Router2 (via Giga1)
1. Buka **Server1** (atau gunakan CLI Router1 jika sudah ada ping command)
2. Ping IP: `10.0.0.2` (IP Giga1 Router2)
3. ✅ Harus berhasil (koneksi antar router)

### Test 4: Server1 → Server2 (Lintas Jaringan!) 🎯
1. Buka **Server1**
2. Masuk ke tab **Quick Test**
3. Ping IP: `192.168.2.10` (Server2)
4. ✅ **Harus berhasil!** Paket akan melewati:
   - Server1 → Router1 Giga0
   - Router1 Giga1 → Router2 Giga1 (via static route)
   - Router2 Giga0 → Server2

### Test 5: Server2 → Server1 (Sebaliknya)
1. Buka **Server2**
2. Masuk ke tab **Quick Test**
3. Ping IP: `192.168.1.10` (Server1)
4. ✅ **Harus berhasil!** Paket akan melewati jalur sebaliknya

---

## 📊 Verifikasi Routing

### Cek Routing Table di Router1:
1. Buka **Router1**
2. Masuk ke tab **CLI**
3. Ketik: `show ip route`
4. Output yang diharapkan:
```
Codes: C - connected, S - static

C    192.168.1.1 is directly connected, GigabitEthernet0/0
C    10.0.0.1 is directly connected, GigabitEthernet0/1
S    192.168.2.0/255.255.255.0 via 10.0.0.2
```

### Cek Routing Table di Router2:
1. Buka **Router2**
2. Masuk ke tab **CLI**
3. Ketik: `show ip route`
4. Output yang diharapkan:
```
Codes: C - connected, S - static

C    192.168.2.1 is directly connected, GigabitEthernet0/0
C    10.0.0.2 is directly connected, GigabitEthernet0/1
S    192.168.1.0/255.255.255.0 via 10.0.0.1
```

---

## 📝 Ringkasan IP Address

| Device | Interface | IP Address | Subnet Mask | Gateway |
|--------|-----------|------------|-------------|---------|
| **Router1** | Giga0 | 192.168.1.1 | 255.255.255.0 | - |
| **Router1** | Giga1 | 10.0.0.1 | 255.255.255.0 | - |
| **Router2** | Giga0 | 192.168.2.1 | 255.255.255.0 | - |
| **Router2** | Giga1 | 10.0.0.2 | 255.255.255.0 | - |
| **Server1** | Fa0 | 192.168.1.10 | 255.255.255.0 | 192.168.1.1 |
| **Server2** | Fa0 | 192.168.2.10 | 255.255.255.0 | 192.168.2.1 |

---

## 🔍 Troubleshooting

### Problem: Server1 tidak bisa ping Server2

#### Cek 1: Pastikan Router ON
- Buka setiap router, pastikan status **"Status: Running"**

#### Cek 2: Pastikan Static Route sudah benar
- **Router1 Page 2**: Network `192.168.2.0`, NextHop `10.0.0.2` ✓
- **Router2 Page 2**: Network `192.168.1.0`, NextHop `10.0.0.1` ✓

#### Cek 3: Pastikan Gateway di Server sudah benar
- **Server1**: Gateway = `192.168.1.1` (Router1 Giga0)
- **Server2**: Gateway = `192.168.2.1` (Router2 Giga0)

#### Cek 4: Pastikan kabel terhubung
- Server1 → Switch1 → Router1 Giga0
- Server2 → Switch2 → Router2 Giga0
- Router1 Giga1 → Router2 Giga1

#### Cek 5: Test ping bertahap
1. Server1 → 192.168.1.1 (Router1) ✓
2. Server1 → 10.0.0.2 (Router2 Giga1) ✓
3. Server1 → 192.168.2.1 (Router2 Giga0) ✓
4. Server1 → 192.168.2.10 (Server2) ✓

---

## 🎯 Variasi Topologi Lain

### Variasi 1: Tambah 1 PC di setiap jaringan
```
PC1 (192.168.1.11) + Server1 (192.168.1.10) --- Router1
PC2 (192.168.2.11) + Server2 (192.168.2.10) --- Router2
```
- PC1 dan PC2 juga bisa saling ping lintas router!
- Gateway tetap sama (192.168.1.1 dan 192.168.2.1)

### Variasi 2: Topologi 3 Router (Linear)
```
Server1 --- Router1 (10.0.0.1) ↔ (10.0.0.2) Router2 (10.0.1.1) ↔ (10.0.1.2) Router3 --- Server3
```
- Butuh 2 static route di Router2 (ke kiri dan kanan)
- Butuh static route di Router1 dan Router3 yang lebih kompleks

---

## 📚 Konsep Penting

### Static Route
**Static route** memberitahu router cara menuju jaringan yang **tidak directly connected**.

Format:
```
Destination Network → Next Hop (Gateway ke jaringan tujuan)
```

Contoh di Router1:
- Tujuan: `192.168.2.0/24` (jaringan Server2)
- Next Hop: `10.0.0.2` (IP Router2 yang terhubung)

### Gateway di PC/Server
**Gateway** adalah "pintu keluar" dari jaringan lokal ke jaringan lain.

Contoh:
- Server1 ingin ke internet/jaringan lain → kirim paket ke Gateway (`192.168.1.1`)
- Router1 akan routing paket tersebut sesuai routing table

---

## ✅ Checklist Setup

- [ ] 2 Router sudah ditempatkan
- [ ] 2 Switch sudah ditempatkan  
- [ ] 2 Server/PC sudah ditempatkan
- [ ] Router1 Giga0: IP `192.168.1.1/24`
- [ ] Router1 Giga1: IP `10.0.0.1/24`
- [ ] Router1 Static Route: `192.168.2.0/24` via `10.0.0.2`
- [ ] Router2 Giga0: IP `192.168.2.1/24`
- [ ] Router2 Giga1: IP `10.0.0.2/24`
- [ ] Router2 Static Route: `192.168.1.0/24` via `10.0.0.1`
- [ ] Server1: IP `192.168.1.10/24`, Gateway `192.168.1.1`
- [ ] Server2: IP `192.168.2.10/24`, Gateway `192.168.2.1`
- [ ] Semua kabel terhubung dengan benar
- [ ] Test ping Server1 → Server2 berhasil ✓

---

**Selamat! Anda sudah berhasil membuat jaringan multi-router dengan static routing! 🎉**

Ini adalah konsep dasar yang digunakan di jaringan besar seperti ISP dan enterprise network.
