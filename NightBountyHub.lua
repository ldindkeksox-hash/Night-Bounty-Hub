--[[
    Nidal Bounty Hub — clean-room Auto Bounty starter
    Separate project; does not modify Nidal Hub.

    This is an executor-side prototype for Blox Fruits. Roblox updates and
    server-side combat validation can change the behaviour of game remotes.
    Test with the automation paused first. No in-game runtime test is claimed.
]]

repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local ENV = _G
pcall(function()
    if type(getgenv) == "function" then
        local genv = getgenv()
        if type(genv) == "table" then ENV = genv end
    end
end)

if type(ENV.__NightBountyRuntime) == "table" and type(ENV.__NightBountyRuntime.Stop) == "function" then
    pcall(ENV.__NightBountyRuntime.Stop)
end

local Runtime = {
    Alive = true,
    Connections = {},
    Threads = {},
    Flight = {},
    SavedCollision = setmetatable({}, { __mode = "k" }),
}
ENV.__NightBountyRuntime = Runtime

local function TrackConnection(connection)
    if connection then Runtime.Connections[#Runtime.Connections + 1] = connection end
    return connection
end

local function TrackThread(thread)
    if thread then Runtime.Threads[#Runtime.Threads + 1] = thread end
    return thread
end

local function Alive()
    return Runtime.Alive and ENV.__NightBountyRuntime == Runtime
end

local function SafeCall(callback, ...)
    local ok, a, b, c = pcall(callback, ...)
    if not ok then
        warn("[Nidal Bounty] " .. tostring(a))
        return false, a
    end
    return true, a, b, c
end

local Settings = {
    -- Match the supplied launch config: begin hunting as soon as the menu loads.
    AutoBounty = true,
    SpectateTarget = true,
    GravityTP = true,
    AutoAttack = false,
    FastAttack = false,
    FruitM1 = false,
    VoidFruitM1 = false,
    Dragonstorm = false,
    AutoSkills = true,
    SkillKeys = {
        Melee = { "C", "X", "Z" },
        Sword = { "X", "Z" },
        ["Blox Fruit"] = { "C", "V", "X", "Z" },
        Gun = { "X", "Z" },
    },
    Hold = {
        Melee = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
        Sword = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
        ["Blox Fruit"] = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
        Gun = { Z = 0.1, X = 0.1, C = 0.1, V = 0.1, F = 0.1 },
    },
    V4Only = { Melee = false, Sword = false, ["Blox Fruit"] = false, Gun = false },
    AutoPVP = true,
    AutoHaki = true,
    AutoKen = true,
    AutoV3 = true,
    AutoV4 = false,
    WalkOnWater = true,
    FPSBoost = true,
    AimM1 = true,
    AimSkills = true,
    AimPrediction = true,
    Aim360 = true,
    AimMethod = "Closest Player",
    AimTargetPlayers = true,
    AimTeamCheck = false,
    AimSkillKeys = { Z = true, X = true, C = true, V = true, F = true },
    AutoSoru = true,
    AutoFlee = true,
    FleeHP = 20,
    GravityFleeRecoverHP = 90,
    ESP = true,
    ESP_ShowName = true,
    ESP_ShowLevel = true,
    ESP_ShowHealth = true,
    ESP_ShowDistance = true,
    ESP_ShowPVP = true,
    ESP_FontSize = 8,
    TargetLockSeconds = 98,
    TargetSkipSeconds = 120,
    MaxTargetDistance = 30000,
    MaxLevelGap = 700,
    ChaseSpeed = 250,
    AttackRange = 35,
    M1Interval = 1.2,
    HoldWeapon = "Melee",
    SelectTeam = "Pirates",
    AutoEquip = true,
    ServerRegion = "Random",
    HopPlayerRange = "1-12",
    HopBountyRange = ">3m",
    ServerMinPlayers = 1,
    ServerMaxPlayers = 12,
    MaxStaySeconds = 360,
    AutoHop = true,
    AutoLoadConfig = true,
    AutoSaveConfig = true,
}

-- Import the supplied RJRHub getgenv().Config keys without changing this menu's UI.
do
    local external = ENV.Config
    if type(external) == "table" then
        local direct = {
            "AutoBounty", "AutoHaki", "AutoKen", "AutoSoru", "AutoV3",
            "AutoLoadConfig", "AutoSaveConfig", "Dragonstorm", "ESP",
            "ESP_FontSize", "ESP_ShowDistance", "ESP_ShowHealth", "ESP_ShowLevel",
            "ESP_ShowName", "ESP_ShowPVP", "FPSBoost", "FastAttack", "FruitM1",
            "GravityTP", "HoldWeapon", "HopBountyRange", "HopPlayerRange",
            "MaxStaySeconds", "SelectTeam", "ServerRegion", "VoidFruitM1",
        }
        for _, key in ipairs(direct) do
            if external[key] ~= nil and type(external[key]) == type(Settings[key]) then
                Settings[key] = external[key]
            end
        end
        if type(external.AutoEnablePVP) == "boolean" then Settings.AutoPVP = external.AutoEnablePVP end
        if type(external.AutoFlee) == "boolean" then Settings.AutoFlee = external.AutoFlee end
        if type(external.AutoFleeHP) == "number" then Settings.FleeHP = math.clamp(external.AutoFleeHP, 1, 100) end
        if type(external.GravityFleeRecoverHP) == "number" then
            Settings.GravityFleeRecoverHP = math.clamp(external.GravityFleeRecoverHP, 1, 100)
        end
        if type(external.LockTime) == "number" then
            Settings.TargetLockSeconds = math.clamp(external.LockTime, 30, 600)
        end
        if type(external.WaterWalk) == "boolean" then Settings.WalkOnWater = external.WaterWalk end
        if type(external.MeleeSkills) == "table" then Settings.SkillKeys.Melee = table.clone(external.MeleeSkills) end
        if type(external.SwordSkills) == "table" then Settings.SkillKeys.Sword = table.clone(external.SwordSkills) end
        if type(external.FruitSkills) == "table" then Settings.SkillKeys["Blox Fruit"] = table.clone(external.FruitSkills) end
        if type(external.GunSkills) == "table" then Settings.SkillKeys.Gun = table.clone(external.GunSkills) end
        if type(external.Hold) == "table" then
            for weapon, holds in pairs(external.Hold) do
                local target = Settings.Hold[weapon]
                if type(holds) == "table" and type(target) == "table" then
                    for key, value in pairs(holds) do
                        if target[key] ~= nil and type(value) == "number" then
                            target[key] = math.clamp(value, 0.1, 1)
                        end
                    end
                end
            end
        end
        if type(external.V4Only) == "table" then
            for weapon, value in pairs(external.V4Only) do
                if Settings.V4Only[weapon] ~= nil and type(value) == "boolean" then
                    Settings.V4Only[weapon] = value
                end
            end
        end
    end
end

-- Persistent settings, following Nidal Hub's JSON-file + autosave pattern.
-- AutoBounty itself is deliberately transient: the script always launches paused.
local CONFIG_FILE = "NidalBountyHub.json"
local PERSISTED_SETTING_KEYS = {
    "SpectateTarget",
    "GravityTP",
    "AutoAttack",
    "FastAttack",
    "FruitM1",
    "VoidFruitM1",
    "Dragonstorm",
    "AutoSkills",
    "SkillKeys",
    "Hold",
    "V4Only",
    "FPSBoost",
    "AutoLoadConfig",
    "AutoSaveConfig",
    "GravityFleeRecoverHP",
    "MaxStaySeconds",
    "HopPlayerRange",
    "HopBountyRange",
    "ServerMinPlayers",
    "ESP_ShowName",
    "ESP_ShowLevel",
    "ESP_ShowHealth",
    "ESP_ShowDistance",
    "ESP_ShowPVP",
    "ESP_FontSize",
    "AutoPVP",
    "AutoHaki",
    "AutoKen",
    "AutoV3",
    "AutoV4",
    "WalkOnWater",
    "AimM1",
    "AimSkills",
    "AimPrediction",
    "Aim360",
    "AimMethod",
    "AimTargetPlayers",
    "AimTeamCheck",
    "AimSkillKeys",
    "AutoSoru",
    "AutoFlee",
    "ESP",
    "FleeHP",
    "TargetLockSeconds",
    "TargetSkipSeconds",
    "MaxTargetDistance",
    "MaxLevelGap",
    "ChaseSpeed",
    "AttackRange",
    "M1Interval",
    "HoldWeapon",
    "AutoEquip",
    "ServerRegion",
    "ServerMaxPlayers",
    "AutoHop",
}

local ConfigReady = false
local ConfigDirty = false
local ConfigSaving = false
local ConfigWarningShown = false
local LastConfigFingerprint = nil

local NumericSettingLimits = {
    FleeHP = { 1, 100 },
    GravityFleeRecoverHP = { 1, 100 },
    ESP_FontSize = { 8, 28 },
    MaxStaySeconds = { 60, 1800 },
    ServerMinPlayers = { 1, 20 },
    TargetLockSeconds = { 30, 600 },
    TargetSkipSeconds = { 120, 300 },
    MaxTargetDistance = { 100, 100000 },
    MaxLevelGap = { 0, 10000 },
    ChaseSpeed = { 80, 250 },
    AttackRange = { 25, 35 },
    M1Interval = { 1.2, 2.50 },
    ServerMaxPlayers = { 1, 20 },
}

local function DeepCopyConfigValue(value, depth)
    if type(value) ~= "table" then return value end
    depth = depth or 0
    if depth >= 5 then return nil end
    local copy = {}
    for key, child in pairs(value) do
        if type(key) == "string" or type(key) == "number" then
            local childType = type(child)
            if childType == "boolean" or childType == "string" or childType == "number" then
                copy[key] = child
            elseif childType == "table" then
                local nested = DeepCopyConfigValue(child, depth + 1)
                if nested then copy[key] = nested end
            end
        end
    end
    return copy
end

local function CollectSettingsConfig()
    local saved = {}
    for _, key in ipairs(PERSISTED_SETTING_KEYS) do
        local value = Settings[key]
        if type(value) == "table" then
            saved[key] = DeepCopyConfigValue(value)
        elseif type(value) == "boolean" or type(value) == "number" or type(value) == "string" then
            saved[key] = value
        end
    end
    return { Version = 1, Settings = saved }
end

local function ValidateAndApplySetting(key, value)
    local current = Settings[key]
    if current == nil then return end

    if key == "AimSkillKeys" then
        if type(value) ~= "table" then return end
        local validKeys = { Z = true, X = true, C = true, V = true, F = true }
        local updated = DeepCopyConfigValue(current)
        for skillKey in pairs(validKeys) do
            if type(value[skillKey]) == "boolean" then
                updated[skillKey] = value[skillKey]
            end
        end
        Settings[key] = updated
        return
    elseif key == "SkillKeys" then
        if type(value) ~= "table" then return end
        local allowed = { Z = true, X = true, C = true, V = true, F = true }
        local updated = DeepCopyConfigValue(current)
        for weaponTip, list in pairs(value) do
            if type(list) == "table" and type(updated[weaponTip]) == "table" then
                local clean = {}
                for _, skillKey in ipairs(list) do
                    if type(skillKey) == "string" and allowed[skillKey] and not table.find(clean, skillKey) then
                        table.insert(clean, skillKey)
                    end
                end
                updated[weaponTip] = clean
            end
        end
        Settings[key] = updated
        return
    elseif key == "V4Only" then
        if type(value) ~= "table" then return end
        local updated = DeepCopyConfigValue(current)
        for weaponTip in pairs(updated) do
            if type(value[weaponTip]) == "boolean" then updated[weaponTip] = value[weaponTip] end
        end
        Settings[key] = updated
        return
    elseif key == "Hold" then
        if type(value) ~= "table" then return end
        local updated = DeepCopyConfigValue(current)
        for weaponTip, holds in pairs(value) do
            if type(holds) == "table" and type(updated[weaponTip]) == "table" then
                for skillKey, duration in pairs(holds) do
                    if updated[weaponTip][skillKey] ~= nil and tonumber(duration) then
                        updated[weaponTip][skillKey] = math.clamp(math.floor(tonumber(duration) * 10 + 0.5) / 10, 0.1, 1)
                    end
                end
            end
        end
        Settings[key] = updated
        return
    end

    if type(value) ~= type(current) then return end

    if type(value) == "number" then
        if value ~= value or value == math.huge or value == -math.huge then return end
        local limits = NumericSettingLimits[key]
        if limits then value = math.clamp(value, limits[1], limits[2]) end
    elseif type(value) == "string" then
        if #value > 48 then return end
        if key == "AimMethod" and value ~= "Closest Player" and value ~= "Selected Player" then
            return
        end
        if key == "HoldWeapon" then
            local allowed = { Melee = true, Sword = true, ["Blox Fruit"] = true, Gun = true }
            if not allowed[value] then return end
        end
    end

    Settings[key] = value
end

local function LoadSettingsConfig()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then
        return false
    end
    local exists = false
    local okExists = pcall(function() exists = isfile(CONFIG_FILE) end)
    if not okExists or not exists then return false end

    local ok, decoded = pcall(function()
        return HttpService:JSONDecode(readfile(CONFIG_FILE))
    end)
    if not ok or type(decoded) ~= "table" then
        warn("[Nidal Bounty] Could not read settings file; using defaults.")
        return false
    end

    local saved = type(decoded.Settings) == "table" and decoded.Settings or decoded
    if saved.AutoLoadConfig == false then
        Settings.AutoLoadConfig = false
        return false
    end
    for _, key in ipairs(PERSISTED_SETTING_KEYS) do
        if saved[key] ~= nil then
            ValidateAndApplySetting(key, saved[key])
        end
    end
    return true
end

local function SaveSettingsConfig()
    if ConfigSaving or not ConfigReady or not ConfigDirty or not Settings.AutoSaveConfig then return false end
    if type(writefile) ~= "function" then
        if not ConfigWarningShown then
            ConfigWarningShown = true
            warn("[Nidal Bounty] This executor does not expose writefile; settings cannot persist between launches.")
        end
        return false
    end

    ConfigSaving = true
    local ok, err = pcall(function()
        local encoded = HttpService:JSONEncode(CollectSettingsConfig())
        writefile(CONFIG_FILE, encoded)
        LastConfigFingerprint = encoded
    end)
    ConfigSaving = false

    if ok then
        ConfigDirty = false
        return true
    end

    if not ConfigWarningShown then
        ConfigWarningShown = true
        warn("[Nidal Bounty] Settings save failed: " .. tostring(err))
    end
    return false
end

local function SaveConfiguration()
    if ConfigReady then ConfigDirty = true end
end

local InjectedConfig = type(ENV.Config) == "table" and ENV.Config or nil
local shouldLoadSavedConfig = not InjectedConfig or InjectedConfig.AutoLoadConfig ~= false
local hadSavedConfig = shouldLoadSavedConfig and LoadSettingsConfig() or false

-- Accept the same public config keys used by the RJR Auto Bounty loader.
-- Injected values are applied after the local JSON file so the launch config
-- takes priority for this run.
if InjectedConfig then
    local configMap = {
        AutoEnablePVP = "AutoPVP",
        AutoFlee = "AutoFlee",
        AutoFleeHP = "FleeHP",
        GravityFleeRecoverHP = "GravityFleeRecoverHP",
        AutoHaki = "AutoHaki",
        AutoKen = "AutoKen",
        AutoV3 = "AutoV3",
        AutoSoru = "AutoSoru",
        GravityTP = "GravityTP",
        ESP = "ESP",
        ESP_FontSize = "ESP_FontSize",
        ESP_ShowDistance = "ESP_ShowDistance",
        ESP_ShowHealth = "ESP_ShowHealth",
        ESP_ShowLevel = "ESP_ShowLevel",
        ESP_ShowName = "ESP_ShowName",
        ESP_ShowPVP = "ESP_ShowPVP",
        FPSBoost = "FPSBoost",
        Dragonstorm = "Dragonstorm",
        VoidFruitM1 = "VoidFruitM1",
        WaterWalk = "WalkOnWater",
        HoldWeapon = "HoldWeapon",
        HopBountyRange = "HopBountyRange",
        HopPlayerRange = "HopPlayerRange",
        LockTime = "TargetLockSeconds",
        MaxStaySeconds = "MaxStaySeconds",
        SelectTeam = "SelectTeam",
        ServerRegion = "ServerRegion",
        AutoLoadConfig = "AutoLoadConfig",
        AutoSaveConfig = "AutoSaveConfig",
    }
    for externalKey, internalKey in pairs(configMap) do
        local value = InjectedConfig[externalKey]
        if value ~= nil then
            ValidateAndApplySetting(internalKey, value)
        end
    end

    if InjectedConfig.AutoBounty ~= nil then
        Settings.AutoBounty = InjectedConfig.AutoBounty == true
    end
    Settings.FastAttack = InjectedConfig.FastAttack == true
    Settings.FruitM1 = InjectedConfig.FruitM1 == true
    -- Keep automatic punches disabled unless specifically enabled by a
    -- compatible setting. The separate FruitM1 toggle controls fruit clicks.
    Settings.AutoAttack = Settings.FastAttack or Settings.FruitM1
    if InjectedConfig.LockTime ~= nil then
        local lockTime = tonumber(InjectedConfig.LockTime)
        if lockTime then Settings.TargetLockSeconds = math.clamp(lockTime, 30, 600) end
    end

    local function ConvertSkillList(value, fallback)
        if type(value) ~= "table" then return fallback end
        local allowed = { Z = true, X = true, C = true, V = true, F = true }
        local result = {}
        for _, key in ipairs(value) do
            if type(key) == "string" and allowed[key] and not table.find(result, key) then
                table.insert(result, key)
            end
        end
        return result
    end

    if InjectedConfig.SelectTeam ~= nil then
        local selectedTeam = tostring(InjectedConfig.SelectTeam)
        if selectedTeam == "Pirates" or selectedTeam == "Marines" then
            Settings.SelectTeam = selectedTeam
        end
    end

    Settings.SkillKeys = {
        Melee = ConvertSkillList(InjectedConfig.MeleeSkills, Settings.SkillKeys.Melee),
        Sword = ConvertSkillList(InjectedConfig.SwordSkills, Settings.SkillKeys.Sword),
        ["Blox Fruit"] = ConvertSkillList(InjectedConfig.FruitSkills, Settings.SkillKeys["Blox Fruit"]),
        Gun = ConvertSkillList(InjectedConfig.GunSkills, Settings.SkillKeys.Gun),
    }

    if type(InjectedConfig.Hold) == "table" then
        ValidateAndApplySetting("Hold", InjectedConfig.Hold)
    end
    if type(InjectedConfig.V4Only) == "table" then
        ValidateAndApplySetting("V4Only", InjectedConfig.V4Only)
    end

    local playerRange = tostring(InjectedConfig.HopPlayerRange or Settings.HopPlayerRange)
    local minPlayers, maxPlayers = string.match(playerRange, "(%d+)%s*%-%s*(%d+)")
    if minPlayers and maxPlayers then
        Settings.ServerMinPlayers = math.clamp(tonumber(minPlayers) or 1, 1, 20)
        Settings.ServerMaxPlayers = math.clamp(tonumber(maxPlayers) or 12, Settings.ServerMinPlayers, 20)
    end
end

Settings.M1Interval = 1.2
Settings.AttackRange = 35
ConfigReady = true
local fingerprintOk, initialFingerprint = pcall(function()
    return HttpService:JSONEncode(CollectSettingsConfig())
end)
if fingerprintOk then
    LastConfigFingerprint = initialFingerprint
end
if not hadSavedConfig then
    -- Create an initial config file with this version's defaults on first run.
    ConfigDirty = true
end

local SettingsAutoSaveThread = nil
local function StartSettingsAutoSave()
    if not Settings.AutoSaveConfig or SettingsAutoSaveThread then return end
    SettingsAutoSaveThread = TrackThread(task.spawn(function()
        while Alive() do
            task.wait(0.75)
            local ok, fingerprint = pcall(function()
                return HttpService:JSONEncode(CollectSettingsConfig())
            end)
            if ok and fingerprint then
                if LastConfigFingerprint == nil then
                    LastConfigFingerprint = fingerprint
                elseif fingerprint ~= LastConfigFingerprint then
                    ConfigDirty = true
                end
            end
            if ConfigDirty and Settings.AutoSaveConfig then SaveSettingsConfig() end
        end
        SettingsAutoSaveThread = nil
    end))
end

if Settings.AutoSaveConfig then
    StartSettingsAutoSave()
end

local Stats = {
    StartedAt = os.clock(),
    InitialBounty = nil,
    Earned = 0,
    Kills = 0,
    CurrentBounty = 0,
    LastTargetName = "—",
}

local CurrentTarget = nil
local GravityTeleportBusy = false
local GravityTeleportLastAt = 0
local GravityTeleportToken = 0
local TargetLockedAt = 0
local TargetSkipUntil = {}
local LastTargetScan = 0
local NoTargetSince = os.clock()
local ServerEnteredAt = os.clock()
local MaxStayHopPending = false
local LastHopAt = 0
local LastHakiAt = 0
local LastPVPAt = 0
local LastKenAt = 0
local LastV3At = 0
local LastV4At = 0
local LastSoruAt = 0
local LastSkillAt = 0
local LastGunM1At = 0
local LastM1At = 0
local SkillCycleIndex = 1
local WalkOnWaterThread = nil
local WalkOnWaterPlane = nil
local WalkOnWaterOriginalSize = nil
local AimController = {
    TargetPart = nil,
    TargetPlayer = nil,
    LastAction = "m1r",
    LastSkillKey = nil,
    SkillActiveUntil = 0,
    M1ActiveUntil = 0,
    LastScanAt = 0,
    SampleRoot = nil,
    Samples = {},
    HeldSkillKeys = {},
    HookInstalled = false,
}
local CombatRisk = false
local InCombat = false
local LastStatus = "IDLE"
local LastError = nil

-- Cinematic target camera: the local character keeps chasing while the camera
-- smoothly locks onto the selected player and tracks their movement.
local CameraController = {
    Active = false,
    Target = nil,
    Saved = nil,
    TransitionFrom = nil,
    TransitionStarted = 0,
    TransitionDuration = 0.82,
    OriginalFOV = nil,
    OrbitYaw = 0,
    OrbitPitch = math.rad(18),
    OrbitDistance = 22,
    MouseSensitivity = 0.006,
    MinDistance = 7,
    MaxDistance = 55,
    Dragging = false,
}
local AnimateTargetLock = nil
local LoadTargetPortrait = nil
local TargetCardReset = nil


local function GetCharacter(player)
    return player and player.Character
end

local function GetRoot(player)
    local character = GetCharacter(player)
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function GetHumanoid(player)
    local character = GetCharacter(player)
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function GetNumberValue(container, names)
    if not container then return nil end
    for _, name in ipairs(names) do
        local object = container:FindFirstChild(name)
        if object then
            local value = tonumber(object.Value)
            if value then return value end
        end
    end
    return nil
end

local function GetBounty(player)
    local stats = player and player:FindFirstChild("leaderstats")
    local data = player and player:FindFirstChild("Data")
    return GetNumberValue(stats, { "Bounty/Honor", "Bounty", "Honor" })
        or GetNumberValue(data, { "Bounty", "Honor" })
        or 0
end

local function GetLevel(player)
    local data = player and player:FindFirstChild("Data")
    local stats = player and player:FindFirstChild("leaderstats")
    return GetNumberValue(data, { "Level" }) or GetNumberValue(stats, { "Level" })
end

local function GetSeaName()
    local placeId = game.PlaceId
    if placeId == 2753915549 or placeId == 85211729168715
        or placeId == 113741252407134 or placeId == 114279672983750 then return "Sea 1" end
    if placeId == 4442272183 or placeId == 79091703265657 then return "Sea 2" end
    if placeId == 7449423635 or placeId == 100117331123089 then return "Sea 3" end
    return "Unknown Sea"
end

local function FormatNumber(value)
    value = tonumber(value) or 0
    local abs = math.abs(value)
    if abs >= 1000000000 then return string.format("%.2fB", value / 1000000000) end
    if abs >= 1000000 then return string.format("%.2fM", value / 1000000) end
    if abs >= 1000 then return string.format("%.1fK", value / 1000) end
    return tostring(math.floor(value))
end

local function FormatTime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60
    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

local function GetCommF()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild("CommF_")
end

local function GetCommE()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    return remotes and remotes:FindFirstChild("CommE")
end

local function GetNet()
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    return modules and modules:FindFirstChild("Net")
end

local function IsSafeTarget(player)
    local character = GetCharacter(player)
    local root = GetRoot(player)
    if not character or not root then return true end
    if character:FindFirstChild("TempSafeZone") then return true end
    if player:GetAttribute("InSafeZone") == true then return true end

    -- Prefer the live SafeZones folder when this game version exposes it.
    local worldOrigin = Workspace:FindFirstChild("_WorldOrigin")
    local safeZones = worldOrigin and worldOrigin:FindFirstChild("SafeZones")
    if safeZones then
        for _, zone in ipairs(safeZones:GetChildren()) do
            if zone:IsA("BasePart") then
                local mesh = zone:FindFirstChildOfClass("SpecialMesh")
                local radius = mesh and (mesh.Scale.X * 0.5) or (zone.Size.X * 0.5)
                if (zone.Position - root.Position).Magnitude <= radius then
                    return true
                end
            end
        end
    end
    return false
end

local function IsTargetValid(player)
    if not player or player == LocalPlayer or not player.Parent then return false, "invalid" end
    local character = GetCharacter(player)
    local root = GetRoot(player)
    local humanoid = GetHumanoid(player)
    if not character or not root or not humanoid then return false, "character" end
    if humanoid.Health <= 0 or root.Position.Y < -100 then return false, "dead" end
    if player:GetAttribute("PvpDisabled") == true then return false, "pvp disabled" end
    if IsSafeTarget(player) then return false, "safe zone" end
    -- Preserve the reference menu's Marine-team guard. Pirates may still be
    -- valid bounty targets depending on the current Blox Fruits PvP rules.
    if LocalPlayer.Team and player.Team
        and LocalPlayer.Team.Name == "Marines" and player.Team.Name == "Marines" then
        return false, "same team"
    end

    local myLevel = GetLevel(LocalPlayer)
    local targetLevel = GetLevel(player)
    if myLevel and targetLevel and math.abs(myLevel - targetLevel) > Settings.MaxLevelGap then
        return false, "level gap"
    end

    local myRoot = GetRoot(LocalPlayer)
    if not myRoot then return false, "local character" end
    local distance = (root.Position - myRoot.Position).Magnitude
    if distance > Settings.MaxTargetDistance then return false, "too far" end
    return true
end

local function GetTargetDistance(player)
    local myRoot, targetRoot = GetRoot(LocalPlayer), GetRoot(player)
    if not myRoot or not targetRoot then return math.huge end
    return (targetRoot.Position - myRoot.Position).Magnitude
end


-- Silent-aim target selection, skill-key filtering and prediction configuration.
-- The selected method can use the nearest valid player or the current bounty target.
do
    local function IsSkillKey(keyName)
        return Settings.AimSkillKeys[keyName] == true
    end

    TrackConnection(UserInputService.InputBegan:Connect(function(input)
        if UserInputService:GetFocusedTextBox() then return end
        local keyName = input.KeyCode.Name
        if IsSkillKey(keyName) then
            AimController.HeldSkillKeys[keyName] = true
            AimController.LastAction = "skill"
            AimController.LastSkillKey = keyName
            AimController.SkillActiveUntil = os.clock() + 0.45
        elseif (input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.R)
            and next(AimController.HeldSkillKeys) == nil then
            AimController.LastAction = "m1r"
            AimController.M1ActiveUntil = os.clock() + 0.5
            AimController.SkillActiveUntil = 0
        end
    end))
    TrackConnection(UserInputService.InputEnded:Connect(function(input)
        AimController.HeldSkillKeys[input.KeyCode.Name] = nil
    end))
    TrackConnection(UserInputService.WindowFocusReleased:Connect(function()
        table.clear(AimController.HeldSkillKeys)
        AimController.SkillActiveUntil = 0
        AimController.M1ActiveUntil = 0
    end))

    local function GetAimPart(player)
        local character = GetCharacter(player)
        if not character then return nil end
        return character:FindFirstChild("Head")
            or character:FindFirstChild("UpperTorso")
            or character:FindFirstChild("HumanoidRootPart")
    end

    local AimAllyFrame = nil
    local AimAllyFrameCheckedAt = 0
    local function GetAimAllyFrame()
        if AimAllyFrame and AimAllyFrame.Parent then return AimAllyFrame end
        local now = os.clock()
        if now - AimAllyFrameCheckedAt < 1 then return nil end
        AimAllyFrameCheckedAt = now
        local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
        local frame = playerGui and playerGui:FindFirstChild("Main")
        frame = frame and frame:FindFirstChild("Allies")
        frame = frame and frame:FindFirstChild("Container")
        frame = frame and frame:FindFirstChild("Allies")
        frame = frame and frame:FindFirstChild("ScrollingFrame")
        frame = frame and frame:FindFirstChild("Frame")
        AimAllyFrame = frame
        return frame
    end

    local function IsAimEnemy(player)
        if not player or player == LocalPlayer then return false end
        local allies = GetAimAllyFrame()
        if allies and allies:FindFirstChild(player.Name) then return false end
        local myTeam, targetTeam = LocalPlayer.Team, player.Team
        if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then
            return false
        end
        return true
    end

    local function FindAimTarget()
        if not Settings.AimTargetPlayers then
            AimController.TargetPlayer = nil
            return nil
        end

        local camera = Workspace.CurrentCamera
        local myRoot = GetRoot(LocalPlayer)
        if not camera or not myRoot then return nil end

        local method = Settings.AimMethod or "Closest Player"

        local function IsAllowed(part)
            if not part then return false end
            local _, onScreen = camera:WorldToViewportPoint(part.Position)
            -- No cursor-follow/FOV mode; 360° Aim only changes off-screen eligibility.
            return onScreen or Settings.Aim360
        end

        if method == "Selected Player" then
            local player = CurrentTarget
            if player and IsTargetValid(player) and (not Settings.AimTeamCheck or IsAimEnemy(player)) then
                local part = GetAimPart(player)
                if IsAllowed(part) then
                    AimController.TargetPlayer = player
                    return part
                end
            end
            AimController.TargetPlayer = nil
            return nil
        end

        local bestPart, bestPlayer, bestScore = nil, nil, math.huge
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and IsTargetValid(player)
                and (not Settings.AimTeamCheck or IsAimEnemy(player)) then
                local part = GetAimPart(player)
                if IsAllowed(part) then
                    local score = (part.Position - myRoot.Position).Magnitude
                    if score < bestScore then
                        bestScore = score
                        bestPart = part
                        bestPlayer = player
                    end
                end
            end
        end

        AimController.TargetPlayer = bestPlayer
        return bestPart
    end

    local function GetPredictedAimPosition(part)
        if not part or not part.Parent then return part and part.Position end
        local root = part.Parent:FindFirstChild("HumanoidRootPart") or part
        local now = os.clock()
        local rootPosition = root.Position
        local samples = AimController.Samples

        if root ~= AimController.SampleRoot
            or (#samples > 0 and (rootPosition - samples[#samples].Position).Magnitude > 60) then
            AimController.SampleRoot = root
            table.clear(samples)
        end

        samples[#samples + 1] = { Time = now, Position = rootPosition }
        while #samples > 2 and now - samples[1].Time > 0.20 do
            table.remove(samples, 1)
        end

        local first = samples[1]
        local elapsed = first and (now - first.Time) or 0
        if elapsed < 0.05 then return part.Position end

        local velocity = (rootPosition - first.Position) / elapsed
        local speed = velocity.Magnitude
        if speed < 1 then return part.Position end

        local myRoot = GetRoot(LocalPlayer)
        local distance = myRoot and (part.Position - myRoot.Position).Magnitude or 0
        local ping = 0
        pcall(function() ping = LocalPlayer:GetNetworkPing() end)
        local leadTime = math.min(0.10 + ping + distance / 800, 0.60)
        leadTime = math.min(leadTime, 150 / speed)
        return part.Position + velocity * leadTime
    end

    local function IsSkillAimActive()
        return Settings.AimSkills
            and AimController.LastAction == "skill"
            and os.clock() <= AimController.SkillActiveUntil
            and IsSkillKey(AimController.LastSkillKey)
    end

    local function GetAimPosition(part, forSkill)
        if forSkill and Settings.AimPrediction then
            return GetPredictedAimPosition(part)
        end
        return part.Position
    end

    -- No cursor-following FOV ring is created: 360° Aim controls off-screen eligibility.

    -- Patch the game's shared Mouse module for skill code that reads Mouse.Hit/Target.
    pcall(function()
        local moduleInstance = ReplicatedStorage:FindFirstChild("Mouse")
        if not moduleInstance or not moduleInstance:IsA("ModuleScript") then return end
        local ok, mouseModule = pcall(require, moduleInstance)
        if not ok or type(mouseModule) ~= "table" then return end
        if type(getrawmetatable) ~= "function" or type(setreadonly) ~= "function" then return end

        local mt = getrawmetatable(mouseModule)
        if not mt then return end
        setreadonly(mt, false)
        local oldModuleIndex = mt.__index
        local realStore = {
            Hit = rawget(mouseModule, "Hit"),
            Target = rawget(mouseModule, "Target"),
        }
        rawset(mouseModule, "Hit", nil)
        rawset(mouseModule, "Target", nil)

        mt.__index = function(self, key)
            local part = AimController.TargetPart
            if Alive() and part and part.Parent and IsSkillAimActive() then
                if key == "Hit" then return CFrame.new(GetAimPosition(part, true)) end
                if key == "Target" then return part end
            end
            if type(oldModuleIndex) == "function" then
                return oldModuleIndex(self, key)
            elseif type(oldModuleIndex) == "table" then
                return oldModuleIndex[key]
            end
            return realStore[key]
        end
        mt.__newindex = function(self, key, value)
            if key == "Hit" or key == "Target" then
                realStore[key] = value
            else
                rawset(self, key, value)
            end
        end
        setreadonly(mt, true)
    end)

    -- M1/R silent aim redirects the local Mouse Hit/Target reads.
    pcall(function()
        if type(hookmetamethod) ~= "function" then return end
        local mouse = LocalPlayer:GetMouse()
        local oldIndex
        local wrapper = function(self, key)
            local executorCall = false
            if type(checkcaller) == "function" then
                pcall(function() executorCall = checkcaller() end)
            end
            if Alive() and self == mouse and not executorCall then
                local part = AimController.TargetPart
                local skillActive = IsSkillAimActive()
                local m1Active = Settings.AimM1
                    and AimController.LastAction == "m1r"
                    and os.clock() <= AimController.M1ActiveUntil
                local allowed = part and part.Parent and (m1Active or skillActive)

                if allowed then
                    local forSkill = skillActive and AimController.LastAction == "skill"
                    local position = GetAimPosition(part, forSkill)
                    local camera = Workspace.CurrentCamera
                    if key == "Hit" then return CFrame.new(position) end
                    if key == "Target" then return part end
                    if camera then
                        local cameraPosition = camera.CFrame.Position
                        local direction = position - cameraPosition
                        if key == "Origin" then return cameraPosition end
                        if key == "Direction" and direction.Magnitude > 0 then return direction.Unit end
                        if key == "UnitRay" and direction.Magnitude > 0 then
                            return Ray.new(cameraPosition, direction.Unit)
                        end
                    end
                end
            end
            return oldIndex(self, key)
        end
        if type(newcclosure) == "function" then wrapper = newcclosure(wrapper) end
        oldIndex = hookmetamethod(game, "__index", wrapper)
        AimController.HookInstalled = true
    end)

    -- Skills are redirected through the game's Mouse module / Mouse properties.

    TrackConnection(RunService.RenderStepped:Connect(function()
        local enabled = Settings.AimM1 or Settings.AimSkills
        if not enabled then
            AimController.TargetPart = nil
            AimController.TargetPlayer = nil
            AimController.SkillActiveUntil = 0
            return
        end

        if os.clock() - AimController.LastScanAt >= 0.06 then
            AimController.LastScanAt = os.clock()
            AimController.TargetPart = FindAimTarget()
        end
        -- Keep a rolling movement sample ready before a skill is pressed.
        if Settings.AimPrediction and AimController.TargetPart and AimController.TargetPart.Parent then
            GetPredictedAimPosition(AimController.TargetPart)
        end
        -- Silent aim never rotates the camera or draws a cursor-following ring.
    end))
end

local function GetSpectateCameraGoal(player)
    local root = GetRoot(player)
    if not root then return nil, nil end

    local velocity = root.AssemblyLinearVelocity
    local focusPosition = root.Position + velocity * 0.055 + Vector3.new(0, 2.8, 0)
    local pitch = CameraController.OrbitPitch
    local horizontal = math.cos(pitch) * CameraController.OrbitDistance
    local offset = Vector3.new(
        math.sin(CameraController.OrbitYaw) * horizontal,
        math.sin(pitch) * CameraController.OrbitDistance,
        math.cos(CameraController.OrbitYaw) * horizontal
    )
    local cameraPosition = focusPosition + offset
    local goal = CFrame.lookAt(cameraPosition, focusPosition, Vector3.new(0, 1, 0))
    return goal, focusPosition
end

local function StartTargetSpectate(player)
    if not Settings.SpectateTarget or not player then return end
    local camera = Workspace.CurrentCamera
    if not camera then return end

    if not CameraController.Saved then
        CameraController.Saved = {
            Type = camera.CameraType,
            Subject = camera.CameraSubject,
            CFrame = camera.CFrame,
            FieldOfView = camera.FieldOfView,
        }
        CameraController.OriginalFOV = camera.FieldOfView
    end

    CameraController.Target = player
    local root = GetRoot(player)
    if root then
        local initialOffset = root.CFrame:VectorToWorldSpace(Vector3.new(11, 7, 17))
        local horizontalDistance = Vector2.new(initialOffset.X, initialOffset.Z).Magnitude
        CameraController.OrbitYaw = math.atan2(initialOffset.X, initialOffset.Z)
        CameraController.OrbitPitch = math.atan2(initialOffset.Y, math.max(horizontalDistance, 0.01))
        CameraController.OrbitDistance = math.clamp(initialOffset.Magnitude, CameraController.MinDistance, CameraController.MaxDistance)
    end
    CameraController.Dragging = false
    CameraController.Active = true
    CameraController.TransitionFrom = camera.CFrame
    CameraController.TransitionStarted = os.clock()
    CameraController.TransitionDuration = 0.82
    camera.CameraType = Enum.CameraType.Scriptable
end

local function StopTargetSpectate()
    if not CameraController.Active and not CameraController.Saved then return end
    CameraController.Active = false
    CameraController.Target = nil
    CameraController.TransitionFrom = nil
    CameraController.TransitionStarted = 0
    CameraController.Dragging = false

    local camera = Workspace.CurrentCamera
    local saved = CameraController.Saved
    if camera then
        local localHumanoid = GetHumanoid(LocalPlayer)
        local subject = saved and saved.Subject
        if not (subject and subject.Parent) then subject = localHumanoid end
        pcall(function()
            if subject then camera.CameraSubject = subject end
            camera.CameraType = (saved and saved.Type) or Enum.CameraType.Custom
            if saved and saved.Type == Enum.CameraType.Scriptable then
                camera.CFrame = saved.CFrame
            end
            camera.FieldOfView = (saved and saved.FieldOfView) or 70
        end)
    end
    CameraController.Saved = nil
    CameraController.OriginalFOV = nil
end

local function StepTargetSpectate(deltaTime)
    if not CameraController.Active then return end
    if not Settings.SpectateTarget then
        StopTargetSpectate()
        return
    end

    local target = CameraController.Target
    local humanoid = GetHumanoid(target)
    local goal, focusPosition = GetSpectateCameraGoal(target)
    if not goal or not humanoid or humanoid.Health <= 0 then
        StopTargetSpectate()
        return
    end

    local camera = Workspace.CurrentCamera
    if not camera then return end
    camera.CameraType = Enum.CameraType.Scriptable
    camera.Focus = CFrame.new(focusPosition)

    if CameraController.TransitionFrom then
        local elapsed = os.clock() - CameraController.TransitionStarted
        local alpha = math.clamp(elapsed / CameraController.TransitionDuration, 0, 1)
        local eased = 1 - (1 - alpha) ^ 3
        camera.CFrame = CameraController.TransitionFrom:Lerp(goal, eased)
        local baseFov = CameraController.OriginalFOV or 70
        camera.FieldOfView = baseFov - math.sin(alpha * math.pi) * 7
        if alpha >= 1 then
            CameraController.TransitionFrom = nil
            camera.CFrame = goal
            camera.FieldOfView = baseFov
        end
    else
        local blend = 1 - math.exp(-10 * math.max(deltaTime, 0))
        camera.CFrame = camera.CFrame:Lerp(goal, blend)
        camera.FieldOfView = CameraController.OriginalFOV or 70
    end
end

-- Manual orbit controls while spectating:
-- Hold right mouse button and drag to rotate around the target.
-- Use the mouse wheel to zoom between the minimum and maximum follow distance.
TrackConnection(UserInputService.InputBegan:Connect(function(input)
    if not CameraController.Active or not Settings.SpectateTarget then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        CameraController.Dragging = true
    end
end))

TrackConnection(UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton2 then
        CameraController.Dragging = false
    end
end))

TrackConnection(UserInputService.InputChanged:Connect(function(input)
    if not CameraController.Active or not Settings.SpectateTarget then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement and CameraController.Dragging then
        local delta = input.Delta
        CameraController.OrbitYaw -= delta.X * CameraController.MouseSensitivity
        CameraController.OrbitPitch = math.clamp(
            CameraController.OrbitPitch - delta.Y * CameraController.MouseSensitivity,
            math.rad(-65),
            math.rad(75)
        )
        CameraController.TransitionFrom = nil
    elseif input.UserInputType == Enum.UserInputType.MouseWheel then
        CameraController.OrbitDistance = math.clamp(
            CameraController.OrbitDistance - input.Position.Z * 2.5,
            CameraController.MinDistance,
            CameraController.MaxDistance
        )
        CameraController.TransitionFrom = nil
    end
end))

TrackConnection(RunService.RenderStepped:Connect(function(deltaTime)
    if CameraController.Active then
        local ok, err = pcall(StepTargetSpectate, deltaTime)
        if not ok then
            LastError = "Camera: " .. tostring(err)
            StopTargetSpectate()
        end
    end
end))

local function SelectNearestTarget()
    local nearest, nearestDistance = nil, math.huge
    local now = os.clock()
    for player, untilTime in pairs(TargetSkipUntil) do
        if now >= untilTime or not player.Parent then TargetSkipUntil[player] = nil end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if not TargetSkipUntil[player] then
            local valid = IsTargetValid(player)
            if valid then
                local distance = GetTargetDistance(player)
                if distance < nearestDistance then
                    nearest, nearestDistance = player, distance
                end
            end
        end
    end
    return nearest, nearestDistance
end

local function GetTargetHealth(player)
    local humanoid = GetHumanoid(player)
    if not humanoid or humanoid.MaxHealth <= 0 then return 0 end
    return math.clamp(humanoid.Health / humanoid.MaxHealth, 0, 1)
end

local function RestoreCollision()
    for part, oldValue in pairs(Runtime.SavedCollision) do
        pcall(function()
            if part.Parent then part.CanCollide = oldValue end
        end)
    end
    table.clear(Runtime.SavedCollision)
end

local function ApplyNoclip(character)
    if not character then return end
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            if Runtime.SavedCollision[part] == nil then
                Runtime.SavedCollision[part] = part.CanCollide
            end
            part.CanCollide = false
        end
    end
end

local TraversalAssist = {}
do
-- START-only traversal assists, adapted from the Nidal Hub noclip/high-jump
-- behaviour. Original collision and jump settings are restored on pause/stop.
local NoclipAssist = {
    Enabled = false,
    Character = nil,
    Saved = setmetatable({}, { __mode = "k" }),
    DescendantConnection = nil,
    CharacterConnection = nil,
    PhysicsConnection = nil,
}

local function RestoreNoclipAssistParts()
    for part, previous in pairs(NoclipAssist.Saved) do
        pcall(function()
            if part.Parent then part.CanCollide = previous end
        end)
    end
    NoclipAssist.Saved = setmetatable({}, { __mode = "k" })
end

local function ApplyNoclipAssistPart(part)
    if not (part and part:IsA("BasePart")) then return end
    if NoclipAssist.Saved[part] == nil then
        NoclipAssist.Saved[part] = part.CanCollide
    end
    if part.CanCollide then
        pcall(function() part.CanCollide = false end)
    end
end

local function BindNoclipAssistCharacter(character)
    if NoclipAssist.DescendantConnection then
        NoclipAssist.DescendantConnection:Disconnect()
        NoclipAssist.DescendantConnection = nil
    end

    RestoreNoclipAssistParts()
    NoclipAssist.Character = character
    if not character then return end

    for _, descendant in ipairs(character:GetDescendants()) do
        ApplyNoclipAssistPart(descendant)
    end
    NoclipAssist.DescendantConnection = character.DescendantAdded:Connect(ApplyNoclipAssistPart)
end

local function EnforceNoclipAssist()
    if not NoclipAssist.Enabled then return end
    local character = LocalPlayer.Character
    if character ~= NoclipAssist.Character then
        BindNoclipAssistCharacter(character)
    end
    if not character then return end

    for part in pairs(NoclipAssist.Saved) do
        if part.Parent and part.CanCollide then
            pcall(function() part.CanCollide = false end)
        end
    end
end

local function StartNoclipAssist()
    if NoclipAssist.Enabled then
        EnforceNoclipAssist()
        return
    end

    NoclipAssist.Enabled = true
    BindNoclipAssistCharacter(LocalPlayer.Character)

    NoclipAssist.CharacterConnection = LocalPlayer.CharacterAdded:Connect(function(character)
        if NoclipAssist.Enabled then
            BindNoclipAssistCharacter(character)
        end
    end)

    local ok, connection = pcall(function()
        if RunService.PreSimulation then
            return RunService.PreSimulation:Connect(EnforceNoclipAssist)
        end
        return RunService.Stepped:Connect(EnforceNoclipAssist)
    end)
    if ok then
        NoclipAssist.PhysicsConnection = connection
    else
        LastError = "Noclip monitor: " .. tostring(connection)
    end
end

local function StopNoclipAssist()
    NoclipAssist.Enabled = false
    for _, key in ipairs({ "PhysicsConnection", "CharacterConnection", "DescendantConnection" }) do
        local connection = NoclipAssist[key]
        if connection then
            pcall(function() connection:Disconnect() end)
            NoclipAssist[key] = nil
        end
    end
    RestoreNoclipAssistParts()
    NoclipAssist.Character = nil
end

local HighJumpAssist = {
    Enabled = false,
    Humanoid = nil,
    OriginalJumpPower = nil,
    OriginalJumpHeight = nil,
    PropertyConnection = nil,
    Applying = false,
    Value = 100,
}

local function RestoreHighJumpAssistHumanoid()
    local controller = HighJumpAssist
    local humanoid = controller.Humanoid
    if humanoid and humanoid.Parent then
        controller.Applying = true
        pcall(function()
            if controller.OriginalJumpPower ~= nil then
                humanoid.JumpPower = controller.OriginalJumpPower
            end
            if controller.OriginalJumpHeight ~= nil then
                humanoid.JumpHeight = controller.OriginalJumpHeight
            end
        end)
        controller.Applying = false
    end
end

local function ApplyHighJumpAssist(humanoid)
    local controller = HighJumpAssist
    if not controller.Enabled or not humanoid or not humanoid.Parent or humanoid.Health <= 0 then return end

    if controller.Humanoid ~= humanoid then
        if controller.PropertyConnection then
            controller.PropertyConnection:Disconnect()
            controller.PropertyConnection = nil
        end
        RestoreHighJumpAssistHumanoid()
        controller.Humanoid = humanoid
        controller.OriginalJumpPower = humanoid.JumpPower
        controller.OriginalJumpHeight = humanoid.JumpHeight

        local propertyName = humanoid.UseJumpPower and "JumpPower" or "JumpHeight"
        controller.PropertyConnection = humanoid:GetPropertyChangedSignal(propertyName):Connect(function()
            if controller.Enabled and not controller.Applying and controller.Humanoid == humanoid then
                controller.Applying = true
                pcall(function()
                    humanoid[propertyName] = controller.Value
                end)
                controller.Applying = false
            end
        end)
    end

    local propertyName = humanoid.UseJumpPower and "JumpPower" or "JumpHeight"
    controller.Applying = true
    pcall(function()
        humanoid[propertyName] = controller.Value
    end)
    controller.Applying = false
end

local function StartHighJumpAssist()
    HighJumpAssist.Enabled = true
    ApplyHighJumpAssist(GetHumanoid(LocalPlayer))
end

local function StopHighJumpAssist()
    local controller = HighJumpAssist
    controller.Enabled = false
    if controller.PropertyConnection then
        controller.PropertyConnection:Disconnect()
        controller.PropertyConnection = nil
    end
    RestoreHighJumpAssistHumanoid()
    controller.Humanoid = nil
    controller.OriginalJumpPower = nil
    controller.OriginalJumpHeight = nil
    controller.Applying = false
end

local function StartTraversalAssist()
    StartNoclipAssist()
    StartHighJumpAssist()
end

local function StopTraversalAssist()
    StopNoclipAssist()
    StopHighJumpAssist()
end


    -- Export only the entry points used by the rest of the script.
    -- The helper locals above leave the top-level Luau register scope here.
    TraversalAssist.Start = StartTraversalAssist
    TraversalAssist.Stop = StopTraversalAssist
    TraversalAssist.ApplyHighJump = ApplyHighJumpAssist
end

local FlightSpeed = 350
local FlightDescentAccelTime = 1.2

local function ClearFlight()
    for _, key in ipairs({ "Velocity", "Force", "Attachment" }) do
        local object = Runtime.Flight[key]
        if object then SafeCall(function() object:Destroy() end) end
        Runtime.Flight[key] = nil
    end
    Runtime.Flight.Root = nil
    Runtime.Flight.DescentTime = 0
    Runtime.Flight.DescentLastY = nil
    Runtime.Flight.DescentLastClock = nil
    Runtime.Flight.DescentHRP = nil
end

local function SetupFlightComponents(root)
    if Runtime.Flight.Velocity and Runtime.Flight.Velocity.Parent == root
        and Runtime.Flight.Attachment and Runtime.Flight.Attachment.Parent == root then
        return true
    end

    ClearFlight()
    if not root or not root.Parent then return false end

    local attachment = Instance.new("Attachment")
    attachment.Name = "AutoBounty_FlightAttachment"
    attachment.Parent = root

    local velocity = Instance.new("LinearVelocity")
    velocity.Name = "AutoBounty_FlightVelocity"
    velocity.MaxForce = math.huge
    velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    velocity.VectorVelocity = Vector3.zero
    velocity.Attachment0 = attachment
    velocity.Parent = root

    local totalMass = 0
    for _, part in ipairs(root.Parent:GetDescendants()) do
        if part:IsA("BasePart") and not part.Massless then
            totalMass += part:GetMass()
        end
    end

    local force = Instance.new("VectorForce")
    force.Name = "AutoBounty_AntiGravity"
    force.ApplyAtCenterOfMass = true
    force.Attachment0 = attachment
    force.Force = Vector3.new(0, totalMass * Workspace.Gravity, 0)
    force.Parent = root

    Runtime.Flight.Root = root
    Runtime.Flight.Attachment = attachment
    Runtime.Flight.Velocity = velocity
    Runtime.Flight.Force = force
    return true
end

local function ResetFlightDescent()
    Runtime.Flight.DescentTime = 0
    Runtime.Flight.DescentLastY = nil
    Runtime.Flight.DescentLastClock = nil
end

local function GetFlightDescentMultiplier(root, descending)
    local now = os.clock()
    if Runtime.Flight.DescentHRP ~= root then
        Runtime.Flight.DescentHRP = root
        ResetFlightDescent()
        return 1
    end

    local lastY = Runtime.Flight.DescentLastY
    local lastClock = Runtime.Flight.DescentLastClock
    Runtime.Flight.DescentLastY = root.Position.Y
    Runtime.Flight.DescentLastClock = now
    if not lastY or not lastClock then return 1 end

    local dt = now - lastClock
    if dt <= 0 then return 1 end
    local dropRate = (lastY - root.Position.Y) / dt
    if descending and dropRate >= 5 then
        Runtime.Flight.DescentTime = math.min(
            (Runtime.Flight.DescentTime or 0) + dt,
            FlightDescentAccelTime
        )
    else
        Runtime.Flight.DescentTime = 0
    end

    local progress = (Runtime.Flight.DescentTime or 0) / FlightDescentAccelTime
    return 1 + progress * progress
end

local function FlyMoveTo(position)
    if not position then return end
    local character = LocalPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root or not SetupFlightComponents(root) then return end

    local direction = position - root.Position
    if direction.Magnitude > 0.1 then
        local multiplier = GetFlightDescentMultiplier(root, direction.Y < 0)
        Runtime.Flight.Velocity.VectorVelocity = direction.Unit * FlightSpeed * multiplier
    else
        Runtime.Flight.Velocity.VectorVelocity = Vector3.zero
        ResetFlightDescent()
    end
end

local function FlyStop()
    ResetFlightDescent()
    if Runtime.Flight.Velocity then
        Runtime.Flight.Velocity.VectorVelocity = Vector3.zero
    end
end

local SpeedBoostController = {
    Humanoid = nil,
    OriginalWalkSpeed = nil,
    WalkSpeedConnection = nil,
    LastJumpAt = 0,
    LastAirJumpAt = 0,
    Stopping = false,
}

local AutoMoveController = {
    Controls = nil,
    ControlsDisabled = false,
    LastLookupAt = 0,
}

local function GetDefaultPlayerControls()
    if AutoMoveController.Controls then return AutoMoveController.Controls end
    if os.clock() - AutoMoveController.LastLookupAt < 1 then return nil end
    AutoMoveController.LastLookupAt = os.clock()

    local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local playerModuleScript = playerScripts and playerScripts:FindFirstChild("PlayerModule")
    if not playerModuleScript then return nil end

    local okModule, playerModule = pcall(require, playerModuleScript)
    if not okModule or type(playerModule) ~= "table"
        or type(playerModule.GetControls) ~= "function" then
        return nil
    end

    local okControls, controls = pcall(function()
        return playerModule:GetControls()
    end)
    if okControls and controls then
        AutoMoveController.Controls = controls
        return controls
    end
    return nil
end

local function SetAutoMoveControls(automatic)
    if automatic then
        if AutoMoveController.ControlsDisabled then return true end
        local controls = GetDefaultPlayerControls()
        if not controls then return false end

        local ok = pcall(function() controls:Disable() end)
        if ok then
            AutoMoveController.ControlsDisabled = true
            return true
        end
        return false
    end

    if AutoMoveController.ControlsDisabled then
        local controls = AutoMoveController.Controls
        local ok = controls and pcall(function() controls:Enable() end)
        AutoMoveController.ControlsDisabled = false
        if not ok then
            AutoMoveController.Controls = nil
        end
    end
    return true
end

local function StopSpeedBoost()
    local controller = SpeedBoostController
    local humanoid = controller.Humanoid
    controller.Stopping = true
    if controller.WalkSpeedConnection then
        controller.WalkSpeedConnection:Disconnect()
        controller.WalkSpeedConnection = nil
    end
    if humanoid and humanoid.Parent and controller.OriginalWalkSpeed then
        pcall(function() humanoid.WalkSpeed = controller.OriginalWalkSpeed end)
    end
    controller.Humanoid = nil
    controller.OriginalWalkSpeed = nil
    controller.LastJumpAt = 0
    controller.LastAirJumpAt = 0
    controller.Stopping = false
end

local function EnsureNidalSpeedBoost(humanoid)
    if not humanoid or not humanoid.Parent or humanoid.Health <= 0 then return false end
    local controller = SpeedBoostController
    if controller.Humanoid ~= humanoid then
        StopSpeedBoost()
        controller.Humanoid = humanoid
        controller.OriginalWalkSpeed = humanoid.WalkSpeed
        controller.LastJumpAt = os.clock()
        controller.WalkSpeedConnection = humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            if Alive() and not controller.Stopping
                and controller.Humanoid == humanoid
                and Settings.AutoBounty and humanoid.Health > 0 then
                local wantedSpeed = math.clamp(Settings.ChaseSpeed, 1, 250)
                if humanoid.WalkSpeed ~= wantedSpeed then
                    humanoid.WalkSpeed = wantedSpeed
                end
            end
        end)
    end
    local wantedSpeed = math.clamp(Settings.ChaseSpeed, 1, 250)
    if humanoid.WalkSpeed ~= wantedSpeed then
        humanoid.WalkSpeed = wantedSpeed
    end
    return true
end

local function StopMovement()
    SetAutoMoveControls(false)
    StopSpeedBoost()
    local velocity = Runtime.Flight.Velocity
    if velocity then velocity.VectorVelocity = Vector3.zero end
    ClearFlight()
    RestoreCollision()
    local humanoid = GetHumanoid(LocalPlayer)
    if humanoid then
        pcall(function()
            humanoid.AutoRotate = true
            humanoid:Move(Vector3.zero, false)
        end)
    end
end

local StartGravityRushIfNeeded
do
    local GRAVITY_TP_MIN_DISTANCE = 1000
    local GRAVITY_TP_COOLDOWN = 4
    local GRAVITY_TP_CAST_TIMEOUT = 3
    local GRAVITY_TP_RELEASE_TIMEOUT = 3

    local function FindGravityTool()
        local containers = {
            GetCharacter(LocalPlayer),
            LocalPlayer:FindFirstChild("Backpack"),
        }
        for _, container in pairs(containers) do
            if container then
                for _, item in ipairs(container:GetChildren()) do
                    if item:IsA("Tool")
                        and item.ToolTip == "Blox Fruit"
                        and string.find(string.lower(item.Name), "gravity", 1, true)
                        and item:FindFirstChild("InFlight") then
                        local level = item:FindFirstChild("Level")
                        if not level or (tonumber(level.Value) or 0) >= 50 then
                            return item
                        end
                    end
                end
            end
        end
        return nil
    end

    -- Gravity's actual F skill uses unnamed RemoteFunctions parented to the
    -- Humanoid. The game server handles the destination and starts InFlight.
    local function InvokeGravityRemotes(humanoid, ...)
        local args = table.pack(...)
        local state = { Pending = 0, Calls = 0 }
        for _, remote in ipairs(humanoid:GetChildren()) do
            if remote:IsA("RemoteFunction") and remote.Name == "" then
                state.Pending += 1
                state.Calls += 1
                task.spawn(function()
                    pcall(function()
                        remote:InvokeServer(table.unpack(args, 1, args.n))
                    end)
                    state.Pending = math.max(0, state.Pending - 1)
                end)
            end
        end
        return state
    end

    local function GetGravityGoal(root, targetRoot)
        local aim = targetRoot.Position
        local goal = root.CFrame.Rotation + aim + Vector3.new(0, 3, 0)

        -- Match the source Auto Bounty's SafeGoal behaviour when Walk on Water
        -- is enabled: keep a Gravity arrival above the water surface.
        if Settings.WalkOnWater then
            local map = Workspace:FindFirstChild("Map")
            local plane = map and map:FindFirstChild("WaterBase-Plane")
            if plane and plane:IsA("BasePart") then
                local surface = plane.Position.Y + plane.Size.Y * 0.5
                if goal.Position.Y < surface + 12 then
                    goal = goal + Vector3.new(0, surface + 12 - goal.Position.Y, 0)
                end
            end
        end
        return goal, aim
    end

    local function ReleaseGravityFlight(tool, humanoid, targetPlayer, token)
        local root = GetRoot(LocalPlayer)
        local deadline = os.clock() + GRAVITY_TP_RELEASE_TIMEOUT
        while Alive() and token == GravityTeleportToken
            and tool.Parent == GetCharacter(LocalPlayer)
            and tool:FindFirstChild("InFlight")
            and tool.InFlight.Value == true
            and os.clock() < deadline do
            root = GetRoot(LocalPlayer) or root
            if root then
                InvokeGravityRemotes(humanoid, "F", root.CFrame)
            end
            task.wait(0.2)
        end
        task.wait(0.1)

        local finalRoot = GetRoot(LocalPlayer)
        local targetRoot = GetRoot(targetPlayer)
        if finalRoot and targetRoot and targetRoot.Parent then
            return (targetRoot.Position - finalRoot.Position).Magnitude
        end
        return math.huge
    end

    StartGravityRushIfNeeded = function()
        if not Settings.GravityTP or GravityTeleportBusy or not CurrentTarget then return false end
        if os.clock() - GravityTeleportLastAt < GRAVITY_TP_COOLDOWN then return false end

        local targetPlayer = CurrentTarget
        local targetRoot = GetRoot(targetPlayer)
        local myRoot = GetRoot(LocalPlayer)
        local humanoid = GetHumanoid(LocalPlayer)
        if not targetRoot or not myRoot or not humanoid or humanoid.Health <= 0 or humanoid.Sit then
            return false
        end

        local distance = (targetRoot.Position - myRoot.Position).Magnitude
        if distance <= GRAVITY_TP_MIN_DISTANCE then return false end

        local tool = FindGravityTool()
        if not tool then
            GravityTeleportLastAt = os.clock()
            LastError = "Gravity F TP needs the Gravity fruit (F mastery 50+). Normal chase continues."
            return false
        end

        GravityTeleportBusy = true
        GravityTeleportLastAt = os.clock()
        GravityTeleportToken += 1
        local token = GravityTeleportToken
        StopMovement()

        TrackThread(task.spawn(function()
            local ok, err = pcall(function()
                if not Alive() or token ~= GravityTeleportToken
                    or CurrentTarget ~= targetPlayer or not targetPlayer.Parent then
                    return
                end

                local currentCharacter = GetCharacter(LocalPlayer)
                local currentHumanoid = GetHumanoid(LocalPlayer)
                local currentRoot = GetRoot(LocalPlayer)
                if not currentCharacter or not currentHumanoid or not currentRoot
                    or currentHumanoid.Health <= 0 then
                    return
                end

                -- A delayed F reply may leave Gravity flight active after a
                -- previous attempt. Cancel it with the current root CFrame.
                if tool.Parent == currentCharacter and tool:FindFirstChild("InFlight")
                    and tool.InFlight.Value == true then
                    local finalDistance = ReleaseGravityFlight(tool, currentHumanoid, targetPlayer, token)
                    LastError = finalDistance <= 350 and nil
                        or "Gravity flight was already active; released it and resumed chase."
                    return
                end

                if tool.Parent ~= currentCharacter then
                    pcall(function() currentHumanoid:EquipTool(tool) end)
                    task.wait(0.05)
                end
                if tool.Parent ~= GetCharacter(LocalPlayer) then
                    LastError = "Could not equip Gravity fruit for F teleport."
                    return
                end

                local liveTargetRoot = GetRoot(targetPlayer)
                local liveRoot = GetRoot(LocalPlayer)
                if not liveTargetRoot or not liveRoot then return end
                local goal, aim = GetGravityGoal(liveRoot, liveTargetRoot)

                local cast = InvokeGravityRemotes(currentHumanoid, "F", true, goal, aim, true)
                if cast.Calls == 0 then
                    LastError = "Gravity F remote was not found under Humanoid."
                    return
                end

                local castDeadline = os.clock() + GRAVITY_TP_CAST_TIMEOUT
                local settleAt = nil
                while Alive() and token == GravityTeleportToken
                    and CurrentTarget == targetPlayer
                    and tool.Parent == GetCharacter(LocalPlayer)
                    and tool:FindFirstChild("InFlight")
                    and tool.InFlight.Value ~= true
                    and os.clock() < castDeadline do
                    if cast.Pending == 0 then
                        settleAt = settleAt or (os.clock() + 0.3)
                        if os.clock() >= settleAt then break end
                    else
                        settleAt = nil
                    end
                    task.wait(0.03)
                end

                local launched = tool.Parent == GetCharacter(LocalPlayer)
                    and tool:FindFirstChild("InFlight")
                    and tool.InFlight.Value == true
                if not launched then
                    LastError = "Gravity F did not start. Check that the fruit is Gravity and F is unlocked."
                    return
                end

                -- The source Auto Bounty releases F only after Gravity's cast
                -- completes; sending it repeatedly with our current CFrame
                -- cancels the flight without overwriting the server teleport.
                local finalDistance = ReleaseGravityFlight(tool, currentHumanoid, targetPlayer, token)
                if finalDistance <= 350 then
                    LastError = nil
                elseif finalDistance < math.huge then
                    LastError = "Gravity F moved you; target shifted. Normal chase is finishing the approach."
                else
                    LastError = "Gravity F completed; normal chase is continuing."
                end
            end)

            if not ok then
                LastError = "Gravity F TP: " .. tostring(err)
            end
            GravityTeleportBusy = false
        end))

        return true
    end

    -- Release a late Gravity F response if the original cast wait already
    -- ended before the server switched InFlight on.
    TrackThread(task.spawn(function()
        while Alive() do
            task.wait(0.2)
            if Settings.AutoBounty and Settings.GravityTP and not GravityTeleportBusy
                and os.clock() - GravityTeleportLastAt > 1.5 then
                local tool = FindGravityTool()
                local character = GetCharacter(LocalPlayer)
                local humanoid = GetHumanoid(LocalPlayer)
                local root = GetRoot(LocalPlayer)
                if tool and character and tool.Parent == character and humanoid and root
                    and tool:FindFirstChild("InFlight") and tool.InFlight.Value == true then
                    GravityTeleportBusy = true
                    local deadline = os.clock() + GRAVITY_TP_RELEASE_TIMEOUT
                    while Alive() and tool.Parent == GetCharacter(LocalPlayer)
                        and tool:FindFirstChild("InFlight") and tool.InFlight.Value == true
                        and os.clock() < deadline do
                        root = GetRoot(LocalPlayer) or root
                        if root then InvokeGravityRemotes(humanoid, "F", root.CFrame) end
                        task.wait(0.2)
                    end
                    GravityTeleportBusy = false
                end
            end
        end
    end))
end

local function SetTarget(player)
    CurrentTarget = player
    TargetLockedAt = os.clock()
    Stats.LastTargetName = player and player.Name or "—"
    TargetSkipUntil[player] = nil
    if Settings.SpectateTarget then StartTargetSpectate(player) end
    if LoadTargetPortrait then LoadTargetPortrait(player) end
    if AnimateTargetLock then AnimateTargetLock(player) end
end

local function ClearTarget(countAsKill)
    if countAsKill and CurrentTarget then
        Stats.Kills += 1
    end
    CurrentTarget = nil
    Stats.LastTargetName = "—"
    StopTargetSpectate()
    if TargetCardReset then TargetCardReset() end
    StopMovement()
end

-- When an automatic chase is abandoned, keep that player out of the scan
-- long enough to avoid immediately selecting the same target again.
local function AbandonCurrentTarget(countAsKill)
    local player = CurrentTarget
    if player and player.Parent then
        local cooldown = math.max(120, tonumber(Settings.TargetSkipSeconds) or 120)
        local retryAt = os.clock() + cooldown
        TargetSkipUntil[player] = math.max(TargetSkipUntil[player] or 0, retryAt)
    end
    ClearTarget(countAsKill)
end

local function SkipCurrentTarget()
    if CurrentTarget then
        TargetSkipUntil[CurrentTarget] = os.clock() + Settings.TargetSkipSeconds
        ClearTarget(false)
    end
end

local function ApplySelectedTeam()
    local teamName = Settings.SelectTeam
    if teamName ~= "Pirates" and teamName ~= "Marines" then return false end
    local currentTeam = LocalPlayer.Team
    if currentTeam and currentTeam.Name == teamName then return true end
    local commF = GetCommF()
    if not commF then return false end
    pcall(function() commF:InvokeServer("SetTeam", teamName) end)
    pcall(function() commF:InvokeServer("SetTeam2", teamName) end)
    return true
end

TrackThread(task.spawn(function()
    local deadline = os.clock() + 20
    local nextTry = 0
    while Alive() and os.clock() < deadline do
        local currentTeam = LocalPlayer.Team
        if currentTeam and currentTeam.Name == Settings.SelectTeam then break end
        if os.clock() >= nextTry then
            ApplySelectedTeam()
            nextTry = os.clock() + 1.5
        end
        task.wait(0.2)
    end
end))

local function ReadCombatStatus()
    local character = GetCharacter(LocalPlayer)
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local bottom = main and main:FindFirstChild("BottomHUDList")
    local combatLabel = bottom and bottom:FindFirstChild("InCombat")
    local visible = combatLabel and combatLabel:IsA("GuiObject") and combatLabel.Visible == true

    -- Read text from the combat HUD and its nested labels as well. Depending
    -- on the current HUD layout, the warning text may not be on the root object.
    local warningText = ""
    if combatLabel then
        if combatLabel:IsA("TextLabel") or combatLabel:IsA("TextButton") then
            warningText = combatLabel.Text
        end
        for _, child in ipairs(combatLabel:GetDescendants()) do
            if child:IsA("TextLabel") or child:IsA("TextButton") then
                warningText = warningText .. " " .. child.Text
            end
        end
    end

    local lowerText = string.lower(warningText)
    local textCombat = string.find(lowerText, "in combat", 1, true) ~= nil
        or string.find(lowerText, "combat", 1, true) ~= nil
    local textRisk = string.find(lowerText, "at risk", 1, true) ~= nil
    local attributeCombat = (character and character:GetAttribute("InCombat") == true)
        or LocalPlayer:GetAttribute("InCombat") == true

    -- Keep the remote event state separate from the HUD/attribute reading:
    -- don't overwrite the event flag with a temporary missing GUI element.
    local combatActive = InCombat == true or attributeCombat == true
        or visible == true or textCombat or textRisk
    local riskActive = CombatRisk == true or textRisk
    return combatActive, riskActive
end

local function TryEnablePVP()
    if not Settings.AutoPVP or os.clock() - LastPVPAt < 15 then return end
    if LocalPlayer:GetAttribute("PvpDisabled") ~= true then return end
    local commF = GetCommF()
    if not commF then return end
    LastPVPAt = os.clock()
    SafeCall(function() commF:InvokeServer("EnablePvp") end)
end

local function TryEnableHaki()
    if not Settings.AutoHaki or os.clock() - LastHakiAt < 4 then return end
    local character = GetCharacter(LocalPlayer)
    if not character or character:FindFirstChild("HasBuso") then return end
    local commF = GetCommF()
    if not commF then return end
    LastHakiAt = os.clock()
    SafeCall(function() commF:InvokeServer("Buso") end)
end

local function PressKey(keyCode, hold)
    local enumKey = Enum.KeyCode[keyCode]
    if not enumKey then return false end
    local duration = math.clamp(tonumber(hold) or 0.08, 0.05, 0.3)
    local ok = pcall(function()
        VirtualInputManager:SendKeyEvent(true, enumKey, false, game)
        task.wait(duration)
        VirtualInputManager:SendKeyEvent(false, enumKey, false, game)
    end)
    return ok
end

local function TryAutoKen()
    if not Settings.AutoKen or os.clock() - LastKenAt < 1.5 then return end
    local character = GetCharacter(LocalPlayer)
    if not character or character:FindFirstChild("KenDisabled") then return end
    if LocalPlayer:GetAttribute("KenActive") == true then return end
    LastKenAt = os.clock()
    PressKey("E", 0.08)
end

local function TryAutoV3()
    if not Settings.AutoV3 or os.clock() - LastV3At < 2 then return end
    local commE = GetCommE()
    if not commE then return end
    LastV3At = os.clock()
    SafeCall(function() commE:FireServer("ActivateAbility") end)
end

local function TryAutoV4()
    if not Settings.AutoV4 or os.clock() - LastV4At < 1 then return end
    local character = GetCharacter(LocalPlayer)
    if not character then return end
    local energy = character:FindFirstChild("RaceEnergy")
    local transformed = character:FindFirstChild("RaceTransformed")
    if not energy or (tonumber(energy.Value) or 0) < 1 or not transformed or transformed.Value then return end

    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local awakening = (backpack and backpack:FindFirstChild("Awakening")) or character:FindFirstChild("Awakening")
    local remote = awakening and awakening:FindFirstChild("RemoteFunction")
    if not remote or not remote:IsA("RemoteFunction") then return end

    LastV4At = os.clock()
    SafeCall(function() remote:InvokeServer(true) end)
end

TrackThread(task.spawn(function()
    while Alive() do
        if Settings.AutoBounty and Settings.AutoKen then SafeCall(TryAutoKen) end
        if Settings.AutoBounty and Settings.AutoV3 then SafeCall(TryAutoV3) end
        if Settings.AutoBounty and Settings.AutoV4 then SafeCall(TryAutoV4) end
        task.wait(0.5)
    end
end))

local function GetWaterPlane()
    local map = Workspace:FindFirstChild("Map")
    local plane = map and map:FindFirstChild("WaterBase-Plane")
    return plane and plane:IsA("BasePart") and plane or nil
end

local function RestoreWalkOnWater()
    local plane = WalkOnWaterPlane
    local originalSize = WalkOnWaterOriginalSize
    if plane and plane.Parent and originalSize then
        pcall(function() plane.Size = originalSize end)
    end
    WalkOnWaterPlane = nil
    WalkOnWaterOriginalSize = nil
end

local function StartWalkOnWater()
    Settings.WalkOnWater = true
    if WalkOnWaterThread then return end
    WalkOnWaterThread = TrackThread(task.spawn(function()
        while Alive() and Settings.WalkOnWater do
            local plane = GetWaterPlane()
            if plane then
                if plane ~= WalkOnWaterPlane then
                    WalkOnWaterPlane = plane
                    WalkOnWaterOriginalSize = plane.Size
                end
                pcall(function()
                    plane.Size = Vector3.new(1000, 112, 1000)
                end)
            end
            task.wait(0.2)
        end
        RestoreWalkOnWater()
        WalkOnWaterThread = nil
    end))
end

local function StopWalkOnWater()
    Settings.WalkOnWater = false
    RestoreWalkOnWater()
end

local PerformanceController = {}
do
-- Reversible, local-only graphics optimization modelled on RJR's queued FPS
-- optimization. It never removes characters, tools, hitboxes or remotes.
local FPSBoost = {
    Enabled = false,
    Saved = setmetatable({}, { __mode = "k" }),
    Seen = setmetatable({}, { __mode = "k" }),
    Queue = {},
    Head = 1,
    Tail = 0,
    Worker = nil,
    WorldAdded = nil,
    LightAdded = nil,
}
local function FPSWrite(object, property, value)
    pcall(function()
        local original = object[property]
        if original == value then return end
        local saved = FPSBoost.Saved[object]
        if not saved then saved = {}; FPSBoost.Saved[object] = saved end
        if not saved[property] then saved[property] = { Original = original } end
        saved[property].Applied = value
        object[property] = value
    end)
end
local function FPSProtected(object)
    local characters = Workspace:FindFirstChild("Characters")
    local cursor = object
    while cursor and cursor ~= Workspace and cursor ~= Lighting do
        if cursor == Workspace.CurrentCamera or cursor == characters
            or cursor:IsA("Tool") or cursor:IsA("GuiBase2d")
            or (cursor:IsA("Model") and cursor:FindFirstChildOfClass("Humanoid")) then
            return true
        end
        cursor = cursor.Parent
    end
    return false
end
local function FPSApply(object)
    if object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")
        or object:IsA("Fire") or object:IsA("Smoke") or object:IsA("Sparkles") then
        if not object.Parent or object.Parent.Name ~= "ElectricFire" then
            FPSWrite(object, "Enabled", false)
        end
    elseif object:IsA("PostEffect") then
        FPSWrite(object, "Enabled", false)
    elseif object:IsA("BasePart") then
        FPSWrite(object, "CastShadow", false)
        local map = Workspace:FindFirstChild("Map")
        if map and object:IsDescendantOf(map) then
            FPSWrite(object, "Material", Enum.Material.SmoothPlastic)
            FPSWrite(object, "Reflectance", 0)
        end
    elseif object:IsA("Decal") or object:IsA("Texture") then
        local map = Workspace:FindFirstChild("Map")
        if map and object:IsDescendantOf(map) then
            FPSWrite(object, "Transparency", 1)
        end
    end
end
local function FPSPush(object, walk)
    FPSBoost.Tail += 1
    FPSBoost.Queue[FPSBoost.Tail] = { Object = object, Walk = walk }
end
local function FPSDrain()
    local began, count = os.clock(), 0
    while FPSBoost.Head <= FPSBoost.Tail and count < 100 and os.clock() - began < 0.003 do
        local item = FPSBoost.Queue[FPSBoost.Head]
        FPSBoost.Queue[FPSBoost.Head] = nil
        FPSBoost.Head += 1
        count += 1
        local object = item.Object
        if FPSBoost.Enabled then
            if object and object.Parent and not FPSBoost.Seen[object] and not FPSProtected(object) then
                FPSBoost.Seen[object] = true
                pcall(FPSApply, object)
                if item.Walk then
                    for _, child in ipairs(object:GetChildren()) do FPSPush(child, true) end
                end
            end
        else
            local saved = object and FPSBoost.Saved[object]
            if saved then
                for property, record in pairs(saved) do
                    pcall(function()
                        if object[property] == record.Applied then object[property] = record.Original end
                    end)
                end
                FPSBoost.Saved[object] = nil
            end
        end
    end
    if FPSBoost.Head > FPSBoost.Tail then
        FPSBoost.Queue, FPSBoost.Head, FPSBoost.Tail = {}, 1, 0
        if not FPSBoost.Enabled and FPSBoost.Worker then
            FPSBoost.Worker:Disconnect()
            FPSBoost.Worker = nil
        end
    end
end
local function SetFPSBoost(enabled)
    enabled = enabled == true
    if FPSBoost.Enabled == enabled then return end
    FPSBoost.Enabled = enabled
    if FPSBoost.WorldAdded then FPSBoost.WorldAdded:Disconnect(); FPSBoost.WorldAdded = nil end
    if FPSBoost.LightAdded then FPSBoost.LightAdded:Disconnect(); FPSBoost.LightAdded = nil end
    FPSBoost.Queue, FPSBoost.Head, FPSBoost.Tail = {}, 1, 0
    FPSBoost.Seen = setmetatable({}, { __mode = "k" })
    if enabled then
        FPSWrite(Lighting, "GlobalShadows", false)
        local terrain = Workspace:FindFirstChildOfClass("Terrain")
        if terrain then
            FPSWrite(terrain, "WaterWaveSize", 0)
            FPSWrite(terrain, "WaterWaveSpeed", 0)
            FPSWrite(terrain, "WaterReflectance", 0)
        end
        pcall(function()
            local rendering = settings().Rendering
            FPSWrite(rendering, "QualityLevel", Enum.QualityLevel.Level01)
        end)
        FPSPush(Workspace, true)
        FPSPush(Lighting, true)
        FPSBoost.WorldAdded = Workspace.DescendantAdded:Connect(function(object) FPSPush(object, false) end)
        FPSBoost.LightAdded = Lighting.DescendantAdded:Connect(function(object) FPSPush(object, false) end)
    else
        for object in pairs(FPSBoost.Saved) do FPSPush(object, false) end
    end
    if not FPSBoost.Worker then
        FPSBoost.Worker = RunService.Heartbeat:Connect(FPSDrain)
    end
end
function PerformanceController.Start()
    Settings.FPSBoost = true
    SetFPSBoost(true)
end
function PerformanceController.Stop()
    Settings.FPSBoost = false
    SetFPSBoost(false)
end
end
if Settings.FPSBoost then PerformanceController.Start() end

local ESPController = {}
do
-- ESP for player targets: all display elements are controlled by the supplied flags.
local ESPObjects = {}
local function RemovePlayerESP(player)
    local objects = ESPObjects[player]
    if objects then
        if objects.Highlight and objects.Highlight.Parent then objects.Highlight:Destroy() end
        if objects.Billboard and objects.Billboard.Parent then objects.Billboard:Destroy() end
        ESPObjects[player] = nil
    end
    local character = player and player.Character
    if character then
        local oldHighlight = character:FindFirstChild("NidalESPHighlight")
        if oldHighlight then oldHighlight:Destroy() end
        local head = character:FindFirstChild("Head")
        local oldBillboard = head and head:FindFirstChild("NidalESPBillboard")
        if oldBillboard then oldBillboard:Destroy() end
    end
end
local function CreatePlayerESP(player)
    if player == LocalPlayer then return nil end
    local character = GetCharacter(player)
    local head = character and character:FindFirstChild("Head")
    local humanoid = GetHumanoid(player)
    if not character or not head or not humanoid or humanoid.Health <= 0 then
        RemovePlayerESP(player)
        return nil
    end

    local objects = ESPObjects[player]
    if objects and objects.Character ~= character then
        RemovePlayerESP(player)
        objects = nil
    end
    if not objects then
        objects = { Character = character }
        ESPObjects[player] = objects
    end

    if not objects.Highlight or not objects.Highlight.Parent then
        local highlight = Instance.new("Highlight")
        highlight.Name = "NidalESPHighlight"
        highlight.FillColor = Color3.fromRGB(255, 80, 80)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.6
        highlight.OutlineTransparency = 0.1
        highlight.Adornee = character
        highlight.Parent = character
        objects.Highlight = highlight
    end
    if not objects.Billboard or not objects.Billboard.Parent then
        local billboard = Instance.new("BillboardGui")
        billboard.Name = "NidalESPBillboard"
        billboard.AlwaysOnTop = true
        billboard.AutoLocalize = false
        billboard.Size = UDim2.new(0, 200, 0, 110)
        billboard.StudsOffset = Vector3.new(0, 4.5, 0)
        billboard.Adornee = head
        billboard.Parent = head

        local info = Instance.new("TextLabel")
        info.Name = "InfoLabel"
        info.AutoLocalize = false
        info.Size = UDim2.new(1, 0, 0, 80)
        info.BackgroundTransparency = 1
        info.TextStrokeTransparency = 0.1
        info.TextStrokeColor3 = Color3.new(0, 0, 0)
        info.Font = Enum.Font.GothamBold
        info.TextSize = Settings.ESP_FontSize
        info.TextColor3 = Color3.new(1, 1, 1)
        info.RichText = true
        info.TextYAlignment = Enum.TextYAlignment.Bottom
        info.Parent = billboard

        local barBack = Instance.new("Frame")
        barBack.Name = "HealthBarBG"
        barBack.Size = UDim2.new(0, 110, 0, 5)
        barBack.Position = UDim2.new(0.5, -55, 0, 92)
        barBack.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        barBack.BorderSizePixel = 0
        barBack.Parent = billboard
        local backCorner = Instance.new("UICorner")
        backCorner.CornerRadius = UDim.new(1, 0)
        backCorner.Parent = barBack
        local barFill = Instance.new("Frame")
        barFill.Name = "HealthBarFG"
        barFill.Size = UDim2.fromScale(1, 1)
        barFill.BackgroundColor3 = Color3.fromRGB(0, 255, 130)
        barFill.BorderSizePixel = 0
        barFill.Parent = barBack
        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = barFill

        objects.Billboard = billboard
        objects.Info = info
        objects.BarBG = barBack
        objects.BarFG = barFill
    end
    return objects
end
local function IsPlayerPVPEnabled(player)
    return player:GetAttribute("PvpDisabled") ~= true
end
TrackThread(task.spawn(function()
    while Alive() do
        task.wait(0.2)
        if Settings.ESP then
            local myRoot = GetRoot(LocalPlayer)
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then
                    local root = GetRoot(player)
                    local humanoid = GetHumanoid(player)
                    local head = player.Character and player.Character:FindFirstChild("Head")
                    if root and humanoid and head and humanoid.Health > 0 then
                        local objects = CreatePlayerESP(player)
                        if objects and objects.Info then
                            local parts = {}
                            if Settings.ESP_ShowName then
                                table.insert(parts, "<b>" .. player.Name .. "</b>")
                            end
                            if Settings.ESP_ShowLevel then
                                table.insert(parts, '<font color="#FFFFFF">Lv. ' .. tostring(GetLevel(player) or "???") .. '</font>')
                            end
                            if Settings.ESP_ShowPVP then
                                local color = IsPlayerPVPEnabled(player) and "#00FF88" or "#FF4D4D"
                                local text = IsPlayerPVPEnabled(player) and "[ PVP ON ]" or "[ PVP OFF ]"
                                table.insert(parts, '<font color="' .. color .. '">' .. text .. '</font>')
                            end
                            local line = ""
                            if Settings.ESP_ShowHealth then
                                line = '<font color="#FFFFFF">HP: ' .. math.floor(humanoid.Health)
                                    .. "/" .. math.floor(humanoid.MaxHealth) .. '</font> '
                            end
                            if Settings.ESP_ShowDistance and myRoot then
                                line = line .. '<font color="#FFFFFF">['
                                    .. math.floor((myRoot.Position - root.Position).Magnitude) .. 'm]</font>'
                            end
                            if line ~= "" then table.insert(parts, line) end
                            objects.Info.Text = table.concat(parts, "\n")
                            objects.Info.TextSize = math.clamp(tonumber(Settings.ESP_FontSize) or 8, 8, 28)
                            objects.BarBG.Visible = Settings.ESP_ShowHealth
                            local percent = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
                            objects.BarFG.Size = UDim2.fromScale(percent, 1)
                            if percent > 0.5 then
                                objects.BarFG.BackgroundColor3 = Color3.fromRGB(255 * (1 - percent) * 2, 255, 50)
                            else
                                objects.BarFG.BackgroundColor3 = Color3.fromRGB(255, 255 * percent * 2, 50)
                            end
                        end
                    elseif ESPObjects[player] then
                        RemovePlayerESP(player)
                    end
                end
            end
        else
            for player in pairs(ESPObjects) do RemovePlayerESP(player) end
        end
    end
end))
TrackConnection(Players.PlayerRemoving:Connect(RemovePlayerESP))

function ESPController.Stop()
    for player in pairs(ESPObjects) do
        RemovePlayerESP(player)
    end
end
end

-- Restore the saved Walk on Water preference on launch.
if Settings.WalkOnWater then
    StartWalkOnWater()
end

local function TryAutoSoru()
    if not Settings.AutoSoru or os.clock() - LastSoruAt < 10 then return end
    local myRoot = GetRoot(LocalPlayer)
    local targetRoot = CurrentTarget and GetRoot(CurrentTarget)
    if not myRoot or not targetRoot then return end
    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    if distance < 35 or distance > 900 then return end
    local commE = GetCommE()
    if not commE then return end
    local start = myRoot.CFrame
    local destination = targetRoot.Position + Vector3.new(0, 3, 0)
    LastSoruAt = os.clock()
    SafeCall(function()
        commE:FireServer("Soru", start, CFrame.new(destination), Workspace:GetServerTimeNow(), math.random(1, 999999999))
    end)
end

local function GetEquippedTool()
    local character = GetCharacter(LocalPlayer)
    return character and character:FindFirstChildOfClass("Tool")
end

local function EnsureWeaponEquipped()
    if not Settings.AutoEquip then return GetEquippedTool() end
    local character = GetCharacter(LocalPlayer)
    local humanoid = GetHumanoid(LocalPlayer)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not character or not humanoid or not backpack then return nil end

    local equipped = GetEquippedTool()
    if equipped and equipped.ToolTip == Settings.HoldWeapon then return equipped end

    for _, tool in ipairs(backpack:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == Settings.HoldWeapon then
            SafeCall(function() humanoid:EquipTool(tool) end)
            task.wait(0.06)
            return GetEquippedTool() or tool
        end
    end
    return equipped
end

-- Mirror RJR's HoldWeapon behaviour: keep the selected weapon equipped between
-- skill casts, but leave the skill cycle free to switch weapons while casting.
TrackThread(task.spawn(function()
    while Alive() do
        task.wait(0.5)
        if Settings.AutoBounty and os.clock() - LastSkillAt > 1.5 then
            SafeCall(EnsureWeaponEquipped)
        end
    end
end))

local function TryFastAttack()
    if not Settings.AutoAttack or not CurrentTarget then return end
    local character = GetCharacter(LocalPlayer)
    local myRoot = GetRoot(LocalPlayer)
    local targetCharacter = GetCharacter(CurrentTarget)
    local targetRoot = GetRoot(CurrentTarget)
    local targetHumanoid = GetHumanoid(CurrentTarget)
    if not character or not myRoot or not targetCharacter or not targetRoot or not targetHumanoid then return end
    if targetHumanoid.Health <= 0 then return end
    local distance = (targetRoot.Position - myRoot.Position).Magnitude
    if distance > math.min(Settings.AttackRange, 35) then return end

    local equipped = GetEquippedTool()
    -- Do not send automatic M1 / punch hits while a Melee tool is equipped.
    -- ALL SKILLS (Z/X/C) remains independent and continues to work.
    if equipped and equipped.ToolTip == "Melee" then return end
    if not equipped and not character:FindFirstChild("EquippedWeapon") then return end

    if os.clock() - LastM1At < Settings.M1Interval then return end
    LastM1At = os.clock()
    AimController.LastAction = "m1r"
    AimController.M1ActiveUntil = os.clock() + 0.5

    -- Nidal Hub's fruit-M1 pattern, narrowed to the currently selected bounty target.
    if equipped and equipped.ToolTip == "Blox Fruit" then
        local leftClick = equipped:FindFirstChild("LeftClickRemote")
        if leftClick and leftClick:IsA("RemoteEvent") and distance <= 35 then
            local direction = (targetRoot.Position - myRoot.Position)
            if direction.Magnitude > 0 then
                SafeCall(function() leftClick:FireServer(direction.Unit, 1, true) end)
            end
        end
    elseif equipped and equipped.ToolTip == "Gun" and os.clock() - LastGunM1At >= 0.22 then
        -- Standard Tool activation gives non-Dragonstorm guns their regular M1
        -- path. Nidal Hub uses a special Dragonstorm-only remote hook; this
        -- generic path avoids copying that version-sensitive decompiled code.
        LastGunM1At = os.clock()
        SafeCall(function() equipped:Activate() end)
    end

    local net = GetNet()
    if not net then return end
    local registerAttack = net:FindFirstChild("RE/RegisterAttack")
    local registerHit = net:FindFirstChild("RE/RegisterHit")
    if not registerAttack or not registerHit then return end
    local targetPart = targetCharacter:FindFirstChild("Head") or targetRoot
    SafeCall(function()
        registerAttack:FireServer(0)
        registerHit:FireServer(targetPart, { { targetCharacter, targetRoot } })
    end)
end

local function BuildAllEquipmentSkillCycle()
    local keyMap = Settings.SkillKeys or {
        Melee = { "Z", "X", "C" },
        Sword = { "Z", "X" },
        ["Blox Fruit"] = { "Z", "X", "C", "V" },
        Gun = { "Z", "X" },
    }
    local priority = { Melee = 1, Sword = 2, ["Blox Fruit"] = 3, Gun = 4 }
    local tools, seen = {}, {}
    local character = GetCharacter(LocalPlayer)
    local backpack = LocalPlayer:FindFirstChild("Backpack")

    local transformedValue = character and character:FindFirstChild("RaceTransformed")
    local isV4Transformed = transformedValue and transformedValue.Value == true
    for _, container in ipairs({ character, backpack }) do
        if container then
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") then
                    local weaponTip = tool.ToolTip
                    local v4Gate = Settings.V4Only and Settings.V4Only[weaponTip] == true
                    if keyMap[weaponTip] and not seen[tool] and (not v4Gate or isV4Transformed) then
                        seen[tool] = true
                        table.insert(tools, tool)
                    end
                end
            end
        end
    end

    table.sort(tools, function(a, b)
        local pa = priority[a.ToolTip] or 99
        local pb = priority[b.ToolTip] or 99
        if pa == pb then return a.Name < b.Name end
        return pa < pb
    end)

    local sequence = {}
    for _, tool in ipairs(tools) do
        for _, key in ipairs(keyMap[tool.ToolTip]) do
            table.insert(sequence, { Tool = tool, Key = key })
        end
    end
    return sequence
end

local function TryAutoSkills()
    if not Settings.AutoSkills or not CurrentTarget or os.clock() - LastSkillAt < 0.22 then return end
    local myRoot = GetRoot(LocalPlayer)
    local targetRoot = GetRoot(CurrentTarget)
    local humanoid = GetHumanoid(LocalPlayer)
    if not myRoot or not targetRoot or not humanoid then return end
    if (targetRoot.Position - myRoot.Position).Magnitude > 140 then return end

    local sequence = BuildAllEquipmentSkillCycle()
    if #sequence == 0 then return end
    if SkillCycleIndex > #sequence then SkillCycleIndex = 1 end

    local action = sequence[SkillCycleIndex]
    SkillCycleIndex = (SkillCycleIndex % #sequence) + 1
    local character = GetCharacter(LocalPlayer)
    if not action.Tool or not action.Tool.Parent then return end
    if action.Tool.Parent ~= character then
        SafeCall(function() humanoid:EquipTool(action.Tool) end)
        task.wait(0.06)
    end
    if action.Tool.Parent ~= GetCharacter(LocalPlayer) then return end

    local weaponTip = action.Tool.ToolTip
    local holds = Settings.Hold and Settings.Hold[weaponTip]
    local holdDuration = holds and tonumber(holds[action.Key]) or 0.1
    holdDuration = math.clamp(holdDuration, 0.1, 1)

    AimController.LastAction = "skill"
    AimController.LastSkillKey = action.Key
    AimController.SkillActiveUntil = os.clock() + holdDuration + 0.2
    PressKey(action.Key, holdDuration)
    LastSkillAt = os.clock()
end

-- Optional Dragonstorm firing. This uses the game's current client combat
-- controller validator; it is version-dependent and remains disabled by default.
do
    local Dragon = { Ready = false, ShootFunc = nil, Index = nil }

    local function InitDragonstorm()
        if Dragon.Ready or type(debug) ~= "table"
            or type(debug.getupvalues) ~= "function"
            or type(debug.getupvalue) ~= "function"
            or type(debug.setupvalue) ~= "function" then
            return
        end

        local ok = pcall(function()
            local controllers = ReplicatedStorage:FindFirstChild("Controllers")
            local moduleScript = controllers and controllers:FindFirstChild("CombatController")
            if not moduleScript then return end
            local controller = require(moduleScript)
            if type(controller) ~= "table" or type(controller.Attack) ~= "function" then return end

            for _, value in ipairs(debug.getupvalues(controller.Attack)) do
                if type(value) == "function" then
                    for index, upvalue in ipairs(debug.getupvalues(value)) do
                        if upvalue == 727595 then
                            Dragon.ShootFunc = value
                            Dragon.Index = {
                                u25 = index - 3, u21 = index - 2, u24 = index - 1,
                                u20 = index, u22 = index + 1, u23 = index + 2, u26 = index + 3,
                            }
                            break
                        end
                    end
                    if Dragon.ShootFunc then break end
                end
            end
        end)
        Dragon.Ready = ok and Dragon.ShootFunc ~= nil
    end

    local function FireDragonstormShot(position, hitPart)
        if not Dragon.Ready or not Dragon.ShootFunc or not Dragon.Index then return false end
        local idx = Dragon.Index
        local u20 = debug.getupvalue(Dragon.ShootFunc, idx.u20)
        local u21 = debug.getupvalue(Dragon.ShootFunc, idx.u21)
        local u22 = debug.getupvalue(Dragon.ShootFunc, idx.u22)
        local u23 = debug.getupvalue(Dragon.ShootFunc, idx.u23)
        local u24 = debug.getupvalue(Dragon.ShootFunc, idx.u24)
        local u25 = debug.getupvalue(Dragon.ShootFunc, idx.u25)
        local u26 = debug.getupvalue(Dragon.ShootFunc, idx.u26)
        if type(u20) ~= "number" or type(u21) ~= "number" or type(u22) ~= "number"
            or type(u23) ~= "number" or type(u24) ~= "number" or type(u25) ~= "number"
            or type(u26) ~= "number" or u22 == 0 or u23 == 0 then
            return false
        end

        local u79 = u25 * u21
        local u80 = (u24 * u21 + u25 * u20) % u22
        u80 = (u80 * u22 + u79) % u23
        u24 = math.floor(u80 / u22)
        u25 = u80 - u24 * u22
        u26 += 1
        debug.setupvalue(Dragon.ShootFunc, idx.u24, u24)
        debug.setupvalue(Dragon.ShootFunc, idx.u25, u25)
        debug.setupvalue(Dragon.ShootFunc, idx.u26, u26)

        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local validator = remotes and remotes:FindFirstChild("Validator2")
        local net = GetNet()
        local shootEvent = net and net:FindFirstChild("RE/ShootGunEvent")
        if not validator or not shootEvent then return false end
        validator:FireServer(math.floor(u80 / u23 * 16777215), u26)
        shootEvent:FireServer(position, { hitPart })
        return true
    end

    TrackThread(task.spawn(function()
        while Alive() do
            if Settings.Dragonstorm and Settings.AutoBounty then
                if not Dragon.Ready then
                    InitDragonstorm()
                else
                    local character = GetCharacter(LocalPlayer)
                    local tool = character and character:FindFirstChildOfClass("Tool")
                    local targetRoot = CurrentTarget and GetRoot(CurrentTarget)
                    local myRoot = GetRoot(LocalPlayer)
                    if tool and tool.Name == "Dragonstorm" and targetRoot and myRoot
                        and (targetRoot.Position - myRoot.Position).Magnitude <= 450
                        and not GravityTeleportBusy then
                        SafeCall(FireDragonstormShot, targetRoot.Position, targetRoot)
                    end
                end
            end
            task.wait(Dragon.Ready and 0.08 or 1)
        end
    end))
end

-- Optional Void Fruit M1 mode, off by default. It uses the fruit tool's
-- LeftClickRemote and the fruit-specific maximum combo value.
do
    local function FindFruitTool()
        for _, container in pairs({ GetCharacter(LocalPlayer), LocalPlayer:FindFirstChild("Backpack") }) do
            if container then
                for _, tool in ipairs(container:GetChildren()) do
                    if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then return tool end
                end
            end
        end
        return nil
    end

    local function GetFruitMaxCombo(tool)
        if not tool then return 5 end
        local name = tool.Name
        if name == "T-Rex-T-Rex" then return 4 end
        if name == "Blade-Blade" then return 2 end
        if name == "Pain-Pain" or name == "Control-Control" then return 4 end
        if name == "Gas-Gas" then return 5 end
        if name == "Dragon-Dragon" then
            local character = GetCharacter(LocalPlayer)
            return character and character:FindFirstChild("DragonHybrid") and 5 or 3
        end
        return 5
    end

    TrackThread(task.spawn(function()
        while Alive() do
            task.wait(0.1)
            if Settings.VoidFruitM1 and Settings.AutoBounty then
                local fruit = FindFruitTool()
                local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
                if remote and remote:IsA("RemoteEvent") then
                    SafeCall(function()
                        remote:FireServer(Vector3.new(9e30, 9e30, 9e30), GetFruitMaxCombo(fruit), true)
                    end)
                end
            end
        end
    end))
end

local function UpdateChase()
    if not Settings.AutoBounty or not CurrentTarget then
        StopMovement()
        return
    end

    local myRoot = GetRoot(LocalPlayer)
    local myHumanoid = GetHumanoid(LocalPlayer)
    local targetRoot = GetRoot(CurrentTarget)
    local targetHumanoid = GetHumanoid(CurrentTarget)
    if not myRoot or not myHumanoid or myHumanoid.Health <= 0 then
        ClearTarget(false)
        return
    end
    if not targetRoot or not targetHumanoid then
        AbandonCurrentTarget(false)
        return
    end
    if targetHumanoid.Health <= 0 then
        AbandonCurrentTarget(true)
        return
    end

    if GravityTeleportBusy then
        StopSpeedBoost()
        return
    end
    if StartGravityRushIfNeeded() then
        StopSpeedBoost()
        return
    end

    -- The regular chase no longer uses LinearVelocity, anti-gravity, noclip or
    -- CFrame steering. It uses Nidal Hub's WalkSpeed boost and normal humanoid physics.
    if Runtime.Flight.Velocity then
        Runtime.Flight.Velocity.VectorVelocity = Vector3.zero
    end
    ClearFlight()
    RestoreCollision()
    if not EnsureNidalSpeedBoost(myHumanoid) then return end
    myHumanoid.AutoRotate = true

    TryEnablePVP()
    TryEnableHaki()
    TryAutoV3()
    TryAutoSoru()
    TryFastAttack()
    TryAutoSkills()
end

local function IsBountyAtRisk()
    local _, risk = ReadCombatStatus()
    return risk == true
end

local function IsHopBlockedByCombat()
    local inCombat, atRisk = ReadCombatStatus()
    return inCombat or atRisk, atRisk
end

local function TryAutoFlee()
    if not Settings.AutoFlee or not Settings.AutoBounty then
        Runtime.Fleeing = false
        return false
    end
    local humanoid = GetHumanoid(LocalPlayer)
    local root = GetRoot(LocalPlayer)
    if not humanoid or not root or humanoid.Health <= 0 then return false end
    local percent = (humanoid.Health / math.max(humanoid.MaxHealth, 1)) * 100
    local recoverAt = math.max(Settings.FleeHP, tonumber(Settings.GravityFleeRecoverHP) or 90)

    -- Hysteresis: start fleeing at AutoFleeHP, but do not resume the chase
    -- until the configured recovery percentage has been reached.
    if Runtime.Fleeing then
        if percent >= recoverAt then
            Runtime.Fleeing = false
            FlyStop()
            ClearFlight()
            RestoreCollision()
            LastStatus = "CHASING"
            return false
        end
    elseif percent > Settings.FleeHP then
        return false
    end

    Runtime.Fleeing = true
    StopSpeedBoost()
    ApplyNoclip(GetCharacter(LocalPlayer))
    FlyMoveTo(root.Position + Vector3.new(0, 100, 0))
    LastStatus = "FLEEING"
    return true
end

local UpdateStatus
local HopInProgress = false
local VisitedServerIds = type(ENV.__NightBountyVisitedServers) == "table"
    and ENV.__NightBountyVisitedServers or {}
ENV.__NightBountyVisitedServers = VisitedServerIds
VisitedServerIds[game.JobId] = true

local NIGHT_BOUNTY_RAW_URL = "https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NightBountyHub.lua"

local function FetchServerList(timeout)
    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if not browser or not browser:IsA("RemoteFunction") then
        return nil, "Server browser remote unavailable"
    end

    local servers = {}
    local pending = 0
    local completed = 0
    local maxPages = 100

    -- The in-game browser paginates by page number. Stagger requests in
    -- parallel instead of yielding through 30 pages sequentially.
    for page = 1, maxPages do
        local pageNumber = page
        pending += 1
        task.delay(pageNumber * 0.02, function()
            local ok, result = pcall(function()
                return browser:InvokeServer(pageNumber)
            end)
            if not ok then
                task.wait(0.35)
                ok, result = pcall(function()
                    return browser:InvokeServer(pageNumber)
                end)
            end

            if ok and type(result) == "table" then
                for jobId, info in pairs(result) do
                    if type(jobId) == "string" and type(info) == "table" then
                        servers[jobId] = {
                            JobId = jobId,
                            Count = tonumber(info.Count) or 0,
                            Region = tostring(info.Region or "Unknown"),
                            Bounty = tonumber(info.Bounty) or 0,
                        }
                    end
                end
            end

            completed += 1
            pending -= 1
        end)
    end

    local deadline = os.clock() + (timeout or 20)
    while pending > 0 and os.clock() < deadline do
        task.wait(0.1)
    end

    if next(servers) == nil then
        return nil, completed < maxPages and "Server list timed out or returned no pages" or "Server list is empty"
    end
    return servers
end

local function ServerMatchesRegion(info)
    local wanted = tostring(Settings.ServerRegion or "Random")
    if wanted == "" or string.lower(wanted) == "random" then return true end
    return string.find(string.lower(tostring(info.Region or "")), string.lower(wanted), 1, true) ~= nil
end

local function GetHopBountyMinimum()
    local label = tostring(Settings.HopBountyRange or "")
    local numberText = string.match(label, "([%d%.]+%s*[Mm]?)")
    if not numberText then return 0 end
    local number, unit = string.match(numberText, "([%d%.]+)%s*([Mm]?)")
    local minimum = tonumber(number) or 0
    if string.lower(unit or "") == "m" then minimum *= 1000000 end
    return minimum + 1
end

local function CollectHopCandidates(servers, mode)
    local candidates = {}
    local minPlayers = math.clamp(tonumber(Settings.ServerMinPlayers) or 1, 1, 20)
    local maxPlayers = math.clamp(tonumber(Settings.ServerMaxPlayers) or 12, minPlayers, 20)
    local minBounty = GetHopBountyMinimum()
    for jobId, info in pairs(servers or {}) do
        local count = tonumber(info.Count) or 0
        local serverBounty = tonumber(info.Bounty) or 0
        local notCurrent = jobId ~= game.JobId
        local notVisited = not VisitedServerIds[jobId]
        local regionOk = ServerMatchesRegion(info)
        local playerOk = count >= 1 and count < 20

        if notCurrent and notVisited and playerOk then
            local match = false
            if mode == "strict" then
                match = regionOk and count >= minPlayers and count <= maxPlayers
                    and serverBounty >= minBounty
            elseif mode == "region" then
                match = regionOk
            else
                match = true
            end
            if match then
                table.insert(candidates, info)
            end
        end
    end
    return candidates
end

local function PickServer(servers)
    local candidates = CollectHopCandidates(servers, "strict")
    if #candidates == 0 then candidates = CollectHopCandidates(servers, "region") end
    if #candidates == 0 then candidates = CollectHopCandidates(servers, "any") end

    -- If every visible server was already visited, start a fresh rotation
    -- while still excluding the current server.
    if #candidates == 0 then
        table.clear(VisitedServerIds)
        VisitedServerIds[game.JobId] = true
        ENV.__NightBountyVisitedServers = VisitedServerIds
        candidates = CollectHopCandidates(servers, "strict")
        if #candidates == 0 then candidates = CollectHopCandidates(servers, "region") end
        if #candidates == 0 then candidates = CollectHopCandidates(servers, "any") end
    end

    if #candidates == 0 then return nil end
    return candidates[math.random(1, #candidates)]
end

local function QueueNightBountyReexecution()
    local loaderUrl = tostring(ENV.NIGHT_BOUNTY_LOADER or NIGHT_BOUNTY_RAW_URL)
    local source = "task.wait(5); loadstring(game:HttpGet("
        .. string.format("%q", loaderUrl) .. "))()"

    local queueFunctions = {}
    local function AddQueueFunction(candidate)
        if type(candidate) == "function" then
            table.insert(queueFunctions, candidate)
        end
    end
    AddQueueFunction(ENV.queue_on_teleport)
    AddQueueFunction(ENV.queueonteleport)
    AddQueueFunction(type(ENV.syn) == "table" and ENV.syn.queue_on_teleport or nil)
    AddQueueFunction(type(ENV.fluxus) == "table" and ENV.fluxus.queue_on_teleport or nil)
    -- Some executors expose queue helpers as globals without copying them to getgenv().
    pcall(function() AddQueueFunction(queue_on_teleport) end)
    pcall(function() AddQueueFunction(queueonteleport) end)
    pcall(function() if type(syn) == "table" then AddQueueFunction(syn.queue_on_teleport) end end)
    pcall(function() if type(fluxus) == "table" then AddQueueFunction(fluxus.queue_on_teleport) end end)

    for _, queueFunction in ipairs(queueFunctions) do
        local ok = pcall(queueFunction, source)
        if ok then return true end
    end
    return false
end

local function BlockHopIfCombatActive()
    local blocked, atRisk = IsHopBlockedByCombat()
    if not blocked then return false end

    LastStatus = atRisk and "AT RISK" or "IN COMBAT"
    LastError = nil
    if UpdateStatus then UpdateStatus(LastStatus) end
    HopInProgress = false
    return true
end

local function DoServerHop()
    if HopInProgress or os.clock() - LastHopAt < 12 then return false end
    if BlockHopIfCombatActive() then return false end

    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if not browser or not browser:IsA("RemoteFunction") then
        LastError = "Server browser remote unavailable"
        LastStatus = "HOP FAILED"
        if UpdateStatus then UpdateStatus("HOP FAILED") end
        return false
    end

    HopInProgress = true
    LastHopAt = os.clock()
    LastStatus = "SERVER HOP"
    LastError = nil
    if UpdateStatus then UpdateStatus("SERVER HOP") end
    ClearTarget(false)

    task.spawn(function()
        local startJobId = game.JobId
        local ok, servers, fetchError = pcall(FetchServerList, 20)
        if not ok then
            fetchError = tostring(servers)
            servers = nil
        end

        if not Alive() then
            HopInProgress = false
            return
        end
        if BlockHopIfCombatActive() then return end

        local server = servers and PickServer(servers) or nil
        if not server then
            LastError = fetchError or "No eligible server found"
            LastStatus = "HOP FAILED"
            if UpdateStatus then UpdateStatus("HOP FAILED") end
            HopInProgress = false
            return
        end

        -- Queue the loader before asking the in-game browser to teleport.
        local queued = QueueNightBountyReexecution()
        if not queued then
            LastError = "Hop can continue, but this executor has no queue-on-teleport API"
        end

        if BlockHopIfCombatActive() then return end

        VisitedServerIds[server.JobId] = true
        ENV.__NightBountyVisitedServers = VisitedServerIds

        local teleportOk, teleportResult = pcall(function()
            return browser:InvokeServer("teleport", server.JobId)
        end)

        if not teleportOk or teleportResult == false then
            LastError = "Server teleport request failed: " .. tostring(teleportResult)
            LastStatus = "HOP FAILED"
            if UpdateStatus then UpdateStatus("HOP FAILED") end
            HopInProgress = false
            return
        end

        LastStatus = "HOPPING"
        if UpdateStatus then UpdateStatus("HOPPING") end
        task.delay(15, function()
            if Alive() and game.JobId == startJobId and HopInProgress then
                LastError = "Teleport did not start; try HOP again"
                LastStatus = "HOP FAILED"
                if UpdateStatus then UpdateStatus("HOP FAILED") end
                HopInProgress = false
            end
        end)
    end)

    return true
end

-- Minimal, modern overlay similar in structure to the supplied video.
local function GetGuiParent()
    local parent
    pcall(function()
        if type(gethui) == "function" then parent = gethui() end
    end)
    if parent then return parent end
    local ok, coreGui = pcall(function() return game:GetService("CoreGui") end)
    if ok and coreGui then return coreGui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local function New(className, parent, properties)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local GuiParent = GetGuiParent()
for _, oldName in ipairs({ "NidalBountyHub", "NightBountyHub" }) do
    local oldGui = GuiParent:FindFirstChild(oldName)
    if oldGui then oldGui:Destroy() end
end

local Screen = New("ScreenGui", GuiParent, {
    Name = "NidalBountyHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 10020,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local Panel = New("Frame", Screen, {
    Name = "Panel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(553, 280),
    BackgroundColor3 = Color3.fromRGB(18, 23, 31),
    BackgroundTransparency = 0,
    BorderSizePixel = 0,
})
New("UICorner", Panel, { CornerRadius = UDim.new(0, 14) })
local PanelStroke = New("UIStroke", Panel, { Color = Color3.fromRGB(73, 84, 99), Transparency = 0.25, Thickness = 1 })
local PanelStrokeGradient = New("UIGradient", PanelStroke, {
    Rotation = 0,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(151, 105, 255)),
        ColorSequenceKeypoint.new(0.52, Color3.fromRGB(30, 211, 235)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(151, 105, 255)),
    }),
})
local PanelGradient = New("UIGradient", Panel, {
    Rotation = 25,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(29, 37, 48)),
        ColorSequenceKeypoint.new(0.52, Color3.fromRGB(20, 28, 38)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(17, 23, 31)),
    }),
})

