-- Optional gamepad feedback. No polling, bindings, CVar changes or external software.
local ADDON, ns = ...
local H = {}
ns.Haptics = H
local last
local keys = {warn="rumbleWarn", expire="rumbleExpire", combat="rumbleCombat", flash="rumbleFlash"}
function H.Available()
    local G = _G.C_GamePad
    if not G or type(G.SetVibration) ~= "function" then
        return false, "Gamepad vibration API unavailable on this client."
    end
    if type(G.IsEnabled) == "function" then
        local ok, enabled = pcall(G.IsEnabled)
        if not ok or (ns.Compat and ns.Compat.IsSecret(enabled)) or enabled ~= true then
            return false, "Enable gamepad support in WoW first."
        end
    end
    return true
end
function H.Pulse(kind, preview)
    local key = keys[kind]
    local s = ns.db and ns.db.alerts
    if not key or not s then return false, "Settings unavailable." end
    if not preview and (not ns.db.enabled or not s.rumble or not s[key]
        or (ns.Pause and ns.Pause.IsPaused())) then return false end
    local available, reason = H.Available()
    if not available then return false, reason end
    local t = GetTime()
    if last and t - last < 1.1 then return false, "Wait a moment between pulses." end
    local n = tonumber(s.rumbleStrength) or 50
    if n ~= n then n = 50 end
    n = math.max(10, math.min(100, n)) / 100
    -- Low motor for advance warnings; high motor for immediate alerts.
    -- The client controls pulse duration. No stop call interrupts other rumble.
    local ok = pcall(C_GamePad.SetVibration, kind == "warn" and "Low" or "High", n)
    if not ok then return false, "The client rejected vibration." end
    last = t
    return true, "Vibration requested; check whether your controller responds."
end
