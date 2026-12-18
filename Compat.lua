-- AudioSync: Compat
-- The ONLY place that knows which WoW client the addon runs on. Every difference between clients is
-- answered here; the other files ask ns.Compat and never test the client themselves.
--
-- Supported: WoW Forever (Classic rules on the modern client, ## Interface 16xxx) and Retail
-- (## Interface 12xxxx). Both share the modern APIs. Rule of thumb: detect by capability (does the API
-- exist?), not by version.

local _, ns = ...

local Compat = {}
ns.Compat = Compat

local interface = select(4, GetBuildInfo()) or 0

Compat.interface = interface
Compat.isForever = interface >= 16000 and interface < 20000
Compat.isRetail = not Compat.isForever and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
Compat.flavor = Compat.isRetail and "Retail" or Compat.isForever and "Forever" or "Classic"

Compat.GetAddOnMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata

---------------------------------------------------------------------------
-- Audio devices
---------------------------------------------------------------------------

-- The system default output device, from the voice chat device list: key, display name.
-- nil when the list isn't available (voice service not connected, or no such API on this client).
function Compat.GetSystemDefaultOutput()
    if not (C_VoiceChat and C_VoiceChat.GetAvailableOutputDevices) then return nil end
    local ok, devices = pcall(C_VoiceChat.GetAvailableOutputDevices)
    if not ok or type(devices) ~= "table" then return nil end
    for _, device in ipairs(devices) do
        if device.isSystemDefault then
            local name = device.displayName or "?"
            return tostring(device.deviceID or name), name
        end
    end
    return nil
end

-- Every game sound driver, joined into one string (changes when a device is added or removed).
-- nil if unavailable.
function Compat.GetOutputDriverList()
    if not (Sound_GameSystem_GetNumOutputDrivers and Sound_GameSystem_GetOutputDriverNameByIndex) then
        return nil
    end
    local n = Sound_GameSystem_GetNumOutputDrivers() or 0
    if n == 0 then return nil end
    local names = {}
    for i = 0, n - 1 do
        names[#names + 1] = Sound_GameSystem_GetOutputDriverNameByIndex(i) or ""
    end
    return table.concat(names, "\n")
end

-- Does the game send its sound to the system default device (Options > Audio > Output Device)?
function Compat.UsesSystemDefaultOutput()
    return (tonumber(GetCVar("Sound_OutputDriverIndex") or "0") or 0) == 0
end

function Compat.IsSoundEnabled()
    return GetCVar("Sound_EnableAllSound") ~= "0"
end

Compat.CanRestartSound = Sound_GameSystem_RestartSoundSystem ~= nil

function Compat.RestartSound()
    Sound_GameSystem_RestartSoundSystem()
end

---------------------------------------------------------------------------
-- Frames
---------------------------------------------------------------------------

-- A titled panel with a close button: the modern flat panel where it exists, else the classic one.
-- Returns the frame (with .TitleText and .insetTop/.insetSide/.insetBottom) and whether it is modern.
function Compat.CreatePanelFrame(name, title)
    local modern = not (C_XMLUtil and C_XMLUtil.GetTemplateInfo)
        or C_XMLUtil.GetTemplateInfo("DefaultPanelFlatTemplate") ~= nil
    local f = CreateFrame("Frame", name, UIParent, modern and "DefaultPanelFlatTemplate" or "BasicFrameTemplateWithInset")
    f.TitleText = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText
    if not f.TitleText then
        f.TitleText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        f.TitleText:SetPoint("TOP", 0, -5)
    end
    f.TitleText:SetText(title or "")
    if modern then
        local close = CreateFrame("Button", nil, f, "UIPanelCloseButtonDefaultAnchors")
        close:SetScript("OnClick", function() f:Hide() end)
        f.insetTop, f.insetSide, f.insetBottom = 22, 4, 3
    else
        f.insetTop, f.insetSide, f.insetBottom = 24, 6, 5
    end
    return f, modern
end