local PanelScale = New("UIScale", Panel, { Scale = 0.92 })
local AccentLine = New("Frame", Panel, {
    Name = "AccentLine",
    Position = UDim2.fromOffset(16, 44),
    Size = UDim2.new(1, -32, 0, 2),
    BackgroundColor3 = Color3.fromRGB(80, 120, 255),
    BorderSizePixel = 0,
})
New("UICorner", AccentLine, { CornerRadius = UDim.new(1, 0) })
AccentLine.Visible = false
local AccentGradient = New("UIGradient", AccentLine, {
    Rotation = 0,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(151, 105, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(30, 211, 235)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(151, 105, 255)),
    }),
})
local AccentSweep = TweenService:Create(AccentGradient, TweenInfo.new(7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
AccentSweep:Play()
local PanelBorderSweep = TweenService:Create(PanelStrokeGradient, TweenInfo.new(11, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1), { Rotation = 360 })
PanelBorderSweep:Play()

local Top = New("Frame", Panel, {
    Name = "Top",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(14, 7),
    Size = UDim2.new(1, -28, 0, 27),
})
for index, dotColor in ipairs({
    Color3.fromRGB(255, 95, 86),
    Color3.fromRGB(255, 190, 64),
    Color3.fromRGB(48, 209, 88),
}) do
    local dot = New("Frame", Top, {
        Position = UDim2.fromOffset((index - 1) * 13, 8),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = dotColor,
        BorderSizePixel = 0,
    })
    New("UICorner", dot, { CornerRadius = UDim.new(1, 0) })
end
local Title = New("TextLabel", Top, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(43, 0),
    Size = UDim2.fromOffset(118, 25),
    Font = Enum.Font.GothamBold,
    Text = "Nidal Bounty Hub",
    TextColor3 = Color3.fromRGB(240, 244, 255),
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local Version = New("TextLabel", Top, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(194, 4),
    Size = UDim2.fromOffset(88, 18),
    Font = Enum.Font.Gotham,
    Text = "AUTO BOUNTY",
    TextColor3 = Color3.fromRGB(130, 148, 180),
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local OptionsButton = New("TextButton", Top, {
    Name = "Options",
    Position = UDim2.fromOffset(305, 1),
    Size = UDim2.fromOffset(108, 22),
    BackgroundColor3 = Color3.fromRGB(35, 42, 54),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "⚙ OPTIONS",
    TextColor3 = Color3.fromRGB(198, 208, 222),
    TextSize = 9,
})
New("UICorner", OptionsButton, { CornerRadius = UDim.new(1, 0) })
New("UIStroke", OptionsButton, { Color = Color3.fromRGB(91, 107, 126), Transparency = 0.55, Thickness = 1 })

local StatusPill = New("TextButton", Top, {
    Name = "Status",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, 0, 0, 0),
    Size = UDim2.fromOffset(96, 22),
    BackgroundColor3 = Color3.fromRGB(35, 31, 60),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "●  IDLE",
    TextColor3 = Color3.fromRGB(199, 183, 255),
    TextSize = 10,
})
New("UICorner", StatusPill, { CornerRadius = UDim.new(1, 0) })
local StatusPillStroke = New("UIStroke", StatusPill, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.54, Thickness = 1 })
New("UIGradient", StatusPillStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})
local StatusPillScale = New("UIScale", StatusPill, { Scale = 1 })

local function MakeCard(name, position, size)
    local card = New("Frame", Panel, {
        Name = name,
        Position = position,
        Size = size,
        BackgroundColor3 = Color3.fromRGB(31, 39, 49),
        BackgroundTransparency = 0.02,
        BorderSizePixel = 0,
    })
    New("UICorner", card, { CornerRadius = UDim.new(0, 10) })
    New("UIGradient", card, {
        Rotation = 28,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(39, 48, 59)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(29, 37, 47)),
        }),
    })
    local cardStroke = New("UIStroke", card, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.67, Thickness = 1 })
    New("UIGradient", cardStroke, {
        Rotation = 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(151, 105, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 211, 235)),
        }),
    })
    return card
