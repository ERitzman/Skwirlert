-- Skwirlert 0.9.6: configurable perimeter pulses for readable self aura transitions.
-- Reuses the engine's safe player aura snapshot; no idle polling or combat actions.
local _, ns = ...
local C = ns.Compat
local Flash = {}
ns.ScreenFlash = Flash
local ID = 17941
local colors = { shadow = {0.63, 0.19, 1}, aspect = {1, 0.43, 0.06} }
local keys = { shadow = "shadowFlashColor", aspect = "aspectFlashColor" }

local function channel(n, fallback)
    if type(n) ~= "number" or n ~= n then return fallback end
    return math.max(0, math.min(1, n))
end

-- Saved independently in each profile. Return a clean RGB copy.
function Flash.GetColor(kind, profile)
    local default = colors[kind]
    if not default then return nil end
    profile = profile or ns.db
    local value = profile and profile.alerts and profile.alerts[keys[kind]]
    if type(value) ~= "table" then value = default end
    return {channel(value[1], default[1]), channel(value[2], default[2]), channel(value[3], default[3])}
end

function Flash.SetColor(kind, r, g, b, profile)
    local default = colors[kind]
    profile = profile or ns.db
    if not default or not profile or not profile.alerts then return false end
    profile.alerts[keys[kind]] = {channel(r, default[1]), channel(g, default[2]), channel(b, default[3])}
    return true
end

function Flash.ResetColor(kind)
    local c = colors[kind]
    if c then return Flash.SetColor(kind, c[1], c[2], c[3]) end
    return false
end

-- Use Blizzard's native picker, with a guarded legacy branch for older clients.
-- Capture the original profile so switching profiles while the picker is open
-- cannot accidentally overwrite the new profile. Cancel restores the old color.
function Flash.PickValue(original, apply, changed)
    local picker = _G.ColorPickerFrame
    if not picker or not original then
        if ns.Print then ns.Print("Color picker is not available in this client.") end
        return false
    end
    local function update()
        local r, g, b = picker:GetColorRGB()
        apply(r, g, b)
        if changed then changed() end
    end
    local function cancel()
        apply(original[1], original[2], original[3])
        if changed then changed() end
    end
    if picker.SetupColorPickerAndShow then
        picker:SetupColorPickerAndShow({r=original[1],g=original[2],b=original[3],hasOpacity=false,swatchFunc=update,cancelFunc=cancel})
        return true
    end
    if picker.SetColorRGB and picker.Show and picker.Hide then
        picker:Hide()
        picker.func, picker.opacityFunc, picker.cancelFunc = nil, nil, nil
        picker.hasOpacity = false
        picker.previousValues = {original[1], original[2], original[3]}
        picker:SetColorRGB(original[1], original[2], original[3])
        picker.func, picker.cancelFunc = update, cancel
        picker:Show()
        return true
    end
    if ns.Print then ns.Print("Color picker is not available in this client.") end
    return false
end

function Flash.PickColor(kind, changed)
    local profile = ns.db
    local original = Flash.GetColor(kind, profile)
    return Flash.PickValue(original, function(r,g,b) Flash.SetColor(kind,r,g,b,profile) end, changed)
end

local frame, elapsed, last, active
local present
local DURATION, PEAK, MIN_GAP = 0.8, 0.75, 1.1
-- Non-overlapping perimeter strips fade inward. The central viewport has no tint.
local BAND_WIDTH = 6
local BAND_ALPHA = {1, 0.79, 0.57, 0.36, 0.18, 0.06}
local edges = {}

local function tintEdges(c)
    for _, edge in ipairs(edges) do
        edge.texture:SetColorTexture(c[1], c[2], c[3], edge.alpha)
    end
end

local function addEdge(alpha, point1, x1, y1, point2, x2, y2)
    local t = frame:CreateTexture(nil, "BACKGROUND")
    t:SetPoint("TOPLEFT", frame, point1, x1, y1)
    t:SetPoint("BOTTOMRIGHT", frame, point2, x2, y2)
    edges[#edges+1] = {texture=t, alpha=alpha}
end

local function allowed()
    return ns.db and ns.db.enabled and not (ns.Pause and ns.Pause.IsPaused())
end

local function create()
    if frame then return end
    local CreateFrame = ns.SafeFrameFactory("ScreenFlash")
    frame = CreateFrame("Frame", "SkwirlertScreenFlash", UIParent)
    frame:SetAllPoints(UIParent)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    for i, alpha in ipairs(BAND_ALPHA) do
        local outer, inner = (i-1)*BAND_WIDTH, i*BAND_WIDTH
        -- Full top and bottom strips; sides stop at their corners.
        addEdge(alpha, "TOPLEFT", outer, -outer, "TOPRIGHT", -outer, -inner)
        addEdge(alpha, "BOTTOMLEFT", outer, inner, "BOTTOMRIGHT", -outer, outer)
        addEdge(alpha, "TOPLEFT", outer, -inner, "BOTTOMLEFT", inner, inner)
        addEdge(alpha, "TOPRIGHT", -inner, -inner, "BOTTOMRIGHT", -outer, inner)
    end

    frame:SetAlpha(0)
    frame:Hide()
    frame:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed >= DURATION then
            self:SetAlpha(0)
            self:Hide()
            active = nil
            return
        end
        -- Quick smooth rise, then fade. One pulse, never a strobe.
        local strength = elapsed < 0.08 and elapsed / 0.08 or (DURATION - elapsed) / (DURATION - 0.08)
        self:SetAlpha(PEAK * math.max(0, strength))
    end)
