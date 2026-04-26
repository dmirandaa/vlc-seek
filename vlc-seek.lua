--[[
  vlc-seek.lua — VLC Quick Seek Extension
  Adds menu items (Forward / Backward) and a settings dialog with a
  configurable seek amount that is persisted across VLC restarts.

  Install:
    Copy this file to your VLC extensions folder:
      Windows : %APPDATA%\vlc\lua\extensions\
      macOS   : ~/Library/Application Support/org.videolan.vlc/lua/extensions/
      Linux   : ~/.local/share/vlc/lua/extensions/
    Then restart VLC and enable via: View > Quick Seek

  Interface buttons:
    After enabling, two items appear under View > Quick Seek:
      • Forward Xs   — seeks forward by the configured amount
      • Backward Xs  — seeks backward by the configured amount
    A third item ("Settings") opens the dialog where you can change and
    save the seek amount permanently.
--]]

-- ─── Constants ───────────────────────────────────────────────────────────────

local DEFAULT_SEEK_SEC = 60
local CONFIG_FILE      = "vlc-seek.conf"

-- ─── State ───────────────────────────────────────────────────────────────────

local seek_seconds = DEFAULT_SEEK_SEC  -- active (possibly unsaved) value
local dlg          = nil               -- settings dialog handle
local w_seconds    = nil               -- text-input widget
local w_status     = nil               -- status label widget

-- ─── Required VLC callbacks ───────────────────────────────────────────────────

function descriptor()
    return {
        title        = "Quick Seek",
        version      = "1.1.0",
        author       = "Daniel Miranda",
        url          = "https://github.com/dmirandaa/vlc-seek",
        description  = "Seek forward or backward by a configurable number of seconds. "
                     .. "Use the menu items for one-click seeking; open Settings to "
                     .. "change and persist the seek amount.",
        capabilities = {}
    }
end

function activate()
    seek_seconds = load_seek_seconds()
    create_dialog()
end

function deactivate()
    if dlg then
        dlg:delete()
        dlg = nil
    end
end

function close()
    deactivate()
end

-- ─── Menu items (View > Quick Seek > …) ───────────────────────────────────────

--- VLC calls this to build the extension's menu entries (View > Quick Seek > …).
function menu()
    local s = tostring(seek_seconds)
    return {
        "Forward "  .. s .. "s",   -- id 1
        "Backward " .. s .. "s",   -- id 2
        "Settings",                 -- id 3
    }
end

--- VLC calls this when the user clicks a menu entry.
function trigger_menu(id)
    if id == 1 then
        on_forward()
    elseif id == 2 then
        on_backward()
    elseif id == 3 then
        -- Re-open (or show) the settings dialog
        if not dlg then
            create_dialog()
        else
            dlg:show()
        end
    end
end

-- ─── Settings dialog ─────────────────────────────────────────────────────────

function create_dialog()
    dlg = vlc.dialog("Quick Seek")

    -- Row 1: seek amount input
    dlg:add_label("<b>Seek by:</b>", 1, 1, 1, 1)
    w_seconds = dlg:add_text_input(tostring(seek_seconds), 2, 1, 1, 1)
    dlg:add_label("seconds", 3, 1, 1, 1)

    -- Row 2: action buttons
    dlg:add_button("Backward", on_backward, 1, 2, 1, 1)
    dlg:add_button("Save",     on_save,     2, 2, 1, 1)
    dlg:add_button("Forward",  on_forward,  3, 2, 1, 1)

    -- Row 3: status / feedback line
    w_status = dlg:add_label("Loaded: " .. seek_seconds .. "s", 1, 3, 3, 1)

    dlg:show()
end

-- ─── Button handlers ─────────────────────────────────────────────────────────

function on_forward()
    seek(get_dialog_seconds())
end

function on_backward()
    seek(-get_dialog_seconds())
end

--- Persists whatever is currently in the input field.
function on_save()
    local val = get_dialog_seconds()
    seek_seconds = val
    save_seek_seconds(val)
    set_status("Saved: " .. val .. "s")
end

-- ─── Core logic ───────────────────────────────────────────────────────────────

--- Returns seconds from the dialog input, or the persisted value as fallback.
function get_dialog_seconds()
    local text = w_seconds and w_seconds:get_text() or tostring(seek_seconds)
    local val  = tonumber(text)
    if not val or val <= 0 then
        set_status("Invalid value — using " .. seek_seconds .. "s")
        return seek_seconds
    end
    return val
end

--- Seeks the current input by `delta_sec` seconds (negative = backward).
function seek(delta_sec)
    local input = vlc.object.input()
    if not input then
        set_status("No media playing")
        return
    end

    -- VLC Lua time values are in microseconds
    local current_us = vlc.var.get(input, "time")
    local length_us  = vlc.var.get(input, "length")
    local new_us     = current_us + (delta_sec * 1000000)

    -- Clamp to valid range
    if new_us < 0 then
        new_us = 0
    elseif length_us > 0 and new_us > length_us then
        new_us = length_us
    end

    vlc.var.set(input, "time", new_us)

    local direction = delta_sec >= 0 and "+" or ""
    set_status(direction .. delta_sec .. "s  →  " .. format_time(new_us))
end

-- ─── Persistence ─────────────────────────────────────────────────────────────

function get_config_path()
    return vlc.config.userdatadir() .. "/" .. CONFIG_FILE
end

function load_seek_seconds()
    local f = io.open(get_config_path(), "r")
    if f then
        local val = tonumber(f:read("*l"))
        f:close()
        if val and val > 0 then
            return val
        end
    end
    return DEFAULT_SEEK_SEC
end

function save_seek_seconds(val)
    local f = io.open(get_config_path(), "w")
    if f then
        f:write(tostring(val) .. "\n")
        f:close()
    else
        vlc.msg.warn("[vlc-seek] Could not write config: " .. get_config_path())
    end
end

-- ─── Helpers ─────────────────────────────────────────────────────────────────

--- Formats microseconds as h:mm:ss or m:ss.
function format_time(us)
    local total_s = math.floor(us / 1000000)
    local h = math.floor(total_s / 3600)
    local m = math.floor((total_s % 3600) / 60)
    local s = total_s % 60
    if h > 0 then
        return string.format("%d:%02d:%02d", h, m, s)
    else
        return string.format("%d:%02d", m, s)
    end
end

--- Updates the status label; also logs to VLC's debug log.
function set_status(msg)
    if w_status then
        w_status:set_text(msg)
    end
    vlc.msg.dbg("[vlc-seek] " .. msg)
end
