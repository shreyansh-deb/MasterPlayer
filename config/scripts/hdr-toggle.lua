local modes = {
    { name = "HDR Boost",   csp = "auto",       prim = "auto",    trc = "auto", tm = "spline",   peak = "140",  pct = 99.5,   cr = 0.3, brightness = 0, contrast = 6,  gamma = 6,  sat = 6  },
    { name = "Full Bright", csp = "auto",       prim = "auto",    trc = "auto", tm = "bt.2390",  peak = "100",  pct = 99.0,   cr = 0.4, brightness = 3, contrast = 16, gamma = 12, sat = 14 },
    { name = "SDR",         csp = "auto",       prim = "auto",    trc = "auto", tm = "bt.2446a", peak = "203",  pct = 99.995, cr = 0.0, brightness = 0, contrast = 0,  gamma = 0,  sat = 0  },
    { name = "IINA HDR",    csp = "bt.2100-pq", prim = "bt.2020", trc = "pq",   tm = "auto",     peak = "auto", pct = 99.995, cr = 0.0, brightness = 0, contrast = 0,  gamma = 0,  sat = 0  },
}

local idx = 4
local last_switch = 0

mp.register_event("file-loaded", function()
    local g = mp.get_property("video-params/gamma")
    if g == "pq" or g == "hlg" then
        idx = 4
    elseif g ~= nil then
        idx = 3
    end
end)

local function cycle_picture_mode()
    local prev = modes[idx]
    local next_idx = (idx % #modes) + 1
    local m = modes[next_idx]

    local now = mp.get_time()
    local cooldown = (m.csp ~= prev.csp) and 0.6 or 0.25
    if (now - last_switch) < cooldown then return end
    last_switch = now
    idx = next_idx

    if m.csp ~= prev.csp then
        mp.set_property("cocoa-cb-output-csp", m.csp)
    end
    mp.set_property("target-prim", m.prim)
    mp.set_property("target-trc", m.trc)
    mp.set_property("tone-mapping", m.tm)
    mp.set_property("target-peak", m.peak)
    mp.set_property_number("hdr-peak-percentile", m.pct)
    mp.set_property_number("hdr-contrast-recovery", m.cr)
    mp.set_property_number("brightness", m.brightness)
    mp.set_property_number("contrast", m.contrast)
    mp.set_property_number("gamma", m.gamma)
    mp.set_property_number("saturation", m.sat)
    mp.osd_message(m.name, 1.5)
end

mp.add_key_binding(nil, "toggle-hdr", cycle_picture_mode)
