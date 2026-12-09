# Fujifilm Recipe Tags for darktable

[English](#english) | [繁體中文](#繁體中文)

---

<a name="english"></a>
## English

A Lua script for **darktable** (`v1.1.0`) that reads Fujifilm **`.RAF`**, **`.JPG` / `.JPEG`**, and **`.HEIF` / `.HEIC` / `.HIF`** MakerNotes via **ExifTool** and automatically writes structured, workflow-ordered recipe tags (e.g., `Fuji | [01] Film: Classic Chrome`).

![Control Panel](images/panel.png)

### ✨ Features
- **Multi-Format Support**: Works with Fujifilm RAW (`.RAF`), straight-out-of-camera JPEG (`.JPG`/`.JPEG`), and 10-bit HEIF (`.HEIF`/`.HEIC`/`.HIF`) files that retain camera MakerNotes.
- **17 Fujifilm Recipe Parameters**: Reads Film Simulation, Dynamic Range, Highlight/Shadow Tone, Color/B&W, Color Chrome Effect & FX Blue, White Balance & WB Shift, Grain Effect, Clarity, Sharpness, and High ISO NR. All 17 parameters and top toggles default to enabled (`true`) on first run.
- **Skip Default Values (`Changed Only`)**: Optional toggle to skip default values (such as `0`, `Off`, `Normal`, `100%`, or all-zero WB shift `R0, B0`) across 13 target parameters so tags highlight only adjusted settings.
- **Batch ExifTool (`-j -s`) Reading**: Reads selected images in chunks via ExifTool JSON output instead of spawning ExifTool once per image, speeding up multi-image tagging.
- **Tree Group Checkboxes**: Includes group parent toggles (`Color & Tone` and `Texture & Detail`), `Select All` / `Select None` actions, and independent item toggling without clearing other checked items when unchecking a single parameter.
- **Workflow-Ordered Tags**: Numbered `[01]` to `[17]` following a standard color-grading sequence so tags stay neatly sorted in darktable's Tagging panel.
- **Human-Readable Values**: Automatically converts raw MakerNotes values into camera-menu equivalents (e.g., `Red +40, Blue -60` → `R+2, B-3`; `Slightly Hard` → `+1`) and preserves B&W filter / Sepia labels (such as `B&W Red Filter`, `B&W Yellow Filter`, `B&W Green Filter`, `B&W Sepia`).
- **4 Languages & Instant Switching**: Supports **English (`en_US`)**, **Traditional Chinese (`zh_TW`)**, **Simplified Chinese (`zh_CN`)**, and **Japanese (`ja_JP`)** using official Fujifilm camera menu terminology, with an `Auto` mode that follows darktable's UI language.
- **Batch Tagging & One-Click Cleanup**: Auto-tag on import, batch-tag selected images (with shortcut support), or remove all `Fuji | *` tags with one click.

![Tagging Result](images/tags_result.png)

### 📋 Requirements
- **darktable** (Lua API `7.0.0` or newer, i.e., darktable 4.0+)
- **ExifTool** installed and accessible in your system `PATH` or common installation paths (macOS Homebrew/system paths, Linux `/usr/bin` or `/usr/local/bin`, and common Windows `exiftool.exe` / `exiftool(-k).exe` directories).

### 🚀 Installation
1. Download `fujifilm_recipe_tags.lua` (`v1.1.0`) and place it into your darktable Lua `contrib` directory:
  - **Windows**: `%LOCALAPPDATA%\darktable\lua\contrib\`
  - **macOS**: `~/.config/darktable/lua/contrib/`
  - **Linux**: `~/.config/darktable/lua/contrib/`
2. Open (or create) the `luarc` file in your darktable config folder (`%LOCALAPPDATA%\darktable\luarc` or `~/.config/darktable/luarc`) and add:
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. Restart **darktable**. You will find the **Fujifilm Recipe Tags** module in the right-hand panel of the Lighttable view.

### 🎛️ Supported Parameters

| # | Parameter | Example Tag |
| :-: | :--- | :--- |
| `01` | Film Mode | `Fuji \| [01] Film: Classic Chrome` |
| `02` | Auto Dynamic Range | `Fuji \| [02] Auto DR: 200%` |
| `03` | Manual Dynamic Range | `Fuji \| [03] DR: 400%` |
| `04` | D Range Priority | `Fuji \| [04] DR Priority: Off` |
| `05` | Highlight Tone | `Fuji \| [05] Highlight: -1` |
| `06` | Shadow Tone | `Fuji \| [06] Shadow: +2` |
| `07` | Color / B&W | `Fuji \| [07] Color/BW: +2` |
| `08` | Color Chrome Effect | `Fuji \| [08] Chrome: Strong` |
| `09` | Color Chrome FX Blue | `Fuji \| [09] Chrome Blue: Weak` |
| `10` | White Balance | `Fuji \| [10] WB: Auto` |
| `11` | Color Temperature | `Fuji \| [11] Temp: 5600K` |
| `12` | WB Shift | `Fuji \| [12] WB Shift: R+2, B-3` |
| `13` | Grain Roughness | `Fuji \| [13] Grain: Weak` |
| `14` | Grain Size | `Fuji \| [14] Grain Size: Small` |
| `15` | Clarity | `Fuji \| [15] Clarity: +2` |
| `16` | Sharpness | `Fuji \| [16] Sharpness: -1` |
| `17` | High ISO NR | `Fuji \| [17] High ISO NR: -2` |

### 📄 License
This project is licensed under the [MIT License](LICENSE).

---

<a name="繁體中文"></a>
## 繁體中文

這是一個專為 **darktable**（`v1.1.0`）開發的 Lua 擴充腳本，透過 **ExifTool** 讀取富士（Fujifilm）**`.RAF`**、機身直出 **`.JPG` / `.JPEG`** 以及 10-bit **`.HEIF` / `.HEIC` / `.HIF`** 檔案中的 MakerNotes 機身設定，並自動寫入結構化、依照修圖工作流排序的兩層式標籤（例如：`Fuji | [01] 軟片: Classic Chrome`）。

![控制面板](images/panel.png)

### ✨ 主要功能
- **支援多種富士影像格式**：同時支援 `.RAF` 原始檔、保留 MakerNotes 的機身直出 `.JPG`/`.JPEG` 與 10-bit `.HEIF`/`.HEIC`/`.HIF` 檔案。
- **支援 17 項完整富士機身參數（初次預設全勾）**：涵蓋軟片模擬、自動/手動動態範圍、D範圍優先、高光/陰影色調、飽和度/黑白、色彩效果、色彩效果藍色、白平衡、色溫、白平衡偏移、顆粒強度/大小、清晰度、銳利度與高ISO降噪；首次啟用時所有參數與上方開關預設皆為勾選（`true`）。
- **僅標注非預設值（變更項目）**：提供勾選開關（預設開啟），自動略過 13 個指定參數中的預設值（如 `0`、`Off`、`Normal`、`100%` 或白平衡偏移全 `0`），只寫入有調整的設定。
- **單次批次 ExifTool（`-j -s`）讀取**：批次標注時改以分批呼叫 ExifTool JSON 輸出讀取多張照片，避免逐張重複啟動外部程序，加快多選處理速度。
- **樹狀群組勾選與安全單項取消**：提供「色彩與色調」、「質感與細節」群組母框與「全選項目／全部取消」按鈕；在全選狀態下取消單一項目只會取消該項並同步母框狀態，不會連帶取消其他已勾選項目。
- **修圖工作流排序**：標籤自動加上 `[01]` 至 `[17]` 編號，在 darktable 的「標記」面板中會依照調色邏輯整齊排列。
- **機身數值自動換算與黑白濾鏡保留**：將 MakerNotes 原始格式自動轉為與機身選單一致的顯示方式（例如 `Red +40, Blue -60` 轉為 `R+2, B-3`；`Slightly Hard` 轉為 `+1`），並完整保留 `B&W Red Filter`、`B&W Yellow Filter`、`B&W Green Filter`、`B&W Sepia` 等黑白與棕褐標籤。
- **四國語系與即時切換**：介面與標籤用字完全比照富士官方選單，支援**繁體中文 (`zh_TW`)**、**简体中文 (`zh_CN`)**、**日本語 (`ja_JP`)** 與 **English (`en_US`)**，並可透過 `Auto` 自動跟隨 darktable 介面語言。
- **匯入自動標注與一鍵清除**：支援匯入新照片時自動寫入、燈箱批次標注（可綁定快捷鍵），以及一鍵清除所有 `Fuji | *` 標籤。

![標籤成果](images/tags_result.png)

### 📋 前置需求
- **darktable**（Lua API `7.0.0` 以上版本，即 darktable 4.0+；若需匯入 HEIF/HEIC 需使用支援 `libheif` 之編譯版本）
- **ExifTool**：需先安裝並確保可在 `PATH` 或常見安裝路徑中找到（支援 macOS Homebrew/系統路徑、Linux `/usr/bin` 或 `/usr/local/bin`，以及 Windows 常見 `exiftool.exe` / `exiftool(-k).exe` 安裝目錄）。

### 🚀 安裝步驟
1. 下載 `fujifilm_recipe_tags.lua`（`v1.1.0`），放入 darktable 設定資料夾中的 `lua/contrib/` 目錄：
  - **Windows**：`%LOCALAPPDATA%\darktable\lua\contrib\`
  - **macOS**：`~/.config/darktable/lua/contrib/`
  - **Linux**：`~/.config/darktable/lua/contrib/`
2. 開啟（或新增）darktable 設定資料夾內的 `luarc` 純文字檔（無副檔名），加入以下這行並存檔：
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. 重新啟動 **darktable**，即可在「燈箱（Lighttable）」右側面板看到 **Fujifilm 參數標籤** 模組。

### 🎛️ 支援的參數列表

| 編號 | 參數項目 | 標籤範例 |
| :-: | :--- | :--- |
| `01` | 軟片模擬 | `Fuji \| [01] 軟片: Classic Chrome` |
| `02` | 自動動態範圍 | `Fuji \| [02] 自動DR: 200%` |
| `03` | 手動動態範圍 | `Fuji \| [03] 動態範圍: 400%` |
| `04` | D範圍優先 | `Fuji \| [04] D範圍優先: Off` |
| `05` | 高光色調 | `Fuji \| [05] 高光: -1` |
| `06` | 陰影色調 | `Fuji \| [06] 陰影: +2` |
| `07` | 飽和度 / 黑白 | `Fuji \| [07] 飽和度/黑白: +2` |
| `08` | 色彩效果 | `Fuji \| [08] 色彩效果: Strong` |
| `09` | 色彩效果藍色 | `Fuji \| [09] 色彩效果藍: Weak` |
| `10` | 白平衡模式 | `Fuji \| [10] 白平衡: Auto` |
| `11` | 色溫 K 數 | `Fuji \| [11] 色溫: 5600K` |
| `12` | 白平衡偏移 | `Fuji \| [12] 白平衡偏移: R+2, B-3` |
| `13` | 顆粒強度 | `Fuji \| [13] 顆粒: Weak` |
| `14` | 顆粒大小 | `Fuji \| [14] 顆粒大小: Small` |
| `15` | 清晰度 | `Fuji \| [15] 清晰度: +2` |
| `16` | 銳利度 | `Fuji \| [16] 銳利度: -1` |
| `17` | 高ISO降噪 | `Fuji \| [17] 高ISO降噪: -2` |

### 📄 授權條款
本專案採用 [MIT License](LICENSE) 授權釋出。
