# 🖥️ PC Inventory Script (USB / Offline)

**[English](#english) | [العربية](#arabic)**

<a id="english"></a>

A simple PowerShell tool that turns a **manual PC inventory** into a **one-click** job.
Plug in a USB, double-click, answer 2 questions — the PC's specs are added as a new row in a CSV file that opens in Excel.

## 💡 The story

During my co-op training in IT support, I was asked to inventory the PCs across several sites (around 30 PCs): name, brand, OS, CPU, RAM, performance and notes.

Doing it by hand was slow and error-prone:
- typing mistakes in PC names
- duplicate PC names that were only noticed later
- checking Windows activation on every PC manually

The PCs were **not joined to a domain**, so remote inventory tools were not an option.
So I built a script that runs **from a USB stick** (or a shared network folder) and collects everything automatically.

## ✨ Features

- **One click** — run `run_inventory.bat`, no installation needed
- Collects automatically:
  - PC name, manufacturer, model, **serial number**
  - Windows version + **activation status**
  - CPU, RAM, disk type (SSD/HDD) and size, free space on C:
  - Network type (Wi-Fi / Ethernet), IP, MAC
  - Date and time of the inventory
- Asks the technician only what a script can't know: **site** (from a list, remembers the last one), **performance rating**, and **notes**
- **Smart notes** added automatically:
  - Windows not activated
  - RAM below 8 GB
  - Low free space on C:
  - Duplicate PC name
- **Duplicate protection**: running it twice on the same PC (same serial) asks to replace the old row instead of adding a new one
- **Automatic backup**: the previous version is kept in `inventory.backup.csv` before every save
- Arabic column names, saved as UTF-8 so Arabic shows correctly in Excel
- Works from a **USB stick** or a **shared network folder** (for PCs where USB storage is blocked)

## 🚀 How to use

1. Copy `run_inventory.bat` and `inventory.ps1` to a USB stick (same folder).
   Optional: rename `centers.example.txt` to `centers.txt` and put your sites in it (`EnglishName|ArabicName`, one per line) so you can pick them from a menu.
2. On each PC: double-click `run_inventory.bat`.
3. Choose the site, the performance rating, and add notes if needed.
4. Move the USB to the next PC.
5. When finished, open `inventory.csv` in Excel.

> If Excel shows everything in one column: **Data → From Text/CSV**, then save as `.xlsx`.

## 📋 Output columns

| Column | Source |
|---|---|
| المركز (Site) | asked |
| اسم الجهاز (PC name) | automatic |
| الشركة / الموديل (Brand / Model) | automatic |
| الرقم التسلسلي (Serial) | automatic |
| نظام التشغيل (OS) | automatic |
| تفعيل الويندوز (Activation) | automatic |
| المعالج / الرام (CPU / RAM) | automatic |
| القرص / المساحة الفاضية (Disk / Free C:) | automatic |
| الاتصال / IP / MAC | automatic |
| الأداء (Performance) | asked |
| الملاحظات (Notes) | asked + automatic |
| تاريخ الجرد (Date) | automatic |

See [`sample_inventory.csv`](sample_inventory.csv) for an example (fake data).

## ⚙️ Requirements

- Windows 10 / 11
- Windows PowerShell 5.1 (built into Windows)
- No admin rights needed

## ⚠️ Notes

- The launcher runs PowerShell with `-ExecutionPolicy Bypass` for this script only. **Get approval from your IT supervisor** before using it on work PCs.
- Close `inventory.csv` in Excel while collecting — Excel locks the file.
- The Windows console can't display Arabic right-to-left, so the screen is in English while the file is in Arabic.

## 🤖 Built with AI assistance

The problem, idea, requirements and real-world testing are mine. I used **Claude (AI)** to help write and refine the code.

## 📄 License

[MIT](LICENSE) © 2026 [oalahmari](https://github.com/oalahmari)

---

<a id="arabic"></a>

<div dir="rtl">

## 🖥️ سكربت جرد الأجهزة (بالفلاش وبدون إنترنت)

أداة بسيطة بلغة PowerShell تحوّل **جرد الأجهزة اليدوي** إلى **ضغطة وحدة**.
تشبك الفلاش، وتضغط على الملف، وتجاوب على سؤالين، ومواصفات الجهاز تنضاف كسطر جديد في ملف يفتح في Excel.

### 💡 القصة

خلال تدريبي التعاوني في الدعم الفني، انطلب مني أجرد الأجهزة في عدة مواقع، حوالي 30 جهاز: اسم الجهاز، والشركة، ونظام التشغيل، والمعالج، والرام، والأداء، والملاحظات.

الجرد اليدوي كان بطيء وتصير فيه أخطاء:
- أخطاء في كتابة أسماء الأجهزة.
- أجهزة بنفس الاسم ما انتبهنا لها إلا بعدين.
- لازم أفحص تفعيل الويندوز في كل جهاز بنفسي.

الأجهزة **مو مربوطة بدومين**، فأدوات الجرد عن بُعد ما تنفع. عشان كذا سويت سكربت **يشتغل من الفلاش**، أو من مجلد مشترك على الشبكة، ويجمع كل شي لحاله.

### ✨ المميزات

- **يجمع لحاله:** اسم الجهاز، والشركة والموديل، والرقم التسلسلي، ونسخة الويندوز وحالة تفعيلها، والمعالج، والرام، ونوع القرص وحجمه، والمساحة الفاضية في C، ونوع الاتصال مع IP وMAC، وتاريخ الجرد.
- **يسأل الفني عن ثلاث أشياء بس:** الموقع (ويتذكر آخر موقع)، وتقييم الأداء، والملاحظات.
- **يكتب ملاحظات لحاله:** الويندوز غير مفعّل، والرام أقل من 8 جيجا، والمساحة في C قليلة، واسم الجهاز مكرر.
- **يمنع التكرار:** لو شغّلته على نفس الجهاز مرتين، يعرفه من الرقم التسلسلي ويسألك تبدّل السطر القديم.
- **نسخة احتياطية تلقائية:** قبل كل حفظ، النسخة السابقة تنحفظ في `inventory.backup.csv`.
- **الملف بالعربي** ويفتح صح في Excel.

### 🚀 طريقة الاستخدام

1. انسخ الملفين `run_inventory.bat` و`inventory.ps1` على الفلاش في نفس المجلد.
   - **اختياري:** غيّر اسم الملف `centers.example.txt` إلى `centers.txt`، واكتب فيه مواقعك، كل موقع في سطر بهالشكل: `EnglishName|الاسم بالعربي`.
2. في كل جهاز اضغط على `run_inventory.bat` ضغطتين.
3. اختار الموقع وتقييم الأداء، واكتب ملاحظة لو تبي.
4. انقل الفلاش للجهاز اللي بعده.
5. إذا خلصت، افتح الملف `inventory.csv` في Excel واحفظه بصيغة `xlsx`.

### ⚠️ ملاحظات

- **خذ موافقة المشرف** قبل لا تستخدمه على أجهزة العمل.
- **لا تفتح** الملف `inventory.csv` في Excel وانت لسه تجرد.
- **العربي يطلع مقلوب في الشاشة السوداء**، عشان كذا الشاشة بالإنجليزي، بس الملف محفوظ بالعربي صح.
- **أول مرة في كل جهاز** ممكن تطلع لك رسالة **Windows protected your PC**: اضغط **More info** وبعدها **Run anyway**.

### 🤖 بمساعدة الذكاء الاصطناعي

المشكلة والفكرة والمتطلبات والتجربة على أجهزة حقيقية مني، واستخدمت **Claude** في كتابة الكود وتحسينه.

</div>
