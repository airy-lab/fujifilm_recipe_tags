# Fujifilm Recipe Tags for darktable

[English](#english) | [繁體中文](#繁體中文)

---

<a name="english"></a>
## English

A Lua script for **darktable** (`v1.2.0`) that reads the recipe settings stored inside Fujifilm photos (**`.RAF`**, **`.JPG` / `.JPEG`**, **`.HEIF` / `.HEIC` / `.HIF`**) and turns them into clean, numbered tags — for example `Fuji | [01] Classic Chrome` — so you can search, filter and compare your recipes right inside darktable.

![Control Panel](images/panel_en.png)

### ✨ Features
- **15 recipe parameters in three groups**: *Color* (Film Simulation, Color, Color Chrome Effect, Color Chrome FX Blue, White Balance, WB Shift), *Tone* (Dynamic Range, Highlight, Shadow, D Range Priority) and *Detail* (Sharpness, High ISO NR, Grain Roughness, Grain Size, Clarity).
- **Numbered `[01]`–`[15]` tags** in a color-grading order, so they stay neatly sorted in darktable's Tagging panel.
- **Short or full tag names** — one checkbox (short names by default). The panel always shows full names; the tags are written with whichever style you choose. Short and full names never exist side by side.
- **Camera-menu style values**: `Red +40, Blue -60` becomes `R+2, B-3`, `Slightly Hard` becomes `+1`, dynamic range is always `DR100` / `DR200` / `DR400` (auto or manual), and a Kelvin white balance shows the actual temperature, e.g. `5600K`.
- **Black & white and Acros recognized**: monochrome and Acros looks (including Red / Yellow / Green filters and Sepia) are written as the Film Simulation in `[01]`, and `[02] Color` is left out.
- **Changed Only mode** (on by default): skips values that are simply the default (such as `0` or `Off`, `R0 B0`, `DR100`), so your tags show only what you actually adjusted.
- **Tag exactly what you choose**: the panel checkboxes decide what gets tagged — for manual tagging, the shortcut, and auto-tag on import alike. Group boxes toggle a whole section; unchecking one item leaves the others alone.
- **Always up to date**: re-tagging replaces outdated tags of the same number and removes ones that no longer apply.
- **Tag many photos at once**: select photos and click the button (or use a shortcut). Photos are read in batches, and auto-tag on import (off by default) waits until the whole import is finished.
- **Safe one-click cleanup**: *Clear Fuji Tags* only touches Fujifilm photos and only tags written by this script — tags you created yourself, even ones that look similar, are left alone.
- **Clear results at a glance**: every action ends with a short summary, for example `Selected 15 | Fujifilm 12 (Tagged 12 | Untagged 0)`.
- **4 languages**: English, Traditional Chinese, Simplified Chinese and Japanese, with an `Auto` mode that follows darktable's language.

![Tagging Result](images/tags_result_en.png)

### 📋 Requirements
- **darktable** 4.0 or newer (Lua API `7.0.0`+). Importing HEIF/HEIC requires a darktable build with `libheif`.
- **ExifTool**, installed **before** starting darktable and available in your `PATH` or a common install location (macOS Homebrew / system paths, Linux `/usr/bin` or `/usr/local/bin`, common Windows `exiftool.exe` folders). If ExifTool cannot be found, the script will not load.

### 🚀 Installation
1. Download `fujifilm_recipe_tags.lua` (`v1.2.0`) and place it into your darktable Lua `contrib` folder:
   - **Windows**: `%LOCALAPPDATA%\darktable\lua\contrib\`
   - **macOS**: `~/.config/darktable/lua/contrib/`
   - **Linux**: `~/.config/darktable/lua/contrib/`
2. Open (or create) the `luarc` file in your darktable config folder and add:
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. Restart **darktable**. The **Fujifilm Recipe Tags** module appears in the right-hand panel of the Lighttable view.

### 🕹️ Usage
1. Select one or more photos in the Lighttable.
2. Tick the parameters you want and click **Tag Selected Images** (you can also bind a shortcut: *Fujifilm Recipe Tags: Tag Selected*).
3. Optional: turn on **Auto-tag on import** to tag new Fujifilm photos as they are imported.
4. Use **Clear Fuji Tags** to remove this script's tags from the selected Fujifilm photos. You can always tag them again afterwards.

### 🎛️ Supported Parameters

Tags are written as short names by default. Untick **Use short names in tags** to write full names instead.

| # | Parameter | Short tag (default) | Full tag |
| :-: | :--- | :--- | :--- |
| `01` | Film Simulation | `Fuji \| [01] Classic Chrome` | `Fuji \| [01] Film Simulation: Classic Chrome` |
| `02` | Color | `Fuji \| [02] Color: +2` | `Fuji \| [02] Color: +2` |
| `03` | Color Chrome Effect | `Fuji \| [03] Chrome: Strong` | `Fuji \| [03] Color Chrome Effect: Strong` |
| `04` | Color Chrome FX Blue | `Fuji \| [04] Chrome Blue: Weak` | `Fuji \| [04] Color Chrome FX Blue: Weak` |
| `05` | White Balance | `Fuji \| [05] WB: 5600K` | `Fuji \| [05] White Balance: 5600K` |
| `06` | WB Shift | `Fuji \| [06] WB Shift: R+2, B-3` | `Fuji \| [06] WB Shift: R+2, B-3` |
| `07` | Dynamic Range | `Fuji \| [07] DR200` | `Fuji \| [07] Dynamic Range: DR200` |
| `08` | Highlight Tone | `Fuji \| [08] H Tone: -1` | `Fuji \| [08] Highlight Tone: -1` |
| `09` | Shadow Tone | `Fuji \| [09] S Tone: +2` | `Fuji \| [09] Shadow Tone: +2` |
| `10` | D Range Priority | `Fuji \| [10] DR-P: Strong` | `Fuji \| [10] D Range Priority: Strong` |
| `11` | Sharpness | `Fuji \| [11] Sharpness: -1` | `Fuji \| [11] Sharpness: -1` |
| `12` | High ISO NR | `Fuji \| [12] NR: -2` | `Fuji \| [12] High ISO NR: -2` |
| `13` | Grain Roughness | `Fuji \| [13] Grain: Weak` | `Fuji \| [13] Grain Roughness: Weak` |
| `14` | Grain Size | `Fuji \| [14] Grain Size: Small` | `Fuji \| [14] Grain Size: Small` |
| `15` | Clarity | `Fuji \| [15] Clarity: +2` | `Fuji \| [15] Clarity: +2` |

Notes:
- `[01]` and `[07]` have no short label: the short tag is just the value.
- Monochrome looks appear in `[01]`, e.g. `Fuji | [01] Acros Red Filter`, and `[02]` is skipped.
- With **Changed Only** on, `[01]`, `[05]` and `[10]` are always written; the other parameters are skipped when they sit at their default.

### ⬆️ Upgrading from v1.1.x
Version 1.2.0 reorganized the parameters from 17 to 15 and renumbered them, so old tags can have a different meaning under the same number. After updating, select your photos, click **Clear Fuji Tags**, then tag them again.

### 📄 License
This project is licensed under the [MIT License](LICENSE).

---

<a name="繁體中文"></a>
## 繁體中文

這是一個為 **darktable**（`v1.2.0`）開發的 Lua 擴充腳本，會讀取富士（Fujifilm）照片（**`.RAF`**、**`.JPG` / `.JPEG`**、**`.HEIF` / `.HEIC` / `.HIF`**）裡記錄的機身參數，轉成整齊、有編號的標籤，例如 `Fuji | [01] Classic Chrome`，讓你直接在 darktable 裡搜尋、篩選與比較自己的配方。

![控制面板](images/panel_zh.png)

### ✨ 主要功能
- **15 項機身參數，分成三組**：*色彩*（軟片模擬、色彩、彩色效果、色彩效果藍色、白平衡模式、白平衡偏移）、*色調*（動態範圍、明亮部色調、陰暗部色調、動態範圍優先）、*細節*（銳利度、高ISO雜訊消除、顆粒效果強度與尺寸、清晰度）。
- **`[01]`～`[15]` 編號標籤**：依調色順序排列，在 darktable 的「標記」面板裡自然整齊。
- **短名稱／完整名稱二選一**：一個勾選框決定（預設為短名稱）。面板永遠顯示完整名稱，標籤則依你的選擇寫入；兩種寫法不會同時出現。
- **與機身選單一致的數值**：`Red +40, Blue -60` 會顯示為 `R+2, B-3`、`Slightly Hard` 顯示為 `+1`；動態範圍不論自動或手動，一律表示為 `DR100` / `DR200` / `DR400`；白平衡設為 Kelvin 時，直接顯示實際色溫，例如 `5600K`。
- **自動辨識黑白與 Acros**：黑白與 Acros 模式（含紅／黃／綠濾鏡與棕褐色）會寫進 `[01]` 軟片模擬，`[02]` 色彩則不再標注。
- **僅標注非預設值**（預設開啟）：略過單純的預設值（例如 `0`、`Off`、`R0 B0`、`DR100`），讓標籤只呈現你真正調整過的設定。
- **勾選什麼就標注什麼**：手動標注、快捷鍵、匯入自動標注，全部依照面板上的勾選項目。群組母框可整組切換，取消單一項目不會影響其他項目。
- **標籤隨時保持最新**：重新標注時，同編號的舊標籤會被取代，已不適用的也會一併移除。
- **一次標注多張照片**：選取照片後按按鈕（或使用快捷鍵）即可；批次讀取，匯入自動標注（預設關閉）則會等整批匯入結束後一次處理。
- **安全的一鍵清除**：「清除 Fuji 標籤」只處理富士照片，也只刪除本腳本寫入的標籤；你自己建立的標籤，即使名稱很像也不會被刪。
- **結果一目了然**：每次操作後都會顯示簡短摘要，例如 `選取 15 張｜富士 12 張（已標注 12 張｜未標注 0 張）`。
- **四國語系**：繁體中文、简体中文、日本語、English，並可用 `Auto` 自動跟隨 darktable 介面語言。

![標籤成果](images/tags_result_zh.png)

### 📋 前置需求
- **darktable** 4.0 以上（Lua API `7.0.0`+）。若要匯入 HEIF/HEIC，需使用支援 `libheif` 的版本。
- **ExifTool**：請在啟動 darktable **之前**安裝好，並確保能在 `PATH` 或常見安裝路徑找到（macOS Homebrew／系統路徑、Linux `/usr/bin` 或 `/usr/local/bin`、Windows 常見的 `exiftool.exe` 資料夾）。找不到 ExifTool 時，腳本無法載入。

### 🚀 安裝步驟
1. 下載 `fujifilm_recipe_tags.lua`（`v1.2.0`），放入 darktable 設定資料夾中的 `lua/contrib/` 目錄：
   - **Windows**：`%LOCALAPPDATA%\darktable\lua\contrib\`
   - **macOS**：`~/.config/darktable/lua/contrib/`
   - **Linux**：`~/.config/darktable/lua/contrib/`
2. 開啟（或新增）darktable 設定資料夾內的 `luarc` 純文字檔（無副檔名），加入以下這行並存檔：
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. 重新啟動 **darktable**，即可在「燈箱（Lighttable）」右側面板看到 **Fujifilm 參數標籤** 模組。

### 🕹️ 使用方式
1. 在燈箱選取一張或多張照片。
2. 勾選想標注的參數，按下「**為選取的照片加上標籤**」（也可以綁定快捷鍵：*Fujifilm 參數標籤：執行標注*）。
3. 選用：開啟「**匯入新照片時自動標注**」，新匯入的富士照片就會自動標注。
4. 用「**清除 Fuji 標籤**」移除選取的富士照片上由本腳本寫入的標籤；之後隨時可以重新標注。

### 🎛️ 支援的參數列表

標籤預設以短名稱寫入。取消勾選「**標籤使用短名稱**」即改以完整名稱寫入。

| 編號 | 參數項目 | 短標籤（預設） | 完整標籤 |
| :-: | :--- | :--- | :--- |
| `01` | 軟片模擬 | `Fuji \| [01] Classic Chrome` | `Fuji \| [01] 軟片模擬: Classic Chrome` |
| `02` | 色彩 | `Fuji \| [02] 色彩: +2` | `Fuji \| [02] 色彩: +2` |
| `03` | 色彩效果 | `Fuji \| [03] 色彩效果: Strong` | `Fuji \| [03] 色彩效果: Strong` |
| `04` | 色彩效果藍色 | `Fuji \| [04] 色彩效果藍: Weak` | `Fuji \| [04] 色彩效果藍色: Weak` |
| `05` | 白平衡模式 | `Fuji \| [05] 白平衡: 5600K` | `Fuji \| [05] 白平衡模式: 5600K` |
| `06` | 白平衡偏移 | `Fuji \| [06] WB偏移: R+2, B-3` | `Fuji \| [06] 白平衡偏移: R+2, B-3` |
| `07` | 動態範圍 | `Fuji \| [07] DR200` | `Fuji \| [07] 動態範圍: DR200` |
| `08` | 明亮部色調 | `Fuji \| [08] H色調: -1` | `Fuji \| [08] 明亮部色調: -1` |
| `09` | 陰暗部色調 | `Fuji \| [09] S色調: +2` | `Fuji \| [09] 陰暗部色調: +2` |
| `10` | 動態範圍優先 | `Fuji \| [10] DR優先: Strong` | `Fuji \| [10] 動態範圍優先: Strong` |
| `11` | 銳利度 | `Fuji \| [11] 銳利度: -1` | `Fuji \| [11] 銳利度: -1` |
| `12` | 高ISO雜訊消除 | `Fuji \| [12] NR: -2` | `Fuji \| [12] 高ISO雜訊消除: -2` |
| `13` | 顆粒效果（強度） | `Fuji \| [13] 顆粒強度: Weak` | `Fuji \| [13] 顆粒效果（強度）: Weak` |
| `14` | 顆粒效果（尺寸） | `Fuji \| [14] 顆粒尺寸: Small` | `Fuji \| [14] 顆粒效果（尺寸）: Small` |
| `15` | 清晰度 | `Fuji \| [15] 清晰度: +2` | `Fuji \| [15] 清晰度: +2` |

補充說明：
- `[01]` 與 `[07]` 沒有短標籤名稱，短標籤只顯示數值。
- 黑白類模式會出現在 `[01]`，例如 `Fuji | [01] Acros Red Filter`，此時 `[02]` 不標注。
- 開啟「僅標注非預設值」時，`[01]`、`[05]`、`[10]` 一律標注；其他參數在預設值時會略過。

### ⬆️ 從 v1.1.x 升級
v1.2.0 把參數由 17 項整理為 15 項並重新編號，舊標籤在同一個編號下的意義可能已經不同。更新後請先選取照片，按「**清除 Fuji 標籤**」，再重新標注。

### 📄 授權條款
本專案採用 [MIT License](LICENSE) 授權釋出。
