local function open_shortcuts()
    local path = mp.command_native({"expand-path", "~~/input.conf"})
    mp.osd_message("Opening shortcuts (reopen player after saving)", 2.5)
    mp.command_native_async({
        name = "subprocess",
        playback_only = false,
        detach = true,
        args = {"/usr/bin/open", "-e", path}
    })
end

mp.add_key_binding(nil, "open-shortcuts", open_shortcuts)
