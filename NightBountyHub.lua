--[[
    Night Bounty Hub — clean-room Auto Bounty starter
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
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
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
        warn("[Night Bounty] " .. tostring(a))
        return false, a
    end
    return true, a, b, c
end

local Settings = {
    AutoBounty = false,
    AutoAttack = true,
    AutoSkills = true,
    AutoPVP = true,
    AutoHaki = true,
    AutoKen = true,
    AutoV3 = true,
    AutoSoru = false,
    AutoFlee = true,
    ESP = false,
    FleeHP = 28,
    TargetLockSeconds = 90,
    TargetSkipSeconds = 30,
    MaxTargetDistance = 30000,
    MaxLevelGap = 700,
    ChaseSpeed = 250,
    AttackRange = 450,
    HoldWeapon = "Melee",
    AutoEquip = true,
    ServerRegion = "Random",
    ServerMaxPlayers = 12,
    AutoHop = true,
}

local Stats = {
    StartedAt = os.clock(),
    InitialBounty = nil,
    Earned = 0,
    Kills = 0,
    CurrentBounty = 0,
    LastTargetName = "—",
}

local CurrentTarget = nil
local TargetLockedAt = 0
local TargetSkipUntil = {}
local LastTargetScan = 0
local NoTargetSince = os.clock()
local LastHopAt = 0
local LastHakiAt = 0
local LastPVPAt = 0
local LastKenAt = 0
local LastV3At = 0
local LastSoruAt = 0
local LastSkillAt = 0
local CombatRisk = false
local InCombat = false
local LastStatus = "IDLE"
local LastError = nil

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
    if placeId == 2753915549 or placeId == 85211729168715 then return "Sea 1" end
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

local function ClearFlight()
    for _, key in ipairs({ "Velocity", "Force", "Attachment" }) do
        local object = Runtime.Flight[key]
        if object then SafeCall(function() object:Destroy() end) end
        Runtime.Flight[key] = nil
    end
    Runtime.Flight.Root = nil
end

local function EnsureFlight(root)
    if Runtime.Flight.Root == root and Runtime.Flight.Velocity and Runtime.Flight.Velocity.Parent == root then
        return true
    end
    ClearFlight()
    if not root or not root.Parent then return false end

    local attachment = Instance.new("Attachment")
    attachment.Name = "NightBounty_Attachment"
    attachment.Parent = root

    local velocity = Instance.new("LinearVelocity")
    velocity.Name = "NightBounty_Velocity"
    velocity.Attachment0 = attachment
    velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
    velocity.RelativeTo = Enum.ActuatorRelativeTo.World
    velocity.MaxForce = math.huge
    velocity.VectorVelocity = Vector3.zero
    velocity.Parent = root

    local totalMass = 0
    local character = root.Parent
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") and not part.Massless then
            totalMass += part:GetMass()
        end
    end

    local force = Instance.new("VectorForce")
    force.Name = "NightBounty_AntiGravity"
    force.Attachment0 = attachment
    force.ApplyAtCenterOfMass = true
    force.Force = Vector3.new(0, totalMass * Workspace.Gravity, 0)
    force.Parent = root

    Runtime.Flight.Root = root
    Runtime.Flight.Attachment = attachment
    Runtime.Flight.Velocity = velocity
    Runtime.Flight.Force = force
    return true
end

local function StopMovement()
    local velocity = Runtime.Flight.Velocity
    if velocity then velocity.VectorVelocity = Vector3.zero end
    ClearFlight()
    RestoreCollision()
    local humanoid = GetHumanoid(LocalPlayer)
    if humanoid then pcall(function() humanoid.AutoRotate = true end) end
end

local function SetTarget(player)
    CurrentTarget = player
    TargetLockedAt = os.clock()
    Stats.LastTargetName = player and player.Name or "—"
    TargetSkipUntil[player] = nil
end

local function ClearTarget(countAsKill)
    if countAsKill and CurrentTarget then
        Stats.Kills += 1
    end
    CurrentTarget = nil
    Stats.LastTargetName = "—"
    StopMovement()
end

local function SkipCurrentTarget()
    if CurrentTarget then
        TargetSkipUntil[CurrentTarget] = os.clock() + Settings.TargetSkipSeconds
        ClearTarget(false)
    end
end

local function ReadCombatStatus()
    local character = GetCharacter(LocalPlayer)
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local bottom = main and main:FindFirstChild("BottomHUDList")
    local combatLabel = bottom and bottom:FindFirstChild("InCombat")
    local visible = combatLabel and combatLabel:IsA("GuiObject") and combatLabel.Visible
    InCombat = (character and character:GetAttribute("InCombat") == true) or visible == true
    return InCombat, CombatRisk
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
    local myRoot = GetRoot(LocalPlayer)
    local targetRoot = CurrentTarget and GetRoot(CurrentTarget)
    if not myRoot or not targetRoot or (targetRoot.Position - myRoot.Position).Magnitude > 180 then return end
    local commE = GetCommE()
    if not commE then return end
    LastV3At = os.clock()
    SafeCall(function() commE:FireServer("ActivateAbility") end)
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

local function TryFastAttack()
    if not Settings.AutoAttack or not CurrentTarget then return end
    local character = GetCharacter(LocalPlayer)
    local myRoot = GetRoot(LocalPlayer)
    local targetCharacter = GetCharacter(CurrentTarget)
    local targetRoot = GetRoot(CurrentTarget)
    local targetHumanoid = GetHumanoid(CurrentTarget)
    if not character or not myRoot or not targetCharacter or not targetRoot or not targetHumanoid then return end
    if targetHumanoid.Health <= 0 then return end
    if (targetRoot.Position - myRoot.Position).Magnitude > Settings.AttackRange then return end

    EnsureWeaponEquipped()
    if not GetEquippedTool() and not character:FindFirstChild("EquippedWeapon") then return end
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

local function TryAutoSkills()
    if not Settings.AutoSkills or not CurrentTarget or os.clock() - LastSkillAt < 0.9 then return end
    local myRoot = GetRoot(LocalPlayer)
    local targetRoot = GetRoot(CurrentTarget)
    if not myRoot or not targetRoot then return end
    if (targetRoot.Position - myRoot.Position).Magnitude > 120 then return end
    local tool = EnsureWeaponEquipped()
    if not tool then return end

    local tip = tostring(tool.ToolTip or "")
    local keys = { "Z", "X" }
    if tip == "Melee" then keys = { "Z", "X", "C" }
    elseif tip == "Blox Fruit" then keys = { "Z", "X", "C", "V", "F" }
    elseif tip == "Gun" then keys = { "Z", "X" } end

    for _, key in ipairs(keys) do
        if not Alive() or not Settings.AutoBounty or not CurrentTarget then break end
        PressKey(key, 0.08)
        task.wait(0.06)
    end
    LastSkillAt = os.clock()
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
    if not myRoot or not myHumanoid or myHumanoid.Health <= 0 or not targetRoot or not targetHumanoid or targetHumanoid.Health <= 0 then
        ClearTarget(false)
        return
    end

    ApplyNoclip(GetCharacter(LocalPlayer))
    if not EnsureFlight(myRoot) then return end

    local offsetDirection = myRoot.Position - targetRoot.Position
    offsetDirection = Vector3.new(offsetDirection.X, 0, offsetDirection.Z)
    if offsetDirection.Magnitude < 0.1 then offsetDirection = Vector3.new(1, 0, 0) end
    local offset = offsetDirection.Unit * 7
    local predicted = targetRoot.Position + targetRoot.AssemblyLinearVelocity * 0.16
    local destination = predicted + offset + Vector3.new(0, 7, 0)
    local delta = destination - myRoot.Position
    local distance = delta.Magnitude

    local velocity = Runtime.Flight.Velocity
    if velocity then
        if distance > 8 then
            local speed = math.clamp(distance * 1.3, 55, Settings.ChaseSpeed)
            velocity.VectorVelocity = delta.Unit * speed
        else
            velocity.VectorVelocity = Vector3.zero
        end
    end

    myHumanoid.AutoRotate = false
    if (targetRoot.Position - myRoot.Position).Magnitude > 0.2 then
        local lookAt = Vector3.new(targetRoot.Position.X, myRoot.Position.Y, targetRoot.Position.Z)
        myRoot.CFrame = CFrame.lookAt(myRoot.Position, lookAt)
    end

    TryEnablePVP()
    TryEnableHaki()
    TryAutoKen()
    TryAutoV3()
    TryAutoSoru()
    TryFastAttack()
    TryAutoSkills()
end

local function IsBountyAtRisk()
    local inCombat, risk = ReadCombatStatus()
    if not inCombat then return false end
    if risk then return true end
    local gui = LocalPlayer:FindFirstChild("PlayerGui")
    local main = gui and gui:FindFirstChild("Main")
    local bottom = main and main:FindFirstChild("BottomHUDList")
    local label = bottom and bottom:FindFirstChild("InCombat")
    if label and label:IsA("TextLabel") then
        local lower = string.lower(label.Text)
        return string.find(lower, "at risk", 1, true) ~= nil
    end
    return false
end

local function TryAutoFlee()
    if not Settings.AutoFlee or not Settings.AutoBounty then return false end
    local humanoid = GetHumanoid(LocalPlayer)
    local root = GetRoot(LocalPlayer)
    if not humanoid or not root or humanoid.Health <= 0 then return false end
    local percent = (humanoid.Health / math.max(humanoid.MaxHealth, 1)) * 100
    if percent > Settings.FleeHP then return false end

    ApplyNoclip(GetCharacter(LocalPlayer))
    if EnsureFlight(root) then
        Runtime.Flight.Velocity.VectorVelocity = Vector3.new(0, 180, 0)
    end
    LastStatus = "FLEEING"
    return true
end

local function PickServer()
    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if not browser then return nil end
    local servers = {}
    for page = 1, 30 do
        if not Alive() then return nil end
        local ok, result = pcall(function() return browser:InvokeServer(page) end)
        if ok and type(result) == "table" then
            for jobId, info in pairs(result) do
                if type(info) == "table" and jobId ~= game.JobId then
                    local count = tonumber(info.Count) or 0
                    local region = tostring(info.Region or "Unknown")
                    local regionOk = Settings.ServerRegion == "Random"
                        or string.find(string.lower(region), string.lower(Settings.ServerRegion), 1, true) ~= nil
                    if count >= 1 and count <= Settings.ServerMaxPlayers and regionOk then
                        table.insert(servers, { JobId = jobId, Count = count, Region = region, Bounty = tonumber(info.Bounty) or 0 })
                    end
                end
            end
        end
        task.wait(0.02)
    end
    table.sort(servers, function(a, b) return a.Bounty > b.Bounty end)
    return servers[1]
end

local function DoServerHop()
    if os.clock() - LastHopAt < 12 then return false end
    if IsBountyAtRisk() then
        LastStatus = "AT RISK"
        return false
    end
    LastHopAt = os.clock()
    LastStatus = "SERVER HOP"
    ClearTarget(false)
    local server = PickServer()
    if not server then
        LastError = "No matching server found"
        LastStatus = "HOP FAILED"
        return false
    end

    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if not browser then return false end
    if type(queue_on_teleport) == "function" and type(ENV.NIGHT_BOUNTY_LOADER) == "string" then
        pcall(queue_on_teleport, "task.wait(5); loadstring(game:HttpGet(" .. string.format("%q", ENV.NIGHT_BOUNTY_LOADER) .. "))()")
    end
    local ok, err = pcall(function() browser:InvokeServer("teleport", server.JobId) end)
    if not ok then
        LastError = tostring(err)
        LastStatus = "HOP FAILED"
        return false
    end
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
local oldGui = GuiParent:FindFirstChild("NightBountyHub")
if oldGui then oldGui:Destroy() end

local Screen = New("ScreenGui", GuiParent, {
    Name = "NightBountyHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 10020,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local Panel = New("Frame", Screen, {
    Name = "Panel",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(520, 286),
    BackgroundColor3 = Color3.fromRGB(12, 16, 27),
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0,
})
New("UICorner", Panel, { CornerRadius = UDim.new(0, 16) })
New("UIStroke", Panel, { Color = Color3.fromRGB(75, 96, 130), Transparency = 0.25, Thickness = 1.2 })
New("UIGradient", Panel, {
    Rotation = 25,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(23, 28, 48)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(9, 15, 25)),
    }),
})