end

local SessionCard = MakeCard("Session", UDim2.fromOffset(10, 40), UDim2.fromOffset(263, 194))
local TargetCard = MakeCard("Target", UDim2.fromOffset(283, 40), UDim2.fromOffset(260, 194))

local function MakeLabel(parent, text, position, size, font, textSize, color, xAlign)
    return New("TextLabel", parent, {
        BackgroundTransparency = 1,
        Position = position,
        Size = size,
        Font = font or Enum.Font.Gotham,
        Text = text,
        TextColor3 = color or Color3.fromRGB(180, 192, 214),
        TextSize = textSize or 11,
        TextXAlignment = xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
    })
end

MakeLabel(SessionCard, "SESSION", UDim2.fromOffset(12, 8), UDim2.fromOffset(100, 14), Enum.Font.GothamBold, 9, Color3.fromRGB(120, 139, 171))
local EarnedValue = MakeLabel(SessionCard, "+0", UDim2.fromOffset(12, 30), UDim2.fromOffset(190, 30), Enum.Font.GothamBold, 24, Color3.fromRGB(244, 248, 255))
MakeLabel(SessionCard, "Bounty earned", UDim2.fromOffset(12, 59), UDim2.fromOffset(180, 14), Enum.Font.Gotham, 10, Color3.fromRGB(150, 162, 179))
local SessionMeta = MakeLabel(SessionCard, "Time 00:00:00   ·   Kills 0", UDim2.fromOffset(12, 80), UDim2.fromOffset(210, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(205, 215, 232))
SessionMeta.Visible = false
local SessionTimeLabel = MakeLabel(SessionCard, "Time elapsed", UDim2.fromOffset(12, 126), UDim2.fromOffset(120, 16), Enum.Font.Gotham, 10, Color3.fromRGB(145, 158, 177))
local SessionTimeValue = MakeLabel(SessionCard, "00:00:00", UDim2.fromOffset(145, 126), UDim2.fromOffset(106, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(224, 230, 238), Enum.TextXAlignment.Right)
local SessionKillsLabel = MakeLabel(SessionCard, "Kills", UDim2.fromOffset(12, 149), UDim2.fromOffset(120, 16), Enum.Font.Gotham, 10, Color3.fromRGB(145, 158, 177))
local SessionKillsValue = MakeLabel(SessionCard, "0", UDim2.fromOffset(145, 149), UDim2.fromOffset(106, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(224, 230, 238), Enum.TextXAlignment.Right)
local TotalLabel = MakeLabel(SessionCard, "Total bounty", UDim2.fromOffset(12, 173), UDim2.fromOffset(120, 16), Enum.Font.Gotham, 10, Color3.fromRGB(145, 158, 177))
local TotalValue = MakeLabel(SessionCard, "—", UDim2.fromOffset(130, 173), UDim2.fromOffset(121, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(224, 230, 238), Enum.TextXAlignment.Right)
local SeaValue = MakeLabel(SessionCard, GetSeaName() .. "  ·  " .. LocalPlayer.Name, UDim2.fromOffset(12, 124), UDim2.fromOffset(210, 14), Enum.Font.Gotham, 9, Color3.fromRGB(115, 135, 166))
SeaValue.Visible = false

MakeLabel(TargetCard, "TARGET", UDim2.fromOffset(12, 8), UDim2.fromOffset(100, 14), Enum.Font.GothamBold, 9, Color3.fromRGB(120, 139, 171))
local TargetName = MakeLabel(TargetCard, "Searching for a player…", UDim2.fromOffset(72, 31), UDim2.fromOffset(172, 22), Enum.Font.GothamBold, 14, Color3.fromRGB(242, 246, 255))
local TargetLevel = MakeLabel(TargetCard, "Lv. —  ·  Sea —", UDim2.fromOffset(72, 54), UDim2.fromOffset(172, 15), Enum.Font.Gotham, 9, Color3.fromRGB(133, 149, 177))
local TargetDistance = MakeLabel(TargetCard, "Distance  —", UDim2.fromOffset(12, 91), UDim2.fromOffset(236, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(205, 216, 236))
local TargetBounty = MakeLabel(TargetCard, "Bounty  —", UDim2.fromOffset(12, 89), UDim2.fromOffset(158, 15), Enum.Font.Gotham, 9, Color3.fromRGB(182, 195, 220))
local TargetHealthBack = New("Frame", TargetCard, {
    Position = UDim2.fromOffset(12, 116),
    Size = UDim2.fromOffset(236, 4),
    BackgroundColor3 = Color3.fromRGB(34, 39, 61),
    BorderSizePixel = 0,
})
New("UICorner", TargetHealthBack, { CornerRadius = UDim.new(1, 0) })
local TargetHealthFill = New("Frame", TargetHealthBack, {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(239, 242, 247),
    BorderSizePixel = 0,
})
New("UICorner", TargetHealthFill, { CornerRadius = UDim.new(1, 0) })
local TargetHealthText = MakeLabel(TargetCard, "Health  —", UDim2.fromOffset(12, 126), UDim2.fromOffset(158, 12), Enum.Font.Gotham, 9, Color3.fromRGB(137, 154, 183))
TargetHealthText.Visible = false
TargetDistance.Visible = false
TargetBounty.Visible = false
local TargetDistanceLabel = MakeLabel(TargetCard, "Distance", UDim2.fromOffset(12, 91), UDim2.fromOffset(100, 16), Enum.Font.Gotham, 10, Color3.fromRGB(160, 172, 190))
local TargetDistanceValue = MakeLabel(TargetCard, "—", UDim2.fromOffset(145, 91), UDim2.fromOffset(103, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(229, 234, 241), Enum.TextXAlignment.Right)
local TargetBountyLabel = MakeLabel(TargetCard, "Bounty", UDim2.fromOffset(12, 135), UDim2.fromOffset(100, 15), Enum.Font.Gotham, 10, Color3.fromRGB(160, 172, 190))
local TargetBountyValue = MakeLabel(TargetCard, "—", UDim2.fromOffset(120, 135), UDim2.fromOffset(128, 15), Enum.Font.Gotham, 10, Color3.fromRGB(224, 230, 238), Enum.TextXAlignment.Right)
local TargetHealthLabel = MakeLabel(TargetCard, "Health", UDim2.fromOffset(12, 158), UDim2.fromOffset(100, 15), Enum.Font.Gotham, 10, Color3.fromRGB(160, 172, 190))
local TargetHealthValue = MakeLabel(TargetCard, "—", UDim2.fromOffset(120, 158), UDim2.fromOffset(128, 15), Enum.Font.Gotham, 10, Color3.fromRGB(224, 230, 238), Enum.TextXAlignment.Right)
local TargetCardScale = New("UIScale", TargetCard, { Scale = 1 })
local TargetCardGlow = New("UIStroke", TargetCard, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.68, Thickness = 1.1 })
New("UIGradient", TargetCardGlow, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})
local TargetAvatarRing = New("Frame", TargetCard, {
    Name = "TargetAvatarRing",
    Position = UDim2.fromOffset(14, 30),
    Size = UDim2.fromOffset(48, 48),
    BackgroundColor3 = Color3.fromRGB(17, 22, 43),
    BorderSizePixel = 0,
})
New("UICorner", TargetAvatarRing, { CornerRadius = UDim.new(1, 0) })
local TargetAvatarRingStroke = New("UIStroke", TargetAvatarRing, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.24, Thickness = 1.5 })
New("UIGradient", TargetAvatarRingStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})
local TargetAvatar = New("ImageLabel", TargetAvatarRing, {
    Name = "Portrait",
    Position = UDim2.fromOffset(4, 4),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = Color3.fromRGB(30, 39, 57),
    BorderSizePixel = 0,
    Image = "rbxasset://textures/ui/GuiImagePlaceholder.png",
    ScaleType = Enum.ScaleType.Crop,
})
New("UICorner", TargetAvatar, { CornerRadius = UDim.new(1, 0) })
local TargetLockLabel = MakeLabel(TargetCard, "TARGET LOCKED", UDim2.fromOffset(176, 12), UDim2.fromOffset(56, 13), Enum.Font.GothamBold, 7, Color3.fromRGB(91, 225, 209), Enum.TextXAlignment.Center)
TargetLockLabel.Visible = false
local CameraHint = MakeLabel(TargetCard, "RMB DRAG / WHEEL", UDim2.fromOffset(171, 84), UDim2.fromOffset(64, 13), Enum.Font.GothamMedium, 6, Color3.fromRGB(130, 168, 190), Enum.TextXAlignment.Center)
local GravityButton = New("TextButton", TargetCard, {
    Name = "GravityRushToggle",
    Position = UDim2.fromOffset(176, 104),
    Size = UDim2.fromOffset(56, 23),
    BackgroundColor3 = Color3.fromRGB(47, 39, 82),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "TP ON",
    TextColor3 = Color3.fromRGB(223, 245, 255),
    TextSize = 8,
})
New("UICorner", GravityButton, { CornerRadius = UDim.new(0, 10) })
local GravityButtonStroke = New("UIStroke", GravityButton, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.34, Thickness = 1 })
New("UIGradient", GravityButtonStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})