end

function Flash.Show(kind, preview, override)
    local c = override or Flash.GetColor(kind)
    if not c then return false end
    if not preview then
        if not allowed() or not ns.db.alerts then return false end
        if kind == "shadow" and not ns.db.alerts.shadowFlash then return false end
        if kind == "aspect" and not ns.db.alerts.aspectFlash then return false end
    end
    create()
    local t = GetTime()
    if last and t - last < MIN_GAP then
        -- Shadow Trance has priority over an orange pulse already in progress.
        if kind == "shadow" and active == "aspect" and frame:IsShown() then
            tintEdges(c)
            active = kind
            if not preview and ns.Haptics then ns.Haptics.Pulse("flash") end
            return true
        end
        return false
    end
    last, elapsed, active = t, 0, kind
    tintEdges(c)
    frame:SetAlpha(0)
    frame:Show()
    if not preview and ns.Haptics then ns.Haptics.Pulse("flash") end
    return true
end

-- True if we have positive evidence, false if a complete readable snapshot
-- shows absence, nil if the client restricts the aura. Unknown never rearms.
local function detect(snap)
    if snap then
        local name = C.SpellName(ID)
        if snap.byId[ID] or snap.byName["shadow trance"] or
            (name and snap.byName[name:lower()]) then return true end
    end
    -- A positive result from the supported direct lookup can still be usable
    -- when another aura in the same snapshot was hidden.
    local U = _G.C_UnitAuras
    if U and U.GetPlayerAuraBySpellID then
        local ok, aura = pcall(U.GetPlayerAuraBySpellID, ID)
        if ok and not C.IsSecret(aura) and type(aura) == "table" then
            if C.Num(aura.spellId) == ID or C.Str(aura.name) == "Shadow Trance" then return true end
        end
    end
    if snap and not snap.hidden and C.AuraSecret(ID) ~= true then return false end
    return nil
end

local ruleStates = setmetatable({}, {__mode="k"})
local currentProfile
local function wants(trigger, state)
    return trigger == "both" or (state and trigger == "gain") or (not state and trigger == "loss")
end

function Flash.Rules()
    return ns.db.alerts.flashRules
end

function Flash.CycleTrigger(value)
    return value == "gain" and "loss" or value == "loss" and "both" or "gain"
end

function Flash.TriggerLabel(value)
    return value == "loss" and "Falls off" or value == "both" and "Both" or "Applied"
end

function Flash.NewRule()
    return {aura="", kind="buff", trigger="gain", enabled=true, color={0.63,0.19,1}}
end

local function ruleState(rule, snap)
    if not snap then return nil end
    local id = tonumber(rule.aura)
    if id then
        if snap.byId[id] then return true end
        if C.AuraSecret(id) == true then return nil end
    elseif snap.byName[rule.aura:lower()] then return true end
    if not snap.hidden and not (id and snap.missingId) and not (not id and snap.missingName) then return false end
    return nil
end

function Flash.Observe(snap, baseline)
    if not ns.db or not ns.db.alerts then return end
    if currentProfile ~= ns.db then
        currentProfile = ns.db
        ruleStates = setmetatable({}, {__mode="k"})
        present = nil
        baseline = true
    end
    local state = detect(snap)
    if state ~= nil then
        local prior = present
        present = state
        if not baseline and ((state and prior ~= true) or (not state and prior == true))
            and wants(ns.db.alerts.shadowFlashTrigger or "gain", state) then
            Flash.Show("shadow")
        end
    end
    local debuffs
    for _, rule in ipairs(Flash.Rules()) do
        if rule.enabled then
            if rule.kind == "debuff" and not debuffs then debuffs = C.SnapshotPlayerDebuffs() end
            local ownSnapshot = rule.kind == "debuff" and debuffs or snap
            local observed = ruleState(rule, ownSnapshot)
            if observed ~= nil then
                local previous = ruleStates[rule]
                ruleStates[rule] = observed
                if not baseline and previous ~= nil and previous ~= observed and wants(rule.trigger, observed) then
                    Flash.Show("custom",false,rule.color)
                end
            end
        else
            ruleStates[rule] = nil
        end
    end
end

-- Establish a silent baseline after editing rules; later known transitions alert.
function Flash.PrimeRules()
    Flash.Observe(C.SnapshotPlayerBuffs(), true)
end

-- Seed pre-existing auras silently on login; normal scans handle future gains.
ns.RegisterInit(function()
    Flash.Observe(C.SnapshotPlayerBuffs(), true)
end)