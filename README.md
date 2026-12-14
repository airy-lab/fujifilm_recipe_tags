# Fujifilm Recipe Tags for darktable

[English](#english) | [繁體中文](#繁體中文)

---

<a name="english"></a>
## English

A Lua script for **darktable** (`v1.3.2`) that reads the recipe settings stored inside Fujifilm photos and does two things with them:

1. **🎨  Auto-apply film simulation styles** — match each RAF file's `[01]` Film Simulation and apply the corresponding darktable style, manually or automatically on import.
2. **🏷️  Tag recipe parameters** — turn the 15 recipe settings into clean, numbered tags, for example `Fuji | [01] Classic Chrome`, so you can search, filter and compare recipes inside darktable.

![Control Panel](images/panel_en.png)

### 🎨  Style Application

Select RAF files in the Lighttable and click **🎨  Apply Film Simulation Style**, or turn on **Auto-apply style on import (RAF only)** and new RAF files are styled as they are imported. Auto-apply and auto-tag on import are independent switches; either can be used on its own.

> **RAF only.** Styles are applied to `.RAF` files only. JPG/HEIF files already have the camera's film simulation baked in, so they are skipped for styling (they can still be tagged).

> **Apply the style first, then edit.** A style overwrites the settings of modules such as AgX, Primaries, Color Contrast and Color Balance RGB, and disables Filmic RGB / Sigmoid / Base Curve. Edits you made in those modules beforehand will be replaced, so apply the style before doing your other editing. If you want a completely clean start, turn on **Reset edit history before applying** — note that this erases the photo's current edits and cannot be undone.

**Supported film simulations (18 styles):**

- Provia, Velvia, Astia
- Classic Chrome (CC), Classic Negative (NC)
- Eterna, Eterna Bleach Bypass
- Pro Neg. Hi, Pro Neg. Std
- Reala ACE
- Acros, Acros Red Filter, Acros Yellow Filter, Acros Green Filter
- Monochrome, Monochrome Red Filter, Monochrome Yellow Filter, Monochrome Green Filter

**Not supported** — these photos are skipped when applying styles:

- Film simulations with no matching style: **Nostalgic Negative, Forte Chrome, B&W Sepia**
- Recipe parameters other than the film simulation itself are **not** reproduced by the style: `[02]` Color, `[03]` Color Chrome Effect, `[04]` Color Chrome FX Blue, `[05]` White Balance, `[06]` WB Shift, `[07]` Dynamic Range, `[08]` Highlight Tone (H-Tone), `[09]` Shadow Tone (S-Tone), `[10]` D Range Priority, `[11]` Sharpness, `[12]` High ISO NR, `[13]` Grain Roughness, `[14]` Grain Size and `[15]` Clarity. (They are still recorded as tags — see below.)

The styles come from [jssfr's dtsolve](https://jssfr.de/dtsolve/) Fujifilm style pack **v1.1** (CC0 1.0), renamed into the `Fujifilm Recipe Tags` group. The panel shows how many of the 18 styles are installed (for example `Styles: 18/18 installed ✔`); use **🔄  Re-check** after importing them.

![Style Application Result](images/style_result_en.png)

### 🏷️  Recipe Tagging

Tagging works on **`.RAF`**, **`.JPG` / `.JPEG`** and **`.HEIF` / `.HEIC` / `.HIF`** files.

- **15 recipe parameters in three groups**: *Color* (Film Simulation, Color, Color Chrome Effect, Color Chrome FX Blue, White Balance, WB Shift), *Tone* (Dynamic Range, Highlight Tone, Shadow Tone, D Range Priority) and *Detail* (Sharpness, High ISO NR, Grain Roughness, Grain Size, Clarity).
- **Numbered `[01]`–`[15]` tags** in color-grading order, so they stay neatly sorted in darktable's Tagging panel.
- **Short or full tag names** — one checkbox (short names by default). The panel always shows full names; short and full names never exist side by side.
- **Camera-menu style values**: `Red +40, Blue -60` becomes `R+2, B-3`, `Slightly Hard` becomes `+1`, dynamic range is always `DR100` / `DR200` / `DR400`, and a Kelvin white balance shows the actual temperature, e.g. `5600K`.
- **Black & white and Acros recognized**: monochrome and Acros looks (including Red / Yellow / Green filters and Sepia) are written as the Film Simulation in `[01]`, and `[02] Color` is left out.
- **Changed Only mode** (on by default): skips default values (such as `0`, `Off`, `R0 B0`, `DR100`), so tags show only what you actually adjusted. `[01]`, `[05]` and `[10]` are always written.
- **Tag exactly what you choose**: the panel checkboxes decide what gets tagged — manual tagging, the shortcut, and auto-tag on import alike. Group boxes toggle a whole section.
- **Always up to date**: re-tagging replaces outdated tags of the same number and removes ones that no longer apply.
- **Batch and automatic**: tag many photos at once, or turn on **Auto-tag on import** (off by default) to tag new Fujifilm photos after each import finishes.
- **One-click cleanup**: **🗑️  Clear** only touches Fujifilm photos — tags you created yourself are left alone. It identifies its tags by matching the text prefix `Fuji | [number] parameter name: ` (for example `Fuji | [01] Film Simulation: `), so do not create tags in the same format yourself, or they will be cleared too.
- **4 languages**: English, Traditional Chinese, Simplified Chinese and Japanese, with an `Auto` mode that follows darktable's language.

The parameters are grouped into Color, Tone and Detail, collapsed by default. Click the `›` on the right of a group row to expand it; the group row shows how many parameters are selected.

<p align="center">
  <img src="images/panel_expanded_en.png" alt="Control Panel (expanded)" height="400">
  <img src="images/tags_result_en.png" alt="Tagging Result" height="400">
</p>

### 📋  Requirements
- **darktable** 4.0 or newer (Lua API `7.0.0`+) for tagging. The film simulation styles rely on AgX and need **darktable 5.4 or newer**. Importing HEIF/HEIC requires a darktable build with `libheif`.
- **ExifTool**, installed **before** starting darktable and available in your `PATH` or a common install location (macOS Homebrew / system paths, Linux `/usr/bin` or `/usr/local/bin`, common Windows `exiftool.exe` folders). If ExifTool cannot be found, the script will not load.

### 🚀  Installation
1. Download `fujifilm_recipe_tags-v1.3.2.zip` from the [Releases](../../releases) page, unzip it, and place `fujifilm_recipe_tags.lua` into your darktable Lua `contrib` folder:
   - **Windows**: `%LOCALAPPDATA%\darktable\lua\contrib\`
   - **macOS**: `~/.config/darktable/lua/contrib/`
   - **Linux**: `~/.config/darktable/lua/contrib/`
2. Open (or create) the `luarc` file in your darktable config folder and add:
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. Import the 18 `.dtstyle` files from the unzipped `styles/` folder: in the Lighttable, expand the **styles** panel on the right, click **import**, and select all of them. They appear under the `Fujifilm Recipe Tags` group.
4. Restart **darktable**. The **Fujifilm Recipe Tags** module appears in the right-hand panel of the Lighttable view, with style application first and tagging below it.

### 🕹️  Usage
1. **Styles**: select RAF files and click **🎨  Apply Film Simulation Style** — do this before other editing. Or enable **Auto-apply style on import (RAF only)**.
2. **Tagging**: select photos, tick the parameters you want, and click **🏷️  Tag** (a shortcut can be bound: *Fujifilm Recipe Tags: Tag Selected*). Or enable **Auto-tag on import**.
3. Use **🗑️  Clear** to remove the tags. You can always tag them again afterwards.
4. Every action ends with a short summary, for example `Selected 15 | Fujifilm RAF 12 (Applied 12 | Unapplied 0)`.

### 🎛️  Supported Parameters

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

### ⬆️  Upgrading from v1.1.x
Version 1.2.0 reorganized the parameters from 17 to 15 and renumbered them, so old tags can have a different meaning under the same number. After updating, select your photos, click **🗑️  Clear**, then tag them again. Clearing also covers the old v1.1.x tags (including the removed [16] and [17]).

### 📄  License
This project is licensed under the [MIT License](LICENSE). The film simulation styles are from [jssfr's dtsolve](https://jssfr.de/dtsolve/) Fujifilm pack v1.1, released under CC0 1.0; see `styles/NOTICE.md` for the name mapping.

---

<a name="繁體中文"></a>
## 繁體中文

這是一個為 **darktable**（`v1.3.2`）開發的 Lua 擴充腳本，會讀取富士（Fujifilm）照片裡記錄的機身配方參數，並做兩件事：

1. **🎨  自動套用軟片模擬樣式** — 依每張 RAF 的 `[01]` 軟片模擬，自動套用對應的 darktable 樣式；可手動套用，也可匯入時自動套用。
2. **🏷️  標注配方參數** — 把 15 項配方設定轉成整齊、有編號的標籤，例如 `Fuji | [01] Classic Chrome`，讓你直接在 darktable 裡搜尋、篩選與比較配方。

![控制面板](images/panel_zh.png)

### 🎨  樣式套用

在燈箱選取 RAF 後按下「**🎨  套用軟片模擬樣式**」，或開啟「**匯入新照片時自動套用樣式（僅 RAF）**」，新匯入的 RAF 就會自動套用。匯入自動套用與匯入自動標注是兩個獨立開關，可以只開其中一個。

> **僅 RAF 適用。** 樣式只套用在 `.RAF` 檔案；JPG/HEIF 直出已經套過相機的軟片模擬，再套一次會二次加工，所以套用時會略過（但仍可標注）。

> **先套樣式，再做其他編輯。** 樣式會覆蓋 AgX、Primaries、Color Contrast、Color Balance RGB 等模組的設定，並關閉 Filmic RGB／Sigmoid／Base Curve。先前在這些模組做的編輯會被取代，所以建議先套樣式、再進行其他編輯。若想完全從零開始，可開啟「**套用前先清除編輯歷史**」——注意這會清除照片目前的編輯，且無法復原。

**支援的軟片模擬（共 18 個樣式）：**

- Provia、Velvia、Astia
- Classic Chrome（CC）、Classic Negative（NC）
- Eterna、Eterna Bleach Bypass
- Pro Neg. Hi、Pro Neg. Std
- Reala ACE
- Acros、Acros Red Filter、Acros Yellow Filter、Acros Green Filter
- Monochrome、Monochrome Red Filter、Monochrome Yellow Filter、Monochrome Green Filter

**不支援**——套用時會略過這些照片：

- 沒有對應樣式的軟片模擬：**Nostalgic Negative、Forte Chrome、B&W Sepia**
- 軟片模擬以外的配方參數**不會**被樣式重現：`[02]` 色彩、`[03]` 色彩效果、`[04]` 色彩效果藍色、`[05]` 白平衡模式、`[06]` 白平衡偏移、`[07]` 動態範圍、`[08]` 明亮部色調（H-Tone）、`[09]` 陰暗部色調（S-Tone）、`[10]` 動態範圍優先、`[11]` 銳利度、`[12]` 高ISO雜訊消除、`[13]` 顆粒效果（強度）、`[14]` 顆粒效果（尺寸）、`[15]` 清晰度。（這些參數仍會被記錄成標籤，見下節。）

樣式來自 [jssfr 的 dtsolve](https://jssfr.de/dtsolve/) 富士樣式包 **v1.1**（CC0 1.0），改名整理到 `Fujifilm Recipe Tags` 群組下。面板會顯示 18 個樣式的安裝狀態（例如「樣式：已安裝 18/18 ✔」）；匯入樣式後可用「**🔄  重新檢查**」更新。

![樣式套用成果](images/style_result_zh.png)

### 🏷️  配方標注

標注適用於 **`.RAF`**、**`.JPG` / `.JPEG`** 與 **`.HEIF` / `.HEIC` / `.HIF`** 檔案。

- **15 項機身參數，分成三組**：*色彩*（軟片模擬、色彩、色彩效果、色彩效果藍色、白平衡模式、白平衡偏移）、*色調*（動態範圍、明亮部色調、陰暗部色調、動態範圍優先）、*細節*（銳利度、高ISO雜訊消除、顆粒效果強度與尺寸、清晰度）。
- **`[01]`～`[15]` 編號標籤**：依調色順序排列，在 darktable 的「標記」面板裡自然整齊。
- **短名稱／完整名稱二選一**：一個勾選框決定（預設短名稱）。面板永遠顯示完整名稱，兩種寫法不會同時出現。
- **與機身選單一致的數值**：`Red +40, Blue -60` 顯示為 `R+2, B-3`、`Slightly Hard` 顯示為 `+1`；動態範圍不論自動或手動，一律表示為 `DR100` / `DR200` / `DR400`；白平衡設為 Kelvin 時直接顯示色溫，例如 `5600K`。
- **自動辨識黑白與 Acros**：黑白與 Acros 模式（含紅／黃／綠濾鏡與棕褐色）會寫進 `[01]` 軟片模擬，`[02]` 色彩則不再標注。
- **僅標注非預設值**（預設開啟）：略過單純的預設值（例如 `0`、`Off`、`R0 B0`、`DR100`），讓標籤只呈現你真正調整過的設定；`[01]`、`[05]`、`[10]` 一律標注。
- **勾選什麼就標注什麼**：手動標注、快捷鍵、匯入自動標注，全部依照面板上的勾選項目；群組母框可整組切換。
- **標籤隨時保持最新**：重新標注時，同編號的舊標籤會被取代，已不適用的也會一併移除。
- **批次與自動**：一次標注多張照片，或開啟「**匯入新照片時自動標注**」（預設關閉），整批匯入結束後自動標注。
- **一鍵清除**：「**🗑️  清除**」只處理富士照片，你自己建立的標籤不會被刪。判別方式是比對標籤文字開頭是否為 `Fuji | [編號] 參數名稱: `（例如 `Fuji | [01] 軟片模擬: `），所以請勿自行建立相同格式的標籤，否則會被清除。
- **四國語系**：繁體中文、简体中文、日本語、English，並可用 `Auto` 自動跟隨 darktable 介面語言。

參數分色彩／色調／細節三組，預設收起，點右側 `›` 展開，母框顯示已勾選數量。

<p align="center">
  <img src="images/panel_expanded_zh.png" alt="控制面板（展開）" height="400">
  <img src="images/tags_result_zh.png" alt="標籤成果" height="400">
</p>

### 📋  前置需求
- **darktable** 4.0 以上（Lua API `7.0.0`+）即可標注；軟片模擬樣式依賴 AgX，需 **darktable 5.4 以上**。若要匯入 HEIF/HEIC，需使用支援 `libheif` 的版本。
- **ExifTool**：請在啟動 darktable **之前**安裝好，並確保能在 `PATH` 或常見安裝路徑找到（macOS Homebrew／系統路徑、Linux `/usr/bin` 或 `/usr/local/bin`、Windows 常見的 `exiftool.exe` 資料夾）。找不到 ExifTool 時，腳本無法載入。

### 🚀  安裝步驟
1. 從 [Releases](../../releases) 頁面下載 `fujifilm_recipe_tags-v1.3.2.zip` 並解壓縮，將 `fujifilm_recipe_tags.lua` 放入 darktable 設定資料夾中的 `lua/contrib/` 目錄：
   - **Windows**：`%LOCALAPPDATA%\darktable\lua\contrib\`
   - **macOS**：`~/.config/darktable/lua/contrib/`
   - **Linux**：`~/.config/darktable/lua/contrib/`
2. 開啟（或新增）darktable 設定資料夾內的 `luarc` 純文字檔（無副檔名），加入以下這行並存檔：
   ```lua
   require "contrib/fujifilm_recipe_tags"
   ```
3. 匯入解壓縮後 `styles/` 資料夾中的 18 個 `.dtstyle` 樣式檔：在燈箱右側展開「**樣式（styles）**」面板，按「**匯入（import）**」後全選匯入，樣式會出現在 `Fujifilm Recipe Tags` 群組下。
4. 重新啟動 **darktable**，即可在「燈箱（Lighttable）」右側面板看到 **Fujifilm 參數標籤** 模組，樣式套用在上、標注在下。

### 🕹️  使用方式
1. **樣式**：選取 RAF，按「**🎨  套用軟片模擬樣式**」——請在其他編輯之前先套；或開啟「**匯入新照片時自動套用樣式（僅 RAF）**」。
2. **標注**：選取照片，勾選想標注的參數，按「**🏷️  標注**」（也可綁定快捷鍵：*Fujifilm 參數標籤：執行標注*）；或開啟「**匯入新照片時自動標注**」。
3. 用「**🗑️  清除**」移除標籤；之後隨時可以重新標注。
4. 每次操作後都會顯示簡短摘要，例如 `選取 15 張｜富士RAF 12 張（已套用 12 張｜未套用 0 張）`。

### 🎛️  支援的參數列表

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

### ⬆️  從 v1.1.x 升級
v1.2.0 把參數由 17 項整理為 15 項並重新編號，舊標籤在同一個編號下的意義可能已經不同。更新後請先選取照片，按「**🗑️  清除**」，再重新標注。清除範圍包含 v1.1.x 的舊標籤（含已移除的 [16]、[17]）。

### 📄  授權條款
本專案採用 [MIT License](LICENSE) 授權釋出。軟片模擬樣式來自 [jssfr 的 dtsolve](https://jssfr.de/dtsolve/) 富士樣式包 v1.1，以 CC0 1.0 釋出；名稱對照見 `styles/NOTICE.md`。
