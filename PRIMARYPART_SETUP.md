# 🎯 PrimaryPart Setup Guide - Simple Steps

## Problem: Model Kebalik / Salah Orientasi

Ini terjadi karena **PrimaryPart tidak di-set dengan benar**.

---

## ✅ Cara Setting PrimaryPart yang Benar

### **Step-by-Step untuk SETIAP Model:**

### **1. Open Model di ReplicatedStorage**

```
ReplicatedStorage
└── DeviceModels
    └── PC  ← Click ini
```

### **2. Lihat Parts di Dalam Model**

Click arrow ► di samping model name untuk expand:

```
PC
├── Base        ← Part utama/besar
├── Screen
├── Keyboard
└── Mouse
```

### **3. Pilih Part yang Paling "Utama"**

Biasanya:
- Part yang paling **besar**
- Part yang jadi **body utama**
- Part yang **di tengah** model

Untuk PC biasanya: `Base` atau `Body` atau `MainPart`

### **4. Set PrimaryPart**

1. Click **MODEL** (PC), bukan part nya
2. Lihat ke **Properties** panel (kanan bawah)
3. Scroll cari **"PrimaryPart"**
4. Click dropdown PrimaryPart
5. Pilih part utama (misal: Base)

**Screenshot mental:**
```
Properties
├── Name: PC
├── ...
└── PrimaryPart: Base  ← Set ini!
```

### **5. Verify**

Kalau sudah benar, di Properties harus tertulis:
- `PrimaryPart: Base` (atau nama part yang kamu pilih)

---

## 🔧 Cara Mudah: Automatic PrimaryPart

Kalau bingung pilih yang mana, ini cara cepat:

### **Option A: Gunakan Part Terbesar**

1. Expand model
2. Lihat Size di Properties tiap part
3. Pilih yang Size nya paling besar
4. Set itu sebagai PrimaryPart

### **Option B: Gunakan Part di Posisi (0,0,0)**

1. Before copy ke ReplicatedStorage
2. Di Workspace, select model
3. Move model ke position (0, 0, 0)
4. Set salah satu part tengah sebagai PrimaryPart
5. Baru copy ke ReplicatedStorage

---

## 🎨 Best Practice: Prepare Model Sebelum Upload

### **Before masukkin ke DeviceModels folder:**

1. **Place model di Workspace dulu**
2. **Position di (0, 0, 0)** atau dekat origin
3. **Rotate model sampai orientasi benar:**
   - PC monitor harus menghadap depan (Z axis)
   - Switch harus horizontal
   - Router antenna harus ke atas
4. **Set PrimaryPart ke body utama**
5. **Anchor semua parts**
6. **Baru copy ke ReplicatedStorage → DeviceModels**

---

## 📋 Checklist Per Model

### **PC:**
- [ ] PrimaryPart = Body/Base/MainPart (part PC case yang besar)
- [ ] Orientasi: Monitor menghadap +Z atau -Z axis
- [ ] Bottom part menyentuh Y=0 saat di workspace

### **Switch:**
- [ ] PrimaryPart = Body/Base (body switch yang flat)
- [ ] Orientasi: Flat horizontal, ports menghadap samping
- [ ] Bottom flat di Y=0

### **Router:**
- [ ] PrimaryPart = Body/Base (body router)
- [ ] Orientasi: Antenna ke atas (+Y), ports di belakang
- [ ] Bottom di Y=0

### **Firewall:**
- [ ] PrimaryPart = Body/Base
- [ ] Orientasi: Similar to router/switch
- [ ] Bottom di Y=0

### **AP (Access Point):**
- [ ] PrimaryPart = Body/Base
- [ ] Orientasi: Antenna ke atas atau horizontal
- [ ] Bottom di Y=0

### **Server:**
- [ ] PrimaryPart = Body/Base (server tower body)
- [ ] Orientasi: Vertical tower, front panel menghadap depan
- [ ] Bottom di Y=0

---

## 🐛 If Model Masih Kebalik

### **Method 1: Rotate Template di ReplicatedStorage**

1. Di ReplicatedStorage, click model (misal PC)
2. Di Properties, lihat **Orientation** atau **CFrame**
3. Manually rotate:
   - Use Rotate tool (R key)
   - Rotate 90/180 degrees sampai benar
4. Test place di game

### **Method 2: Rebuild Model dengan Orientasi Benar**

1. Delete model dari DeviceModels
2. Di Workspace, rebuild/reorient model
3. Set PrimaryPart
4. Copy kembali ke DeviceModels

### **Method 3: Fix Rotation di Code (Not Recommended)**

Kalau cara 1-2 tidak work, saya bisa add rotation override di code.

---

## 🧪 Testing

After setting PrimaryPart:

1. **Play di Studio**
2. **Press 1** untuk select PC
3. **Click ground** untuk place
4. **Check:**
   - ✅ PC muncul di posisi yang benar?
   - ✅ PC tidak kebalik?
   - ✅ PC bottom menyentuh ground?
   - ✅ PC tidak floating?

If all ✅, then SUCCESS! Repeat untuk model lainnya.

---

## 💡 Pro Tips

### **Tip 1: Use Consistent Naming**
Di dalam model, name parts dengan jelas:
- `Base` = body utama
- `Top` = bagian atas
- `Front` = bagian depan

Ini bikin setting PrimaryPart lebih mudah.

### **Tip 2: Model Orientation Standard**
Semua model hadap arah yang sama:
- **Front** = -Z axis (forward)
- **Top** = +Y axis (up)
- **Right** = +X axis

### **Tip 3: Center Model di (0,0,0)**
Before copy ke ReplicatedStorage, position model di (0,0,0) di Workspace. Ini prevent offset issues.

---

## 📞 Still Having Issues?

Kalau masih ada masalah:

1. **Screenshot Properties panel** yang show PrimaryPart setting
2. **Screenshot Model di Explorer** yang show parts inside
3. **Screenshot Result** saat di-place (kalau kebalik/floating)
4. Send ke saya!

Atau:

**Option: Let me add rotation override** - Saya bisa add code untuk force rotation tertentu per device type kalau model orientation nya ga bisa di-fix manual.

---

**Remember:** PrimaryPart = "Reference point" untuk positioning. Kalau salah, model jadi aneh posisinya!
