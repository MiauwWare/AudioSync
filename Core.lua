-- AudioSync: Core
-- When the computer's default audio output device changes (headphones plugged in, a different device chosen
-- in Windows), restart the game's sound system so the sound moves to the new device. Same as typing
-- /run Sound_GameSystem_RestartSoundSystem() yourself.
--
-- The game has no API for "the OS default device changed". What it does have (see Compat.lua):
--   * The voice chat device list marks the system default device. This is the main source: a different
--     default = restart.
--   * The game sound driver list. Used only when the voice chat list isn't available (voice service not
--     connected): a changed list = restart.
-- Checked on the device events (debounced), plus an optional cheap check every few seconds as a safety net
-- in case the client fires no event for a default-only switch (`/async poll off` turns it off).
-- A restart never triggers another one: only a change compared with the last seen device restarts.
-- See CLAUDE.md for the design rules this file must keep.

local ADDON, ns = ...
local Compat = ns.Compat

ns.CREDIT = "Made with love by Miauwware"

ns.DEFAULTS = {
    enabled = true,
    announce = true,      -- one chat line when the sound restarts
    poll = 2,             -- seconds between safety-net checks; 0 = events only
    debug = false,        -- chat line for every device event and check
    showWhatsNew = false, -- opt-in: open the What's new window once after an update (else a chat line)
    changelogWindow = {}, -- What's new window: point, relPoint, x, y, height
    -- lastSeenVersion (no default): the addon version the player last logged in with
}

local db
local lastVoiceKey, lastDriverKey -- last seen value per source (nil = no baseline yet)
local checkPending = false
local ticker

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
    if manual or db.announce then ns.Print(reason) end
end

local function Check(source)
    checkPending = false
    if not db.enabled then return end

    local voiceKey, voiceName = Compat.GetSystemDefaultOutput()
    if voiceKey then
        if lastVoiceKey and voiceKey ~= lastVoiceKey then
            lastVoiceKey = voiceKey
            Debug(("%s: default device is now %s."):format(source, voiceName))
            Restart(("Default audio device changed to |cffffd100%s|r, sound restarted."):format(voiceName))
            return
        end
        lastVoiceKey = voiceKey
        -- Keep the driver baseline current too, so a later fallback doesn't see an old list as a change.
        lastDriverKey = Compat.GetOutputDriverList() or lastDriverKey
        return
    end

    local driverKey = Compat.GetOutputDriverList()
    if driverKey then
        if lastDriverKey and driverKey ~= lastDriverKey then
            lastDriverKey = driverKey
            Debug(source .. ": the list of audio devices changed.")
            Restart("Audio devices changed, sound restarted.")
            return
        end
        lastDriverKey = driverKey
    end
end

-- Device events often come in bursts while Windows switches; check once things have settled.
local function ScheduleCheck(event)
    Debug("Event: " .. event)
    if checkPending or not db.enabled then return end
    checkPending = true
    C_Timer.After(0.5, function() Check(event) end)
end

local function UpdateTicker()
    if ticker then ticker:Cancel(); ticker = nil end
    if db.enabled and (db.poll or 0) > 0 then
        ticker = C_Timer.NewTicker(db.poll, function() if not checkPending then Check("Check") end end)
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local DEVICE_EVENTS = {
    "SOUND_DEVICE_UPDATE",
    "VOICE_CHAT_OUTPUT_DEVICES_UPDATED",
    "VOICE_CHAT_ACTIVE_OUTPUT_DEVICE_UPDATED",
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
end)

ns.RegisterEvent("PLAYER_LOGIN", function()
    for _, event in ipairs(DEVICE_EVENTS) do
        -- pcall: an event this client lacks is skipped instead of raising an error
        pcall(ns.RegisterEvent, event, ScheduleCheck)
    end
    Check("Login") -- baseline: never restarts at login
    UpdateTicker()
end)

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local function OnOff(v) return v and "|cff00ff00on|r" or "|cffff4040off|r" end

local function Status()
    ns.Print(("Automatic restart: %s. Chat message: %s. Safety-net check: %s."):format(
        OnOff(db.enabled), OnOff(db.announce),
        (db.poll or 0) > 0 and ("every " .. db.poll .. " s") or "|cffff4040off|r"))
    local _, voiceName = Compat.GetSystemDefaultOutput()
    if voiceName then
        ns.Print("System default device: |cffffd100" .. voiceName .. "|r")
    else
        ns.Print("The system default device isn't known yet (voice chat not connected); watching the device list instead.")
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
    "/async poll <seconds> | off - safety-net check interval (default 2)",
    "/async debug - toggle showing every device event",
    "/async changelog - what's new",
    "/async whatsnew - toggle opening What's new after an update",
}

function ns.RunCommand(msg)
    if not db then return end
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "" or cmd == "status" then
        Status()
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        if db.enabled then lastVoiceKey, lastDriverKey = nil, nil; Check("Enable") end
        UpdateTicker()
        ns.Print("Automatic restart " .. OnOff(db.enabled) .. ".")
    elseif cmd == "restart" then
        Restart("Sound restarted.", true)
    elseif cmd == "quiet" then
        db.announce = not db.announce
        ns.Print("Chat message on restart " .. OnOff(db.announce) .. ".")
    elseif cmd == "poll" then
        local n = tonumber(arg)
        if arg == "off" or n == 0 then
            db.poll = 0
        elseif n and n >= 1 then
            db.poll = n
        else
            ns.Print("Usage: /async poll <seconds, 1 or more> | off")
            return
        end
        UpdateTicker()
        ns.Print(db.poll > 0 and ("Safety-net check every " .. db.poll .. " s.") or "Safety-net check off (events only).")
    elseif cmd == "debug" then
        db.debug = not db.debug
        ns.Print("Debug " .. OnOff(db.debug) .. ".")
    elseif cmd == "changelog" then
        ns.ToggleChangelog()
    elseif cmd == "whatsnew" then
        db.showWhatsNew = not db.showWhatsNew
        ns.Print("Open What's new after an update " .. OnOff(db.showWhatsNew) .. ".")
    else
        for _, line in ipairs(HELP) do ns.Print(line) end
        ns.Print(("Client: %s (%d). %s"):format(Compat.flavor, Compat.interface, ns.CREDIT))
    end
end

SLASH_AUDIOSYNC1 = "/async"
SLASH_AUDIOSYNC2 = "/audiosync"
SlashCmdList.AUDIOSYNC = ns.RunCommand
