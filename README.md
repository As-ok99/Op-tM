# Op-tM — OpenCode Termux Modular

![CI](https://github.com/As-ok99/Op-tM/actions/workflows/validate.yml/badge.svg)

Core + Modules + Interactive CLI Menu (pure bash / ANSI) สำหรับติดตั้งและดูแล
OpenCode + oh-my-openagent บน Termux ให้ตรงสถานะ validated ที่บันทึกไว้
(pin `opencode 1.19.6-v1.f4e363c8`, `oh-my-openagent@5.1.154`,
`chrome-devtools-mcp@1.17.0`, `@tokenizin/mcp-npx-fetch@1.0.0`, โมเดล OpenCode Free 20/20)

## ต้อง Login / API Key (อ่านก่อน)

- **OpenCode Free ไม่ต้องใช้ API key เลย** — สถานะ validated ทั้ง 20 slots เป็นโมเดล
  Free ของ provider `opencode` ใช้ได้ทันทีหลังติดตั้ง
  (`opencode auth login` เป็นทางเลือก เผื่อต้องการผูกบัญชี/เซสชันของตัวเองเท่านั้น)
- **Context7 MCP เป็นข้อยกเว้น**: ต้องมีคีย์ก่อนใช้ — ออกคีย์ฟรีที่
  <https://context7.com/dashboard> แล้วใส่ลง `.env` (ขั้นตอนด้านล่าง)
  ถ้ายังไม่มีคีย์ MCP ตัวนี้จะว่าง/401 แต่ส่วนอื่นของ Op-tM ไม่พัง
- provider เสียเงินอื่น ๆ (ตารางด้านล่าง) ต้อง login หรือใส่คีย์ของค่ายนั้นก่อน —
  เมนู `switch provider` จะเตือน + โชว์ลิงก์ออกคีย์ของค่ายที่เลือกให้ทุกครั้ง

| # | ค่าย | ใช้เมื่อ | ใส่ใน `.env` ชื่อ | ออกคีย์ที่ |
|---|---|---|---|---|
| 1 | Context7 | MCP `context7` (เอกสารไลบรารีล่าสุด) | `CONTEXT7_API_KEY` | https://context7.com/dashboard |
| 2 | Anthropic | โมเดล Claude ผ่าน provider `anthropic` | `ANTHROPIC_API_KEY` | https://console.anthropic.com/settings/keys |
| 3 | OpenAI | โมเดล OpenAI ผ่าน provider `openai` | `OPENAI_API_KEY` | https://platform.openai.com/api-keys |
| 4 | Gemini | โมเดล Gemini ผ่าน provider `google` | `GEMINI_API_KEY` | https://aistudio.google.com/apikey |
| 5 | OpenRouter | รวมโมเดลหลายค่ายผ่าน provider `openrouter` | `OPENROUTER_API_KEY` | https://openrouter.ai/keys |
| 6 | Groq | โมเดลเร็วผ่าน provider `groq` | `GROQ_API_KEY` | https://console.groq.com/keys |
| 7 | DeepSeek | โมเดล DeepSeek ผ่าน provider `deepseek` | `DEEPSEEK_API_KEY` | https://platform.deepseek.com/api_keys |
| 8 | Mistral | โมเดล Mistral ผ่าน provider `mistral` | `MISTRAL_API_KEY` | https://console.mistral.ai/api-keys |
| 9 | xAI | โมเดล xAI/Grok ผ่าน provider `xai` | `XAI_API_KEY` | https://console.x.ai/ |
| 10 | Together / Fireworks | โมเดลโอเพนซอร์สผ่าน provider `togetherai` / `fireworks` | `TOGETHER_API_KEY` / `FIREWORKS_API_KEY` | https://api.together.ai/settings/api-keys · https://app.fireworks.ai/ |

**วิธีใส่คีย์ (วิธีที่ถูกต้องเพียงวิธีเดียวของ repo นี้):** เลือก `setup env` ในเมนู
(เห็นตารางข้างบนพร้อมสถานะ `set`/`not set` จากเครื่องจริง แล้วพิมพ์ชื่อค่าย/ชื่อตัวแปร)
หรือเขียนไฟล์นี้เองที่ `~/.config/opencode/.env`:

```bash
# ใส่เฉพาะตัวที่คุณใช้จริง - ตัวอื่นปล่อยว่าง/ลบออกได้
CONTEXT7_API_KEY=changeme-paste-real-key-here
chmod 600 ~/.config/opencode/.env
```

**ห้าม commit ไฟล์ `.env` เด็ดขาด** (`.gitignore` กันไว้ทั้งใน repo นี้และใน
`~/.config/opencode/` แล้ว แต่ห้ามแชร์โฟลเดอร์ backup ด้วย เพราะข้างในมี `.env` จริง)
ใส่คีย์แล้วให้ปิด/เปิด `opencode` ใหม่หนึ่งครั้งจึงจะมีผล

## ติดตั้ง

```bash
curl -fsSL https://raw.githubusercontent.com/As-ok99/Op-tM/main/install.sh | bash
```

สคริปต์จะเช็คสภาพแวดล้อมก่อนว่าเป็น Termux ปกติ (`com.termux`), Termux re
(`com.termux.re`) หรืออย่างอื่น แล้วตรวจพื้นที่ว่าง/`git`/`curl`/`python3`,
โคลน repo ไปที่ `~/.local/share/Op-tM` (รันซ้ำ = `git pull` อัปเดตที่เดิม),
ลิงก์คำสั่ง `op-tm` ไว้ที่ `$PREFIX/bin` (อยู่บน PATH เริ่มต้นทั้งสองบ้าน
พิมพ์ `op-tm` ได้เลยในเชลล์ใหม่ ไม่ต้อง set อะไรเพิ่ม) และที่ `~/bin` ด้วย
แล้ว**เปิดเมนูทันที** — กด Enter/ลูกศรเลือกงานได้เลย ไม่ต้องรันคำสั่งแยก
(ถ้าไม่มีเทอร์มินัลต่ออยู่ สคริปต์จะพิมพ์คำสั่งให้เปิดเองทีหลังแทนการเปิดเมนู)

> **ค่าเริ่มต้นตอนนี้เป็น public** — ใช้คำสั่งสั้นด้านบนได้เลย ไม่ต้องใช้ token ใด ๆ
> (ทดสอบ E2E จาก URL สาธารณะนี้จริงแล้วทั้ง clone และเมนู)
> หมายเหตุ: ถ้าวันหลัง repo ถูกเปลี่ยนกลับเป็น private คำสั่ง anonymous จะโหลดไม่ได้ (404)
> ให้แนบโทเค็นไปด้วยแทน:
> `curl -H "Authorization: Bearer $(gh auth token)" -fsSL https://raw.githubusercontent.com/As-ok99/Op-tM/main/install.sh | bash`
> ข้ามขั้นใช้เวลานานได้ด้วย `... | bash -s -- --skip-pkg --skip-opencode`

### ใช้ Termux สองตัวควบคู่กัน (official + Termux re)

Termux ปกติ (`com.termux`) และ Termux re (`com.termux.re`) เป็นคนละแอป
ลงเครื่องเดียวกันได้พร้อมกัน ข้อมูลและ `$PREFIX` แยกกันเด็ดขาด —
เหมาะกับการเทสต์ Op-tM ทั้งสองบ้านบนมือถือเครื่องเดียว:

- Termux ปกติ (ต้นทาง): <https://github.com/termux/termux-app/releases>
- Termux re (ดาวน์โหลด): <https://github.com/riyadmondol2006/termux-app-RE/releases/tag/v1.1.3>

ติดตั้ง Op-tM ในแต่ละแอปด้วยคำสั่ง curl เดียวกันด้านบน ตัวติดตั้งจะเช็คบ้านจาก
`$PREFIX`/package name ให้เอง และเมนูจะแสดงเฉพาะฟังก์ชันของบ้านนั้น
(บน Termux re ไม่มีรายการ `setup oc` แบบปกติ และบน Termux ปกติไม่มีรายการ
Termux re) — ไม่ต้องเลือกบ้านเองและไม่ต้องระวังว่าจะกดผิดฝั่ง

## เมนู (กรองตามสภาพแวดล้อมเครื่อง)

เมนูเดียวใน repo เดียวกัน แต่รายการถูกประกอบตามบ้านที่ตรวจเจอตอนเปิดโปรแกรม:
บน Termux re จะเห็นเฉพาะตัวติดตั้งฝั่ง re ไม่มีรายการของ Termux ปกติโผล่เลย
และบน Termux ปกติก็กลับกัน ส่วนฟังก์ชันที่เหลือใช้ร่วมกันได้ทุกบ้าน
(ภาพบน Termux re จริงที่ 80×24 — บน Termux ปกติหัวข้อจะเป็น `Termux official`
และรายการที่สองคือ `setup oc` แทน `setup oc termux re`):

```
┌────────────────────────────────────────────────────────────────────────────┐
│ ▲ Op-tM - OpenCode Termux Modular                                          │
│ Termux re (com.termux.re) · live status                                    │
├────────────────────────────────────────────────────────────────────────────┤
│ › setup full                                                     installed │
│   setup oc termux re                                             installed │
│   setup plugin omo                                                  pinned │
│   setup skills                                                   installed │
│   setup mcp                                                            3/3 │
│   setup env                                                            set │
│   backup                                                   20261221-015155 │
│   restore                                                        6 backups │
│   validate                                                           20/20 │
│   switch provider                                                 20 slots │
│   status                                                         dashboard │
│   doctor                                                         installed │
│   fix ast-grep                                                     broken │
│   continue session                                                       │
│   list sessions                                                          │
│   op-tm-omo-level                                                       L2 │
│   update                                                           3f872fb │
│   clean backups                                                  6 backups │
│   exit                                                                     │
├────────────────────────────────────────────────────────────────────────────┤
│ ^v/jk move · Enter select · q/Esc quit                                     │
└────────────────────────────────────────────────────────────────────────────┘
```

เลื่อนด้วย `↑`/`↓` หรือ `j`/`k` (กดค้างรัวจะไม่กระโดดข้ามรายการ และ Enter ที่กด
ค้าง/กดซ้ำตอนกลับจากอีกหน้าจะไม่เผลอเลือกงานเอง) · `Enter` เลือก · `q`/`Esc` ออก ·
กรอบกล่องโทนขาว/เทา/ดำสไตล์ Vercel CLI ย่อ-ขยายตามความกว้าง/สูงจอได้โดยไม่แตก
(จอเตี้ยจะแสดงรายการแบบหน้าต่างเลื่อนตามตัวที่เลือก) ·
ตัวเลขสถานะข้างรายการอ่านจากเครื่องจริงทุกครั้งที่เปิดเมนู
(เช่น `not set`, `placeholder`, `3/3`, `20/20`) ไม่ได้ hardcode ว่าติดตั้งแล้ว

## ฟังก์ชันในเมนู (แต่ละอันคือ module ไฟล์เดียวใน `modules/`)

| เมนู | ทำอะไร |
|---|---|
| setup full | OC + plugin omo + skills + MCP + `.env` ต่อเนื่อง (backup ครั้งเดียวก่อนเริ่ม) |
| setup oc | เฉพาะ OpenCode (bionic pin `1.19.6-v1.f4e363c8`, ไม่ใช้ npm; `--retry 3` + เช็ค `df`) — บน Termux re จะถูกส่งต่อไป `setup oc termux re` ให้อัตโนมัติ (เมนูบน Termux re ไม่แสดงรายการนี้ ใช้ `setup oc termux re` แทน) |
| setup oc termux re | เฉพาะ Termux re (`com.termux.re`): แตก .deb จาก `bd-loser/opencode-bionic` ตรวจ SHA256 แล้ว copy binary ไป `$PREFIX/bin/opencode` (ดูหัวข้อ Termux re ด้านล่าง); บน Termux ปกติเมนูนี้ไม่แสดงและใช้ไม่ได้ (แสดงเฉพาะบน Termux re) |
| setup plugin omo | plugin pin ใน `opencode.jsonc` (คีย์ `plugin`) + `tui.json` + `omo.jsonc` |
| setup skills | `skill-creator/SKILL.md` จาก `assets/` + โครงสร้างโฟลเดอร์ |
| setup mcp | เซิร์ฟเวอร์ `chrome-devtools` (:9222) / `fetch` / `context7` ใน `opencode.jsonc` แบบแก้เฉพาะบล็อก |
| setup env | สร้าง/แก้ `.env` (placeholder เป็นค่าเริ่มต้น, อ่านคีย์แบบซ่อน, `chmod 600`) |
| backup | สำรอง `~/.config/opencode` + `~/.omo/omo.jsonc` → `~/backups/opencode-config-<เวลา>/` พร้อม `MANIFEST.txt` + `SHA256SUMS.txt` |
| restore | เลือก backup ด้วยลูกศร → verify sha256 → กู้คืน (backup สถานะปัจจุบันก่อนเสมอ) |
| validate | ตรวจ pin, JSONC parse, โมเดล Free 20/20, `.env` 600, `.gitignore`, `SKILL.md` frontmatter |
| switch provider | interactive จริงจาก `opencode models`: เลือก provider (จัดกลุ่ม) → เลือกโมเดล → เลือก slot (เดี่ยว หรือทั้ง 20) → ยืนยัน → backup → แก้ → validate อัตโนมัติ (ดูหัวข้อด้านล่าง) |
| update | `git pull --ff-only` เอาโค้ดล่าสุด แล้ว validate ให้ทันที (restart `op-tm` เพื่อใช้โค้ดใหม่) |
| status | dashboard สถานะจริง (เวอร์ชัน, โมเดล, MCP, env, backup ล่าสุด, ดิสก์) |
| doctor | หาสาเหตุพังยอดฮิต: ดิสก์ < ~2 GiB (`curl (23)`), Chrome :9222 ไม่ตอบ, `.env` placeholder, omo-cli patch, ast-grep runtime |
| fix ast-grep | ซ่อม OMO runtime `sg` (โหลดมาเป็น binary แบบ glibc รันบน Android ไม่ได้) ด้วย ast-grep จาก pkg ในเครื่องถ้ามี (เก็บตัวเดิมไว้ที่ `sg.glibc.bak`); บน Termux re ที่ repo ยังไม่มีแพ็กเกจนี้จะรายงานตรงๆ ว่าใช้ไม่ได้ชั่วคราวโดยไม่ดาวน์โหลดอะไรเพิ่ม |
| continue session | เปิด `opencode --continue` ต่อเซสชันล่าสุดทันที (คำสั่งตรง: `op-tm continue [args...]`) |
| list sessions | แสดงรายการเซสชันด้วย `opencode session list` แล้วกลับเมนู (คำสั่งตรง: `op-tm sessions`) |
| op-tm-omo-level | (ทดลอง) แดชบอร์ดวัดระดับเครื่อง L0–L3 + extras พร้อมปุ่ม level-up ที่เรียก flow เดิม (`level up: pkg tools` / `fix ast-grep` / `continue session`); คำสั่งตรง: `op-tm omo-level [show]` — ดูเซ็กชันด้านล่าง |
| clean backups | เลือก backup ที่จะลบด้วยลูกศร + ยืนยัน `y/N` ทุกครั้ง |

### Termux re (`com.termux.re`) — `setup oc termux re`

Termux re คือ Termux codebase เดียวกันแต่คนละชื่อ package Android ทำให้
`$PREFIX` เป็น `/data/data/com.termux.re/files/usr` — ตัว `.deb` จาก
`bd-loser/opencode-bionic` ข้างในเป็น path `/data/data/com.termux/files/usr/bin/opencode`
(ของ Termux ปกติ) ดังนั้นขั้น `dpkg -i` ของ installer เดิมจะลงผิดที่/permission denied
บน Termux re เมนู `setup oc termux re` จึงแตกไฟล์ .deb, ตรวจ SHA256 กับ release,
ทดสอบ binary (`--version`) ก่อน แล้วค่อยสำรอง binary เดิมไว้ที่
`$PREFIX/lib/opencode/opencode.bak.<เวลา>` และ copy ตัวใหม่ทับแบบ atomic
(rollback ให้ถ้าเช็คหลังลงไม่ผ่าน) พร้อมคง workaround `LD_LIBRARY_PATH` ให้ TUI native lib

เลือกเวอร์ชันในเมนูย่อยได้เลย (`1.19.6-v1.f4e363c8` ตัว pin หรือ `2.6.6-dev.12296222` ตัว dev)
หรือสั่งตรงแบบ scriptable: `op-tm setup-oc-termux-re 1.19.6-v1.f4e363c8` /
`op-tm setup-oc-termux-re 2.6.6-dev.12296222` (ไฟล์ .deb ที่โหลดแล้วเก็บ cache ไว้ที่
`cache/` ใน repo ซึ่งถูก gitignore ไว้ — ตั้ง `OPTM_OC_DEB_DIR` ชี้โฟลเดอร์ .deb ที่มีอยู่แล้วได้)
บน Termux ปกติรายการนี้จะรายงานว่าใช้ไม่ได้และแนะนำให้ใช้ `setup oc` แทน

ใช้แบบไม่เปิดเมนู (scriptable) ก็ได้: `op-tm validate` · `op-tm status` · `op-tm update` ·
`op-tm doctor` · `op-tm backup` · `op-tm setup-skills` · `op-tm fix-astgrep` ·
`op-tm continue` · `op-tm sessions` · `op-tm models` · `op-tm stats` · `op-tm omo-level [show]` ฯลฯ (ดู `op-tm --help`)

## op-tm-omo-level (ทดลอง)

> **ยังไม่เคยลองบนเครื่องอื่นเลย** — ฟีเจอร์นี้เขียนและลองเฉพาะบนเครื่องพัฒนา
> (Android 10, API 29) กรุณาดูแลเครื่องของตัวเองตามสบาย สไตล์เครื่องใครเครื่องมัน
> ผลบน Android รุ่นอื่น/เวอร์ชันอื่นถือเป็น best-effort ไม่มีการรับประกันใด ๆ
> และ "Android 10 มาได้แค่นี้" คือขอบเขตที่ทดสอบจริงในตอนนี้

เมนู `op-tm-omo-level` (หรือคำสั่ง `op-tm omo-level`) เปิดแดชบอร์ดวัด "ระดับ"
ของเครื่องเป็นขั้นต่อเนื่อง:

- **L0 core** — opencode เวอร์ชัน pin ติดตั้งอยู่
- **L1 plugin** — oh-my-openagent pin ในคอนฟิก
- **L2 tools** — มี `node` + `ripgrep` + `jq` (พื้นฐานที่ agent ใช้ค้นหาและอ่าน JSON)
- **L3 runtime** — ตัว `sg` ของ OMO รันได้จริงบนเครื่องนี้

ระดับที่แสดงคือขั้นสูงสุดที่ผ่านแบบต่อเนื่อง (เช่น ขาด L3 จะหยุดที่ L2)
พร้อมบรรทัด extras (bun/shellcheck/tmux/gh, Chrome `:9222`, omo-cli, MCP,
โมเดล, `.env`) และบรรทัด `next unlock` บอกว่าขั้นถัดไปต้องทำอะไร
ปุ่มในซับเมนูทุกปุ่มเรียก flow เดิมเท่านั้น (`show my level` อ่านอย่างเดียว,
`level up: pkg tools` คือขั้น pkg ของ setup, `level up: fix ast-grep`,
`continue session`) ไม่เปลี่ยนค่าเริ่มต้นใด ๆ ของระบบ
ดูแบบไม่เปิดเมนู: `op-tm omo-level show`
เครื่องพัฒนา (Termux re, Android 10) ปัจจุบันอยู่ระดับ **L2** —
ขาด L3 เพราะ repo ของ Termux re ยังไม่มีแพ็กเกจ `ast-grep` (ดูข้อจำกัดด้านล่าง)

## ใช้ OMO / เซสชันต่อ (คำสั่งตรง)

นอกจากเมนู มี passthrough ไปยัง `opencode` CLI แบบมี guard
(ถ้ายังไม่มี opencode จะบอกให้รัน setup ก่อน ไม่พังกลางทาง):

```bash
op-tm continue [--fork]   # ต่อเซสชันล่าสุดทันที (exec แทนที่ op-tm)
op-tm sessions            # รายการเซสชัน (opencode session list)
op-tm models [provider]   # รายการโมเดลที่ provider เห็นจริง
op-tm stats               # สถิติ token/ค่าใช้จ่ายของ opencode
```

## ข้อจำกัดที่ทราบ (เช็คจากเครื่องจริง)

- **bun บน Termux re**: repo ของ Termux re ไม่มีแพ็กเกจ `bun` และไม่มี
  `nodejs` (มี `nodejs-lts` แทน) — ขั้นติดตั้งจะเลือก `nodejs-lts` ให้เองและข้าม
  `bun` พร้อมคำเตือน ตัว plugin หลักไม่พัง (รันด้วย runtime ในตัว opencode)
  แต่ MCP ที่สั่งผ่าน `bunx` โดยตรงจะใช้ไม่ได้
- **ast-grep (`sg`)**: runtime ที่ OMO โหลดมาเองเป็น binary แบบ glibc รันบน
  Android ไม่ได้ทั้งสองบ้าน — เมนู `fix ast-grep` จะชี้ runtime ไป binary จาก pkg
  ให้เมื่อมี (`ast-grep` ถูกเพิ่มในชุด pkg แบบข้ามถ้า repo ไม่มี) บน Termux re
  repo ยังไม่มีแพ็กเกจนี้ ณ ปัจจุบัน จึงยังซ่อมไม่ได้ที่นั่น (เช็คด้วย
  `apt-cache policy ast-grep`)
- **Chrome `:9222`**: MCP `chrome-devtools` ต้องเปิด Chrome แบบ remote debugging
  ที่พอร์ต 9222 ก่อน ส่วน MCP อื่นไม่เกี่ยว
- **omo-cli**: เป็นเครื่องมือ CLI คนละตัวกับ plugin ใน OpenCode ไม่ติดตั้งก็ไม่กระทบ
  การใช้งานผ่าน `opencode` เลย (doctor เตือนไว้เฉย ๆ)
- **shellcheck**: ถูกเพิ่มในชุด pkg แบบเดียวกับ ast-grep (มีใน repo ไหนก็ลงที่นั่น
  เงียบ ๆ ถ้าไม่มี) — บน Termux re ณ ปัจจุบันยังไม่มีแพ็กเกจนี้

## switch provider (interactive จริง)

เลือก `switch provider` ในเมนู แล้วไล่ 3 ชั้นด้วยลูกศร/`j`/`k` + `Enter` เหมือนเมนูหลัก:

1. **เลือก provider** — ระบบรัน `opencode models` ให้ แล้วจัดกลุ่มตาม provider
   (ข้างรายการคือจำนวนโมเดล เช่น `opencode  88 models`)
2. **เลือกโมเดล** — เฉพาะของ provider นั้น เรียงตามที่ opencode รายงาน;
   โมเดลในเซ็ต validated Free จะติดป้าย `free` กำกับ
3. **เลือก slot ปลายทาง** — `all 20 slots` (model + small_model + agents 10 + categories 8)
   หรือเลือกเดี่ยวทีละ slot (agent/category แต่ละตัวก็เลือกได้ ข้างรายการคือ slug ปัจจุบัน)

จากนั้นระบบโชว์ preview แบบนี้แล้วถามยืนยัน `[y/N]`:

```
[Op-tM] switch preview: opencode/big-pickle, opencode/deepseek-v4.1-flash-free, ... distinct -> opencode/big-pickle (20 slots)
Apply this change? [y/N]
```

กด `y` แล้วระบบจะ **backup ก่อนแก้ทุกครั้ง** → แก้เฉพาะ slug ใน `opencode.jsonc`/`omo.jsonc`
(replace แบบเจาะจง ไม่เขียนไฟล์ทับทั้งก้อน) → **validate ให้อัตโนมัติ** ถ้าเลือกโมเดลนอกเซ็ต
OpenCode Free ที่ validated ไว้ validate จะ FAIL โดยตั้งใจพร้อมบอกที่ตั้ง backup —
วิธีเปิดเซ็ตเพิ่มคือแก้รายการอนุญาตใน `modules/validate.sh` พร้อมคู่มือ ไม่ใช่ปิดการตรวจ

ถ้า `opencode models` ว่าง (ไม่พบ binary/ยังไม่ login) ระบบจะถอยไปโหมดพิมพ์ slug เอง
แบบเดิมให้แทน โดยขั้นตอน backup/แก้/validate ยังเหมือนเดิม

## อัปเดต Op-tM (`op-tm update`)

```bash
op-tm update        # หรือเลือก update ในเมนู
```

ทำ `git pull --ff-only` ในโฟลเดอร์ที่ติดตั้ง (`~/.local/share/Op-tM` หรือ checkout ปัจจุบัน)
แล้วรัน `validate` ให้ทันทีและรายงานหัวคอมมิตก่อน→หลัง
(ถ้า clone แบบไม่มี `.git` จะเรียก `install.sh` ใหม่แทน) — หลังอัปเดตให้ปิด/เปิด
`op-tm` ใหม่หนึ่งครั้งเพื่อให้โค้ดเมนูที่ถืออยู่เป็นเวอร์ชันล่าสุด

## CI

GitHub Actions (`.github/workflows/validate.yml`, badge บนหัวเอกสารนี้) รันบนทุก
`push`/`pull_request`: `bash -n` ทุกไฟล์เชลล์, สแกนหา secret/ไฟล์ `.env`/backup ที่อาจหลุดเข้า repo,
และจำลองเครื่องใหม่ด้วย `HOME` sandbox (`setup-full` แบบข้าม pkg/opencode แล้ว `validate`
โดยตั้ง `OPTM_ALLOW_MISSING_OPENCODE=1` เพราะ CI เป็น ubuntu เปล่า) — ทั้งหมดต้องเขียวก่อนถือว่า merge ได้

## หลักการสำคัญ

- **Idempotent ทุก module**: เขียนไฟล์ด้วย `write_if_changed` (`cmp -s`) — รันซ้ำไม่เขียนทับไฟล์เดิมที่เนื้อหาเดียวกัน และไม่แตะ `.env` จริงของเดิม
- **Backup ก่อนแก้ทุกครั้ง** (`backup_before_write`) — backup มี `.env` จริงข้างใน ห้ามอัปโหลด/แชร์โฟลเดอร์ `~/backups`
- **ไม่มี API key จริงใน repo**: `.env` มีเฉพาะ placeholder `changeme-...` และ `.gitignore` กัน `.env`/`backups/`/`*.bak*` ไว้ทุกชั้น
- **progress/spinner** ระหว่างขั้นโหลด (`pkg`, ตัวติดตั้ง OpenCode) — ไม่ค้างเงียบ และโชว์ log เมื่อพัง
- งานยาวทุกตัวรองรับสถานการณ์ `curl (23)` ด้วยการเช็ค `df` ก่อน + `--retry 3` (อ่านคู่มือเดิม `OPENCODE_TERMUX_GUIDE.md` ประกอบ)

## Credits / แหล่งที่มา

Op-tM เป็น **wrapper / modular CLI** ที่สร้างขึ้นจากสถานะการติดตั้งที่ผ่านการ validate
ของสองแหล่งต่อไปนี้ (ไม่ใช่โค้ดต้นฉบับของใครทั้งสอง):

- **OpenCode (bionic build) installer** — https://github.com/bd-loser/opencode-bionic
  (pin ที่ใช้ซ้ำคือ `1.19.6-v1.f4e363c8`; ตัวติดตั้งนี้คือเหตุผลที่ลงบน Termux/arm64 ได้
  แทนที่จะลงผ่าน npm ตามปกติ)
- **oh-my-openagent (official)** — https://github.com/code-yeongyu/oh-my-openagent
  (ยึดตาม installation guide ของ upstream, docs v2.9.1: plugin pin `5.1.154`,
  ไฟล์ `tui.json`/`omo.jsonc` และ heuristic การ map โมเดล/agents/categories)
- **Context7** — https://context7.com/dashboard (MCP เอกสารไลบรารี; คีย์ออกที่ลิงก์นี้)

ขอบคุณผู้ดูแลทั้งสองโปรเจกต์ — Op-tM ทำหน้าที่แค่จัดโครงสร้าง (core/modules/assets)
และเมนู TUI ให้งานติดตั้ง/ดูแลทั้งหมดทำซ้ำได้บน Termux โดยไม่ต้องจำขั้นตอนเอง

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