local ButtonRow = New("Frame", Panel, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(10, 240),
    Size = UDim2.new(1, -20, 0, 34),
})
local function MakeButton(name, text, x, width, color)
    local button = New("TextButton", ButtonRow, {
        Name = name,
        Position = UDim2.fromOffset(x, 0),
        Size = UDim2.fromOffset(width, 32),
        BackgroundColor3 = color,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Color3.fromRGB(244, 247, 255),
        TextSize = 10,
    })
    New("UICorner", button, { CornerRadius = UDim.new(0, 10) })
    local stroke = New("UIStroke", button, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.42, Thickness = 1 })
    New("UIGradient", stroke, {
        Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
    })
    return button
end
local StartButton = MakeButton("Start", "▶  START", 0, 96, Color3.fromRGB(48, 37, 83))
local SkipButton = MakeButton("Skip", "SKIP TARGET", 104, 92, Color3.fromRGB(25, 34, 57))
local CameraButton = MakeButton("Camera", "VIEW  ON", 204, 82, Color3.fromRGB(24, 54, 72))
local HopButton = MakeButton("Hop", "HOP SERVER", 294, 90, Color3.fromRGB(47, 39, 82))
local ResetButton = MakeButton("Reset", "RESET", 392, 96, Color3.fromRGB(58, 38, 57))

