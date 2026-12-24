local ov = mp.create_osd_overlay("ass-events")
ov.res_x = 1280
ov.res_y = 720

local visible = false

local friendly_cmd = {
    ["cycle pause"] = "Play / Pause",
    ["cycle fullscreen"] = "Toggle fullscreen",
    ["set fullscreen no"] = "Exit fullscreen",
    ["quit"] = "Quit (save position)",
    ["frame-step"] = "Step forward 1 frame",
    ["cycle audio"] = "Next audio track",
    ["cycle sub"] = "Next subtitle track",
    ["cycle sub-visibility"] = "Show / hide subtitles",
    ["cycle mute"] = "Mute / unmute",
    ["cycle interpolation"] = "Toggle motion smoothness",
    ["cycle deband"] = "Toggle dark-scene debanding",
    ["screenshot"] = "Take screenshot",
    ["script-binding toggle-hdr"] = "Cycle HDR / picture preset",
    ["script-binding open-shortcuts"] = "Edit input.conf",
    ["script-binding toggle-shortcuts"] = "Show / hide this menu",
    ["add volume 5"] = "Volume +5%",
    ["add volume -5"] = "Volume -5%",
    ["seek -10"] = "Seek back 10s",
    ["seek 10"] = "Seek forward 10s",
    ["seek -5"] = "Seek back 5s",
    ["seek 5"] = "Seek forward 5s",
    ["seek -3"] = "Seek back 3s",
    ["seek 3"] = "Seek forward 3s",
    ["seek -60"] = "Seek back 60s",
    ["seek 60"] = "Seek forward 60s",
    ["add speed -0.1"] = "Speed -0.1x",
    ["add speed 0.1"] = "Speed +0.1x",
    ["set speed 1.0"] = "Reset speed to 1.0x",
    ["add brightness -5"] = "Brightness -5",
    ["add brightness 5"] = "Brightness +5",
    ["set brightness 0"] = "Reset brightness",
    ["add sub-pos -1"] = "Subtitles up",
    ["add sub-pos +1"] = "Subtitles down",
    ["add sub-delay -0.05"] = "Subtitle delay -0.05s",
    ["add sub-delay 0.05"] = "Subtitle delay +0.05s",
    ["add audio-delay -0.05"] = "Audio delay -0.05s",
    ["add audio-delay 0.05"] = "Audio delay +0.05s",
}

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function esc_ass(s)
    return (tostring(s):gsub("{", "\\{"):gsub("}", "\\}"))
end

local function pretty_key(k)
    local map = {
        SPACE = "Space", ESC = "Esc", TAB = "Tab", Tab = "Tab",
        LEFT = "Left", RIGHT = "Right", UP = "Up", DOWN = "Down",
        WHEEL_UP = "Scroll Up", WHEEL_DOWN = "Scroll Down",
        WHEEL_LEFT = "Scroll Left", WHEEL_RIGHT = "Scroll Right",
        MBTN_LEFT_DBL = "Double-Click",
    }
    if map[k] then return map[k] end
    if k:match("^[A-Z]$") then return "Shift+" .. k end
    k = k:gsub("^Meta%+", "Cmd+"):gsub("^Alt%+", "Opt+")
    k = k:gsub("LEFT$", "Left"):gsub("RIGHT$", "Right"):gsub("UP$", "Up"):gsub("DOWN$", "Down")
    return k
end

local function clip(s, max_len)
    if #s > max_len then return s:sub(1, max_len - 2) .. ".." end
    return s
end

local function parse_input_conf()
    local path = mp.command_native({"expand-path", "~~/input.conf"})
    local f = io.open(path, "r")
    if not f then
        return {
            { kind = "header", text = "ERROR" },
            { kind = "item", key = "input.conf", desc = "Could not open file" },
        }
    end

    local entries = {}
    local seen_cmd = {}
    for raw in f:lines() do
        local line = trim(raw)
        if line ~= "" then
            local hdr = line:match("^#%s*===+%s*(.-)%s*===+%s*$")
            if hdr then
                hdr = hdr:gsub("%s*%b()%s*$", "")
                table.insert(entries, { kind = "header", text = hdr })
            elseif not line:match("^#") then
                local code, comment = line:match("^(.-)%s+#%s*(.+)$")
                if not code then code = line end
                code = trim(code)
                local key, cmd = code:match("^(%S+)%s+(.+)$")
                if key and cmd then
                    cmd = trim(cmd)
                    if cmd == "script-binding toggle-shortcuts" or cmd == "script-binding open-shortcuts" then
                        local idx = seen_cmd[cmd]
                        if idx then
                            entries[idx].key = entries[idx].key .. ", " .. pretty_key(key)
                        else
                            seen_cmd[cmd] = #entries + 1
                            table.insert(entries, { kind = "item", key = pretty_key(key), desc = friendly_cmd[cmd] })
                        end
                    else
                        local desc = friendly_cmd[cmd] or (comment and trim(comment)) or cmd
                        if cmd:match("^cycle%-values video%-aspect%-override") then
                            desc = "Cycle aspect ratio"
                        end
                        table.insert(entries, { kind = "item", key = pretty_key(key), desc = desc })
                    end
                end
            end
        end
    end
    f:close()
    return entries
