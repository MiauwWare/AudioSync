-- AudioSync: Core
-- When the computer's default audio output device changes (headphones plugged in, a different device chosen
-- in Windows), restart the game's sound system so the sound moves to the new device. Same as typing
-- /run Sound_GameSystem_RestartSoundSystem() yourself.
--
-- The game has no API for "the OS default device changed". What it does have (see Compat.lua):
--   * VOICE_CHAT_OUTPUT_DEVICES_UPDATED: the voice chat service fires it when Windows switches the default
--     device. The device list can't say which device is the default now (its "system default" entry is a
--     fixed pseudo-device), so the event itself is the signal: event = restart.
--   * SOUND_DEVICE_UPDATE + the game sound driver list: a changed list (device added or removed) = restart.
-- No polling: nothing runs between events. Events are debounced (one restart per burst), and events right
-- after a restart are ignored, so a restart can't set off another one.
-- See AGENTS.md for the design rules this file must keep.

local ADDON, ns = ...
local Compat = ns.Compat

ns.CREDIT = "Made with love by Miauwware"

ns.DEFAULTS = {
    enabled = true,
    announce = true,      -- one chat line when the sound restarts
    debug = false,        -- chat line for every device event and check
    showWhatsNew = true,  -- open the What's new window once after an update (off: a chat line)
    changelogWindow = {}, -- What's new window: point, relPoint, x, y, tall (height, once resized)
    -- lastSeenVersion (no default): the addon version the player last logged in with
    -- whatsNewTurnedOn (no default): showWhatsNew was turned on once, for everyone
}

local db
local voiceReady = false   -- voice device list was available at the last check (else the next event is a baseline)
local lastDriverKey        -- last seen game sound driver list (nil = no baseline yet)
local pendingTimer, pendingVoice, pendingDriver
local quietUntil = 0       -- GetTime() before which device events are ignored (they come from our own restart)

local DEBOUNCE = 1         -- seconds of no device events before acting
local QUIET_AFTER_RESTART = 3

local C_Timer = C_Timer

---------------------------------------------------------------------------
-- Utilities
---------------------------------------------------------------------------

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99AudioSync|r: " .. tostring(msg))
end

local function Debug(msg)
    if db and db.debug then ns.Print("|cff999999" .. tostring(msg) .. "|r") end
end

-- Event bus: several files can listen to the same event.
local eventFrame = CreateFrame("Frame")
local handlers = {}

function ns.RegisterEvent(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(handlers[event], fn)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local list = handlers[event]
    if not list then return end
    for i = 1, #list do list[i](event, ...) end
end)

---------------------------------------------------------------------------
-- Restarting
---------------------------------------------------------------------------

local function Restart(reason, manual)
    if not Compat.CanRestartSound then
        ns.Print("This game client can't restart its sound system.")
        return
    end
    if not manual then
        if not Compat.IsSoundEnabled() then
            Debug("Sound is off in the game, no restart.")
            return
        end
        -- The player chose a specific device in the game's Sound options: the system default doesn't matter.
        if not Compat.UsesSystemDefaultOutput() then
            Debug("The game's output device is set to a specific device (not System Default), no restart.")
            return
        end
    end
    Compat.RestartSound()
    quietUntil = GetTime() + QUIET_AFTER_RESTART
    if manual or db.announce then ns.Print(reason) end
end

-- Take the current state as the baseline, without restarting (login, /async on).
local function Baseline()
    voiceReady = Compat.HasVoiceOutputDevices()
    lastDriverKey = Compat.GetOutputDriverList()
end

local function Check()
    pendingTimer = nil
    local voice, driver = pendingVoice, pendingDriver
    pendingVoice, pendingDriver = false, false
    if not db.enabled then return end

    local wasVoiceReady = voiceReady
    voiceReady = Compat.HasVoiceOutputDevices()
    local driverKey = Compat.GetOutputDriverList()
    local driversChanged = driver and lastDriverKey ~= nil and driverKey ~= nil and driverKey ~= lastDriverKey
    lastDriverKey = driverKey or lastDriverKey

    if driversChanged then
        Restart("Audio devices changed, sound restarted.")
    elseif voice and wasVoiceReady and voiceReady then
        Restart("Default audio device changed, sound restarted.")
    elseif voice then
        Debug("Voice chat device list just became available: baseline, no restart.")
    else
        Debug("No device change.")
    end
