--[[
  fujifilm_recipe_tags.lua
  Version: 1.3.2
  Author:  Airy-Lab (https://github.com/airy-lab)
  License: MIT

  Description:
  Reads Fujifilm (.RAF, .JPG/.JPEG, .HEIF/.HEIC/.HIF) MakerNotes via ExifTool
  and writes structured recipe tags ([01]-[15]) in darktable, and applies
  darktable styles matching the [01] Film Simulation to RAF files. Supports zh_TW, zh_CN,
  ja_JP, en_US with automatic UI language detection, optional auto-tag and
  auto-apply-style on import, and a Skip Default Values option.

  Tag order (v1.2.0):
    Color : [01] Film Simulation  [02] Color  [03] Color Chrome Effect  [04] Color Chrome FX Blue
            [05] White Balance    [06] WB Shift
    Tone  : [07] Dynamic Range    [08] Highlight Tone  [09] Shadow Tone  [10] D Range Priority
    Detail: [11] Sharpness  [12] High ISO NR  [13] Grain Roughness  [14] Grain Size  [15] Clarity

  Notes:
  - If the camera's Saturation field is a B&W / Acros value (0x300-0x303, 0x310, 0x500-0x503),
    it is written to [01] Film Simulation instead of [02] Color.
  - If White Balance is Kelvin (0xff0), [05] shows the color temperature (e.g. 5600K).
  - Auto / manual dynamic range are merged into [07] as DR100 / DR200 / DR400.
  - Panel always shows full names. A checkbox (default ON) chooses whether tags are written with
    short names (PARAMS[].pre) or full names (PARAMS[].ui). An empty short name writes "Fuji | [NN] value".
    Tags with the same [NN] are always replaced, so short and full names never coexist.

  Requirements:
- darktable (Lua API 7.0.0+)
- ExifTool installed and available in PATH or common installation paths
]]

--[[
  auto-apply matching film simulation styles to RAF files and tag
  Fujifilm recipe parameters.
  *requires ExifTool
]]

local dt = require "darktable"
local du = require "lib/dtutils"
local df = require "lib/dtutils.file"

du.check_min_api_version("7.0.0", "fujifilm_recipe_tags")
local MODULE_NAME = "fujifilm_recipe_tags"

local function normalize_locale(raw)
    if not raw or raw == "" then return nil end
    local s = raw:lower():gsub("%-", "_")
    if s == "c" or s == "posix" or s == "system" then return nil end
    if s:find("zh_tw") or s:find("zh_hk") or s:find("zh_mo") or s:find("zh_hant") or s:find("traditional") then return "zh_TW"
    elseif s:find("zh_cn") or s:find("zh_sg") or s:find("zh_hans") or s:find("simplified") or s:match("^zh") then return "zh_CN"
    elseif s:find("ja") or s:find("jp") then return "ja_JP"
    elseif s:find("en") then return "en_US" end
    return "en_US"
end

local function detect_dt_language()
    local ok, pref_lang = pcall(function()
        return dt.preferences.read("darktable", "ui_last/gui_language", "string")
    end)
    if ok and pref_lang and pref_lang ~= "" then
        local detected = normalize_locale(pref_lang)
        if detected then return detected end
    end

    local f = io.open(dt.configuration.config_dir .. "/darktablerc", "r")
    if f then
        for line in f:lines() do
            local lang = line:match("^ui_last/gui_language=(.+)$")
            if lang then
                f:close()
                local detected = normalize_locale(lang:gsub("%s+", ""))
                if detected then return detected end
                break
            end
        end
        if io.type(f) == "file" then f:close() end
    end

    local env_detected = normalize_locale(os.getenv("LC_ALL") or os.getenv("LC_MESSAGES") or os.getenv("LANG") or "")
    if env_detected then return env_detected end

    local tr = _("lighttable")
    if tr and tr ~= "lighttable" then
        if tr:find("燈箱") then return "zh_TW" end
        if tr:find("灯箱") or tr:find("看片台") then return "zh_CN" end
        if tr:find("ライトテーブル") then return "ja_JP" end
    end
    return "en_US"
end

local I18N = {
    zh_TW = {
        title = "Fujifilm 參數標籤", lang_lbl = "語言 / Language", lang_tip = "選擇介面與標籤語言（Auto 自動跟隨 darktable 語系）",
        auto_imp = "匯入新照片時自動標注", auto_tip = "勾選後，每次匯入富士照片（RAF / JPG / HEIF）都會自動寫入參數標籤",
        skip_def = "僅標注非預設值（變更項目）",
        skip_def_tip = "略過預設值（如色彩 0、彩色效果 Off、白平衡偏移 R0 B0、DR100、明暗部色調 0、銳利度 0、降噪 0、顆粒 Off、清晰度 0 或無讀值），只寫入有調整的參數",
        short_tag = "標籤使用短名稱",
        short_tag_tip = "勾選：以短名稱寫入標籤（如 Fuji | [08] H色調: +1）；取消：以完整名稱寫入（如 Fuji | [08] 明亮部色調: +1）。重新標注時，同編號的舊標籤會被取代，不會同時存在",
        all = "全選項目", none = "全部取消",
        grp_color = "色彩", grp_color_tip = "勾選或取消全部 [01]～[06] 色彩參數",
        grp_tone = "色調", grp_tone_tip = "勾選或取消全部 [07]～[10] 動態範圍與明暗部色調",
        grp_detail = "細節", grp_detail_tip = "勾選或取消全部 [11]～[15] 銳利度、降噪、顆粒與清晰度",
        tag_sec = "🏷️  標注",
        run = "\194\160🏷️  標注\194\160", run_tip = "針對目前在燈箱選取的所有照片執行參數標注",
        clr = "🗑️  清除", clr_tip = "移除選取照片上所有由本腳本建立的 Fuji 標籤",
        sc = "Fujifilm 參數標籤：執行標注", no_sel = "請先在燈箱選取至少一張富士照片（RAF / JPG / HEIF）",
        running = "正在寫入 %d 張照片的富士參數標籤...",
        clr_no = "請先在燈箱選取要清除標籤的照片",
        msg_tag = "選取 %d 張｜富士 %d 張（已標注 %d 張｜未標注 %d 張）",
        msg_clear = "選取 %d 張｜富士 %d 張（已清除 %d 張｜無標籤 %d 張）",
        msg_import = "自動匯入 %d 張｜富士 %d 張（已標注 %d 張｜未標注 %d 張）",
        style_sec = "🎨  樣式套用",
        style_status_ok = "樣式：%d/%d 已安裝 ✔",
        style_status_missing = "樣式：%d/%d 已安裝（缺少 %d 款，詳見下方提示）",
        style_status_err = "樣式：無法讀取（請回報終端機錯誤訊息）",
        style_recheck = "🔄  重新檢查",
        style_recheck_tip = "重新掃描是否已安裝「Fujifilm Recipe Tags」樣式群組",
        style_reset_cb = "套用前先清除編輯歷史",
        style_reset_tip = "開啟：套用樣式前先清除照片目前所有編輯（曝光、裁切、白平衡等），且無法復原，再套用樣式。關閉（預設）：樣式會疊加在現有編輯之後，並覆蓋 AgX、Primaries、Color Contrast、Color Balance RGB 等模組的設定，同時關閉 Filmic RGB／Sigmoid／Base Curve",
        style_import_cb = "匯入新照片時自動套用樣式（僅 RAF）",
        style_import_tip = "勾選後，匯入富士照片時會依 [01] 軟片模擬自動套用對應樣式；行為與覆蓋範圍同「套用前先清除編輯歷史」的說明。新匯入的照片通常沒有編輯，清除歷史的影響較小。僅套用 RAF，JPG/HEIF 略過",
        style_apply_btn = "🎨  套用軟片模擬樣式",
        style_apply_tip = "依選取照片的 [01] 軟片模擬，套用「Fujifilm Recipe Tags」樣式；會覆蓋 AgX、Primaries、Color Contrast、Color Balance RGB 等模組設定，並關閉 Filmic RGB／Sigmoid／Base Curve。沒有對應樣式（如 Nostalgic Negative、Forte Chrome、B&W Sepia）的照片會略過。僅套用 RAF，JPG/HEIF 略過",
        msg_style = "選取 %d 張｜富士RAF %d 張（已套用 %d 張｜未套用 %d 張）",
        msg_style_import = "自動匯入 %d 張｜富士RAF %d 張（已套用 %d 張｜未套用 %d 張）",
    },
    zh_CN = {
        title = "Fujifilm 参数标签", lang_lbl = "语言 / Language", lang_tip = "选择界面与标签语言（Auto 自动跟随 darktable 语系）",
        auto_imp = "导入新照片时自动标注", auto_tip = "勾选后，每次导入富士照片（RAF / JPG / HEIF）都会自动写入参数标签",
        skip_def = "仅标注非默认值（变更项目）",
        skip_def_tip = "跳过默认值（如色彩 0、彩色效果 Off、白平衡偏移 R0 B0、DR100、明暗部色调 0、锐度 0、降噪 0、颗粒 Off、清晰度 0 或无读值），只写入有调整的参数",
        short_tag = "标签使用短名称",
        short_tag_tip = "勾选：以短名称写入标签（如 Fuji | [08] 高光: +1）；取消：以完整名称写入（如 Fuji | [08] 高光色调: +1）。重新标注时，同编号的旧标签会被替换，不会同时存在",
        all = "全选项目", none = "全部取消",
        grp_color = "色彩", grp_color_tip = "勾选或取消全部 [01]～[06] 色彩参数",
        grp_tone = "色调", grp_tone_tip = "勾选或取消全部 [07]～[10] 动态范围与明暗部色调",
        grp_detail = "细节", grp_detail_tip = "勾选或取消全部 [11]～[15] 锐度、降噪、颗粒与清晰度",
        tag_sec = "🏷️  标注",
        run = "\194\160🏷️  标注\194\160", run_tip = "针对当前在灯箱中选中的所有照片执行参数标注",
        clr = "🗑️  清除", clr_tip = "移除选中照片上所有由本脚本创建的 Fuji 标签",
        sc = "Fujifilm 参数标签：执行标注", no_sel = "请先在灯箱中选中至少一张富士照片（RAF / JPG / HEIF）",
        running = "正在写入 %d 张照片的富士参数标签...",
        clr_no = "请先在灯箱中选中要清除标签的照片",
        msg_tag = "选中 %d 张｜富士 %d 张（已标注 %d 张｜未标注 %d 张）",
        msg_clear = "选中 %d 张｜富士 %d 张（已清除 %d 张｜无标签 %d 张）",
        msg_import = "自动导入 %d 张｜富士 %d 张（已标注 %d 张｜未标注 %d 张）",
        style_sec = "🎨  样式套用",
        style_status_ok = "样式：%d/%d 已安装 ✔",
        style_status_missing = "样式：%d/%d 已安装（缺少 %d 款，详见下方提示）",
        style_status_err = "样式：无法读取（请回报终端机错误信息）",
        style_recheck = "🔄  重新检测",
        style_recheck_tip = "重新扫描是否已安装「Fujifilm Recipe Tags」样式群组",
        style_reset_cb = "套用前先清除编辑历史",
        style_reset_tip = "开启：套用样式前先清除照片目前所有编辑（曝光、裁剪、白平衡等），且无法还原，再套用样式。关闭（默认）：样式会叠加在现有编辑之后，并覆盖 AgX、Primaries、Color Contrast、Color Balance RGB 等模块的设置，同时关闭 Filmic RGB／Sigmoid／Base Curve",
        style_import_cb = "导入新照片时自动套用样式（仅 RAF）",
        style_import_tip = "勾选后，导入富士照片时会依 [01] 胶片模拟自动套用对应样式；行为与覆盖范围同「套用前先清除编辑历史」的说明。新导入的照片通常没有编辑，清除历史的影响较小。仅套用 RAF，JPG/HEIF 跳过",
        style_apply_btn = "🎨  套用胶片模拟样式",
        style_apply_tip = "依选中照片的 [01] 胶片模拟，套用「Fujifilm Recipe Tags」样式；会覆盖 AgX、Primaries、Color Contrast、Color Balance RGB 等模块设置，并关闭 Filmic RGB／Sigmoid／Base Curve。没有对应样式（如 Nostalgic Negative、Forte Chrome、B&W Sepia）的照片会跳过。仅套用 RAF，JPG/HEIF 跳过",
        msg_style = "选中 %d 张｜富士RAF %d 张（已套用 %d 张｜未套用 %d 张）",
        msg_style_import = "自动导入 %d 张｜富士RAF %d 张（已套用 %d 张｜未套用 %d 张）",
    },
    ja_JP = {
        title = "Fujifilm レシピタグ", lang_lbl = "言語 / Language", lang_tip = "UIとタグの言語を選択（Auto は darktable に追従）",
        auto_imp = "インポート時に自動タグ付け", auto_tip = "富士フイルム画像（RAF / JPG / HEIF）読み込み時に自動でパラメータタグを付与します",
        skip_def = "デフォルト値以外のみ付与（変更項目）",
        skip_def_tip = "カラー0、カラークローム Off、WBシフト R0 B0、DR100、ハイライト/シャドウ 0、シャープネス0、NR 0、グレイン Off、明瞭度0、または値なしをスキップし、変更された項目のみ書き込みます",
        short_tag = "タグに短い名称を使用",
        short_tag_tip = "オン：短い名称で書き込み（例 Fuji | [08] Hトーン: +1）／オフ：正式名称で書き込み（例 Fuji | [08] ハイライトトーン: +1）。再タグ付け時は同番号の旧タグが置き換えられ、両方が併存することはありません",
        all = "すべて選択", none = "\194\160すべて解除\194\160",
        grp_color = "カラー", grp_color_tip = "[01]～[06] カラー項目を一括切替",
        grp_tone = "トーン", grp_tone_tip = "[07]～[10] ダイナミックレンジ・ハイライト・シャドウ・Dレンジ優先を一括切替",
        grp_detail = "ディテール", grp_detail_tip = "[11]～[15] シャープネス・NR・グレイン・明瞭度を一括切替",
        tag_sec = "🏷️  タグ付け",
        run = "🏷️  タグ付け", run_tip = "選択中のすべての写真にパラメータタグを書き込みます",
        clr = "\227\128\128🗑️  削除\227\128\128", clr_tip = "選択中の写真から Fuji タグをすべて削除します",
        sc = "Fujifilm レシピタグ：タグを付与", no_sel = "富士フイルムの写真（RAF / JPG / HEIF）を1枚以上選択してください",
        running = "%d 枚の写真に富士フイルム設定タグを書き込み中...",
        clr_no = "タグを削除する写真をライトテーブルで選択してください",
        msg_tag = "選択 %d 枚｜富士フイルム %d 枚（タグ付け %d 枚｜未タグ付け %d 枚）",
        msg_clear = "選択 %d 枚｜富士フイルム %d 枚（クリア %d 枚｜タグなし %d 枚）",
        msg_import = "自動インポート %d 枚｜富士フイルム %d 枚（タグ付け %d 枚｜未タグ付け %d 枚）",
        style_sec = "🎨  スタイル適用",
        style_status_ok = "スタイル：%d/%d インストール済み ✔",
        style_status_missing = "スタイル：%d/%d インストール済み（%d 件不足、下記参照）",
        style_status_err = "スタイル：読み取り失敗（ターミナルのエラーをご報告ください）",
        style_recheck = "🔄  再検出",
        style_recheck_tip = "「Fujifilm Recipe Tags」スタイルグループがインストールされているか再スキャンします",
        style_reset_cb = "適用前に編集履歴をクリア",
        style_reset_tip = "オン：スタイル適用前に現在の編集（露出・切り抜き・ホワイトバランスなど）をすべて消去します（元に戻せません）。オフ（既定）：スタイルは既存の編集の後に追加され、AgX・Primaries・Color Contrast・Color Balance RGB 等のモジュール設定を上書きし、Filmic RGB／Sigmoid／Base Curve を無効化します",
        style_import_cb = "インポート時に自動でスタイルを適用（RAF のみ）",
        style_import_tip = "オンにすると、富士フイルム画像のインポート時に [01] フィルムシミュレーションに応じたスタイルを自動適用します。上書き範囲は「適用前に編集履歴をクリア」と同じです。新規インポート画像は通常未編集のため影響は小さくなります。RAF のみに適用し、JPG/HEIF はスキップします",
        style_apply_btn = "🎨  フィルムシミュレーションのスタイルを適用",
        style_apply_tip = "選択写真の [01] フィルムシミュレーションに応じて「Fujifilm Recipe Tags」スタイルを適用します。AgX・Primaries・Color Contrast・Color Balance RGB 等を上書きし、Filmic RGB／Sigmoid／Base Curve を無効化します。対応スタイルのない設定（Nostalgic Negative、Forte Chrome、B&W Sepia 等）はスキップされます。RAF のみに適用し、JPG/HEIF はスキップします",
        msg_style = "選択 %d 枚｜富士フイルムRAF %d 枚（適用 %d 枚｜未適用 %d 枚）",
        msg_style_import = "自動インポート %d 枚｜富士フイルムRAF %d 枚（適用 %d 枚｜未適用 %d 枚）",
    },
    en_US = {
        title = "Fujifilm Recipe Tags", lang_lbl = "Language", lang_tip = "Select UI & tag language (Auto follows darktable UI)",
        auto_imp = "Auto-tag on import", auto_tip = "Automatically tag Fujifilm images (RAF / JPG / HEIF) on import",
        skip_def = "Skip Default Values (Changed Only)",
        skip_def_tip = "Skip defaults (Color 0, Chrome Off, WB Shift R0 B0, DR100, Highlight/Shadow 0, Sharpness 0, NR 0, Grain Off, Clarity 0, or no value) and tag only changed settings",
        short_tag = "Use short names in tags",
        short_tag_tip = "On: write short names (e.g. Fuji | [08] H Tone: +1). Off: write full names (e.g. Fuji | [08] Highlight Tone: +1). Re-tagging replaces the old tag with the same number, so both never coexist",
        all = "\194\160\194\160\194\160\194\160Select All\194\160\194\160\194\160\194\160", none = "Select None",  -- NBSP-padded (plain spaces get trimmed) so both buttons are the same width
        grp_color = "Color", grp_color_tip = "Toggle all [01]-[06] Color parameters",
        grp_tone = "Tone", grp_tone_tip = "Toggle all [07]-[10] Dynamic Range, Highlight, Shadow & D Range Priority",
        grp_detail = "Detail", grp_detail_tip = "Toggle all [11]-[15] Sharpness, NR, Grain & Clarity",
        tag_sec = "🏷️  Tagging",
        run = "\194\160\194\160🏷️  Tag\194\160\194\160", run_tip = "Apply recipe tags to currently selected images",
        clr = "🗑️  Clear", clr_tip = "Remove all Fuji recipe tags from selected images",
        sc = "Fujifilm Recipe Tags: Tag Selected", no_sel = "Please select at least one Fujifilm image (RAF / JPG / HEIF)",
        running = "Tagging %d Fujifilm image(s)...",
        clr_no = "Please select images to clear tags from",
        msg_tag = "Selected %d | Fujifilm %d (Tagged %d | Untagged %d)",
        msg_clear = "Selected %d | Fujifilm %d (Cleared %d | No tags %d)",
        msg_import = "Imported %d | Fujifilm %d (Tagged %d | Untagged %d)",
        style_sec = "🎨  Apply Styles",
        style_status_ok = "Styles: %d/%d installed ✔",
        style_status_missing = "Styles: %d/%d installed (%d missing, see tooltip)",
        style_status_err = "Styles: could not be read (please report the terminal error)",
        style_recheck = "🔄  Re-check",
        style_recheck_tip = "Rescan whether the \"Fujifilm Recipe Tags\" style group is installed",
        style_reset_cb = "Reset edit history before applying",
        style_reset_tip = "On: erases ALL current edits (exposure, crop, white balance, etc.) before applying the style, and this cannot be undone. Off (default): the style is layered on top of existing edits and overwrites the AgX, Primaries, Color Contrast and Color Balance RGB modules, and disables Filmic RGB / Sigmoid / Base Curve",
        style_import_cb = "Auto-apply style on import (RAF only)",
        style_import_tip = "When on, Fujifilm photos are matched to a style by [01] Film Simulation and the style is applied automatically on import. Overwrite behavior is the same as \"Reset edit history before applying\". Freshly imported photos are usually unedited, so resetting has little effect. RAF only; JPG/HEIF are skipped",
        style_apply_btn = "🎨  Apply Film Simulation Style",
        style_apply_tip = "Applies the matching \"Fujifilm Recipe Tags\" style based on each selected photo's [01] Film Simulation. Overwrites the AgX, Primaries, Color Contrast and Color Balance RGB modules, and disables Filmic RGB / Sigmoid / Base Curve. Photos with no matching style (Nostalgic Negative, Forte Chrome, B&W Sepia, etc.) are skipped. RAF only; JPG/HEIF are skipped",
        msg_style = "Selected %d | Fujifilm RAF %d (Applied %d | Unapplied %d)",
        msg_style_import = "Imported %d | Fujifilm RAF %d (Applied %d | Unapplied %d)",
    }
}

local GROUPS = {
    { id = "color",  i18n_lbl = "grp_color",  i18n_tip = "grp_color_tip" },
    { id = "tone",   i18n_lbl = "grp_tone",   i18n_tip = "grp_tone_tip" },
    { id = "detail", i18n_lbl = "grp_detail", i18n_tip = "grp_detail_tip" },
}

local PARAMS = {
    -- Color
    { id = "film_mode",    num = "01", grp = "color",  def = true, ui = { zh_TW = "[01] 軟片模擬",             zh_CN = "[01] 胶片模拟",             ja_JP = "[01] フィルムシミュレーション",       en_US = "[01] Film Simulation" },      pre = { zh_TW = "",           zh_CN = "",           ja_JP = "",                 en_US = "" } },
    { id = "saturation",   num = "02", grp = "color",  def = true, ui = { zh_TW = "[02] 色彩",                 zh_CN = "[02] 色彩",                 ja_JP = "[02] カラー",                         en_US = "[02] Color" },                pre = { zh_TW = "色彩",       zh_CN = "色彩",       ja_JP = "カラー",           en_US = "Color" } },
    { id = "color_chrome", num = "03", grp = "color",  def = true, ui = { zh_TW = "[03] 色彩效果",             zh_CN = "[03] 彩色效果",             ja_JP = "[03] カラークローム・エフェクト",     en_US = "[03] Color Chrome Effect" },  pre = { zh_TW = "色彩效果",   zh_CN = "彩色效果",   ja_JP = "カラークローム",   en_US = "Chrome" } },
    { id = "chrome_blue",  num = "04", grp = "color",  def = true, ui = { zh_TW = "[04] 色彩效果藍色",         zh_CN = "[04] 彩色FX蓝色",           ja_JP = "[04] カラークローム ブルー",          en_US = "[04] Color Chrome FX Blue" }, pre = { zh_TW = "色彩效果藍", zh_CN = "彩色FX蓝",   ja_JP = "クロームブルー",   en_US = "Chrome Blue" } },
    { id = "wb_mode",      num = "05", grp = "color",  def = true, ui = { zh_TW = "[05] 白平衡模式",           zh_CN = "[05] 白平衡模式",           ja_JP = "[05] ホワイトバランス",               en_US = "[05] White Balance" },        pre = { zh_TW = "白平衡",     zh_CN = "白平衡",     ja_JP = "WB",               en_US = "WB" } },
    { id = "wb_shift",     num = "06", grp = "color",  def = true, ui = { zh_TW = "[06] 白平衡偏移",           zh_CN = "[06] 白平衡偏移",           ja_JP = "[06] WBシフト",                       en_US = "[06] WB Shift" },             pre = { zh_TW = "WB偏移",     zh_CN = "WB偏移",     ja_JP = "WBシフト",         en_US = "WB Shift" } },
    -- Tone
    { id = "dyn_range",    num = "07", grp = "tone",   def = true, ui = { zh_TW = "[07] 動態範圍",             zh_CN = "[07] 动态范围",             ja_JP = "[07] ダイナミックレンジ",             en_US = "[07] Dynamic Range" },        pre = { zh_TW = "",           zh_CN = "",           ja_JP = "",                 en_US = "" } },
    { id = "highlight",    num = "08", grp = "tone",   def = true, ui = { zh_TW = "[08] 明亮部色調",           zh_CN = "[08] 高光色调",             ja_JP = "[08] ハイライトトーン",               en_US = "[08] Highlight Tone" },       pre = { zh_TW = "H色調",      zh_CN = "高光",       ja_JP = "Hトーン",          en_US = "H Tone" } },
    { id = "shadow",       num = "09", grp = "tone",   def = true, ui = { zh_TW = "[09] 陰暗部色調",           zh_CN = "[09] 阴影色调",             ja_JP = "[09] シャドウトーン",                 en_US = "[09] Shadow Tone" },          pre = { zh_TW = "S色調",      zh_CN = "阴影",       ja_JP = "Sトーン",          en_US = "S Tone" } },
    { id = "dr_priority",  num = "10", grp = "tone",   def = true, ui = { zh_TW = "[10] 動態範圍優先",         zh_CN = "[10] 动态范围优先",         ja_JP = "[10] Dレンジ優先",                    en_US = "[10] D Range Priority" },     pre = { zh_TW = "DR優先",     zh_CN = "DR优先",     ja_JP = "DR-P",             en_US = "DR-P" } },
    -- Detail
    { id = "sharpness",    num = "11", grp = "detail", def = true, ui = { zh_TW = "[11] 銳利度",               zh_CN = "[11] 锐度",                 ja_JP = "[11] シャープネス",                   en_US = "[11] Sharpness" },            pre = { zh_TW = "銳利度",     zh_CN = "锐度",       ja_JP = "シャープネス",     en_US = "Sharpness" } },
    { id = "noise_red",    num = "12", grp = "detail", def = true, ui = { zh_TW = "[12] 高ISO雜訊消除",        zh_CN = "[12] 高ISO降噪",            ja_JP = "[12] 高感度ノイズ低減",               en_US = "[12] High ISO NR" },          pre = { zh_TW = "NR",         zh_CN = "NR",         ja_JP = "NR",               en_US = "NR" } },
    { id = "grain_rough",  num = "13", grp = "detail", def = true, ui = { zh_TW = "[13] 顆粒效果（強度）",     zh_CN = "[13] 颗粒效果（强度）",     ja_JP = "[13] グレイン・エフェクト（強弱）",   en_US = "[13] Grain Roughness" },      pre = { zh_TW = "顆粒強度",   zh_CN = "颗粒强度",   ja_JP = "グレイン強弱",     en_US = "Grain" } },
    { id = "grain_size",   num = "14", grp = "detail", def = true, ui = { zh_TW = "[14] 顆粒效果（尺寸）",     zh_CN = "[14] 颗粒效果（大小）",     ja_JP = "[14] グレイン・エフェクト（サイズ）", en_US = "[14] Grain Size" },           pre = { zh_TW = "顆粒尺寸",   zh_CN = "颗粒大小",   ja_JP = "グレインサイズ",   en_US = "Grain Size" } },
    { id = "clarity",      num = "15", grp = "detail", def = true, ui = { zh_TW = "[15] 清晰度",               zh_CN = "[15] 清晰度",               ja_JP = "[15] 明瞭度",                         en_US = "[15] Clarity" },              pre = { zh_TW = "清晰度",     zh_CN = "清晰度",     ja_JP = "明瞭度",           en_US = "Clarity" } },
}

-- Parameters whose "default" value is skipped when "Skip Default Values" is on.
-- Not listed (always written when a value exists): film_mode [01], wb_mode [05], dr_priority [10].
local SKIP_DEFAULT_TARGETS = {
    saturation   = true,  -- [02] 0 (normal)
    color_chrome = true,  -- [03] Off
    chrome_blue  = true,  -- [04] Off
    wb_shift     = true,  -- [06] R0 B0
    dyn_range    = true,  -- [07] DR100
    highlight    = true,  -- [08] 0
    shadow       = true,  -- [09] 0
    sharpness    = true,  -- [11] 0 (normal)
    noise_red    = true,  -- [12] 0 (normal)
    grain_rough  = true,  -- [13] Off
    grain_size   = true,  -- [14] Off
    clarity      = true,  -- [15] 0
}

-- Saturation (0x1003) values that really mean a monochrome film simulation
local MONO_NAMES = {
    [0x300] = "None (B&W)",
    [0x301] = "B&W Red Filter",
    [0x302] = "B&W Yellow Filter",
    [0x303] = "B&W Green Filter",
    [0x310] = "B&W Sepia",
    [0x500] = "Acros",
    [0x501] = "Acros Red Filter",
    [0x502] = "Acros Yellow Filter",
    [0x503] = "Acros Green Filter",
}

local group_items = {}
for _, g in ipairs(GROUPS) do
    group_items[g.id] = {}
end
for _, p in ipairs(PARAMS) do
    table.insert(group_items[p.grp], p)
end
for _, items in pairs(group_items) do
    for idx, p in ipairs(items) do
        p.is_last_in_group = (idx == #items)
    end
end

-- Tag prefix: short name (p.pre) when use_short is true, otherwise the full panel name without "[NN] ".
-- An empty short name means the tag is written as "Fuji | [NN] value" (no "name:" part).
local function get_tag_prefix(p, lang, use_short)
    if use_short and p.pre then
        local sname = p.pre[lang] or p.pre.en_US
        if sname ~= nil then return sname end
    end
    local ui = p.ui[lang] or p.ui.en_US
    return (ui:gsub("^%[%d+%]%s*", ""))
end

local function format_tree_label(p, lang)
    local base = p.ui[lang] or p.ui.en_US
    local branch = p.is_last_in_group and " └ " or " ├ "
    return branch .. base
end

local function read_bool_pref(key, default_val)
    local val = dt.preferences.read(MODULE_NAME, key, "bool")
    if val == nil then
        dt.preferences.write(MODULE_NAME, key, "bool", default_val)
        return default_val
    end
    return val
end

local function get_manual_pref_bool(id, default_val)
    return read_bool_pref("param_" .. id, default_val)
end

local function set_manual_pref_bool(id, val)
    dt.preferences.write(MODULE_NAME, "param_" .. id, "bool", val)
end

local function get_lang_mode()
    local val = dt.preferences.read(MODULE_NAME, "lang_mode_v3", "integer")
    if val == nil or val < 1 or val > 5 then
        dt.preferences.write(MODULE_NAME, "lang_mode_v3", "integer", 1)
        return 1
    end
    return val
end

local function get_active_lang()
    local langs = { nil, "zh_TW", "zh_CN", "ja_JP", "en_US" }
    return langs[get_lang_mode()] or detect_dt_language()
end

local function find_exiftool_bin()
    local bin = df.check_if_bin_exists("exiftool")
    if bin then return bin end

    local candidates = {
        "/opt/homebrew/bin/exiftool",
        "/usr/local/bin/exiftool",
        "/usr/bin/exiftool",
        "C:\\exiftool\\exiftool.exe",
        "C:\\exiftool\\exiftool(-k).exe",
        "C:\\Program Files\\ExifTool\\exiftool.exe",
        "C:\\Program Files\\ExifTool\\exiftool(-k).exe",
        "C:\\Program Files (x86)\\ExifTool\\exiftool.exe",
        "C:\\Windows\\exiftool.exe",
    }

    local user_profile = os.getenv("USERPROFILE")
    if user_profile and user_profile ~= "" then
        table.insert(candidates, user_profile .. "\\exiftool\\exiftool.exe")
        table.insert(candidates, user_profile .. "\\exiftool\\exiftool(-k).exe")
        table.insert(candidates, user_profile .. "\\AppData\\Local\\Programs\\ExifTool\\exiftool.exe")
    end

    local local_app_data = os.getenv("LOCALAPPDATA")
    if local_app_data and local_app_data ~= "" then
        table.insert(candidates, local_app_data .. "\\Programs\\ExifTool\\exiftool.exe")
        table.insert(candidates, local_app_data .. "\\Microsoft\\WinGet\\Links\\exiftool.exe")
    end

    local prog_files = os.getenv("ProgramFiles")
    if prog_files and prog_files ~= "" then
        table.insert(candidates, prog_files .. "\\ExifTool\\exiftool.exe")
        table.insert(candidates, prog_files .. "\\ExifTool\\exiftool(-k).exe")
    end

    for _, p in ipairs(candidates) do
        if df.check_if_file_exists(p) then return p end
    end
    return nil
end

local function decode_json(str)
    if not str or str == "" then return nil end
    local pos = 1
    local len = #str

    local function skip_ws()
        while pos <= len and str:sub(pos, pos):match("[%s]") do
            pos = pos + 1
        end
    end

    local parse_value

    local function parse_string()
        pos = pos + 1
        local out = {}
        while pos <= len do
            local c = str:sub(pos, pos)
            if c == '"' then
                pos = pos + 1
                return table.concat(out)
            elseif c == "\\" then
                pos = pos + 1
                local esc = str:sub(pos, pos)
                if esc == '"' or esc == "\\" or esc == "/" then
                    table.insert(out, esc)
                elseif esc == "b" then table.insert(out, "\b")
                elseif esc == "f" then table.insert(out, "\f")
                elseif esc == "n" then table.insert(out, "\n")
                elseif esc == "r" then table.insert(out, "\r")
                elseif esc == "t" then table.insert(out, "\t")
                elseif esc == "u" then
                    local hex = str:sub(pos + 1, pos + 4)
                    local code = tonumber(hex, 16)
                    if code then
                        if code < 0x80 then
                            table.insert(out, string.char(code))
                        elseif code < 0x800 then
                            table.insert(out, string.char(0xC0 + math.floor(code / 64), 0x80 + (code % 64)))
                        else
                            table.insert(out, string.char(
                                0xE0 + math.floor(code / 4096),
                                0x80 + (math.floor(code / 64) % 64),
                                0x80 + (code % 64)
                            ))
                        end
                        pos = pos + 4
                    end
                end
                pos = pos + 1
            else
                table.insert(out, c)
                pos = pos + 1
            end
        end
        return nil
    end

    local function parse_array()
        pos = pos + 1
        local arr = {}
        skip_ws()
        if str:sub(pos, pos) == "]" then
            pos = pos + 1
            return arr
        end
        while pos <= len do
            table.insert(arr, parse_value())
            skip_ws()
            local sep = str:sub(pos, pos)
            if sep == "]" then
                pos = pos + 1
                return arr
            elseif sep ~= "," then
                return nil
            end
            pos = pos + 1
        end
        return nil
    end

    local function parse_object()
        pos = pos + 1
        local obj = {}
        skip_ws()
        if str:sub(pos, pos) == "}" then
            pos = pos + 1
            return obj
        end
        while pos <= len do
            skip_ws()
            if str:sub(pos, pos) ~= '"' then return nil end
            local key = parse_string()
            if not key then return nil end
            skip_ws()
            if str:sub(pos, pos) ~= ":" then return nil end
            pos = pos + 1
            local val = parse_value()
            if key ~= nil and val ~= nil then
                obj[key] = val
            end
            skip_ws()
            local sep = str:sub(pos, pos)
            if sep == "}" then
                pos = pos + 1
                return obj
            elseif sep ~= "," then
                return nil
            end
            pos = pos + 1
        end
        return nil
    end

    local function parse_number()
        local s, e = str:find("^[%-+]?%d+%.?%d*[eE]?[%-+]?%d*", pos)
        if not s then return nil end
        local num_str = str:sub(s, e)
        pos = e + 1
        return tonumber(num_str) or num_str
    end

    parse_value = function()
        skip_ws()
        local c = str:sub(pos, pos)
        if c == '"' then return parse_string()
        elseif c == "[" then return parse_array()
        elseif c == "{" then return parse_object()
        elseif str:sub(pos, pos + 3) == "true" then pos = pos + 4; return true
        elseif str:sub(pos, pos + 4) == "false" then pos = pos + 5; return false
        elseif str:sub(pos, pos + 3) == "null" then pos = pos + 4; return nil
        else return parse_number() end
    end

    local ok, res = pcall(parse_value)
    if ok then return res end
    return nil
end

local function normalize_exif_record(raw_rec)
    local out = {}
    if type(raw_rec) ~= "table" then return out end
    for k, v in pairs(raw_rec) do
        if type(v) == "table" then
            v = table.concat(v, ", ")
        end
        if v ~= nil and v ~= false then
            out[tostring(k)] = tostring(v)
        end
    end
    return out
end

-- Only these tags are requested from ExifTool (instead of dumping every tag of every file)
local EXIF_TAG_ARGS = table.concat({
    "-FilmMode", "-Saturation", "-ColorChromeEffect", "-ColorChromeFXBlue",
    "-WhiteBalance", "-ColorTemperature", "-WhiteBalanceFineTune",
    "-DynamicRangeSetting", "-AutoDynamicRange", "-DevelopmentDynamicRange",
    "-HighlightTone", "-ShadowTone",
    "-DRangePriority", "-DRangePriorityAuto", "-DRangePriorityFixed",
    "-Sharpness", "-NoiseReduction", "-GrainEffectRoughness", "-GrainEffectSize", "-Clarity",
}, " ")

local function exiftool_batch(img_filenames)
    local cmd_bin = find_exiftool_bin()
    assert(cmd_bin, "[fujifilm_recipe_tags] exiftool not found")
    if #img_filenames == 0 then return {} end

    local results_by_path = {}
    local chunk_size = 50
    local is_exe = cmd_bin:lower():find("%.exe") ~= nil

    for start_idx = 1, #img_filenames, chunk_size do
        local end_idx = math.min(start_idx + chunk_size - 1, #img_filenames)
        local quoted_files = {}
        for i = start_idx, end_idx do
            table.insert(quoted_files, '"' .. tostring(img_filenames[i]):gsub('"', '\\"') .. '"')
        end

        local bin_cmd = is_exe and ('"' .. cmd_bin .. '"') or ('"' .. cmd_bin:gsub('"', '\\"') .. '"')
        local cmd = bin_cmd .. " -j -s " .. EXIF_TAG_ARGS .. " " .. table.concat(quoted_files, " ")
        local handle = io.popen(cmd)
        local json_text = ""
        if handle then
            json_text = handle:read("*a") or ""
            handle:close()
        end

        local parsed = decode_json(json_text)
        if type(parsed) == "table" then
            for _, rec in ipairs(parsed) do
                if type(rec) == "table" and rec["SourceFile"] then
                    results_by_path[tostring(rec["SourceFile"])] = normalize_exif_record(rec)
                end
            end
        end
    end

    return results_by_path
end

local function trim(s)
    return (tostring(s):gsub("^%s*(.-)%s*$", "%1"))
end

local function clean_num(val)
    if not val then return nil end
    return tostring(val):match("^%s*([%+%-]?%d+%.?%d*)") or val
end

local function clean_sharpness(val)
    if not val then return nil end
    local s = trim(val)
    local map = {
        ["Softest"] = "-4", ["Very Soft"] = "-3", ["Soft"] = "-2", ["Slightly Soft"] = "-1",
        ["Normal"] = "0",
        ["Slightly Hard"] = "+1", ["Hard"] = "+2", ["Very Hard"] = "+3", ["Hardest"] = "+4"
    }
    return map[s] or clean_num(s)
end

local function format_wb_shift(val)
    if not val then return nil end
    local r, b = tostring(val):match("Red%s*([%+%-]?%d+)%s*,%s*Blue%s*([%+%-]?%d+)")
    if r and b then
        local rn = math.floor((tonumber(r) / 20) + 0.5)
        local bn = math.floor((tonumber(b) / 20) + 0.5)
        return ((rn > 0) and ("R+" .. rn) or ("R" .. rn)) .. ", " .. ((bn > 0) and ("B+" .. bn) or ("B" .. bn))
    end
    return val
end

local function clean_film(raw)
    if not raw then return nil end
    local patterns = {
        "Provia", "Velvia", "Astia", "Classic Chrome",
        "Classic Negative", "Classic Neg%.",
        "Nostalgic Negative", "Nostalgic Neg%.",
        "Eterna Bleach Bypass", "Bleach Bypass", "Eterna",
        "Pro Neg%. Hi", "Pro Neg%. Std", "Reala Ace", "Reala ACE",
        "Forte Chrome"
    }
    for _, pat in ipairs(patterns) do
        local m = string.match(raw, pat)
        if m then return m end
    end
    return raw
end

-- Returns the monochrome / Acros name if the Saturation value is one of the
-- B&W / Acros codes (printed text or raw numeric), otherwise nil.
local function get_mono_name(raw)
    if raw == nil then return nil end
    local s = trim(raw)
    if s == "" then return nil end
    local n = tonumber(s)
    if n and MONO_NAMES[n] then return MONO_NAMES[n] end
    local l = s:lower()
    if l:find("b&w", 1, true) or l:find("acros", 1, true) then return s end
    return nil
end

-- White balance: Kelvin (0xff0) -> ColorTemperature (0x1005) + "K"; others unchanged
local function build_wb_mode(ex)
    local wb = ex["WhiteBalance"] or ex["White Balance"]
    if not wb then return nil end
    local s = trim(wb)
    if s == "" then return nil end
    local n = tonumber(s)
    if s:lower() == "kelvin" or n == 0xff0 then
        local ct = ex["ColorTemperature"] or ex["Color Temperature"]
        if ct then
            local num = clean_num(ct)
            if num and tostring(num) ~= "" then
                return tostring(num) .. "K"
            end
        end
        return "Kelvin"
    end
    return s
end

-- Dynamic range: merge Auto / Manual into DR100 / DR200 / DR400
local function build_dynamic_range(ex)
    local setting_raw = ex["DynamicRangeSetting"] or ex["Dynamic Range Setting"]
    local setting = setting_raw and tostring(setting_raw):lower() or ""
    local auto = ex["AutoDynamicRange"] or ex["Auto Dynamic Range"]
    local dev  = ex["DevelopmentDynamicRange"] or ex["Development Dynamic Range"]

    local first, second = dev, auto
    if setting:find("auto", 1, true) then
        first, second = auto, dev
    end

    for _, v in ipairs({ first or false, second or false, setting_raw or false }) do
        if v then
            local n = tostring(v):match("(%d+)")
            if n then return "DR" .. n end
        end
    end
    return nil
end

-- D Range Priority strength: DRangePriorityAuto (0x1444) / DRangePriorityFixed (0x1445).
-- DRangePriority (0x1443) tells which mode is active (Auto / Fixed); if it is missing,
-- whichever strength field has a value is used.
local function build_dr_priority(ex)
    local mode = ex["DRangePriority"] or ex["D Range Priority"]
    local auto_v  = ex["DRangePriorityAuto"]  or ex["D Range Priority Auto"]
    local fixed_v = ex["DRangePriorityFixed"] or ex["D Range Priority Fixed"]

    local first, second = auto_v, fixed_v
    if mode and tostring(mode):lower():find("fixed", 1, true) then
        first, second = fixed_v, auto_v
    end

    local v = first
    if v == nil or trim(v) == "" then v = second end
    if v == nil or trim(v) == "" then return nil end
    return trim(v)
end

local function is_zero_num_str(s)
    if not s then return false end
    local n = tonumber(trim(s))
    return n ~= nil and n == 0
end

local function is_default_value(param_id, val)
    if not SKIP_DEFAULT_TARGETS[param_id] then
        return false
    end
    if val == nil then return true end
    local s = trim(val):lower()
    if s == "" or s == "off" or s == "normal" or s == "none" then
        return true
    end
    if is_zero_num_str(s) then
        return true
    end
    if param_id == "dyn_range" and s == "dr100" then
        return true
    end
    if param_id == "wb_shift" then
        local r_val, b_val = s:match("^r([%+%-]?%d+)%s*,?%s*b([%+%-]?%d+)$")
        if r_val and b_val and tonumber(r_val) == 0 and tonumber(b_val) == 0 then
            return true
        end
        local red_v, blue_v = s:match("red%s*([%+%-]?%d+)%s*,%s*blue%s*([%+%-]?%d+)")
        if red_v and blue_v and tonumber(red_v) == 0 and tonumber(blue_v) == 0 then
            return true
        end
    end
    return false
end

-- Ownership check: a tag counts as "written by this script" only if it starts with
-- "Fuji | [NN] <known name>: " (short or full name, any language) or a name used by v1.1.x.
-- Hand-made tags such as "Fuji | [16] my note" do not match and are never touched.
local LEGACY_PREFIXES = {
    ["01"] = { "軟片", "胶片", "フィルム", "Film" },
    ["02"] = { "自動DR", "自动DR", "Auto DR" },
    ["03"] = { "動態範圍", "动态范围", "DR" },
    ["04"] = { "D範圍優先", "D范围优先", "Dレンジ優先", "DR Priority" },
    ["05"] = { "高光", "ハイライト", "Highlight" },
    ["06"] = { "陰影", "阴影", "シャドウ", "Shadow" },
    ["07"] = { "飽和度/黑白", "饱和度/黑白", "カラー/モノクロ", "Color/BW" },
    ["08"] = { "色彩效果", "カラークローム", "Chrome" },
    ["09"] = { "色彩效果藍", "色彩效果蓝", "カラークロームブルー", "Chrome Blue" },
    ["10"] = { "白平衡", "WB" },
    ["11"] = { "色溫", "色温", "色温度", "Temp" },
    ["12"] = { "白平衡偏移", "WBシフト", "WB Shift" },
    ["13"] = { "顆粒", "颗粒", "グレイン強弱", "Grain" },
    ["14"] = { "顆粒大小", "颗粒大小", "グレインサイズ", "Grain Size" },
    ["15"] = { "清晰度", "明瞭度", "Clarity" },
    ["16"] = { "銳利度", "锐利度", "シャープネス", "Sharpness" },
    ["17"] = { "高ISO降噪", "高感度ノイズ低減", "High ISO NR" },
}

local TAG_HEADS = {}  -- TAG_HEADS[num][head_string] = true

local function add_tag_head(num, prefix)
    local head = "Fuji | [" .. num .. "] "
    if prefix ~= "" then head = head .. prefix .. ": " end
    TAG_HEADS[num] = TAG_HEADS[num] or {}
    TAG_HEADS[num][head] = true
end

for _, prm in ipairs(PARAMS) do
    for lang in pairs(prm.ui) do
        add_tag_head(prm.num, get_tag_prefix(prm, lang, false))
        add_tag_head(prm.num, get_tag_prefix(prm, lang, true))
    end
end
for num, list in pairs(LEGACY_PREFIXES) do
    for _, pre in ipairs(list) do add_tag_head(num, pre) end
end

local function matches_heads(name, heads)
    for head in pairs(heads) do
        if name:sub(1, #head) == head then return true end
    end
    return false
end

-- num = "08" -> only that number; num = nil -> any number
local function is_script_tag(name, num)
    if num then
        return TAG_HEADS[num] ~= nil and matches_heads(name, TAG_HEADS[num])
    end
    for _, heads in pairs(TAG_HEADS) do
        if matches_heads(name, heads) then return true end
    end
    return false
end

-- Removes tags of this parameter's number from the image, except `current_tag_name`
-- (pass nil to remove all of them).
local function replace_same_num_other_lang(image, p, current_tag_name)
    for _, tag in ipairs(dt.tags.get_tags(image)) do
        if tag.name ~= current_tag_name and is_script_tag(tag.name, p.num) then
            dt.tags.detach(tag, image)
            if #tag == 0 then
                dt.tags.delete(tag)
            end
        end
    end
end

local function apply_tag(image, p, val, use_short)
    if not val or val == "" then return end
    local prefix = get_tag_prefix(p, get_active_lang(), use_short)
    local value = trim(val):gsub("|", "-")
    local head = "Fuji | [" .. p.num .. "]"
    local tag_name
    if prefix ~= "" then
        tag_name = head .. " " .. prefix .. ": " .. value
    else
        tag_name = head .. " " .. value
    end
    replace_same_num_other_lang(image, p, tag_name)
    local tagnum = dt.tags.find(tag_name) or dt.tags.create(tag_name)
    dt.tags.attach(tagnum, image)
end

-- ===== v1.3.0: darktable style application ============================================
-- Styles are expected under this group (see styles/NOTICE.md in the project for the pack
-- and the name mapping from the original jssfr/dtsolve names).
local STYLE_GROUP = "Fujifilm Recipe Tags"

-- Leaf names expected under STYLE_GROUP, used for the install check.
local EXPECTED_STYLE_LEAVES = {
    "Provia", "Velvia", "Astia", "Classic Chrome", "Classic Negative",
    "Eterna", "Eterna Bleach Bypass", "Pro Neg. Hi", "Pro Neg. Std", "Reala ACE",
    "Acros", "Acros Red Filter", "Acros Yellow Filter", "Acros Green Filter",
    "Monochrome", "Monochrome Red Filter", "Monochrome Yellow Filter", "Monochrome Green Filter",
}

-- leaf -> darktable style object, filled by refresh_style_cache()
local style_cache = {}
local style_cache_ok = false  -- false if darktable.styles could not be read at all (API mismatch)

-- NOTE: darktable's Lua API for listing styles (iterating `dt.styles`, and each style's
-- `.name`) is used here based on the Lua API docs, but has not been tested on an actual
-- darktable installation. If this returns 0 styles even though they are installed, please
-- tell me so the lookup can be fixed.
local function refresh_style_cache()
    style_cache = {}
    local ok = pcall(function()
        local prefix = STYLE_GROUP .. "|"
        for _, st in ipairs(dt.styles) do
            local name = st.name or ""
            if name:sub(1, #prefix) == prefix then
                style_cache[name:sub(#prefix + 1)] = st
            end
        end
    end)
    style_cache_ok = ok
    local found, missing = 0, {}
    for _, leaf in ipairs(EXPECTED_STYLE_LEAVES) do
        if style_cache[leaf] then
            found = found + 1
        else
            table.insert(missing, leaf)
        end
    end
    return found, missing
end

-- Maps a [01] Film Simulation value (as produced by build_recipe_vals().film_mode) to a style
-- leaf name. Matching is done on lower-cased substrings so it tolerates minor wording/casing
-- differences between ExifTool versions. Returns nil for looks with no matching style
-- (Nostalgic Negative, Forte Chrome, B&W Sepia, or an unrecognized value).
local function film_to_style_leaf(film)
    if not film then return nil end
    local l = tostring(film):lower()
    if l:find("sepia", 1, true) or l:find("nostalgic", 1, true) or l:find("forte", 1, true) then
        return nil
    end
    if l:find("bleach bypass", 1, true) then return "Eterna Bleach Bypass" end
    if l:find("classic negative", 1, true) or l:find("classic neg", 1, true) then return "Classic Negative" end
    if l:find("classic chrome", 1, true) then return "Classic Chrome" end
    if l:find("pro neg", 1, true) then
        if l:find("hi", 1, true) then return "Pro Neg. Hi" end
        if l:find("std", 1, true) or l:find("standard", 1, true) then return "Pro Neg. Std" end
    end
    if l:find("reala", 1, true) then return "Reala ACE" end
    if l:find("provia", 1, true) then return "Provia" end
    if l:find("velvia", 1, true) then return "Velvia" end
    if l:find("astia", 1, true) then return "Astia" end
    if l:find("eterna", 1, true) then return "Eterna" end
    if l:find("acros", 1, true) then
        if l:find("red", 1, true) then return "Acros Red Filter" end
        if l:find("yellow", 1, true) then return "Acros Yellow Filter" end
        if l:find("green", 1, true) then return "Acros Green Filter" end
        return "Acros"
    end
    if l:find("b&w", 1, true) then
        if l:find("red", 1, true) then return "Monochrome Red Filter" end
        if l:find("yellow", 1, true) then return "Monochrome Yellow Filter" end
        if l:find("green", 1, true) then return "Monochrome Green Filter" end
        return "Monochrome"
    end
    return nil
end

local function is_supported_fujifilm(image)
    if image.exif_maker ~= "FUJIFILM" then return false end
    local ext = image.filename:lower()
    return ext:match("%.raf$") or ext:match("%.jpe?g$") or ext:match("%.hei[cf]$") or ext:match("%.hif$")
end

local function build_recipe_vals(ex)
    -- [01] Film Simulation / [02] Color
    -- Saturation (0x1003) holding a B&W / Acros code goes to [01]; anything else is [02].
    local sat_raw = ex["Saturation"]
    local mono = get_mono_name(sat_raw)
    local film, color
    if mono then
        film  = mono
        color = nil
    else
        film = clean_film(ex["FilmMode"] or ex["Film Mode"])
        color = sat_raw
        if color and tostring(color):match("^%s*[%+%-]?%d+") then
            color = clean_num(color)
        end
    end

    return {
        film_mode    = film,
        saturation   = color,
        color_chrome = ex["ColorChromeEffect"] or ex["Color Chrome Effect"],
        chrome_blue  = ex["ColorChromeFXBlue"] or ex["Color Chrome FX Blue"],
        wb_mode      = build_wb_mode(ex),
        wb_shift     = format_wb_shift(ex["WhiteBalanceFineTune"] or ex["White Balance Fine Tune"]),
        dyn_range    = build_dynamic_range(ex),
        highlight    = clean_num(ex["HighlightTone"] or ex["Highlight Tone"]),
        shadow       = clean_num(ex["ShadowTone"] or ex["Shadow Tone"]),
        dr_priority  = build_dr_priority(ex),
        sharpness    = clean_sharpness(ex["Sharpness"]),
        noise_red    = clean_num(ex["NoiseReduction"] or ex["Noise Reduction"]),
        grain_rough  = ex["GrainEffectRoughness"] or ex["Grain Effect Roughness"],
        grain_size   = ex["GrainEffectSize"] or ex["Grain Effect Size"],
        clarity      = clean_num(ex["Clarity"]),
    }
end

local function apply_recipe_from_exif(image, ex, skip_defaults, use_short)
    if not ex or next(ex) == nil then return end
    local vals = build_recipe_vals(ex)
    for _, p in ipairs(PARAMS) do
        local enabled = get_manual_pref_bool(p.id, p.def)  -- panel checkboxes drive manual, shortcut and import tagging
        if enabled then
            local v = vals[p.id]
            if v ~= nil and v ~= "" and not (skip_defaults and is_default_value(p.id, v)) then
                apply_tag(image, p, v, use_short)
            else
                -- skipped (default value) or no value: drop any outdated tag with this number
                replace_same_num_other_lang(image, p, nil)
            end
        end
    end
end

local function tag_fujifilm_batch(images)
    local supported = {}
    local paths = {}
    for _, img in ipairs(images) do
        if is_supported_fujifilm(img) then
            local p_str = tostring(img)
            table.insert(supported, { img = img, path = p_str })
            table.insert(paths, p_str)
        end
    end
    local fuji_count = #supported
    if fuji_count == 0 then return 0, 0 end

    local skip_defaults = read_bool_pref("skip_default_values", true)
    local use_short = read_bool_pref("use_short_tag_names", true)
    local exif_map = exiftool_batch(paths)

    local tagged_count = 0
    for _, item in ipairs(supported) do
        local ex = exif_map[item.path]
        if ex and next(ex) ~= nil then
            apply_recipe_from_exif(item.img, ex, skip_defaults, use_short)
            tagged_count = tagged_count + 1
        end
    end
    return fuji_count, tagged_count
end

local function tag_multi(event, shortcut)
    local T = I18N[get_active_lang()] or I18N.en_US
    local imgs = dt.gui.selection()
    if #imgs == 0 then dt.print(T.no_sel) return end
    dt.print(string.format(T.running, #imgs))
    local fuji, tagged = tag_fujifilm_batch(imgs)
    dt.print(string.format(T.msg_tag, #imgs, fuji, tagged, fuji - tagged))
end

local function clear_tags()
    local T = I18N[get_active_lang()] or I18N.en_US
    local imgs = dt.gui.selection()
    if #imgs == 0 then dt.print(T.clr_no) return end
    local fuji, cleared = 0, 0
    for _, img in ipairs(imgs) do
        -- only Fujifilm images are touched; tags on any other image are left alone
        if is_supported_fujifilm(img) then
            fuji = fuji + 1
            local removed = 0
            for _, tag in ipairs(dt.tags.get_tags(img)) do
                if is_script_tag(tag.name) then
                    dt.tags.detach(tag, img)
                    removed = removed + 1
                    if #tag == 0 then dt.tags.delete(tag) end
                end
            end
            if removed > 0 then cleared = cleared + 1 end
        end
    end
    dt.print(string.format(T.msg_clear, #imgs, fuji, cleared, fuji - cleared))
end

-- NOTE: `image:apply_style(style)` is darktable.styles.apply(style, image) with the
-- parameters inverted (the docs allow either order; there is no third parameter).
-- `image:reset()` also follows the darktable Lua API docs (dt_lua_image_t), but neither
-- call, like the style lookup above, has been run against a real darktable install yet.
-- Both calls are wrapped in pcall so a mismatch fails one photo quietly
-- rather than aborting the whole batch; please report any error you see in the terminal.
local function apply_recipe_styles(images, reset_first)
    local supported, paths = {}, {}
    for _, img in ipairs(images) do
        -- Styles apply to RAF only; JPG/HEIF already have the simulation baked in.
        if is_supported_fujifilm(img) and img.filename:lower():match("%.raf$") then
            table.insert(supported, img)
            table.insert(paths, tostring(img))
        end
    end
    local fuji_count = #supported
    if fuji_count == 0 then return 0, 0 end

    refresh_style_cache()
    local exif_map = exiftool_batch(paths)

    local applied = 0
    for _, img in ipairs(supported) do
        local ex = exif_map[tostring(img)]
        local leaf = (ex and next(ex) ~= nil) and film_to_style_leaf(build_recipe_vals(ex).film_mode) or nil
        local style = leaf and style_cache[leaf]
        if style then
            local ok = pcall(function()
                if reset_first then
                    pcall(function() img:reset() end)
                end
                img:apply_style(style)
            end)
            if ok then applied = applied + 1 end
        end
    end
    return fuji_count, applied
end

local function apply_styles_multi()
    local T = I18N[get_active_lang()] or I18N.en_US
    local imgs = dt.gui.selection()
    if #imgs == 0 then dt.print(T.no_sel) return end
    local reset_first = read_bool_pref("style_reset_before_apply", false)
    local fuji, applied = apply_recipe_styles(imgs, reset_first)
    dt.print(string.format(T.msg_style, #imgs, fuji, applied, fuji - applied))
end

local INIT_LANG = get_active_lang()
local T_INIT = I18N[INIT_LANG] or I18N.en_US

local manual_checkboxes = {}
local manual_group_checkboxes = {}
local group_toggle_btns = {}
local group_expanded = {}
local updating_ui = false

-- Group parent label shows the checked count, e.g. 色彩（6/6）; the toggle
-- button next to it collapses/expands the group's parameter checkboxes.
local function refresh_group_labels()
    local lang = get_active_lang()
    local T = I18N[lang] or I18N.en_US
    for _, g in ipairs(GROUPS) do
        local parent_cb = manual_group_checkboxes[g.id]
        if parent_cb then
            local items = group_items[g.id] or {}
            local on = 0
            for _, item in ipairs(items) do
                local cb = manual_checkboxes[item.id]
                if cb and cb.value then on = on + 1 end
            end
            if lang == "en_US" then
                parent_cb.label = string.format("%s (%d/%d)", T[g.i18n_lbl], on, #items)
            else
                parent_cb.label = string.format("%s（%d/%d）", T[g.i18n_lbl], on, #items)
            end
            parent_cb.tooltip = T[g.i18n_tip]
        end
        local toggle = group_toggle_btns[g.id]
        if toggle then
            toggle.label = group_expanded[g.id] and "⌄" or "›"
        end
    end
end

local lang_combo, auto_imp_cb, skip_def_cb, short_cb, all_btn, none_btn, tag_sec_lbl, run_btn, clr_btn
local style_sec_lbl, style_status_lbl, style_recheck_btn, style_reset_cb, style_import_cb, style_apply_btn

local function is_group_all_checked(grp_id)
    for _, p in ipairs(group_items[grp_id] or {}) do
        if not manual_checkboxes[p.id].value then
            return false
        end
    end
    return true
end

local function sync_all_manual_parents()
    updating_ui = true
    for _, g in ipairs(GROUPS) do
        local parent_cb = manual_group_checkboxes[g.id]
        if parent_cb then
            local all_on = is_group_all_checked(g.id)
            if parent_cb.value ~= all_on then
                parent_cb.value = all_on
            end
        end
    end
    updating_ui = false
    refresh_group_labels()
end

local function set_manual_group_children(grp_id, val)
    if updating_ui then return end
    updating_ui = true
    for _, p in ipairs(group_items[grp_id] or {}) do
        set_manual_pref_bool(p.id, val)
        if manual_checkboxes[p.id].value ~= val then
            manual_checkboxes[p.id].value = val
        end
    end
    if manual_group_checkboxes[grp_id] and manual_group_checkboxes[grp_id].value ~= val then
        manual_group_checkboxes[grp_id].value = val
    end
    updating_ui = false
    refresh_group_labels()
end

local function set_all_manual_params(val)
    if updating_ui then return end
    updating_ui = true
    for _, p in ipairs(PARAMS) do
        set_manual_pref_bool(p.id, val)
        if manual_checkboxes[p.id].value ~= val then
            manual_checkboxes[p.id].value = val
        end
    end
    for _, g in ipairs(GROUPS) do
        if manual_group_checkboxes[g.id] and manual_group_checkboxes[g.id].value ~= val then
            manual_group_checkboxes[g.id].value = val
        end
    end
    updating_ui = false
    refresh_group_labels()
end

local function refresh_ui_language()
    local lang = get_active_lang()
    local T = I18N[lang] or I18N.en_US
    lang_combo.label    = T.lang_lbl
    lang_combo.tooltip  = T.lang_tip
    auto_imp_cb.label   = T.auto_imp
    auto_imp_cb.tooltip = T.auto_tip
    skip_def_cb.label   = T.skip_def
    skip_def_cb.tooltip = T.skip_def_tip
    short_cb.label      = T.short_tag
    short_cb.tooltip    = T.short_tag_tip
    all_btn.label       = T.all
    none_btn.label      = T.none
    tag_sec_lbl.label   = T.tag_sec
    run_btn.label       = T.run
    run_btn.tooltip     = T.run_tip
    clr_btn.label       = T.clr
    clr_btn.tooltip     = T.clr_tip

    style_sec_lbl.label      = T.style_sec
    style_recheck_btn.label  = T.style_recheck
    style_recheck_btn.tooltip = T.style_recheck_tip
    style_reset_cb.label     = T.style_reset_cb
    style_reset_cb.tooltip   = T.style_reset_tip
    style_import_cb.label    = T.style_import_cb
    style_import_cb.tooltip  = T.style_import_tip
    style_apply_btn.label    = T.style_apply_btn
    style_apply_btn.tooltip  = T.style_apply_tip
    refresh_style_status_label()

    refresh_group_labels()

    for _, p in ipairs(PARAMS) do
        manual_checkboxes[p.id].label = format_tree_label(p, lang)
    end
end

-- Updates the style status label text/tooltip from the current style_cache state.
-- Call refresh_style_cache() yourself first if you need up-to-date numbers.
function refresh_style_status_label()
    local T = I18N[get_active_lang()] or I18N.en_US
    local total = #EXPECTED_STYLE_LEAVES
    local found = 0
    for _, leaf in ipairs(EXPECTED_STYLE_LEAVES) do
        if style_cache[leaf] then found = found + 1 end
    end
    if not style_cache_ok then
        style_status_lbl.label = T.style_status_err
        style_status_lbl.tooltip = T.style_status_err
    elseif found == total then
        style_status_lbl.label = string.format(T.style_status_ok, found, total)
        style_status_lbl.tooltip = string.format(T.style_status_ok, found, total)
    else
        local missing_names = {}
        for _, leaf in ipairs(EXPECTED_STYLE_LEAVES) do
            if not style_cache[leaf] then table.insert(missing_names, leaf) end
        end
        style_status_lbl.label = string.format(T.style_status_missing, found, total, total - found)
        style_status_lbl.tooltip = string.format(T.style_status_missing, found, total, total - found)
            .. "\n" .. table.concat(missing_names, ", ")
    end
end

lang_combo = dt.new_widget("combobox") {
    label = T_INIT.lang_lbl, tooltip = T_INIT.lang_tip, value = get_lang_mode(),
    "Auto", "繁體中文 (zh_TW)", "简体中文 (zh_CN)", "日本語 (ja_JP)", "English (en_US)",
    changed_callback = function(self)
        dt.preferences.write(MODULE_NAME, "lang_mode_v3", "integer", self.selected)
        refresh_ui_language()
    end
}

auto_imp_cb = dt.new_widget("check_button") {
    label = T_INIT.auto_imp, tooltip = T_INIT.auto_tip, value = read_bool_pref("param_auto_on_import", false),
    clicked_callback = function(self) dt.preferences.write(MODULE_NAME, "param_auto_on_import", "bool", self.value) end
}

skip_def_cb = dt.new_widget("check_button") {
    label = T_INIT.skip_def, tooltip = T_INIT.skip_def_tip,
    value = read_bool_pref("skip_default_values", true),
    clicked_callback = function(self)
        dt.preferences.write(MODULE_NAME, "skip_default_values", "bool", self.value)
    end
}

short_cb = dt.new_widget("check_button") {
    label = T_INIT.short_tag, tooltip = T_INIT.short_tag_tip,
    value = read_bool_pref("use_short_tag_names", true),
    clicked_callback = function(self)
        dt.preferences.write(MODULE_NAME, "use_short_tag_names", "bool", self.value)
    end
}

all_btn = dt.new_widget("button") {
    label = T_INIT.all,
    clicked_callback = function() set_all_manual_params(true) end
}

none_btn = dt.new_widget("button") {
    label = T_INIT.none,
    clicked_callback = function() set_all_manual_params(false) end
}

local group_widgets = {}

for _, g in ipairs(GROUPS) do
    local parent_cb = dt.new_widget("check_button") {
        label = T_INIT[g.i18n_lbl],
        tooltip = T_INIT[g.i18n_tip],
        value = true,
        clicked_callback = function(self)
            if updating_ui then return end
            set_manual_group_children(g.id, self.value)
        end
    }
    manual_group_checkboxes[g.id] = parent_cb
    group_expanded[g.id] = read_bool_pref("group_expanded_" .. g.id, false)
    local toggle_btn = dt.new_widget("button") {
        label = group_expanded[g.id] and "⌄" or "›",
        clicked_callback = function()
            group_expanded[g.id] = not group_expanded[g.id]
            dt.preferences.write(MODULE_NAME, "group_expanded_" .. g.id, "bool", group_expanded[g.id])
            for _, item in ipairs(group_items[g.id]) do
                manual_checkboxes[item.id].visible = group_expanded[g.id]
            end
            refresh_group_labels()
        end
    }
    group_toggle_btns[g.id] = toggle_btn
    -- Spacer dilution: box expand/fill apply to every cell equally and there is
    -- no per-widget width, so empty spacer labels absorb most of the extra
    -- width. The toggle stays near its natural (near-square) width, equal
    -- across groups and flush with the right edge.
    local row_items = { orientation = "horizontal", parent_cb }
    for _ = 1, 24 do
        table.insert(row_items, dt.new_widget("label") { label = "" })
    end
    table.insert(row_items, toggle_btn)
    table.insert(group_widgets, dt.new_widget("box")(row_items))

    for _, p in ipairs(group_items[g.id]) do
        local cb = dt.new_widget("check_button") {
            label = format_tree_label(p, INIT_LANG),
            value = get_manual_pref_bool(p.id, p.def),
            clicked_callback = function(self)
                set_manual_pref_bool(p.id, self.value)
                if not updating_ui then
                    sync_all_manual_parents()
                end
            end
        }
        cb.visible = group_expanded[g.id]
        manual_checkboxes[p.id] = cb
        table.insert(group_widgets, cb)
    end
end

sync_all_manual_parents()

run_btn = dt.new_widget("button") { label = T_INIT.run, tooltip = T_INIT.run_tip, clicked_callback = function() tag_multi() end }
clr_btn = dt.new_widget("button") { label = T_INIT.clr, tooltip = T_INIT.clr_tip, clicked_callback = clear_tags }

tag_sec_lbl = dt.new_widget("section_label") { label = T_INIT.tag_sec }

-- ===== v1.3.0: style application panel =====
style_sec_lbl = dt.new_widget("section_label") { label = T_INIT.style_sec }
style_status_lbl = dt.new_widget("label") { label = "", halign = "start" }
style_recheck_btn = dt.new_widget("button") {
    label = T_INIT.style_recheck, tooltip = T_INIT.style_recheck_tip,
    clicked_callback = function()
        refresh_style_cache()
        refresh_style_status_label()
    end
}
style_reset_cb = dt.new_widget("check_button") {
    label = T_INIT.style_reset_cb, tooltip = T_INIT.style_reset_tip,
    value = read_bool_pref("style_reset_before_apply", false),
    clicked_callback = function(self)
        dt.preferences.write(MODULE_NAME, "style_reset_before_apply", "bool", self.value)
    end
}
style_import_cb = dt.new_widget("check_button") {
    label = T_INIT.style_import_cb, tooltip = T_INIT.style_import_tip,
    value = read_bool_pref("style_auto_on_import", false),
    clicked_callback = function(self)
        dt.preferences.write(MODULE_NAME, "style_auto_on_import", "bool", self.value)
    end
}
style_apply_btn = dt.new_widget("button") {
    label = T_INIT.style_apply_btn, tooltip = T_INIT.style_apply_tip,
    clicked_callback = function() apply_styles_multi() end
}

refresh_style_cache()
refresh_style_status_label()

local box_items = {
    orientation = "vertical",
    lang_combo,
    dt.new_widget("separator") {},
    style_sec_lbl,
    dt.new_widget("box") { orientation = "horizontal", style_status_lbl, style_recheck_btn },
    dt.new_widget("separator") {},
    style_import_cb,
    style_reset_cb,
    dt.new_widget("label") { label = " " },
    style_apply_btn,
    dt.new_widget("label") { label = " " },
    dt.new_widget("separator") {},
    tag_sec_lbl,
    auto_imp_cb,
    skip_def_cb,
    short_cb,
    dt.new_widget("separator") {},
    dt.new_widget("box") { orientation = "horizontal", all_btn, none_btn },
}
for _, w in ipairs(group_widgets) do
    table.insert(box_items, w)
end
table.insert(box_items, dt.new_widget("label") { label = " " })
table.insert(box_items, dt.new_widget("separator") {})
table.insert(box_items, dt.new_widget("box") { orientation = "horizontal", run_btn, clr_btn })

dt.register_lib(MODULE_NAME, T_INIT.title, true, false, { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_RIGHT_CENTER", 100 } }, dt.new_widget("box")(box_items))

if not find_exiftool_bin() then error "[fujifilm_recipe_tags] exiftool not found" end

-- Auto-tag and auto-apply-style on import are independent toggles:
-- post-import-image queues Fujifilm images when either one is on, and
-- post-import-film runs whichever are enabled, each as ONE batched ExifTool pass.
local pending_import = {}
local import_total = 0

dt.register_event(MODULE_NAME, "post-import-image", function(e, img)
    if read_bool_pref("param_auto_on_import", false) or read_bool_pref("style_auto_on_import", false) then
        import_total = import_total + 1
        if is_supported_fujifilm(img) then
            table.insert(pending_import, img)
        end
    end
end)

dt.register_event(MODULE_NAME, "post-import-film", function(e, film)
    if import_total == 0 then return end
    local batch, total = pending_import, import_total
    pending_import = {}
    import_total = 0
    local T = I18N[get_active_lang()] or I18N.en_US

    if read_bool_pref("param_auto_on_import", false) then
        local fuji, tagged = 0, 0
        if #batch > 0 then
            dt.print(string.format(T.running, #batch))
            fuji, tagged = tag_fujifilm_batch(batch)
        end
        dt.print(string.format(T.msg_import, total, fuji, tagged, fuji - tagged))
    end

    if read_bool_pref("style_auto_on_import", false) then
        local reset_first = read_bool_pref("style_reset_before_apply", false)
        local sfuji, sapplied = apply_recipe_styles(batch, reset_first)
        dt.print(string.format(T.msg_style_import, total, sfuji, sapplied, sfuji - sapplied))
    end
end)
dt.register_event(MODULE_NAME, "shortcut", tag_multi, T_INIT.sc)

return {
    destroy = function()
        dt.destroy_event(MODULE_NAME, "post-import-image")
        dt.destroy_event(MODULE_NAME, "post-import-film")
        dt.destroy_event(MODULE_NAME, "shortcut")
        dt.gui.libs[MODULE_NAME].visible = false
    end,
    destroy_method = "hide",
    restart = function() dt.gui.libs[MODULE_NAME].visible = true end,
    metadata = {
        name = "Fujifilm Recipe Tags",
        purpose = "Auto-apply matching film simulation styles to RAF files and tag Fujifilm recipe parameters. Requires ExifTool.",
        author = "Airy-Lab"
    }
}
