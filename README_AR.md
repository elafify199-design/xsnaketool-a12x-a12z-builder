# الدليل الشامل لأجهزة A12X و A12Z (iPad Pro 2018 & 2020 — iPadOS 18 / 26 / 27)

---

## 1) الفرق الكامل بين A12X و A12Z (كل الـ 12 موديل — بأرقام `api.ipsw.me` الحقيقية)

الاتنين على نفس شريحة السيليكون **`CPID: 0x8027`** (`T8027`)، لكنهم **مختلفين في الـ `Board` والـ `BDID` وآخر نظام iPadOS مدعوم من أبل**:

### أ) معالج Apple A12X (موديلات 2018 — 8 موديلات — يدعم **18 و 26** فقط، لا يدعم 27)

| Product | اسم الجهاز | BoardConfig | BDID | **إصدار iPadOS 18 المستقر** | **إصدار iPadOS 26 (موقّع)** |
|---|---|---|---|---|---|
| `iPad8,1` | iPad Pro 11" 1st (WiFi) | `j317ap` | `0x0c` | **`18.3`** | **`26.1`** (`23B85`) |
| `iPad8,2` | iPad Pro 11" 1st (WiFi, 1TB) | `j317xap` | `0x1c` | **`18.3`** | **`26.1`** |
| `iPad8,3` | iPad Pro 11" 1st (Cellular) | `j318ap` | `0x0e` | **`18.3`** | **`26.1`** |
| `iPad8,4` | iPad Pro 11" 1st (Cellular, 1TB) | `j318xap` | `0x1e` | **`18.3`** | **`26.1`** |
| `iPad8,5` | iPad Pro 12.9" 3rd (WiFi) | `j320ap` | `0x08` | **`18.3`** | **`26.1`** |
| `iPad8,6` | iPad Pro 12.9" 3rd (WiFi, 1TB) | `j320xap` | `0x18` | **`18.3`** | **`26.1`** |
| `iPad8,7` | iPad Pro 12.9" 3rd (Cellular) | `j321ap` | `0x0a` | **`18.3`** | **`26.1`** |
| `iPad8,8` | iPad Pro 12.9" 3rd (Cellular, 1TB) | `j321xap` | `0x1a` | **`18.3`** | **`26.1`** |

### ب) معالج Apple A12Z (موديلات 2020 — 4 موديلات — يدعم **18 و 26 و 27**)

| Product | اسم الجهاز | BoardConfig | BDID | **إصدار iPadOS 18** | **إصدار iPadOS 26** | **إصدار iPadOS 27** |
|---|---|---|---|---|---|---|
| `iPad8,9` | iPad Pro 11" 2nd (WiFi) | `j417ap` | `0x3c` | **`18.3`** | **`26.1`** (`23B85`) | **`27.0`** (`24A437`) |
| `iPad8,10` | iPad Pro 11" 2nd (Cellular) | `j418ap` | `0x3e` | **`18.3`** | **`26.1`** | **`27.0`** |
| `iPad8,11` | iPad Pro 12.9" 4th (WiFi) | `j420ap` | `0x38` | **`18.3`** | **`26.1`** | **`27.0`** |
| `iPad8,12` | iPad Pro 12.9" 4th (Cellular) | `j421ap` | `0x3a` | **`18.3`** | **`26.1`** | **`27.0`** |

---

## 2) إزاي بتتجلب التذكرة (`IM4M_0x8027`) وبتتبني تلقائياً؟

عشان ملف `0x8027.asset` القديم كان بتاع `0x8030` (A13) مش `0x8027`، سكربت البناء السحابي **`build_a12xz_cloud.sh`** بيحلها أوتوماتيك بالكامل على **Codemagic**:
1. بيسحب مشروع `Pa7r0n/ICH_A12_plus_Ramdisk` مباشرة على الماك السحابي (بدون أي تعارض مع Windows Defender على جهازك!).
2. بيركّب عليه ملف `patches/devices_extended.sh` اللي فيه كل الـ 12 بورد بتوع **A12X + A12Z**.
3. بيشغّل **`tsschecker`** على سيرفر أبل (`TSS`) لآخر نظام موقّع للآيباد المستهدف، ويستخرج تذكرة **`ApImg4Ticket` (`IM4M_0x8027` — `CHIP: 32807`)** أصلية وموقّعة من أبل، **ويحفظهالك كمان في `Artifacts` باسم `IM4M_<Product>_<Board>.im4m`** عشان تبقى معاك للأبد!
4. بيشغّل `./build.sh --product ... --model ... --cpid 0x8027 --version ... --with-fw --im4m ...`:
   - على **`18.3`**: يستخدم `--kpf-set ios18` (محرك Finder الديناميكي المستقر).
   - على **`26.x` و `27.x`**: يستخدم `--kpf-set auto`.
5. يضغط الناتج في ملف `.zip` جاهز للتحميل من **Artifacts**.

---

## 3) خطوات الرفع على GitHub والبناء على Codemagic

1. اعمل ريبو جديد على GitHub (مثلاً `xsnaketool-a12x-a12z-builder`).
2. افتح `CMD` داخل مجلد `C:\Users\TWC\Desktop\XSnakeTool_A12X_A12Z_Suite\1_A12X_A12Z_Cloud_Mac_Builder` ونفّذ:
   ```bat
   git init
   git branch -M main
   git add -A
   git commit -m "Initial A12X & A12Z cloud ramdisk builder"
   git remote add origin https://github.com/YOUR_USERNAME/xsnaketool-a12x-a12z-builder.git
   git push -u origin main
   ```
3. اربط الريبو الجديد في **Codemagic** ← اضغط **Start new build** ← اختار الموديل والإصدار (`18.3` أو `26.7.5` / `26.7.1` أو `27.3.1`) ← حمّل الـ `.zip` والـ `.im4m` من **Artifacts**.

---

## 4) طريقة الإقلاع على الآيباد من ويندوز (`2_A12X_A12Z_Windows_CMD`)

1. دخّل الآيباد وضع **`PWND: usbliter8`** باستخدام بوردة **RP2350** + كابل USB-A.
2. ضع ملف الـ `.zip` اللي نزل من Codemagic داخل `2_A12X_A12Z_Windows_CMD\ramdisks\`.
3. شغّل **`RUN_XSnakeTool-RDA12XZ.bat`** ← اضغط **`1`** (`Boot A12X/A12Z + Auto Mount`):
   - يبعت **`iBEC`** مباشرة (Direct iBEC بدون iBSS).
   - ينتظر دخول الآيباد وضع **USB Recovery** (لو وقف افصل الكابل وركّبه مرة واحدة).
   - يبعت `logo` ← `ramdisk` ← `devicetree` ← `sptm` ← `txm` ← `trustcache` ← `sep-firmware` (اختياري) ← `kernelcache` + `bootx`.
   - يتصل SSH تلقائياً على بورت **`22222`** (`Darwin`) ويشغّل **`mount_ich`** لتركيب كل الأقسام!