end

-- Device events come in bursts while Windows switches; act once they have settled.
local function OnDeviceEvent(event)
    if not db.enabled then return end
    if GetTime() < quietUntil then
        Debug("Event: " .. event .. " (right after a restart, ignored)")
        return
    end
    Debug("Event: " .. event)
    if event == "SOUND_DEVICE_UPDATE" then pendingDriver = true else pendingVoice = true end
    if pendingTimer then pendingTimer:Cancel() end
    pendingTimer = C_Timer.NewTimer(DEBOUNCE, Check)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local DEVICE_EVENTS = {
    "SOUND_DEVICE_UPDATE",
    "VOICE_CHAT_OUTPUT_DEVICES_UPDATED",
}

ns.RegisterEvent("ADDON_LOADED", function(_, name)
    if name ~= ADDON then return end
    ns.isNewInstall = AudioSyncDB == nil
    AudioSyncDB = AudioSyncDB or {}
    db = AudioSyncDB
    ns.db = db
    for k, v in pairs(ns.DEFAULTS) do
        if db[k] == nil then db[k] = type(v) == "table" and CopyTable(v) or v end
    end
    -- showWhatsNew was off by default at first, and that "off" is saved for everyone who has the addon.
    -- Turn it on once; a player who turns it off after this keeps it off.
    if not db.whatsNewTurnedOn then db.whatsNewTurnedOn, db.showWhatsNew = true, true end
    db.poll = nil -- removed setting (the safety-net check is gone)
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    for _, event in ipairs(DEVICE_EVENTS) do
        -- pcall: an event this client lacks is skipped instead of raising an error
        pcall(ns.RegisterEvent, event, OnDeviceEvent)
    end
    Baseline() -- never restarts at login
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function OnOff(v) return v and "|cff00ff00on|r" or "|cffff4040off|r" end

local function Status()
    ns.Print(("Automatic restart: %s. Chat message: %s."):format(OnOff(db.enabled), OnOff(db.announce)))
    if not Compat.HasVoiceOutputDevices() then
        ns.Print("Voice chat isn't connected yet, so for now only adding or removing a device is noticed "
            .. "(not switching the default in Windows).")
    end
    if not Compat.UsesSystemDefaultOutput() then
        ns.Print("Note: the game's Sound options use a specific device, not System Default, so AudioSync won't restart. "
            .. "Choose System Default there to let it follow your computer.")
    end
end

local HELP = {
    "/async - status",
    "/async on | off - turn the automatic restart on or off",
    "/async restart - restart the game's sound now",
    "/async quiet - toggle the chat message on restart",
    "/async debug - toggle showing every device event",
    "/async changelog - what's new",
    "/async whatsnew - toggle opening What's new after an update",
    "/async kofi - buy me a coffee on Ko-fi",
}

function ns.RunCommand(msg)
    if not db then return end
    local cmd = (msg or ""):lower():match("^%s*(%S*)")
    if cmd == "" or cmd == "status" then
        Status()
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        if db.enabled then Baseline() end
        ns.Print("Automatic restart " .. OnOff(db.enabled) .. ".")
    elseif cmd == "restart" then
        Restart("Sound restarted.", true)
    elseif cmd == "quiet" then
        db.announce = not db.announce
        ns.Print("Chat message on restart " .. OnOff(db.announce) .. ".")
    elseif cmd == "debug" then
        db.debug = not db.debug
        ns.Print("Debug " .. OnOff(db.debug) .. ".")
    elseif cmd == "changelog" then
        ns.ToggleChangelog()
    elseif cmd == "whatsnew" then
        db.showWhatsNew = not db.showWhatsNew
        ns.Print("Open What's new after an update " .. OnOff(db.showWhatsNew) .. ".")
    elseif cmd == "kofi" or cmd == "ko-fi" then
        ns.ShowSupport()
    else
        for _, line in ipairs(HELP) do ns.Print(line) end
        ns.Print(("Client: %s (%d). %s"):format(Compat.flavor, Compat.interface, ns.CREDIT))
    end
end

SLASH_AUDIOSYNC1 = "/async"
SLASH_AUDIOSYNC2 = "/audiosync"
SlashCmdList.AUDIOSYNC = ns.RunCommand