-- Compact screenshot layout: three actions only, with bounty stats and target info.
StartButton.Visible = false
CameraButton.Visible = false
GravityButton.Visible = false
CameraHint.Visible = false
TargetLockLabel.Visible = false
ButtonRow.Position = UDim2.fromOffset(10, 240)
ResetButton.Position = UDim2.fromOffset(0, 0)
ResetButton.Size = UDim2.fromOffset(86, 32)
ResetButton.Text = "↻  Reset"
ResetButton.BackgroundColor3 = Color3.fromRGB(39, 47, 58)
HopButton.Position = UDim2.fromOffset(302, 0)
HopButton.Size = UDim2.fromOffset(112, 32)
HopButton.Text = "⚒  Hop Server"
HopButton.BackgroundColor3 = Color3.fromRGB(39, 47, 58)
SkipButton.Position = UDim2.fromOffset(422, 0)
SkipButton.Size = UDim2.fromOffset(111, 32)
SkipButton.Text = "▶  Skip Target"
SkipButton.BackgroundColor3 = Color3.fromRGB(238, 241, 245)
SkipButton.TextColor3 = Color3.fromRGB(35, 43, 53)

local OptionRow = New("Frame", Panel, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 246),
    Size = UDim2.new(1, -32, 0, 30),
})
local function MakeOptionButton(name, label, x, width, color)
    local button = New("TextButton", OptionRow, {
        Name = name,
        Position = UDim2.fromOffset(x, 0),
        Size = UDim2.fromOffset(width, 27),
        BackgroundColor3 = color,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = label,
        TextColor3 = Color3.fromRGB(240, 246, 255),
        TextSize = 8,
    })
    New("UICorner", button, { CornerRadius = UDim.new(0, 9) })
    local stroke = New("UIStroke", button, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.48, Thickness = 1 })
    New("UIGradient", stroke, {
        Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
    })
    return button