end

local function build_ass()
    local entries = parse_input_conf()
    local lines = {
        "{\\an7\\pos(50,35)\\1c&H141414&\\1a&H18&\\3c&H484848&\\3a&H30&\\bord1.5\\shad0\\p1}m 0 0 l 1180 0 l 1180 650 l 0 650{\\p0}",
        "{\\an7\\pos(78,50)\\fs23\\b1\\1c&HFFFFFF&\\bord0\\shad0}Master Player Shortcuts",
        "{\\an7\\pos(78,82)\\fs13\\1c&HBBBBBB&\\bord0\\shad0}Close: Tab, /, ? or Esc    |    Edit file: Shift+K or Cmd+, (relaunch app after saving)",
        "{\\an7\\pos(78,106)\\1c&H444444&\\bord0\\shad0\\p1}m 0 0 l 1124 0 l 1124 1 l 0 1{\\p0}",
        "{\\an7\\pos(636,118)\\1c&H383838&\\bord0\\shad0\\p1}m 0 0 l 1 0 l 1 514 l 0 514{\\p0}",
        "{\\an7\\pos(78,642)\\1c&H444444&\\bord0\\shad0\\p1}m 0 0 l 1124 0 l 1124 1 l 0 1{\\p0}",
        "{\\an7\\pos(78,653)\\fs12\\1c&HAAAAAA&\\bord0\\shad0}Built-in:  i Stats (Shift+I pin)   •   o Progress (Shift+O pin)   •   , Frame Back   •   Shift+BS Undo Seek   •   Shift+T On Top   •   Cmd+0/1/2 Resize",
    }

    local est_h = 0
    for i, e in ipairs(entries) do
        est_h = est_h + ((e.kind == "header") and (i == 1 and 24 or 32) or 20)
    end

    local compact = est_h > 960
    local fs_item = compact and 13 or 15
    local fs_hdr  = compact and 13 or 14
    local h_item  = compact and 16 or 20
    local h_hdr   = compact and 19 or 23
    local h_gap   = compact and 7  or 9

    local total_h = 0
    for i, e in ipairs(entries) do
        total_h = total_h + ((e.kind == "header") and ((i == 1 and 0 or h_gap) + h_hdr) or h_item)
    end

    local col = 1
    local y = 118
    local half_h = total_h / 2
    local used_h = 0

    for _, e in ipairs(entries) do
        local is_top = (y == 118)
        if col == 1 and e.kind == "header" and not is_top and (used_h >= half_h - 35 or y + h_gap + h_hdr + h_item > 634) then
            col = 2
            y = 118
            is_top = true
        elseif col == 1 and not is_top and y + h_item > 634 then
            col = 2
            y = 118
            is_top = true
        end

        local kx = (col == 1) and 78 or 658
        local dx = kx + 175

        if e.kind == "header" then
            if not is_top then y = y + h_gap end
            table.insert(lines, string.format(
                "{\\an7\\pos(%d,%d)\\fs%d\\b1\\1c&HFFCC66&\\bord0\\shad0}%s",
                kx, y, fs_hdr, esc_ass(e.text:upper())
            ))
            y = y + h_hdr
            used_h = used_h + (is_top and h_hdr or (h_hdr + h_gap))
        else
            table.insert(lines, string.format(
                "{\\an7\\pos(%d,%d)\\fs%d\\b1\\1c&HFFFFFF&\\bord0\\shad0}%s",
                kx, y, fs_item, esc_ass(clip(e.key, 19))
            ))
            table.insert(lines, string.format(
                "{\\an7\\pos(%d,%d)\\fs%d\\1c&HD4D4D4&\\bord0\\shad0}%s",
                dx, y, fs_item, esc_ass(clip(e.desc, 38))
            ))
            y = y + h_item
            used_h = used_h + h_item
        end
    end

    return table.concat(lines, "\n")
end

local close_shortcuts

close_shortcuts = function()
    visible = false
    ov:remove()
    mp.remove_key_binding("shortcuts-esc-close")
end

local function toggle_shortcuts()
    if visible then
        close_shortcuts()
    else
        ov.data = build_ass()
        ov:update()
        visible = true
        mp.add_forced_key_binding("ESC", "shortcuts-esc-close", close_shortcuts)
    end
end

mp.add_key_binding(nil, "toggle-shortcuts", toggle_shortcuts)
