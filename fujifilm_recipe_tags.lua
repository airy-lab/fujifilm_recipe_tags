--[[
  fujifilm_recipe_tags.lua
  Version: 1.0.0
  Author:  Airy-Lab (https://github.com/Airy-Lab)
  License: MIT

  Description:
  Reads Fujifilm (.RAF, .JPG/.JPEG, .HEIF/.HEIC/.HIF) MakerNotes via ExifTool
  and writes structured, workflow-ordered recipe tags (e.g., "Fuji | [01] Film: Classic Chrome")
  in darktable. Supports zh_TW, zh_CN, ja_JP, en_US with automatic UI language detection.

  Requirements:
  - darktable (Lua API 7.0.0+)
  - ExifTool installed and available in PATH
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
        auto_imp = "匯入新照片時自動標注", auto_tip = "勾選後，每次匯入富士照片（RAF / JPG / HEIF）都會自動執行上方勾選項目",
        all = "全選項目", none = "全部取消", sec = "勾選要標注的參數",
        run = "▶ 為選取的照片加上標籤", run_tip = "針對目前在燈箱選取的所有照片執行參數標注",
        clr = "✖ 清除選取照片的 Fuji 標籤", clr_tip = "移除選取照片上所有由本腳本建立的 Fuji 標籤",
        sc = "Fujifilm 參數標籤：執行標注", no_sel = "請先在燈箱選取至少一張富士照片（RAF / JPG / HEIF）",
        running = "正在寫入 %d 張照片的富士參數標籤...", done = "富士參數標籤寫入完成！",
        clr_no = "請先在燈箱選取要清除標籤的照片",
        clr_ok = function(i, t) return string.format("已從 %d 張照片移除 %d 個 Fuji 標籤", i, t) end
    },
    zh_CN = {
        title = "Fujifilm 参数标签", lang_lbl = "语言 / Language", lang_tip = "选择界面与标签语言（Auto 自动跟随 darktable 语系）",
        auto_imp = "导入新照片时自动标注", auto_tip = "勾选后，每次导入富士照片（RAF / JPG / HEIF）都会自动执行上方勾选项",
        all = "全选项目", none = "全部取消", sec = "勾选要标注的参数",
        run = "▶ 为选中的照片添加标签", run_tip = "针对当前在灯箱中选中的所有照片执行参数标注",
        clr = "✖ 清除选中照片的 Fuji 标签", clr_tip = "移除选中照片上所有由本脚本创建的 Fuji 标签",
        sc = "Fujifilm 参数标签：执行标注", no_sel = "请先在灯箱中选中至少一张富士照片（RAF / JPG / HEIF）",
        running = "正在写入 %d 张照片的富士参数标签...", done = "富士参数标签写入完成！",
        clr_no = "请先在灯箱中选中要清除标签的照片",
        clr_ok = function(i, t) return string.format("已从 %d 张照片移除 %d 个 Fuji 标签", i, t) end
    },
    ja_JP = {
        title = "Fujifilm レシピタグ", lang_lbl = "言語 / Language", lang_tip = "UIとタグの言語を選択（Auto は darktable に追従）",
        auto_imp = "インポート時に自動タグ付け", auto_tip = "富士フイルム画像（RAF / JPG / HEIF）読み込み時に自動でタグを付与します",
        all = "すべて選択", none = "すべて解除", sec = "タグ付けする項目を選択",
        run = "▶ 選択した写真にタグを付与", run_tip = "選択中のすべての写真にパラメータタグを書き込みます",
        clr = "✖ 選択写真の Fuji タグを削除", clr_tip = "選択中の写真から Fuji タグをすべて削除します",
        sc = "Fujifilm レシピタグ：タグを付与", no_sel = "富士フイルムの写真（RAF / JPG / HEIF）を1枚以上選択してください",
        running = "%d 枚の写真に富士フイルム設定タグを書き込み中...", done = "富士フイルム設定タグの書き込みが完了しました！",
        clr_no = "タグを削除する写真をライトテーブルで選択してください",
        clr_ok = function(i, t) return string.format("%d 枚の写真から %d 個の Fuji タグを削除しました", i, t) end
    },
    en_US = {
        title = "Fujifilm Recipe Tags", lang_lbl = "Language", lang_tip = "Select UI & tag language (Auto follows darktable UI)",
        auto_imp = "Auto-tag on import", auto_tip = "Automatically tag Fujifilm images (RAF / JPG / HEIF) upon import",
        all = "Select All", none = "Select None", sec = "Parameters to Tag",
        run = "▶ Tag Selected Images", run_tip = "Apply recipe tags to currently selected images",
        clr = "✖ Clear Fuji Tags", clr_tip = "Remove all Fuji recipe tags from selected images",
        sc = "Fujifilm Recipe Tags: Tag Selected", no_sel = "Please select at least one Fujifilm image (RAF / JPG / HEIF)",
        running = "Tagging %d Fujifilm image(s)...", done = "Fujifilm recipe tagging completed!",
        clr_no = "Please select images to clear tags from",
        clr_ok = function(i, t) return string.format("Removed %d Fuji tag(s) from %d image(s)", t, i) end
    }
}

local PARAMS = {
    { id = "film_mode",    num = "01", def = true,  ui = { zh_TW = "[01] 軟片模擬",       zh_CN = "[01] 胶片模拟",       ja_JP = "[01] フィルムシミュレーション",       en_US = "[01] Film Mode" },            pre = { zh_TW = "軟片",       zh_CN = "胶片",       ja_JP = "フィルム",             en_US = "Film" } },
    { id = "auto_dr",      num = "02", def = true,  ui = { zh_TW = "[02] 自動動態範圍",   zh_CN = "[02] 自动动态范围",   ja_JP = "[02] ダイナミックレンジ (AUTO)",     en_US = "[02] Auto Dynamic Range" },   pre = { zh_TW = "自動DR",     zh_CN = "自动DR",     ja_JP = "自動DR",               en_US = "Auto DR" } },
    { id = "dev_dr",       num = "03", def = true,  ui = { zh_TW = "[03] 手動動態範圍",   zh_CN = "[03] 手动动态范围",   ja_JP = "[03] ダイナミックレンジ",             en_US = "[03] Manual Dynamic Range" }, pre = { zh_TW = "動態範圍",   zh_CN = "动态范围",   ja_JP = "DR",                   en_US = "DR" } },
    { id = "dr_priority",  num = "04", def = false, ui = { zh_TW = "[04] D範圍優先",      zh_CN = "[04] D范围优先",      ja_JP = "[04] Dレンジ優先",                    en_US = "[04] D Range Priority" },     pre = { zh_TW = "D範圍優先",  zh_CN = "D范围优先",  ja_JP = "Dレンジ優先",          en_US = "DR Priority" } },
    { id = "highlight",    num = "05", def = true,  ui = { zh_TW = "[05] 高光色調",       zh_CN = "[05] 高光色调",       ja_JP = "[05] ハイライトトーン",               en_US = "[05] Highlight Tone" },       pre = { zh_TW = "高光",       zh_CN = "高光",       ja_JP = "ハイライト",           en_US = "Highlight" } },
    { id = "shadow",       num = "06", def = true,  ui = { zh_TW = "[06] 陰影色調",       zh_CN = "[06] 阴影色调",       ja_JP = "[06] シャドウトーン",                 en_US = "[06] Shadow Tone" },          pre = { zh_TW = "陰影",       zh_CN = "阴影",       ja_JP = "シャドウ",             en_US = "Shadow" } },
    { id = "saturation",   num = "07", def = true,  ui = { zh_TW = "[07] 飽和度 / 黑白",  zh_CN = "[07] 饱和度 / 黑白",  ja_JP = "[07] カラー / モノクロ",              en_US = "[07] Color / B&W" },          pre = { zh_TW = "飽和度/黑白", zh_CN = "饱和度/黑白", ja_JP = "カラー/モノクロ",      en_US = "Color/BW" } },
    { id = "color_chrome", num = "08", def = true,  ui = { zh_TW = "[08] 色彩效果",       zh_CN = "[08] 色彩效果",       ja_JP = "[08] カラークローム・エフェクト",     en_US = "[08] Color Chrome Effect" },  pre = { zh_TW = "色彩效果",   zh_CN = "色彩效果",   ja_JP = "カラークローム",       en_US = "Chrome" } },
    { id = "chrome_blue",  num = "09", def = true,  ui = { zh_TW = "[09] 色彩效果藍色",   zh_CN = "[09] 色彩效果蓝色",   ja_JP = "[09] カラークローム・エフェクト・ブルー", en_US = "[09] Color Chrome FX Blue" }, pre = { zh_TW = "色彩效果藍", zh_CN = "色彩效果蓝", ja_JP = "カラークロームブルー", en_US = "Chrome Blue" } },
    { id = "wb_mode",      num = "10", def = true,  ui = { zh_TW = "[10] 白平衡模式",     zh_CN = "[10] 白平衡模式",     ja_JP = "[10] ホワイトバランス",               en_US = "[10] White Balance" },        pre = { zh_TW = "白平衡",     zh_CN = "白平衡",     ja_JP = "WB",                   en_US = "WB" } },
    { id = "color_temp",   num = "11", def = true,  ui = { zh_TW = "[11] 色溫 K 數",      zh_CN = "[11] 色温 K 值",      ja_JP = "[11] 色温度 (K)",                     en_US = "[11] Color Temperature" },    pre = { zh_TW = "色溫",       zh_CN = "色温",       ja_JP = "色温度",               en_US = "Temp" } },
    { id = "wb_shift",     num = "12", def = true,  ui = { zh_TW = "[12] 白平衡偏移",     zh_CN = "[12] 白平衡偏移",     ja_JP = "[12] WBシフト",                       en_US = "[12] WB Shift" },             pre = { zh_TW = "白平衡偏移", zh_CN = "白平衡偏移", ja_JP = "WBシフト",             en_US = "WB Shift" } },
    { id = "grain_rough",  num = "13", def = true,  ui = { zh_TW = "[13] 顆粒強度",       zh_CN = "[13] 颗粒强度",       ja_JP = "[13] グレイン・エフェクト (強弱)",    en_US = "[13] Grain Roughness" },      pre = { zh_TW = "顆粒",       zh_CN = "颗粒",       ja_JP = "グレイン強弱",         en_US = "Grain" } },
    { id = "grain_size",   num = "14", def = true,  ui = { zh_TW = "[14] 顆粒大小",       zh_CN = "[14] 颗粒大小",       ja_JP = "[14] グレイン・エフェクト (サイズ)",  en_US = "[14] Grain Size" },           pre = { zh_TW = "顆粒大小",   zh_CN = "颗粒大小",   ja_JP = "グレインサイズ",       en_US = "Grain Size" } },
    { id = "clarity",      num = "15", def = false, ui = { zh_TW = "[15] 清晰度",         zh_CN = "[15] 清晰度",         ja_JP = "[15] 明瞭度",                         en_US = "[15] Clarity" },              pre = { zh_TW = "清晰度",     zh_CN = "清晰度",     ja_JP = "明瞭度",               en_US = "Clarity" } },
    { id = "sharpness",    num = "16", def = false, ui = { zh_TW = "[16] 銳利度",         zh_CN = "[16] 锐利度",         ja_JP = "[16] シャープネス",                   en_US = "[16] Sharpness" },            pre = { zh_TW = "銳利度",     zh_CN = "锐利度",     ja_JP = "シャープネス",         en_US = "Sharpness" } },
    { id = "noise_red",    num = "17", def = false, ui = { zh_TW = "[17] 高ISO降噪",      zh_CN = "[17] 高ISO降噪",      ja_JP = "[17] 高感度ノイズ低減",               en_US = "[17] High ISO NR" },          pre = { zh_TW = "高ISO降噪",  zh_CN = "高ISO降噪",  ja_JP = "高感度ノイズ低減",     en_US = "High ISO NR" } },
}

local function get_pref_bool(id, default_val)
    local key = "param_" .. id
    if dt.preferences.read(MODULE_NAME, key, "bool") == nil then
        dt.preferences.write(MODULE_NAME, key, "bool", default_val)
        return default_val
    end
    return dt.preferences.read(MODULE_NAME, key, "bool")
end

local function set_pref_bool(id, val)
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
    for _, p in ipairs({ "/opt/homebrew/bin/exiftool", "/usr/local/bin/exiftool", "/usr/bin/exiftool" }) do
        if df.check_if_file_exists(p) then return p end
    end
    return nil
end

local function exiftool(img_filename)
    local cmd_bin = find_exiftool_bin()
    assert(cmd_bin, "[fujifilm_recipe_tags] exiftool not found")
    local cmd = cmd_bin .. " -t " .. img_filename
    if cmd_bin:lower():find("%.exe") then
        cmd = '"' .. cmd .. '"'
    end

    local out = io.popen(cmd)
    local data = {}
    for line in out:lines("l") do
        local k, v = line:match("^%s*(.-)\t(.-)%s*$")
        if k and v then
            data[k] = v
        end
    end
    out:close()

    assert(next(data) ~= nil, "[fujifilm_recipe_tags] no output returned by exiftool")
    return data
end

local function clean_num(val)
    if not val then return nil end
    return tostring(val):match("^%s*([%+%-]?%d+%.?%d*)") or val
end

local function clean_sharpness(val)
    if not val then return nil end
    local s = tostring(val):gsub("^%s*(.-)%s*$", "%1")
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

local function apply_tag(image, p, val)
    if not val or val == "" then return end
    local pre = p.pre[get_active_lang()] or p.pre.en_US
    local tag_name = "Fuji | [" .. p.num .. "] " .. pre .. ": " .. tostring(val):gsub("^%s*(.-)%s*$", "%1"):gsub("|", "-")
    local tagnum = dt.tags.find(tag_name) or dt.tags.create(tag_name)
    dt.tags.attach(tagnum, image)
end

local function is_supported_fujifilm(image)
    if image.exif_maker ~= "FUJIFILM" then return false end
    local ext = image.filename:lower()
    return ext:match("%.raf$") or ext:match("%.jpe?g$") or ext:match("%.hei[cf]$") or ext:match("%.hif$")
end

local function tag_fujifilm_recipe(event, image)
    if not is_supported_fujifilm(image) then
        return
    end
    local ex = exiftool(df.sanitize_filename(tostring(image)))

    local sat = ex["Saturation"]
    if sat and sat:match("^[%+%-]?%d+") then
        sat = clean_num(sat)
    end

    local dev_dr = ex["Development Dynamic Range"] or ex["Dynamic Range"]
    if dev_dr and string.match(dev_dr, "^%d+$") then
        dev_dr = dev_dr .. "%"
    end

    local vals = {
        film_mode    = clean_film(ex["Film Mode"]),
        auto_dr      = ex["Auto Dynamic Range"],
        dev_dr       = dev_dr,
        dr_priority  = ex["D Range Priority"],
        highlight    = clean_num(ex["Highlight Tone"]),
        shadow       = clean_num(ex["Shadow Tone"]),
        saturation   = sat,
        color_chrome = ex["Color Chrome Effect"],
        chrome_blue  = ex["Color Chrome FX Blue"],
        wb_mode      = ex["White Balance"],
        color_temp   = ex["Color Temperature"] and (ex["Color Temperature"] .. "K") or nil,
        wb_shift     = format_wb_shift(ex["White Balance Fine Tune"]),
        grain_rough  = ex["Grain Effect Roughness"],
        grain_size   = ex["Grain Effect Size"],
        clarity      = clean_num(ex["Clarity"]),
        sharpness    = clean_sharpness(ex["Sharpness"]),
        noise_red    = clean_num(ex["Noise Reduction"])
    }

    for _, p in ipairs(PARAMS) do
        if get_pref_bool(p.id, p.def) then
            apply_tag(image, p, vals[p.id])
        end
    end
end

local function tag_multi(event, shortcut)
    local T = I18N[get_active_lang()] or I18N.en_US
    local imgs = dt.gui.selection()
    if #imgs == 0 then dt.print(T.no_sel) return end
    dt.print(string.format(T.running, #imgs))
    for _, img in ipairs(imgs) do tag_fujifilm_recipe(event, img) end
    dt.print(T.done)
end

local function clear_tags()
    local T = I18N[get_active_lang()] or I18N.en_US
    local imgs = dt.gui.selection()
    if #imgs == 0 then dt.print(T.clr_no) return end
    local cnt = 0
    for _, img in ipairs(imgs) do
        for _, tag in ipairs(dt.tags.get_tags(img)) do
            if string.match(tag.name, "^Fuji%s*|") then
                dt.tags.detach(tag, img)
                cnt = cnt + 1
                if #tag == 0 then dt.tags.delete(tag) end
            end
        end
    end
    dt.print(T.clr_ok(#imgs, cnt))
end

local INIT_LANG = get_active_lang()
local T_INIT = I18N[INIT_LANG] or I18N.en_US

local checkboxes = {}
local lang_combo, auto_imp_cb, all_btn, none_btn, sec_lbl, run_btn, clr_btn

local function refresh_ui_language()
    local lang = get_active_lang()
    local T = I18N[lang] or I18N.en_US
    lang_combo.label   = T.lang_lbl
    lang_combo.tooltip = T.lang_tip
    auto_imp_cb.label  = T.auto_imp
    auto_imp_cb.tooltip = T.auto_tip
    all_btn.label      = T.all
    none_btn.label     = T.none
    sec_lbl.label      = T.sec
    run_btn.label      = T.run
    run_btn.tooltip    = T.run_tip
    clr_btn.label      = T.clr
    clr_btn.tooltip    = T.clr_tip
    for _, p in ipairs(PARAMS) do
        checkboxes[p.id].label = p.ui[lang] or p.ui.en_US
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
    label = T_INIT.auto_imp, tooltip = T_INIT.auto_tip, value = get_pref_bool("auto_on_import", true),
    clicked_callback = function(self) set_pref_bool("auto_on_import", self.value) end
}

all_btn = dt.new_widget("button") {
    label = T_INIT.all,
    clicked_callback = function()
        for _, p in ipairs(PARAMS) do checkboxes[p.id].value = true; set_pref_bool(p.id, true) end
    end
}

none_btn = dt.new_widget("button") {
    label = T_INIT.none,
    clicked_callback = function()
        for _, p in ipairs(PARAMS) do checkboxes[p.id].value = false; set_pref_bool(p.id, false) end
    end
}

sec_lbl = dt.new_widget("section_label") { label = T_INIT.sec }

local box_items = {
    orientation = "vertical", lang_combo, auto_imp_cb, dt.new_widget("separator") {},
    dt.new_widget("box") { orientation = "horizontal", all_btn, none_btn }, sec_lbl,
}

for _, p in ipairs(PARAMS) do
    local cb = dt.new_widget("check_button") {
        label = p.ui[INIT_LANG] or p.ui.en_US, value = get_pref_bool(p.id, p.def),
        clicked_callback = function(self) set_pref_bool(p.id, self.value) end
    }
    checkboxes[p.id] = cb
    table.insert(box_items, cb)
end

run_btn = dt.new_widget("button") { label = T_INIT.run, tooltip = T_INIT.run_tip, clicked_callback = function() tag_multi() end }
clr_btn = dt.new_widget("button") { label = T_INIT.clr, tooltip = T_INIT.clr_tip, clicked_callback = clear_tags }

table.insert(box_items, dt.new_widget("separator") {})
table.insert(box_items, run_btn)
table.insert(box_items, clr_btn)

dt.register_lib(MODULE_NAME, T_INIT.title, true, false, { [dt.gui.views.lighttable] = { "DT_UI_CONTAINER_PANEL_RIGHT_CENTER", 100 } }, dt.new_widget("box")(box_items))

if not find_exiftool_bin() then error "[fujifilm_recipe_tags] exiftool not found" end

dt.register_event(MODULE_NAME, "post-import-image", function(e, img)
    if get_pref_bool("auto_on_import", true) then tag_fujifilm_recipe(e, img) end
end)
dt.register_event(MODULE_NAME, "shortcut", tag_multi, T_INIT.sc)

return {
    destroy = function()
        dt.destroy_event(MODULE_NAME, "post-import-image")
        dt.destroy_event(MODULE_NAME, "shortcut")
        dt.gui.libs[MODULE_NAME].visible = false
    end,
    destroy_method = "hide",
    restart = function() dt.gui.libs[MODULE_NAME].visible = true end
}