end
local AllSkillsButton = MakeOptionButton("AllSkills", "ALL SKILLS ON", 0, 84, Color3.fromRGB(38, 45, 80))
local V3Button = MakeOptionButton("AutoV3", "V3 OFF", 89, 48, Color3.fromRGB(27, 34, 58))
local V4Button = MakeOptionButton("AutoV4", "V4 OFF", 142, 48, Color3.fromRGB(27, 34, 58))
local WaterButton = MakeOptionButton("WalkOnWater", "WATER OFF", 195, 66, Color3.fromRGB(24, 47, 65))
local AimM1Button = MakeOptionButton("AimM1", "M1 AIM OFF", 266, 65, Color3.fromRGB(55, 37, 62))
local AimSkillsButton = MakeOptionButton("AimSkills", "SKILL AIM OFF", 336, 68, Color3.fromRGB(55, 37, 62))
local PredictionButton = MakeOptionButton("AimPrediction", "PRED OFF", 409, 58, Color3.fromRGB(27, 38, 68))

local KenRow = New("Frame", Panel, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 279),
    Size = UDim2.new(1, -32, 0, 30),
})
local KenButton = MakeOptionButton("AutoKen", "INSTINCT ON", 0, 110, Color3.fromRGB(24, 47, 65))
KenButton.Parent = KenRow

local UpdateHUD
local RefreshAimConfig
local Footer, ErrorLabel

-- Dedicated aim settings view inside the existing 520 x 356 panel.
-- It replaces the dashboard content temporarily and never resizes the window.
ENV.__NightBountyAimUI = {}
;(function()
local AimConfigButton = New("TextButton", KenRow, {
    Name = "AimConfig",
    Position = UDim2.fromOffset(120, 0),
    Size = UDim2.fromOffset(112, 27),
    BackgroundColor3 = Color3.fromRGB(43, 35, 72),
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "AIMBOT MENU",
    TextColor3 = Color3.fromRGB(232, 224, 255),
    TextSize = 8,
})
New("UICorner", AimConfigButton, { CornerRadius = UDim.new(0, 9) })
local AimConfigButtonStroke = New("UIStroke", AimConfigButton, {
    Color = Color3.fromRGB(151, 105, 255),
    Transparency = 0.30,
    Thickness = 1,
})
New("UIGradient", AimConfigButtonStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})

local AimConfigPage = New("Frame", Panel, {
    Name = "AimConfigPage",
    Position = UDim2.fromOffset(16, 52),
    Size = UDim2.fromOffset(488, 292),
    BackgroundTransparency = 1,
    Visible = false,
    ZIndex = 30,
})
local AimConfigContent = New("ScrollingFrame", AimConfigPage, {
    Name = "AimConfigContent",
    Position = UDim2.fromOffset(0, 27),
    Size = UDim2.new(1, 0, 1, -27),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    CanvasSize = UDim2.fromOffset(488, 288),
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Color3.fromRGB(151, 105, 255),
    ScrollingDirection = Enum.ScrollingDirection.Y,
    Active = true,
    ZIndex = 30,
})
local AimConfigTitle = MakeLabel(AimConfigPage, "AIMBOT SETTINGS", UDim2.fromOffset(8, 0), UDim2.fromOffset(260, 24),
    Enum.Font.GothamBold, 13, Color3.fromRGB(241, 238, 255))
AimConfigTitle.ZIndex = 31
local AimConfigBackButton = New("TextButton", AimConfigPage, {
    Name = "Back",
    Position = UDim2.fromOffset(416, 0),
    Size = UDim2.fromOffset(68, 24),
    BackgroundColor3 = Color3.fromRGB(43, 35, 72),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.GothamBold,
    Text = "BACK",
    TextColor3 = Color3.fromRGB(232, 224, 255),
    TextSize = 9,
    ZIndex = 32,
})
New("UICorner", AimConfigBackButton, { CornerRadius = UDim.new(0, 8) })
local AimConfigBackStroke = New("UIStroke", AimConfigBackButton, {
    Color = Color3.fromRGB(151, 105, 255), Transparency = 0.36, Thickness = 1, 
})
New("UIGradient", AimConfigBackStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})

local function MakeAimSettingRow(title, description, y, height)
    local row = New("Frame", AimConfigContent, {
        Position = UDim2.fromOffset(0, y),
        Size = UDim2.fromOffset(488, height),
        BackgroundColor3 = Color3.fromRGB(13, 20, 38),
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        ZIndex = 31,
    })
    New("UICorner", row, { CornerRadius = UDim.new(0, 10) })
    local stroke = New("UIStroke", row, {
        Color = Color3.fromRGB(103, 119, 164), Transparency = 0.68, Thickness = 1,
    })
    New("UIGradient", stroke, {
        Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
    })
    local titleLabel = MakeLabel(row, title, UDim2.fromOffset(11, description and 4 or 0),
        UDim2.new(1, -130, 0, description and 15 or height), Enum.Font.GothamMedium, 10,
        Color3.fromRGB(235, 239, 251))
    titleLabel.ZIndex = 32
    local descriptionLabel
    if description then
        descriptionLabel = MakeLabel(row, description, UDim2.fromOffset(11, 19),
            UDim2.new(1, -145, 0, height - 19), Enum.Font.Gotham, 8,
            Color3.fromRGB(143, 156, 183))
        descriptionLabel.TextWrapped = true
        descriptionLabel.ZIndex = 32
    end
    return row
end

local function MakeAimSwitch(row, y, settingName)
    local track = New("TextButton", row, {
        Name = settingName .. "Switch",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(49, 22),
        BackgroundColor3 = Color3.fromRGB(44, 49, 68),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        ZIndex = 35,
    })
    New("UICorner", track, { CornerRadius = UDim.new(1, 0) })
    local rim = New("UIStroke", track, { Color = Color3.fromRGB(110, 125, 162), Transparency = 0.55, Thickness = 1 })
    local knob = New("Frame", track, {
        Position = UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.fromRGB(238, 241, 250),
        BorderSizePixel = 0,
        ZIndex = 36,
    })
    New("UICorner", knob, { CornerRadius = UDim.new(1, 0) })

    local function render()
        local enabled = Settings[settingName] == true
        TweenService:Create(track, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = enabled and Color3.fromRGB(199, 61, 105) or Color3.fromRGB(44, 49, 68),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(enabled and 29 or 3, 3),
        }):Play()
        TweenService:Create(rim, TweenInfo.new(0.18), {
            Transparency = enabled and 0.15 or 0.55,
            Color = enabled and Color3.fromRGB(255, 139, 179) or Color3.fromRGB(110, 125, 162),
        }):Play()
    end

    TrackConnection(track.Activated:Connect(function()
        Settings[settingName] = not Settings[settingName]
        SaveConfiguration()
        if settingName == "AimSkills" and not Settings.AimSkills then
            AimController.SkillActiveUntil = 0
            table.clear(AimController.HeldSkillKeys)
        elseif settingName == "AimM1" and not Settings.AimM1 then
            AimController.M1ActiveUntil = 0
        end
        render()
        if UpdateHUD then UpdateHUD() end
    end))
    render()
    return render
end

local M1AimRow = MakeAimSettingRow("M1 R Aimbot", nil, 2, 29)
local M1AimRefresh = MakeAimSwitch(M1AimRow, 0, "AimM1")
local SkillAimRow = MakeAimSettingRow("Skill Aimbot", nil, 35, 29)
local SkillAimRefresh = MakeAimSwitch(SkillAimRow, 0, "AimSkills")

local SkillsRow = MakeAimSettingRow("Aimbot Skills", nil, 68, 34)
local SkillSummaryButton = New("TextButton", SkillsRow, {
    Position = UDim2.new(1, -260, 0.5, -12),
    Size = UDim2.fromOffset(247, 24),
    BackgroundColor3 = Color3.fromRGB(20, 25, 45),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.Gotham,
    Text = "X, C, V, F, Z  ▾",
    TextColor3 = Color3.fromRGB(225, 230, 245),
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 36,
})
New("UICorner", SkillSummaryButton, { CornerRadius = UDim.new(0, 8) })
local SkillSummaryStroke = New("UIStroke", SkillSummaryButton, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.42, Thickness = 1 })
New("UIGradient", SkillSummaryStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})

local SkillPopup = New("Frame", AimConfigContent, {
    Name = "SkillPopup",
    Position = UDim2.fromOffset(205, 100),
    Size = UDim2.fromOffset(278, 36),
    BackgroundColor3 = Color3.fromRGB(10, 14, 29),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 60,
})
New("UICorner", SkillPopup, { CornerRadius = UDim.new(0, 9) })
local SkillPopupStroke = New("UIStroke", SkillPopup, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.18, Thickness = 1 })
New("UIGradient", SkillPopupStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})
local SkillKeyButtons = {}
local SkillKeysInOrder = { "X", "C", "V", "F", "Z" }
for index, skillKey in ipairs(SkillKeysInOrder) do
    local chip = New("TextButton", SkillPopup, {
        Position = UDim2.fromOffset(8 + (index - 1) * 52, 6),
        Size = UDim2.fromOffset(45, 24),
        BackgroundColor3 = Color3.fromRGB(37, 31, 60),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = skillKey,
        TextColor3 = Color3.fromRGB(230, 233, 247),
        TextSize = 9,
        ZIndex = 61,
    })
    New("UICorner", chip, { CornerRadius = UDim.new(0, 7) })
    local rim = New("UIStroke", chip, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.5, Thickness = 1 })
    SkillKeyButtons[skillKey] = { Button = chip, Stroke = rim }
    TrackConnection(chip.Activated:Connect(function()
        Settings.AimSkillKeys[skillKey] = not Settings.AimSkillKeys[skillKey]
        SaveConfiguration()
        if RefreshAimConfig then RefreshAimConfig() end
    end))
end

local MethodRow = MakeAimSettingRow("Silent Aim Method", nil, 107, 34)
local MethodButton = New("TextButton", MethodRow, {
    Position = UDim2.new(1, -260, 0.5, -12),
    Size = UDim2.fromOffset(247, 24),
    BackgroundColor3 = Color3.fromRGB(20, 25, 45),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Font = Enum.Font.Gotham,
    Text = "Closest Player  ▾",
    TextColor3 = Color3.fromRGB(225, 230, 245),
    TextSize = 9,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 36,
})
New("UICorner", MethodButton, { CornerRadius = UDim.new(0, 8) })
local MethodButtonStroke = New("UIStroke", MethodButton, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.42, Thickness = 1 })
New("UIGradient", MethodButtonStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})