local Top = New("Frame", Panel, {
    Name = "Top",
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 12),
    Size = UDim2.new(1, -32, 0, 28),
})
local Title = New("TextLabel", Top, {
    BackgroundTransparency = 1,
    Size = UDim2.fromOffset(180, 26),
    Font = Enum.Font.GothamBold,
    Text = "Night Bounty",
    TextColor3 = Color3.fromRGB(240, 244, 255),
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local Version = New("TextLabel", Top, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(144, 2),
    Size = UDim2.fromOffset(96, 22),
    Font = Enum.Font.Gotham,
    Text = "Bounty Engine",
    TextColor3 = Color3.fromRGB(130, 148, 180),
    TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local StatusPill = New("TextLabel", Top, {
    Name = "Status",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, 0, 0, 0),
    Size = UDim2.fromOffset(112, 24),
    BackgroundColor3 = Color3.fromRGB(24, 53, 46),
    BorderSizePixel = 0,
    Font = Enum.Font.GothamBold,
    Text = "●  IDLE",
    TextColor3 = Color3.fromRGB(108, 232, 179),
    TextSize = 10,
})
New("UICorner", StatusPill, { CornerRadius = UDim.new(1, 0) })

local function MakeCard(name, position, size)
    local card = New("Frame", Panel, {
        Name = name,
        Position = position,
        Size = size,
        BackgroundColor3 = Color3.fromRGB(20, 27, 42),
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
    })
    New("UICorner", card, { CornerRadius = UDim.new(0, 11) })
    New("UIStroke", card, { Color = Color3.fromRGB(71, 87, 116), Transparency = 0.72, Thickness = 1 })
    return card
end

local SessionCard = MakeCard("Session", UDim2.fromOffset(16, 52), UDim2.fromOffset(236, 142))
local TargetCard = MakeCard("Target", UDim2.fromOffset(264, 52), UDim2.fromOffset(240, 142))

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
local EarnedValue = MakeLabel(SessionCard, "+0", UDim2.fromOffset(12, 26), UDim2.fromOffset(190, 30), Enum.Font.GothamBold, 24, Color3.fromRGB(244, 248, 255))
MakeLabel(SessionCard, "Bounty earned", UDim2.fromOffset(12, 53), UDim2.fromOffset(180, 14), Enum.Font.Gotham, 10, Color3.fromRGB(129, 144, 170))
local SessionMeta = MakeLabel(SessionCard, "Time 00:00:00   ·   Kills 0", UDim2.fromOffset(12, 80), UDim2.fromOffset(210, 16), Enum.Font.GothamMedium, 10, Color3.fromRGB(205, 215, 232))
local TotalValue = MakeLabel(SessionCard, "Total bounty  —", UDim2.fromOffset(12, 105), UDim2.fromOffset(210, 18), Enum.Font.GothamMedium, 11, Color3.fromRGB(177, 193, 221))
local SeaValue = MakeLabel(SessionCard, GetSeaName() .. "  ·  " .. LocalPlayer.Name, UDim2.fromOffset(12, 124), UDim2.fromOffset(210, 14), Enum.Font.Gotham, 9, Color3.fromRGB(115, 135, 166))

MakeLabel(TargetCard, "TARGET", UDim2.fromOffset(12, 8), UDim2.fromOffset(100, 14), Enum.Font.GothamBold, 9, Color3.fromRGB(120, 139, 171))
local TargetName = MakeLabel(TargetCard, "Searching for a player…", UDim2.fromOffset(12, 25), UDim2.fromOffset(210, 22), Enum.Font.GothamBold, 15, Color3.fromRGB(242, 246, 255))
local TargetLevel = MakeLabel(TargetCard, "Level —  ·  Sea —", UDim2.fromOffset(12, 49), UDim2.fromOffset(210, 15), Enum.Font.Gotham, 10, Color3.fromRGB(133, 149, 177))
local TargetDistance = MakeLabel(TargetCard, "Distance  —", UDim2.fromOffset(12, 70), UDim2.fromOffset(210, 16), Enum.Font.GothamMedium, 11, Color3.fromRGB(205, 216, 236))
local TargetBounty = MakeLabel(TargetCard, "Bounty  —", UDim2.fromOffset(12, 89), UDim2.fromOffset(210, 15), Enum.Font.Gotham, 10, Color3.fromRGB(182, 195, 220))
local TargetHealthBack = New("Frame", TargetCard, {
    Position = UDim2.fromOffset(12, 116),
    Size = UDim2.fromOffset(210, 7),
    BackgroundColor3 = Color3.fromRGB(42, 51, 68),
    BorderSizePixel = 0,
})
New("UICorner", TargetHealthBack, { CornerRadius = UDim.new(1, 0) })
local TargetHealthFill = New("Frame", TargetHealthBack, {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(80, 218, 147),
    BorderSizePixel = 0,
})
New("UICorner", TargetHealthFill, { CornerRadius = UDim.new(1, 0) })
local TargetHealthText = MakeLabel(TargetCard, "Health  —", UDim2.fromOffset(12, 126), UDim2.fromOffset(210, 12), Enum.Font.Gotham, 9, Color3.fromRGB(137, 154, 183))

local ButtonRow = New("Frame", Panel, {
    BackgroundTransparency = 1,
    Position = UDim2.fromOffset(16, 207),
    Size = UDim2.new(1, -32, 0, 34),
})
local function MakeButton(name, text, x, width, color)
    local button = New("TextButton", ButtonRow, {
        Name = name,
        Position = UDim2.fromOffset(x, 0),
        Size = UDim2.fromOffset(width, 32),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextColor3 = Color3.fromRGB(244, 247, 255),
        TextSize = 10,
    })
    New("UICorner", button, { CornerRadius = UDim.new(0, 8) })
    return button
end
local StartButton = MakeButton("Start", "▶  START", 0, 100, Color3.fromRGB(49, 135, 101))
local SkipButton = MakeButton("Skip", "SKIP TARGET", 108, 102, Color3.fromRGB(54, 72, 105))
local HopButton = MakeButton("Hop", "HOP SERVER", 218, 102, Color3.fromRGB(82, 71, 135))
local ResetButton = MakeButton("Reset", "RESET", 328, 100, Color3.fromRGB(89, 61, 76))

local Footer = MakeLabel(Panel, "AUTO ATTACK  ON   ·   SKILLS  ON   ·   HAKI  ON   ·   FLEE  ON", UDim2.fromOffset(17, 249), UDim2.new(1, -34, 0, 18), Enum.Font.GothamMedium, 9, Color3.fromRGB(121, 142, 175))
local ErrorLabel = MakeLabel(Panel, "", UDim2.fromOffset(17, 268), UDim2.new(1, -34, 0, 12), Enum.Font.Gotham, 8, Color3.fromRGB(255, 143, 143))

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

local function UpdateStatus(text)
    LastStatus = text
    StatusPill.Text = "●  " .. text
    if text == "CHASING" then
        StatusPill.BackgroundColor3 = Color3.fromRGB(24, 53, 46)
        StatusPill.TextColor3 = Color3.fromRGB(108, 232, 179)
    elseif text == "AT RISK" or text == "FLEEING" then
        StatusPill.BackgroundColor3 = Color3.fromRGB(75, 43, 36)
        StatusPill.TextColor3 = Color3.fromRGB(255, 166, 120)
    elseif text == "HUNTING" then
        StatusPill.BackgroundColor3 = Color3.fromRGB(47, 53, 83)
        StatusPill.TextColor3 = Color3.fromRGB(161, 181, 255)
    else
        StatusPill.BackgroundColor3 = Color3.fromRGB(43, 48, 62)
        StatusPill.TextColor3 = Color3.fromRGB(170, 183, 205)
    end
end

local function UpdateHUD()
    local bounty = GetBounty(LocalPlayer)
    if Stats.InitialBounty == nil and bounty > 0 then Stats.InitialBounty = bounty end
    Stats.CurrentBounty = bounty
    if Stats.InitialBounty then Stats.Earned = bounty - Stats.InitialBounty end
    EarnedValue.Text = (Stats.Earned >= 0 and "+" or "") .. FormatNumber(Stats.Earned)
    SessionMeta.Text = "Time " .. FormatTime(os.clock() - Stats.StartedAt) .. "   ·   Kills " .. tostring(Stats.Kills)
    TotalValue.Text = "Total bounty  " .. (bounty > 0 and FormatNumber(bounty) or "—")

    if CurrentTarget and CurrentTarget.Parent then
        local level = GetLevel(CurrentTarget)
        local root = GetRoot(CurrentTarget)
        local humanoid = GetHumanoid(CurrentTarget)
        TargetName.Text = CurrentTarget.Name
        TargetLevel.Text = "Level " .. tostring(level or "—") .. "  ·  " .. GetSeaName()
        TargetDistance.Text = "Distance  " .. (root and (math.floor(GetTargetDistance(CurrentTarget)) .. " studs") or "—")
        TargetBounty.Text = "Bounty  " .. FormatNumber(GetBounty(CurrentTarget))
        local health = GetTargetHealth(CurrentTarget)
        TargetHealthFill.Size = UDim2.fromScale(health, 1)
        TargetHealthText.Text = "Health  " .. tostring(math.floor(health * 100)) .. "%"
    else
        TargetName.Text = "Searching for a player…"
        TargetLevel.Text = "Level —  ·  " .. GetSeaName()
        TargetDistance.Text = "Distance  —"
        TargetBounty.Text = "Bounty  —"
        TargetHealthFill.Size = UDim2.fromScale(0, 1)
        TargetHealthText.Text = "Health  —"
    end

    if LastError then
        ErrorLabel.Text = tostring(LastError):sub(1, 90)
    else
        ErrorLabel.Text = ""
    end
end

TrackConnection(StartButton.MouseButton1Click:Connect(function()
    Settings.AutoBounty = not Settings.AutoBounty
    StartButton.Text = Settings.AutoBounty and "Ⅱ  PAUSE" or "▶  START"
    if not Settings.AutoBounty then
        ClearTarget(false)
        UpdateStatus("IDLE")
    else
        NoTargetSince = os.clock()
        UpdateStatus("HUNTING")
    end
end))

TrackConnection(SkipButton.MouseButton1Click:Connect(function()
    SkipCurrentTarget()
    UpdateStatus("HUNTING")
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

TrackConnection(Players.PlayerRemoving:Connect(function(player)
    if player == CurrentTarget then
        ClearTarget(false)
    end
    TargetSkipUntil[player] = nil
end))

TrackConnection(LocalPlayer.CharacterAdded:Connect(function(character)
    task.wait(0.3)
    RestoreCollision()
    ClearFlight()
    if Settings.AutoBounty then
        ApplyNoclip(character)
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

TrackThread(task.spawn(function()
    while Alive() do
        task.wait(0.1)
        local ok, err = pcall(function()
            if not Settings.AutoBounty then
                if CurrentTarget then ClearTarget(false) end
                UpdateStatus("IDLE")
                return
            end

            if IsBountyAtRisk() then
                UpdateStatus("AT RISK")
            end

            if TryAutoFlee() then
                return
            end

            if CurrentTarget then
                local valid = IsTargetValid(CurrentTarget)
                local humanoid = GetHumanoid(CurrentTarget)
                if not valid or not humanoid or humanoid.Health <= 0 then
                    ClearTarget(humanoid and humanoid.Health <= 0)
                    NoTargetSince = os.clock()
                elseif os.clock() - TargetLockedAt >= Settings.TargetLockSeconds then
                    TargetSkipUntil[CurrentTarget] = os.clock() + Settings.TargetSkipSeconds
                    ClearTarget(false)
                    NoTargetSince = os.clock()
                end
            end

            if not CurrentTarget and os.clock() - LastTargetScan >= 0.5 then
                LastTargetScan = os.clock()
                local target = SelectNearestTarget()
                if target then
                    SetTarget(target)
                    NoTargetSince = os.clock()
                elseif os.clock() - NoTargetSince >= 20 and Settings.AutoHop and not IsBountyAtRisk() then
                    DoServerHop()
                    NoTargetSince = os.clock()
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
            warn("[Night Bounty] Main loop: " .. tostring(err))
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
    if Screen and Screen.Parent then Screen:Destroy() end
    if ENV.__NightBountyRuntime == Runtime then ENV.__NightBountyRuntime = nil end
end

UpdateStatus("IDLE")
UpdateHUD()
print("[Night Bounty] Loaded. Press START to begin the target scan.")
