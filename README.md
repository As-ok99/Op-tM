# Op-tM — OpenCode Termux Modular

Core + Modules + Interactive CLI Menu (pure bash / ANSI) สำหรับติดตั้งและดูแล
OpenCode + oh-my-openagent บน Termux ให้ตรงสถานะ validated ที่บันทึกไว้
(pin `opencode 1.19.6-v1.f4e363c8`, `oh-my-openagent@5.1.154`,
`chrome-devtools-mcp@1.17.0`, `@tokenizin/mcp-npx-fetch@1.0.0`, โมเดล OpenCode Free 20/20)

## ติดตั้ง

```bash
curl -fsSL https://raw.githubusercontent.com/As-ok99/Op-tM/main/install.sh | bash
```

สคริปต์จะตรวจ Termux/พื้นที่ว่าง/`git`/`curl`/`python3`, โคลน repo ไปที่
`~/.local/share/Op-tM` (รันซ้ำ = `git pull` อัปเดตที่เดิม), ลิงก์ `~/bin/op-tm`,
แล้ว**เปิดเมนูทันที** — กด Enter/ลูกศรเลือกงานได้เลย ไม่ต้องรันคำสั่งแยก

> **Repo เป็น private:** URL ข้างบนแบบ anonymous จะโหลดไม่ได้ (404) ให้ส่งโทเค็นไปด้วย
> เช่น `curl -H "Authorization: Bearer $(gh auth token)" -fsSL https://raw.githubusercontent.com/As-ok99/Op-tM/main/install.sh | bash`
> หรือเปลี่ยน repo เป็น public ก่อนใช้คำสั่งสั้น · ข้ามขั้นใช้เวลานานได้ด้วย
> `... | bash -s -- --skip-pkg --skip-opencode`

## เมนู (หน้าตาประมาณนี้ บนจอแคบ Termux)

```
  Op-tM - OpenCode Termux Modular
  current state is read live from this machine

  setup full          installed
  setup oc            installed
  setup plugin omo    pinned
  setup skills        installed
  setup mcp           3/3
  setup env           set
  backup              20261219-040920
  restore             2 backups
  validate            20/20
  switch provider     20 slots
  status              dashboard
  doctor              installed
  clean backups       2 backups
  exit

  ^v / j k move - Enter select - q quit
```

เลื่อนด้วย `↑`/`↓` หรือ `j`/`k` · `Enter` เลือก · `q`/`Esc` ออก ·
รายการที่เลือกเป็นไฮไลต์พื้นขาวตัวดำ โทนเดียวแบบมินิมอล ·
ตัวเลขสถานะข้างรายการอ่านจากเครื่องจริงทุกครั้งที่เปิดเมนู
(เช่น `not set`, `placeholder`, `3/3`, `20/20`) ไม่ได้ hardcode ว่าติดตั้งแล้ว

## ฟังก์ชันในเมนู (แต่ละอันคือ module ไฟล์เดียวใน `modules/`)

| เมนู | ทำอะไร |
|---|---|
| setup full | OC + plugin omo + skills + MCP + `.env` ต่อเนื่อง (backup ครั้งเดียวก่อนเริ่ม) |
| setup oc | เฉพาะ OpenCode (bionic pin `1.19.6-v1.f4e363c8`, ไม่ใช้ npm; `--retry 3` + เช็ค `df`) |
| setup plugin omo | plugin pin ใน `opencode.jsonc` (คีย์ `plugin`) + `tui.json` + `omo.jsonc` |
| setup skills | `skill-creator/SKILL.md` จาก `assets/` + โครงสร้างโฟลเดอร์ |
| setup mcp | เซิร์ฟเวอร์ `chrome-devtools` (:9222) / `fetch` / `context7` ใน `opencode.jsonc` แบบแก้เฉพาะบล็อก |
| setup env | สร้าง/แก้ `.env` (placeholder เป็นค่าเริ่มต้น, อ่านคีย์แบบซ่อน, `chmod 600`) |
| backup | สำรอง `~/.config/opencode` + `~/.omo/omo.jsonc` → `~/backups/opencode-config-<เวลา>/` พร้อม `MANIFEST.txt` + `SHA256SUMS.txt` |
| restore | เลือก backup ด้วยลูกศร → verify sha256 → กู้คืน (backup สถานะปัจจุบันก่อนเสมอ) |
| validate | ตรวจ pin, JSONC parse, โมเดล Free 20/20, `.env` 600, `.gitignore`, `SKILL.md` frontmatter |
| switch provider | เลือก 1 slot (model/small_model/agents/categories) แล้วพิมพ์ slug ใหม่ `provider/model` — แก้ไฟล์เฉพาะจุดหลัง backup |
| status | dashboard สถานะจริง (เวอร์ชัน, โมเดล, MCP, env, backup ล่าสุด, ดิสก์) |
| doctor | หาสาเหตุพังยอดฮิต: ดิสก์ < ~2 GiB (`curl (23)`), Chrome :9222 ไม่ตอบ, `.env` placeholder, omo-cli patch, ast-grep runtime |
| clean backups | เลือก backup ที่จะลบด้วยลูกศร + ยืนยัน `y/N` ทุกครั้ง |

ใช้แบบไม่เปิดเมนู (scriptable) ก็ได้: `op-tm validate` · `op-tm status` ·
`op-tm doctor` · `op-tm backup` · `op-tm setup-skills` ฯลฯ (ดู `op-tm --help`)

## หลักการสำคัญ

- **Idempotent ทุก module**: เขียนไฟล์ด้วย `write_if_changed` (`cmp -s`) — รันซ้ำไม่เขียนทับไฟล์เดิมที่เนื้อหาเดียวกัน และไม่แตะ `.env` จริงของเดิม
- **Backup ก่อนแก้ทุกครั้ง** (`backup_before_write`) — backup มี `.env` จริงข้างใน ห้ามอัปโหลด/แชร์โฟลเดอร์ `~/backups`
- **ไม่มี API key จริงใน repo**: `.env` มีเฉพาะ placeholder `changeme-...` และ `.gitignore` กัน `.env`/`backups/`/`*.bak*` ไว้ทุกชั้น
- **progress/spinner** ระหว่างขั้นโหลด (`pkg`, ตัวติดตั้ง OpenCode) — ไม่ค้างเงียบ และโชว์ log เมื่อพัง
- งานยาวทุกตัวรองรับสถานการณ์ `curl (23)` ด้วยการเช็ค `df` ก่อน + `--retry 3` (อ่านคู่มือเดิม `OPENCODE_TERMUX_GUIDE.md` ประกอบ)

## โครงสร้าง

```
Op-tM/
├── install.sh            # curl | bash entrypoint -> clone ไป ~/.local/share/Op-tM -> เปิดเมนู
├── op-tm                 # CLI หลัก: เมนู + subcommands
├── core/                 # menu engine, state probes, UI, log, backup/restore
├── modules/              # หนึ่งฟังก์ชันต่อไฟล์ (setup_*/validate/status/doctor/...)
├── assets/               # *.template + SKILL.md แยกไฟล์ (ไม่ฝัง heredoc ยาวในสคริปต์)
└── README.md
```

## พัฒนา/ทดสอบ

```bash
bash -n install.sh op-tm core/*.sh modules/*.sh   # syntax ทุกไฟล์
HOME=$(mktemp -d) bash op-tm setup-skills          # ทดสอบ module เดี่ยวใน sandbox HOME
bash op-tm validate                                # เทียบเครื่องจริง
```