local MethodPopup = New("Frame", AimConfigContent, {
    Name = "MethodPopup",
    Position = UDim2.fromOffset(205, 142),
    Size = UDim2.fromOffset(278, 91),
    BackgroundColor3 = Color3.fromRGB(10, 14, 29),
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 60,
})
New("UICorner", MethodPopup, { CornerRadius = UDim.new(0, 9) })
local MethodPopupStroke = New("UIStroke", MethodPopup, { Color = Color3.fromRGB(151, 105, 255), Transparency = 0.18, Thickness = 1 })
New("UIGradient", MethodPopupStroke, {
    Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
})
local MethodValues = { "Closest Player", "Selected Player" }
local MethodOptionButtons = {}
for index, methodName in ipairs(MethodValues) do
    local option = New("TextButton", MethodPopup, {
        Position = UDim2.fromOffset(7, 5 + (index - 1) * 28),
        Size = UDim2.new(1, -14, 0, 25),
        BackgroundColor3 = Color3.fromRGB(27, 34, 58),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamMedium,
        Text = methodName,
        TextColor3 = Color3.fromRGB(225, 230, 245),
        TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 61,
    })
    New("UICorner", option, { CornerRadius = UDim.new(0, 7) })
    local rim = New("UIStroke", option, { Color = Color3.fromRGB(103, 119, 164), Transparency = 0.55, Thickness = 1 })
    MethodOptionButtons[methodName] = { Button = option, Stroke = rim }
    TrackConnection(option.Activated:Connect(function()
        Settings.AimMethod = methodName
        SaveConfiguration()
        MethodPopup.Visible = false
        if RefreshAimConfig then RefreshAimConfig() end
    end))
end

local Aim360Row = MakeAimSettingRow("360° Aim",
    "On: Nearest/Selected can lock off-screen targets. Off: on-screen only", 146, 31)
local Aim360Refresh = MakeAimSwitch(Aim360Row, 0, "Aim360")
local AimPredictionRow = MakeAimSettingRow("Aim Prediction",
    "Leads moving targets based on speed, distance and ping (skills only)", 181, 39)
local AimPredictionRefresh = MakeAimSwitch(AimPredictionRow, 0, "AimPrediction")
local AimTargetPlayersRow = MakeAimSettingRow("Target Players", nil, 224, 29)
local AimTargetPlayersRefresh = MakeAimSwitch(AimTargetPlayersRow, 0, "AimTargetPlayers")
local AimTeamCheckRow = MakeAimSettingRow("Team Check", "Skip players in the Allies list and same Marines team", 257, 29)
local AimTeamCheckRefresh = MakeAimSwitch(AimTeamCheckRow, 0, "AimTeamCheck")
AimConfigContent.CanvasSize = UDim2.fromOffset(488, 288)

RefreshAimConfig = function()
    M1AimRefresh()
    SkillAimRefresh()
    Aim360Refresh()
    AimPredictionRefresh()
    AimTargetPlayersRefresh()
    AimTeamCheckRefresh()

    local selectedKeys = {}
    for _, skillKey in ipairs(SkillKeysInOrder) do
        if Settings.AimSkillKeys[skillKey] then
            table.insert(selectedKeys, skillKey)
        end
        local entry = SkillKeyButtons[skillKey]
        local enabled = Settings.AimSkillKeys[skillKey] == true
        entry.Button.BackgroundColor3 = enabled and Color3.fromRGB(55, 39, 91) or Color3.fromRGB(26, 31, 48)
        entry.Stroke.Transparency = enabled and 0.10 or 0.65
    end
    SkillSummaryButton.Text = (#selectedKeys > 0 and table.concat(selectedKeys, ", ") or "None") .. "  ▾"
    MethodButton.Text = (Settings.AimMethod or "Closest Player") .. "  ▾"
    for methodName, entry in pairs(MethodOptionButtons) do
        local selected = methodName == Settings.AimMethod
        entry.Button.BackgroundColor3 = selected and Color3.fromRGB(53, 38, 86) or Color3.fromRGB(27, 34, 58)
        entry.Stroke.Transparency = selected and 0.12 or 0.55
    end
end

local MainDashboardObjects = { SessionCard, TargetCard, ButtonRow, OptionRow, KenRow, Footer, ErrorLabel }
local function SetAimConfigVisible(visible)
    AimConfigPage.Visible = visible
    for _, object in ipairs(MainDashboardObjects) do
        object.Visible = not visible
    end
    StatusPill.Visible = not visible
    Version.Text = visible and "AIMBOT MENU" or "LIQUID GLASS"
    if visible then
        AimConfigContent.CanvasPosition = Vector2.zero
        SkillPopup.Visible = false
        MethodPopup.Visible = false
        RefreshAimConfig()
    end
end
TrackConnection(AimConfigButton.Activated:Connect(function()
    SetAimConfigVisible(true)
end))
TrackConnection(AimConfigBackButton.Activated:Connect(function()
    SetAimConfigVisible(false)
end))
TrackConnection(SkillSummaryButton.Activated:Connect(function()
    SkillPopup.Visible = not SkillPopup.Visible
    if SkillPopup.Visible then MethodPopup.Visible = false end
end))
TrackConnection(MethodButton.Activated:Connect(function()
    MethodPopup.Visible = not MethodPopup.Visible
    if MethodPopup.Visible then SkillPopup.Visible = false end
end))
    ENV.__NightBountyAimUI.ConfigButton = AimConfigButton
    ENV.__NightBountyAimUI.MainDashboardObjects = MainDashboardObjects
end)()



Footer = MakeLabel(Panel, "ATTACK  ON  ·  ALL SKILLS  ON  ·  V3  OFF  ·  V4  OFF", UDim2.fromOffset(17, 315), UDim2.new(1, -34, 0, 16), Enum.Font.GothamMedium, 9, Color3.fromRGB(121, 142, 175))
ErrorLabel = MakeLabel(Panel, "", UDim2.fromOffset(17, 335), UDim2.new(1, -34, 0, 12), Enum.Font.Gotham, 8, Color3.fromRGB(255, 143, 143))
OptionRow.Visible = false
KenRow.Visible = false
Footer.Visible = false
ErrorLabel.Visible = false
table.insert(ENV.__NightBountyAimUI.MainDashboardObjects, Footer)
table.insert(ENV.__NightBountyAimUI.MainDashboardObjects, ErrorLabel)

-- Drag support for the compact overlay.
do
    local dragging = false
    local dragInput, dragStart, startPosition
    TrackConnection(Top.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = Panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    TrackConnection(Top.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end))
    TrackConnection(game:GetService("UserInputService").InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            Panel.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X,
                startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end))
end


-- Nidal-style liquid interactions: soft spring-like scale, luminous hover rim
-- and a restrained press bounce without changing any control dimensions.
for _, button in ipairs({ StartButton, SkipButton, CameraButton, HopButton, ResetButton, GravityButton, AllSkillsButton, V3Button, V4Button, WaterButton, AimM1Button, AimSkillsButton, PredictionButton, KenButton, OptionsButton, ENV.__NightBountyAimUI.ConfigButton }) do
    local scale = New("UIScale", button, { Scale = 1 })
    local stroke = button:FindFirstChildOfClass("UIStroke")
    local function animateScale(value, duration, style, direction)
        TweenService:Create(scale, TweenInfo.new(duration, style, direction), { Scale = value }):Play()
    end
    TrackConnection(button.MouseEnter:Connect(function()
        animateScale(1.035, 0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        if stroke then
            TweenService:Create(stroke, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.12 }):Play()
        end
    end))
    TrackConnection(button.MouseLeave:Connect(function()
        animateScale(1, 0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
        if stroke then
            TweenService:Create(stroke, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.44 }):Play()
        end
    end))
    TrackConnection(button.MouseButton1Down:Connect(function()
        animateScale(0.96, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end))
    TrackConnection(button.MouseButton1Up:Connect(function()
        animateScale(1.025, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        task.delay(0.1, function()
            if scale and scale.Parent then animateScale(1, 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out) end
        end)
    end))
end

Panel.Position = UDim2.fromScale(0.5, 0.535)
local PanelIntro = TweenService:Create(Panel, TweenInfo.new(0.48, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) })
local PanelScaleIntro = TweenService:Create(PanelScale, TweenInfo.new(0.48, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
PanelIntro:Play()
PanelScaleIntro:Play()
TweenService:Create(PanelStroke, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.18 }):Play()

UpdateStatus = function(text)
    if StatusPill.Text == "●  " .. text then return end
    LastStatus = text
    StatusPill.Text = "●  " .. text
    local background, foreground
    if text == "CHASING" then
        background, foreground = Color3.fromRGB(22, 53, 66), Color3.fromRGB(111, 226, 239)
    elseif text == "AT RISK" or text == "IN COMBAT" or text == "FLEEING" then
        background, foreground = Color3.fromRGB(75, 43, 59), Color3.fromRGB(255, 166, 192)
    elseif text == "HUNTING" then
        background, foreground = Color3.fromRGB(48, 40, 82), Color3.fromRGB(196, 180, 255)
    elseif text == "SERVER HOP" or text == "HOPPING" then
        background, foreground = Color3.fromRGB(53, 43, 88), Color3.fromRGB(190, 175, 255)
    elseif text == "HOP FAILED" then
        background, foreground = Color3.fromRGB(76, 43, 57), Color3.fromRGB(255, 151, 184)
    else
        background, foreground = Color3.fromRGB(33, 33, 54), Color3.fromRGB(194, 198, 219)
    end
    TweenService:Create(StatusPill, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundColor3 = background, TextColor3 = foreground,
    }):Play()
    StatusPillScale.Scale = 0.88
    TweenService:Create(StatusPillScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

LoadTargetPortrait = function(player)
    TargetAvatar.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
    local expectedPlayer = player
    TrackThread(task.spawn(function()
        local ok, image = pcall(function()
            return Players:GetUserThumbnailAsync(expectedPlayer.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if ok and image and CurrentTarget == expectedPlayer and TargetAvatar and TargetAvatar.Parent then
            TargetAvatar.Image = image
        end
    end))
end

AnimateTargetLock = function(player)
    TargetLockLabel.Visible = true
    TargetLockLabel.Text = "LOCKED"
    TargetCardScale.Scale = 0.94
    TargetCardGlow.Color = Color3.fromRGB(151, 105, 255)
    TargetCardGlow.Transparency = 0.05
    TargetAvatarRingStroke.Color = Color3.fromRGB(30, 211, 235)
    TargetAvatarRingStroke.Transparency = 0.05
    TweenService:Create(TargetCardScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
    TweenService:Create(TargetCardGlow, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.52 }):Play()
    TweenService:Create(TargetAvatarRingStroke, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 0.35 }):Play()
    TargetName.TextColor3 = Color3.fromRGB(130, 244, 238)
    TweenService:Create(TargetName, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextColor3 = Color3.fromRGB(242, 246, 255) }):Play()
    task.delay(1.15, function()
        if CurrentTarget == player and TargetLockLabel and TargetLockLabel.Parent then
            TargetLockLabel.Visible = false
        end
    end)
end

TargetCardReset = function()
    TargetLockLabel.Visible = false
    TargetCardGlow.Transparency = 0.72
    TargetAvatarRingStroke.Transparency = 0.28
    TargetAvatar.Image = "rbxasset://textures/ui/GuiImagePlaceholder.png"
    TargetCardScale.Scale = 1
end

UpdateHUD = function()
    local bounty = GetBounty(LocalPlayer)
    if Stats.InitialBounty == nil and bounty > 0 then Stats.InitialBounty = bounty end
    Stats.CurrentBounty = bounty
    if Stats.InitialBounty then Stats.Earned = bounty - Stats.InitialBounty end
    EarnedValue.Text = (Stats.Earned >= 0 and "+" or "") .. FormatNumber(Stats.Earned)
    SessionTimeValue.Text = FormatTime(os.clock() - Stats.StartedAt)
    SessionKillsValue.Text = tostring(Stats.Kills)
    TotalValue.Text = bounty > 0 and FormatNumber(bounty) or "—"

    if CurrentTarget and CurrentTarget.Parent then
        local level = GetLevel(CurrentTarget)
        local root = GetRoot(CurrentTarget)
        local humanoid = GetHumanoid(CurrentTarget)
        TargetName.Text = CurrentTarget.Name
        TargetLevel.Text = "Lv. " .. tostring(level or "—") .. "  ·  " .. GetSeaName()
        TargetDistanceValue.Text = root and (math.floor(GetTargetDistance(CurrentTarget)) .. " studs") or "—"
        TargetBountyValue.Text = FormatNumber(GetBounty(CurrentTarget))
        local health = GetTargetHealth(CurrentTarget)
        TweenService:Create(TargetHealthFill, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(health, 1) }):Play()
        TargetHealthValue.Text = tostring(math.floor(health * 100)) .. "%"
    else
        TargetName.Text = "Searching for a player…"
        TargetLevel.Text = "Lv. —  ·  " .. GetSeaName()
        TargetDistanceValue.Text = "—"
        TargetBountyValue.Text = "—"
        TargetHealthFill.Size = UDim2.fromScale(0, 1)
        TargetHealthValue.Text = "—"
    end

    CameraButton.Text = Settings.SpectateTarget and "VIEW  ON" or "VIEW  OFF"
    CameraButton.BackgroundColor3 = Settings.SpectateTarget and Color3.fromRGB(24, 54, 72) or Color3.fromRGB(25, 31, 51)
    GravityButton.Text = Settings.GravityTP and "TP ON" or "TP OFF"
    GravityButton.BackgroundColor3 = Settings.GravityTP and Color3.fromRGB(47, 39, 82) or Color3.fromRGB(25, 31, 51)

    AllSkillsButton.Text = Settings.AutoSkills and "ALL SKILLS ON" or "ALL SKILLS OFF"
    AllSkillsButton.BackgroundColor3 = Settings.AutoSkills and Color3.fromRGB(57, 43, 99) or Color3.fromRGB(25, 31, 51)
    V3Button.Text = Settings.AutoV3 and "V3 ON" or "V3 OFF"
    V3Button.BackgroundColor3 = Settings.AutoV3 and Color3.fromRGB(72, 51, 126) or Color3.fromRGB(25, 31, 51)
    V4Button.Text = Settings.AutoV4 and "V4 ON" or "V4 OFF"
    V4Button.BackgroundColor3 = Settings.AutoV4 and Color3.fromRGB(72, 51, 126) or Color3.fromRGB(25, 31, 51)
    WaterButton.Text = Settings.WalkOnWater and "WATER ON" or "WATER OFF"
    WaterButton.BackgroundColor3 = Settings.WalkOnWater and Color3.fromRGB(19, 92, 112) or Color3.fromRGB(25, 31, 51)
    AimM1Button.Text = Settings.AimM1 and "M1 AIM ON" or "M1 AIM OFF"
    AimM1Button.BackgroundColor3 = Settings.AimM1 and Color3.fromRGB(86, 44, 106) or Color3.fromRGB(28, 28, 47)
    AimSkillsButton.Text = Settings.AimSkills and "SKILL AIM ON" or "SKILL AIM OFF"
    AimSkillsButton.BackgroundColor3 = Settings.AimSkills and Color3.fromRGB(86, 44, 106) or Color3.fromRGB(28, 28, 47)
    PredictionButton.Text = Settings.AimPrediction and "PRED ON" or "PRED OFF"
    PredictionButton.BackgroundColor3 = Settings.AimPrediction and Color3.fromRGB(41, 75, 126) or Color3.fromRGB(25, 31, 51)
    KenButton.Text = Settings.AutoKen and "INSTINCT ON" or "INSTINCT OFF"
    KenButton.BackgroundColor3 = Settings.AutoKen and Color3.fromRGB(17, 88, 103) or Color3.fromRGB(25, 34, 50)

    Footer.Text = "ATTACK  " .. (Settings.AutoAttack and "ON" or "OFF")
        .. "  ·  ALL SKILLS  " .. (Settings.AutoSkills and "ON" or "OFF")
        .. "  ·  V3  " .. (Settings.AutoV3 and "ON" or "OFF")
        .. "  ·  V4  " .. (Settings.AutoV4 and "ON" or "OFF")
        .. "  ·  INSTINCT  " .. (Settings.AutoKen and "ON" or "OFF")
    if LastError then
        ErrorLabel.Text = tostring(LastError):sub(1, 90)
    else
        ErrorLabel.Text = ""
    end
end

local SetBountyRunning
do
    local BuildOptionsPanel = function()
    local OptionsPanel = New("Frame", Screen, {
        Name = "OptionsPanel",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(650, 520),
        BackgroundColor3 = Color3.fromRGB(18, 23, 31),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 30,
    })
    New("UICorner", OptionsPanel, { CornerRadius = UDim.new(0, 14) })
    local optionsStroke = New("UIStroke", OptionsPanel, {
        Color = Color3.fromRGB(91, 107, 126), Transparency = 0.18, Thickness = 1.2,
    })
    New("UIGradient", optionsStroke, {
        Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
    })
    New("UIGradient", OptionsPanel, {
        Rotation = 25,
        Color = ColorSequence.new(Color3.fromRGB(29, 37, 48), Color3.fromRGB(17, 23, 31)),
    })

    local optionsTitle = New("TextLabel", OptionsPanel, {
        Position = UDim2.fromOffset(16, 8), Size = UDim2.fromOffset(230, 28),
        BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        Text = "Nidal Bounty Hub  ·  Options",
        TextColor3 = Color3.fromRGB(240, 244, 255), TextSize = 14,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
    })
    local optionsSubtitle = New("TextLabel", OptionsPanel, {
        Position = UDim2.fromOffset(16, 32), Size = UDim2.fromOffset(250, 18),
        BackgroundTransparency = 1, Font = Enum.Font.Gotham,
        Text = "PvP / Bounty configuration",
        TextColor3 = Color3.fromRGB(130, 148, 180), TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 32,
    })

    local function optionButton(parent, name, text, position, size, background, zIndex)
        local button = New("TextButton", parent, {
            Name = name, Position = position, Size = size,
            BackgroundColor3 = background or Color3.fromRGB(39, 47, 58),
            BorderSizePixel = 0, AutoButtonColor = false,
            Font = Enum.Font.GothamBold, Text = text,
            TextColor3 = Color3.fromRGB(226, 233, 243), TextSize = 10,
            ZIndex = zIndex or 34,
        })
        New("UICorner", button, { CornerRadius = UDim.new(0, 8) })
        New("UIStroke", button, { Color = Color3.fromRGB(93, 110, 132), Transparency = 0.55, Thickness = 1 })
        return button
    end

    local StartOptionButton = optionButton(OptionsPanel, "Start", "▶  START",
        UDim2.fromOffset(402, 10), UDim2.fromOffset(88, 30), Color3.fromRGB(35, 91, 75), 33)
    local PauseOptionButton = optionButton(OptionsPanel, "Pause", "Ⅱ  PAUSE",
        UDim2.fromOffset(496, 10), UDim2.fromOffset(88, 30), Color3.fromRGB(91, 61, 43), 33)
    local CloseOptionsButton = optionButton(OptionsPanel, "Close", "✕",
        UDim2.fromOffset(600, 10), UDim2.fromOffset(34, 30), Color3.fromRGB(70, 43, 55), 33)

    local categoryNames = { "Bounty", "Attacks", "Skills", "ESP", "Server", "Settings" }
    local activeCategory = "Attacks"
    local categoryButtons = {}
    local categoryY = 62
    for index, name in ipairs(categoryNames) do
        local x = 14 + (index - 1) * 104
        local button = optionButton(OptionsPanel, "Category_" .. name, name,
            UDim2.fromOffset(x, categoryY), UDim2.fromOffset(96, 28),
            Color3.fromRGB(35, 42, 54), 33)
        categoryButtons[name] = button
    end

    local optionScroll = New("ScrollingFrame", OptionsPanel, {
        Name = "OptionsScroll",
        Position = UDim2.fromOffset(12, 100),
        Size = UDim2.new(1, -24, 1, -114),
        BackgroundColor3 = Color3.fromRGB(24, 31, 41),
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ScrollBarThickness = 5,
        ScrollBarImageColor3 = Color3.fromRGB(111, 130, 157),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ZIndex = 31,
    })
    New("UICorner", optionScroll, { CornerRadius = UDim.new(0, 10) })
    local optionList = New("UIListLayout", optionScroll, {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    New("UIPadding", optionScroll, {
        PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
    })
    TrackConnection(optionList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        optionScroll.CanvasSize = UDim2.new(0, 0, 0, optionList.AbsoluteContentSize.Y + 18)
    end))

    local rowOrder = 0
    local function clearOptionRows()
        for _, child in ipairs(optionScroll:GetChildren()) do
            if child ~= optionList and not child:IsA("UIPadding") then
                child:Destroy()
            end
        end
        rowOrder = 0
        optionScroll.CanvasPosition = Vector2.zero
    end

    local function addSection(title)
        rowOrder += 1
        local row = New("Frame", optionScroll, {
            Size = UDim2.new(1, -6, 0, 25),
            BackgroundTransparency = 1, LayoutOrder = rowOrder, ZIndex = 32,
        })
        New("TextLabel", row, {
            Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 1, -2),
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
            Text = string.upper(title), TextColor3 = Color3.fromRGB(119, 190, 208),
            TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34,
        })
        return row
    end

    local function addRow(title, height)
        rowOrder += 1
        local row = New("Frame", optionScroll, {
            Size = UDim2.new(1, -6, 0, height or 35),
            BackgroundColor3 = Color3.fromRGB(34, 42, 53),
            BackgroundTransparency = 0.08,
            BorderSizePixel = 0,
            LayoutOrder = rowOrder, ZIndex = 32,
        })
        New("UICorner", row, { CornerRadius = UDim.new(0, 7) })
        New("TextLabel", row, {
            Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -245, 1, 0),
            BackgroundTransparency = 1, Font = Enum.Font.Gotham,
            Text = title, TextColor3 = Color3.fromRGB(220, 228, 239),
            TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34,
        })
        return row
    end

    local function addToggle(title, getter, setter)
        local row = addRow(title)
        local button = optionButton(row, "Value", "", UDim2.new(1, -94, 0.5, -12),
            UDim2.fromOffset(82, 24), Color3.fromRGB(50, 55, 66), 35)
        local function refresh()
            local enabled = getter() == true
            button.Text = enabled and "ON" or "OFF"
            button.BackgroundColor3 = enabled and Color3.fromRGB(24, 105, 90) or Color3.fromRGB(53, 58, 68)
            button.TextColor3 = enabled and Color3.fromRGB(220, 255, 242) or Color3.fromRGB(180, 190, 203)
        end
        TrackConnection(button.Activated:Connect(function()
            setter(not (getter() == true))
            SaveConfiguration()
            refresh()
            UpdateHUD()
        end))
        refresh()
    end

    local function addStepper(title, getter, setter, minimum, maximum, step, suffix)
        local row = addRow(title)
        local minus = optionButton(row, "Minus", "−", UDim2.new(1, -184, 0.5, -12),
            UDim2.fromOffset(32, 24), Color3.fromRGB(47, 56, 68), 35)
        local valueLabel = New("TextLabel", row, {
            Position = UDim2.new(1, -146, 0, 0), Size = UDim2.fromOffset(78, 35),
            BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
            TextColor3 = Color3.fromRGB(225, 233, 244), TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 35,
        })
        local plus = optionButton(row, "Plus", "+", UDim2.new(1, -58, 0.5, -12),
            UDim2.fromOffset(32, 24), Color3.fromRGB(47, 56, 68), 35)
        local function setValue(value)
            local number = math.clamp(tonumber(value) or minimum, minimum, maximum)
            number = math.clamp(math.floor(number / step + 0.5) * step, minimum, maximum)
            setter(number)
            valueLabel.Text = tostring(number) .. (suffix or "")
            SaveConfiguration()
        end
        local function refresh()
            local value = tonumber(getter()) or minimum
            valueLabel.Text = tostring(value) .. (suffix or "")
        end
        TrackConnection(minus.Activated:Connect(function() setValue((tonumber(getter()) or minimum) - step); refresh() end))
        TrackConnection(plus.Activated:Connect(function() setValue((tonumber(getter()) or minimum) + step); refresh() end))
        refresh()
    end

    local function addCycle(title, getter, setter, values)
        local row = addRow(title)
        local button = optionButton(row, "Select", "", UDim2.new(1, -206, 0.5, -12),
            UDim2.fromOffset(194, 24), Color3.fromRGB(48, 58, 73), 35)
        local function refresh()
            button.Text = tostring(getter())
        end
        TrackConnection(button.Activated:Connect(function()
            local current = table.find(values, getter()) or 0
            local nextIndex = current % #values + 1
            setter(values[nextIndex])
            SaveConfiguration()
            refresh()
            UpdateHUD()
        end))
        refresh()
    end

    local function addAction(title, buttonText, callback)
        local row = addRow(title)
        local button = optionButton(row, "Action", buttonText, UDim2.new(1, -176, 0.5, -12),
            UDim2.fromOffset(164, 24), Color3.fromRGB(52, 72, 91), 35)
        TrackConnection(button.Activated:Connect(callback))
    end

    local function addSkillKeys(weaponTip, title, allowedKeys)
        local row = addRow(title, 40)
        local titleLabel = row:FindFirstChildWhichIsA("TextLabel")
        if titleLabel then titleLabel.Size = UDim2.fromOffset(150, 40) end
        local current = Settings.SkillKeys[weaponTip] or {}
        local x = 170
        for _, key in ipairs(allowedKeys) do
            local selected = table.find(current, key) ~= nil
            local button = optionButton(row, "Skill_" .. key, key,
                UDim2.fromOffset(x, 7), UDim2.fromOffset(44, 26),
                selected and Color3.fromRGB(35, 101, 100) or Color3.fromRGB(48, 55, 67), 35)
            button.TextColor3 = selected and Color3.fromRGB(226, 255, 246) or Color3.fromRGB(181, 190, 204)
            TrackConnection(button.Activated:Connect(function()
                local keys = Settings.SkillKeys[weaponTip] or {}
                local index = table.find(keys, key)
                if index then table.remove(keys, index) else table.insert(keys, key) end
                Settings.SkillKeys[weaponTip] = keys
                local enabled = table.find(keys, key) ~= nil
                button.BackgroundColor3 = enabled and Color3.fromRGB(35, 101, 100) or Color3.fromRGB(48, 55, 67)
                button.TextColor3 = enabled and Color3.fromRGB(226, 255, 246) or Color3.fromRGB(181, 190, 204)
                SaveConfiguration()
            end))
            x += 50
        end
    end

    local function addHoldSettings(weaponTip, title, keys)
        addSkillKeys(weaponTip, title .. " skills", keys)
        addToggle(title .. " · V4 only",
            function() return Settings.V4Only[weaponTip] end,
            function(value) Settings.V4Only[weaponTip] = value end)
        for _, key in ipairs(keys) do
            addStepper(title .. " · " .. key .. " hold",
                function() return Settings.Hold[weaponTip][key] end,
                function(value) Settings.Hold[weaponTip][key] = value end,
                0.1, 1, 0.1, "s")
        end
    end

    local function renderCategory(category)
        activeCategory = category
        clearOptionRows()
        for name, button in pairs(categoryButtons) do
            button.BackgroundColor3 = name == activeCategory
                and Color3.fromRGB(49, 68, 91) or Color3.fromRGB(35, 42, 54)
            button.TextColor3 = name == activeCategory
                and Color3.fromRGB(224, 244, 255) or Color3.fromRGB(174, 188, 206)
        end

        if category == "Bounty" then
            addSection("Bounty hunting")
            addToggle("Auto Bounty", function() return Settings.AutoBounty end, function(value) SetBountyRunning(value) end)
            addStepper("Lock Time", function() return Settings.TargetLockSeconds end,
                function(value) Settings.TargetLockSeconds = value end, 60, 150, 1, "s")
            addCycle("Hold Weapon", function() return Settings.HoldWeapon end,
                function(value) Settings.HoldWeapon = value end,
                { "Melee", "Sword", "Blox Fruit", "Gun" })
            addCycle("Select Team", function() return Settings.SelectTeam end,
                function(value) Settings.SelectTeam = value; ApplySelectedTeam() end,
                { "Pirates", "Marines" })

        elseif category == "Attacks" then
            addSection("Attack options")
            addToggle("Fast Attack", function() return Settings.FastAttack end, function(value)
                Settings.FastAttack = value
                Settings.AutoAttack = Settings.FastAttack or Settings.FruitM1
            end)
            addToggle("Fruit M1", function() return Settings.FruitM1 end, function(value)
                Settings.FruitM1 = value
                Settings.AutoAttack = Settings.FastAttack or Settings.FruitM1
            end)
            addToggle("Dragonstorm", function() return Settings.Dragonstorm end, function(value) Settings.Dragonstorm = value end)
            addToggle("Void Fruit M1", function() return Settings.VoidFruitM1 end, function(value) Settings.VoidFruitM1 = value end)
            addSection("Combat assist")
            addToggle("Auto Enable PvP", function() return Settings.AutoPVP end, function(value) Settings.AutoPVP = value end)
            addToggle("Auto Haki", function() return Settings.AutoHaki end, function(value) Settings.AutoHaki = value end)
            addToggle("Auto Ken / Instinct", function() return Settings.AutoKen end, function(value) Settings.AutoKen = value end)
            addToggle("Auto V3", function() return Settings.AutoV3 end, function(value) Settings.AutoV3 = value end)
            addToggle("Auto Soru", function() return Settings.AutoSoru end, function(value) Settings.AutoSoru = value end)
            addToggle("Gravity F Teleport", function() return Settings.GravityTP end, function(value) Settings.GravityTP = value end)
            addToggle("Auto Flee", function() return Settings.AutoFlee end, function(value) Settings.AutoFlee = value end)
            addStepper("Flee HP threshold", function() return Settings.FleeHP end,
                function(value) Settings.FleeHP = value end, 1, 100, 1, "%")

        elseif category == "Skills" then
            addSection("Skill keys · click keys to enable / disable")
            addHoldSettings("Melee", "Melee", { "Z", "X", "C" })
            addHoldSettings("Sword", "Sword", { "Z", "X" })
            addHoldSettings("Blox Fruit", "Fruit", { "Z", "X", "C", "V", "F" })
            addHoldSettings("Gun", "Gun", { "Z", "X" })

        elseif category == "ESP" then
            addSection("Player ESP")
            addToggle("Enable ESP", function() return Settings.ESP end, function(value) Settings.ESP = value end)
            addToggle("Show Name", function() return Settings.ESP_ShowName end, function(value) Settings.ESP_ShowName = value end)
            addToggle("Show Level", function() return Settings.ESP_ShowLevel end, function(value) Settings.ESP_ShowLevel = value end)
            addToggle("Show Health", function() return Settings.ESP_ShowHealth end, function(value) Settings.ESP_ShowHealth = value end)
            addToggle("Show Distance", function() return Settings.ESP_ShowDistance end, function(value) Settings.ESP_ShowDistance = value end)
            addToggle("Show PvP Status", function() return Settings.ESP_ShowPVP end, function(value) Settings.ESP_ShowPVP = value end)
            addStepper("Font Size", function() return Settings.ESP_FontSize end,
                function(value) Settings.ESP_FontSize = value end, 8, 28, 1, "")

        elseif category == "Server" then
            addSection("Server filters")
            addCycle("Server Region", function() return Settings.ServerRegion end,
                function(value) Settings.ServerRegion = value end,
                { "Random", "Oregon", "Florida", "Texas", "California", "Hong Kong", "Germany", "Brazil", "Singapore" })
            addCycle("Hop Player Range", function() return Settings.HopPlayerRange end,
                function(value)
                    Settings.HopPlayerRange = value
                    local minimum, maximum = string.match(value, "(%d+)%s*%-%s*(%d+)")
                    if minimum and maximum then
                        Settings.ServerMinPlayers = math.clamp(tonumber(minimum) or 1, 1, 20)
                        Settings.ServerMaxPlayers = math.clamp(tonumber(maximum) or 12, Settings.ServerMinPlayers, 20)
                    end
                end,
                { "1-12", "3-12", "5-12", "7-12", "9-12" })
            addCycle("Hop Bounty Range", function() return Settings.HopBountyRange end,
                function(value) Settings.HopBountyRange = value end,
                { ">3m", ">5m", ">10m", ">15m", ">25m", ">35m", ">50m" })
            addStepper("Max Stay Per Server", function() return Settings.MaxStaySeconds end,
                function(value) Settings.MaxStaySeconds = value end, 60, 1800, 30, "s")
            addAction("Current Server ID", "COPY ID", function()
                if type(setclipboard) == "function" then pcall(setclipboard, game.JobId) end
            end)
            addAction("Manual Server Hop", "HOP SERVER", function() SafeCall(DoServerHop) end)

        elseif category == "Settings" then
            addSection("Movement and performance")
            addToggle("Water Walk", function() return Settings.WalkOnWater end, function(value)
                if value then StartWalkOnWater() else StopWalkOnWater() end
            end)
            addToggle("FPS Boost", function() return Settings.FPSBoost end, function(value)
                if value then PerformanceController.Start() else PerformanceController.Stop() end
            end)
            addSection("Configuration")
            addToggle("Auto Save Config", function() return Settings.AutoSaveConfig end, function(value)
                Settings.AutoSaveConfig = value
                if value then
                    SaveConfiguration()
                    StartSettingsAutoSave()
                end
            end)
            addToggle("Auto Load Config (next launch)", function() return Settings.AutoLoadConfig end,
                function(value) Settings.AutoLoadConfig = value end)
            addAction("Save settings now", "SAVE", function()
                Settings.AutoSaveConfig = true
                SaveConfiguration()
                ConfigDirty = true
                SaveSettingsConfig()
            end)
        end
    end

    for name, button in pairs(categoryButtons) do
        TrackConnection(button.Activated:Connect(function() renderCategory(name) end))
    end
    TrackConnection(OptionsButton.Activated:Connect(function()
        Panel.Visible = false
        OptionsPanel.Visible = true
        renderCategory(activeCategory)
    end))
    TrackConnection(CloseOptionsButton.Activated:Connect(function()
        OptionsPanel.Visible = false
        Panel.Visible = true
    end))
    TrackConnection(StartOptionButton.Activated:Connect(function() SetBountyRunning(true) end))
    TrackConnection(PauseOptionButton.Activated:Connect(function() SetBountyRunning(false) end))

    SetBountyRunning = function(enabled)
        enabled = enabled == true
        if Settings.AutoBounty == enabled then return end
        Settings.AutoBounty = enabled
        StartButton.Visible = false
        if enabled then
            TraversalAssist.Start()
            NoTargetSince = os.clock()
            ServerEnteredAt = os.clock()
            MaxStayHopPending = false
            UpdateStatus("HUNTING")
        else
            ClearTarget(false)
            Runtime.Fleeing = false
            FlyStop()
            ClearFlight()
            RestoreCollision()
            TraversalAssist.Stop()
            UpdateStatus("IDLE")
        end
        SaveConfiguration()
        UpdateHUD()
    end

    renderCategory(activeCategory)
    end

    BuildOptionsPanel()
