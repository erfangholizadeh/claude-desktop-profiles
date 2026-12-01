# چند اکانت Claude روی یک مک

برای هر اکانت یک Claude Desktop جدا با دیتای خودش: لاگین، MCPها، سشن‌های Cowork و Code، و پوشه‌ی Claude Code جدا. اکانت‌ها همزمان باز می‌مونن و با یک کلیک روی launcher هر کدوم بینشون سوییچ می‌کنی.

[English](README.md)

## ایده‌ی اصلی

**ایده‌ی اصلی این پروژه مال [Chad Timblin](https://chadtimbl.in) هست**، از راهنمای [Run a Separate Claude Desktop App for Each Claude Account](https://chadtimbl.in/writings/files/multi-account-claude-setup-guide.md) (بخشی از [Claude Workflow Tips](https://chadtimbl.in/writings/claude-workflow-tips#multiple-accounts)):

- اجرای همون `/Applications/Claude.app` اصلی، بدون تغییر، با یک `--user-data-dir` جدا برای هر اکانت
- یک launcher کوچیک AppleScript برای هر اکانت
- تست روش با یک پروفایل موقت، قبل از نصب

خود ترفند اصلی، یعنی اجرای اپ با یک `--user-data-dir` جدا برای هر اکانت، اولین بار در [این thread در Reddit](https://redd.it/1rkdigx) مطرح شد و راهنمای Chad هم به اون ارجاع میده.

این پروژه پیاده‌سازی مستقل همین ایده‌ست، با این اضافه‌ها:

- **پوشه‌ی Claude Code جدا برای هر اکانت** (`CLAUDE_CONFIG_DIR=~/.claude-<label>`)، پس تنظیمات، skillها، CLAUDE.md و سشن‌های Claude Code قاطی نمیشن.
- **محافظ‌ها:** اگه یک پروفایل دو بار باز باشه (مثلا بعد از آپدیت خودکار Claude)، launcherها هیچ چیزی باز نمی‌کنن و هشدار میدن. اگه آپدیت یک پروفایل رو بدون پوشه‌ی Claude Code جداش دوباره باز کرده باشه، اون رو هم هشدار میدن.
- **آیکون جدا برای هر اکانت:** آیکون Claude خودت با یک badge رنگی و حرف اول اسم اکانت.
- **دستور status، حذف تمیز، و رفع چند باگ شل** (SIGPIPE زیر `pipefail`).

این پروژه هیچ ارتباطی با Anthropic نداره. «Claude» علامت تجاری Anthropic هست. روش کار به یک flag غیررسمی Electron بستگی داره، پس ممکنه یک آپدیت Claude خرابش کنه. installer اول روش رو تست می‌کنه و اگه کار نکنه، هیچ چیزی نصب نمی‌کنه.

## پیش‌نیازها

- macOS، با Claude Desktop در `/Applications`
- Claude حداقل یک بار باز شده باشه و با اکانت اصلیت لاگین باشی
- اختیاری، برای آیکون‌ها: Xcode Command Line Tools (`xcode-select --install`)

## نصب

در Terminal:

```bash
git clone https://github.com/erfangholizadeh/claude-desktop-profiles ~/claude-desktop-profiles
cd ~/claude-desktop-profiles
bash install.sh Personal Work
```

اسم اول مال اکانتیه که الان لاگینه و بقیه هر کدوم یک اکانت اضافه. اسم‌ها فقط حروف انگلیسی، عدد، `-` و `_`، با یک حرف شروع بشن و حداکثر ۲۴ کاراکتر باشن (`default` و `other` رزرو شدن).

این پوشه رو نگه دار، چون حذف کامل هم از همینجا انجام میشه.

installer اول با یک پروفایل موقت تست می‌کنه (یک پنجره‌ی Claude چند ثانیه باز و بسته میشه). اگه تست رد بشه، هیچ چیزی نصب نمیشه. بعد launcherها رو می‌سازه (`Claude Personal.app`، `Claude Work.app`) و روی هر کدوم آیکون با حرف اول اسمش می‌ذاره (به ترتیب آبی، سبز، بنفش، صورتی، فیروزه‌ای، کهربایی، خاکستری).

هیچ‌وقت به `/Applications/Claude.app` و پروفایل اصلی (`~/Library/Application Support/Claude`) دست نمی‌زنه.

### با Claude Code

Claude Code رو **از Terminal** (نه از داخل Claude Desktop، چون برای لاگین باید ببندیش) تو همین پوشه باز کن و بگو:

> Read SETUP-FOR-CLAUDE.md and set this up for me.

## لاگین (کار خودت)

1. Claude رو کامل ببند (روی پنجره‌اش کلیک کن، Cmd+Q).
2. `Claude Work` رو باز کن (Cmd+Space، بنویس `Claude Work`) و با اکانت دوم لاگین کن. **موقع لاگین فقط یک Claude باز باشه**، چون لینک برگشت لاگین به هر نسخه‌ای که باز باشه می‌رسه. اگه چند اکانت اضافه داری، یکی یکی، و قبلی رو قبلش ببند.
3. `Claude Personal` رو باز کن. اکانت اصلیت هنوز لاگینه.

اولین باری که یک launcher پنجره‌ای رو جلو میاره، مک اجازه‌ی کنترل System Events رو می‌پرسه. Allow رو بزن.

## استفاده‌ی روزانه

- **همیشه از launcherها باز کن** (Dock، Spotlight یا Launchpad)، نه از آیکون معمولی Claude. اگه یک نسخه بازه، آیکون معمولی همون رو جلو میاره و معلوم نیست کدوم اکانته.
- نسخه‌هایی که بازن همه تو Dock و Cmd+Tab آیکون Claude دارن و فقط launcherها badge دارن. برای تشخیص پنجره‌ها، تو Settings هر نسخه ظاهر متفاوت (Light/Dark) بذار. این تنظیم برای هر پروفایل جدا ذخیره میشه.
- **بعد از هر آپدیت Claude، همه‌ی پنجره‌ها رو ببند و از launcherها دوباره باز کن.**
- برای بستن فقط یکی از نسخه‌ها، اول روی پنجره‌اش کلیک کن، بعد Cmd+Q.

وضعیت:

```bash
~/.claude-profiles/claude-profile status
```

هر پروفایل باز باید یک pid داشته باشه و جلوی اکانت‌های اضافه `config dir: ok` بیاد. `lost` یعنی از launcher باز نشده (معمولا بعد از آپدیت): ببندش و از launcher باز کن. خط `WARNING` یعنی یک پروفایل دو بار بازه: همه‌ی Claudeها رو ببند و از launcherها باز کن.

## اضافه یا حذف کردن اکانت

installer رو دوباره با **همه‌ی** اسم‌ها اجرا کن:

```bash
bash install.sh Personal Work Client
```

اکانت‌های قبلی دیتا و لاگینشون رو نگه می‌دارن. اسمی که جا بندازی، launcherش حذف میشه ولی دیتاش می‌مونه (اگه لازمش نداری، `~/Library/Application Support/Claude-<Label>` و `~/.claude-<label>` رو خودت پاک کن).

## چی جداست، چی مشترک

| جدا برای هر اکانت | مشترک |
|---|---|
| لاگین و کوکی‌ها | خود اپ Claude.app (یک آپدیت برای همه) |
| MCPها (`claude_desktop_config.json`) و اکستنشن‌ها | پوشه‌ی `~/Claude` (خروجی‌هایی مثل Artifact و نتیجه‌ی scheduled taskها) |
| سشن‌های Cowork و Code داخل اپ | Claude Code ترمینال اگه بدون `CLAUDE_CONFIG_DIR` اجراش کنی (از `~/.claude` می‌خونه) |
| تنظیمات Claude Code (`~/.claude` برای اصلی، `~/.claude-<label>` برای بقیه) | |

چت‌ها و پروژه‌ها روی خود اکانت ذخیره میشن، پس همیشه جدا هستن.

پروفایل جدید بدون هیچ MCP و با پوشه‌ی Claude Code خالی شروع میشه. MCPهای لازم رو (وقتی اون نسخه بسته‌ست) به `~/Library/Application Support/Claude-<Label>/claude_desktop_config.json` اضافه کن.

Claude Code ترمینال با تنظیمات یک اکانت اضافه:

```bash
CLAUDE_CONFIG_DIR=~/.claude-work claude
```

## ریست و حذف

- **ریست یک اکانت اضافه:** اون نسخه رو ببند، `~/Library/Application Support/Claude-<Label>` رو پاک کن، از launcher بازش کن و دوباره لاگین کن. این کار برگشت‌پذیر نیست.
- **حذف کامل:** `bash install.sh --uninstall` launcherها و helper رو پاک می‌کنه. دیتای اکانت‌ها دست نمی‌خوره و مسیرشون نشون داده میشه تا اگه خواستی خودت پاکشون کنی.

## قوانین استفاده

اپ رسمی بدون هیچ تغییری اجرا میشه. هیچ توکن، کوکی یا آیتم keychain خونده نمیشه و هیچ درخواستی به claude.ai یا Anthropic فرستاده نمیشه. فقط از اکانت‌های خودت استفاده کن و ازش برای دور زدن لیمیت استفاده نکن.

## لایسنس

[MIT](LICENSE). ایده‌ی اصلی متعلق به Chad Timblin هست (بالا).