end

TrackConnection(StartButton.MouseButton1Click:Connect(function()
    SetBountyRunning(not Settings.AutoBounty)
end))

-- The top status pill doubles as the run/pause switch, keeping the compact
-- three-button dashboard layout from the reference image.
TrackConnection(StatusPill.Activated:Connect(function()
    SetBountyRunning(not Settings.AutoBounty)
end))

TrackConnection(SkipButton.MouseButton1Click:Connect(function()
    SkipCurrentTarget()
    UpdateStatus("HUNTING")
end))

TrackConnection(GravityButton.MouseButton1Click:Connect(function()
    Settings.GravityTP = not Settings.GravityTP
    UpdateHUD()
end))

TrackConnection(AllSkillsButton.MouseButton1Click:Connect(function()
    Settings.AutoSkills = not Settings.AutoSkills
    UpdateHUD()
end))

TrackConnection(V3Button.MouseButton1Click:Connect(function()
    Settings.AutoV3 = not Settings.AutoV3
    UpdateHUD()
end))

TrackConnection(V4Button.MouseButton1Click:Connect(function()
    Settings.AutoV4 = not Settings.AutoV4
    UpdateHUD()
end))

TrackConnection(WaterButton.MouseButton1Click:Connect(function()
    if Settings.WalkOnWater then
        StopWalkOnWater()
    else
        StartWalkOnWater()
    end
    UpdateHUD()
end))

TrackConnection(AimM1Button.MouseButton1Click:Connect(function()
    Settings.AimM1 = not Settings.AimM1
    UpdateHUD()
end))

TrackConnection(AimSkillsButton.MouseButton1Click:Connect(function()
    Settings.AimSkills = not Settings.AimSkills
    if not Settings.AimSkills then AimController.SkillActiveUntil = 0 end
    UpdateHUD()
end))

TrackConnection(PredictionButton.MouseButton1Click:Connect(function()
    Settings.AimPrediction = not Settings.AimPrediction
    UpdateHUD()
end))

TrackConnection(KenButton.MouseButton1Click:Connect(function()
    Settings.AutoKen = not Settings.AutoKen
    if not Settings.AutoKen then
        -- Do not press E on disable: it would turn an already active Instinct off.
        LastKenAt = os.clock()
    end
    UpdateHUD()
end))

TrackConnection(CameraButton.MouseButton1Click:Connect(function()
    Settings.SpectateTarget = not Settings.SpectateTarget
    if Settings.SpectateTarget and CurrentTarget then
        StartTargetSpectate(CurrentTarget)
        if AnimateTargetLock then AnimateTargetLock(CurrentTarget) end
    else
        StopTargetSpectate()
    end
    UpdateHUD()
end))

TrackConnection(HopButton.MouseButton1Click:Connect(function()
    SafeCall(DoServerHop)
end))

TrackConnection(ResetButton.MouseButton1Click:Connect(function()
    Stats.StartedAt = os.clock()
    Stats.InitialBounty = GetBounty(LocalPlayer)
    Stats.Earned = 0
    Stats.Kills = 0
    Stats.LastTargetName = "—"
    LastError = nil
end))

-- The supplied launch config can request immediate Auto Bounty startup.
if Settings.AutoBounty then
    NoTargetSince = os.clock()
    StartButton.Text = "Ⅱ  PAUSE"
    StartButton.BackgroundColor3 = Color3.fromRGB(39, 63, 91)
    TraversalAssist.Start()
    UpdateStatus("HUNTING")
end

TrackConnection(Players.PlayerRemoving:Connect(function(player)
    if player == CurrentTarget then
        ClearTarget(false)
    end
    TargetSkipUntil[player] = nil
end))

TrackConnection(LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.3)
    SetAutoMoveControls(false)
    if Settings.AutoBounty then TraversalAssist.ApplyHighJump(GetHumanoid(LocalPlayer)) end
    RestoreCollision()
    ClearFlight()
    StopSpeedBoost()
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if Settings.AutoBounty and CurrentTarget and humanoid then
        EnsureNidalSpeedBoost(humanoid)
    end
    if CurrentTarget and Settings.SpectateTarget then
        StartTargetSpectate(CurrentTarget)
    end
end))

local teleportService = game:GetService("TeleportService")
TrackConnection(teleportService.TeleportInitFailed:Connect(function(player, teleportResult, errorMessage)
    if player == LocalPlayer and HopInProgress then
        LastError = "Teleport failed: " .. tostring(errorMessage or teleportResult)
        LastStatus = "HOP FAILED"
        if UpdateStatus then UpdateStatus("HOP FAILED") end
        HopInProgress = false
    end
end))

local commE = GetCommE()
if commE then
    TrackConnection(commE.OnClientEvent:Connect(function(kind, inCombat, noRisk)
        if kind == "InCombat" then
            InCombat = inCombat == true
            CombatRisk = inCombat == true and not (noRisk == true)
        end
    end))
end


-- Apply chase input immediately before the physics step. The default PlayerModule
-- writes Humanoid:Move during its render step; Heartbeat was too late/overwritten.
TrackConnection(RunService.PreSimulation:Connect(function()
    if not Alive() then return end

    local target = CurrentTarget
    local humanoid = GetHumanoid(LocalPlayer)
    local root = GetRoot(LocalPlayer)

    if not Settings.AutoBounty or not target or Runtime.Fleeing or GravityTeleportBusy then
        SetAutoMoveControls(false)
        if SpeedBoostController.Humanoid then
            if humanoid then pcall(function() humanoid:Move(Vector3.zero, false) end) end
            StopSpeedBoost()
        end
        return
    end

    local targetRoot = GetRoot(target)
    if not humanoid or not root or humanoid.Health <= 0 or not targetRoot then
        SetAutoMoveControls(false)
        if humanoid then pcall(function() humanoid:Move(Vector3.zero, false) end) end
        return
    end

    if not EnsureNidalSpeedBoost(humanoid) then
        SetAutoMoveControls(false)
        return
    end

    -- Temporarily stop Roblox's normal control module from overwriting the
    -- automated Move() command. Camera/spectator controls remain available.
    SetAutoMoveControls(true)
    humanoid.AutoRotate = true

    local away = root.Position - targetRoot.Position
    away = Vector3.new(away.X, 0, away.Z)
    if away.Magnitude < 0.1 then away = Vector3.new(1, 0, 0) end

    local predicted = targetRoot.Position + targetRoot.AssemblyLinearVelocity * 0.12
    local destination = predicted + away.Unit * 7
    local delta = destination - root.Position
    local horizontal = Vector3.new(delta.X, 0, delta.Z)
    local horizontalDistance = horizontal.Magnitude

    if horizontalDistance > 8 then
        -- false means the direction is in world space, not relative to the camera.
        humanoid:Move(horizontal.Unit, false)
    else
        humanoid:Move(Vector3.zero, false)
    end

    -- Adapt jumps to both horizontal distance and the target's height.
    -- Ground jumps preserve the existing chase behaviour; repeated Space taps
    -- request Blox Fruits Sky Jumps when one jump cannot reach the target.
    local now = os.clock()
    local targetVerticalGap = predicted.Y - root.Position.Y
    local isGrounded = humanoid.FloorMaterial ~= Enum.Material.Air

    if isGrounded then
        if (horizontalDistance > 18 or targetVerticalGap > 6)
            and now - SpeedBoostController.LastJumpAt >= 0.82 then
            SpeedBoostController.LastJumpAt = now
            SpeedBoostController.LastAirJumpAt = now
            pcall(function()
                humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            end)
        end
    elseif targetVerticalGap > 12
        and root.AssemblyLinearVelocity.Y <= 7
        and now - SpeedBoostController.LastAirJumpAt >= 0.72 then
        -- Only tap Space near the jump apex / while falling, not continuously
        -- during ascent. The game's own Sky Jump ability decides if another
        -- air jump is currently available.
        SpeedBoostController.LastAirJumpAt = now
        task.spawn(function()
            PressKey("Space", 0.075)
        end)
    end
end))

TrackThread(task.spawn(function()
    while Alive() do
        task.wait(0.1)
        local ok, err = pcall(function()
            if HopInProgress then
                if Settings.AutoBounty then UpdateStatus("SERVER HOP") end
                return
            end

            if not Settings.AutoBounty then
                if CurrentTarget then ClearTarget(false) end
                UpdateStatus("IDLE")
                return
            end

            if IsHopBlockedByCombat() then
                local _, combatRisk = ReadCombatStatus()
                UpdateStatus(combatRisk and "AT RISK" or "IN COMBAT")
            end

            local maxStay = math.clamp(tonumber(Settings.MaxStaySeconds) or 360, 60, 1800)
            if maxStay > 0 and os.clock() - ServerEnteredAt >= maxStay then
                MaxStayHopPending = true
            end
            if MaxStayHopPending and not IsHopBlockedByCombat() then
                if DoServerHop() then
                    MaxStayHopPending = false
                    ServerEnteredAt = os.clock()
                    return
                end
            end

            if TryAutoFlee() then
                return
            end

            if CurrentTarget then
                local valid = IsTargetValid(CurrentTarget)
                local humanoid = GetHumanoid(CurrentTarget)
                if not valid or not humanoid or humanoid.Health <= 0 then
                    AbandonCurrentTarget(humanoid and humanoid.Health <= 0)
                    NoTargetSince = os.clock()
                elseif os.clock() - TargetLockedAt >= Settings.TargetLockSeconds then
                    AbandonCurrentTarget(false)
                    NoTargetSince = os.clock()
                end
            end

            if not CurrentTarget and os.clock() - LastTargetScan >= 0.5 then
                LastTargetScan = os.clock()
                local target = SelectNearestTarget()
                if target then
                    SetTarget(target)
                    NoTargetSince = os.clock()
                elseif os.clock() - NoTargetSince >= 20 and Settings.AutoHop then
                    if IsHopBlockedByCombat() then
                        local _, combatRisk = ReadCombatStatus()
                        UpdateStatus(combatRisk and "AT RISK" or "IN COMBAT")
                    else
                        DoServerHop()
                        NoTargetSince = os.clock()
                    end
                else
                    UpdateStatus("HUNTING")
                end
            end

            if CurrentTarget then
                local distance = GetTargetDistance(CurrentTarget)
                UpdateStatus(distance > 70 and "CHASING" or (IsBountyAtRisk() and "AT RISK" or "CHASING"))
                UpdateChase()
            end
        end)
        if not ok then
            LastError = tostring(err)
            warn("[Nidal Bounty] Main loop: " .. tostring(err))
        end
    end
end))

TrackThread(task.spawn(function()
    while Alive() do
        task.wait(0.5)
        SafeCall(UpdateHUD)
    end
end))

function Runtime.Stop()
    if not Runtime.Alive then return end
    Runtime.Alive = false
    Settings.AutoBounty = false
    for _, connection in ipairs(Runtime.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    for _, thread in ipairs(Runtime.Threads) do
        pcall(function() task.cancel(thread) end)
    end
    StopMovement()
    TraversalAssist.Stop()
    StopTargetSpectate()
    StopWalkOnWater()
    PerformanceController.Stop()
    Settings.ESP = false
    ESPController.Stop()
    pcall(function() AccentSweep:Cancel() end)
    pcall(function() PanelBorderSweep:Cancel() end)
    if Screen and Screen.Parent then Screen:Destroy() end
    if ENV.__NightBountyRuntime == Runtime then ENV.__NightBountyRuntime = nil end
end

UpdateStatus(Settings.AutoBounty and "HUNTING" or "IDLE")
UpdateHUD()
print(Settings.AutoBounty
    and "[Nidal Bounty] Loaded. Auto Bounty is hunting; click the status pill to pause."
    or "[Nidal Bounty] Loaded. Press START to begin the target scan.")
