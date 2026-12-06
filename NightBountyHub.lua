--[[
    Nidal Auto Bounty
    Nidal-styled interface + original RJRHub AutoBounty engine.
    The automation engine lives in NidalRJRBackend.lua; this file is the UI/launcher.
]]

repeat task.wait() until game:IsLoaded()
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
repeat task.wait() until LocalPlayer and LocalPlayer:FindFirstChild("DataLoaded")

local ENV = _G
pcall(function()
    if type(getgenv) == "function" then
        local value = getgenv()
        if type(value) == "table" then ENV = value end
    end
end)

local BackendURL = "https://raw.githubusercontent.com/ldindkeksox-hash/Night-Bounty-Hub/main/NidalRJRBackend.lua"
local Backend = ENV.__NidalRJRBackendAPI
local BackendWasLoaded = type(Backend) == "table" and Backend.Ready == true

if not BackendWasLoaded then
    assert(type(loadstring) == "function", "Nidal Bounty: loadstring is unavailable")
    local source = game:HttpGet(BackendURL)
    assert(type(source) == "string" and #source > 10000, "Nidal Bounty: could not download the RJR backend")
    local chunk, compileError = loadstring(source)
    assert(type(chunk) == "function", "Nidal Bounty backend compile error: " .. tostring(compileError))
    Backend = chunk()
    assert(type(Backend) == "table" and Backend.Ready == true, "Nidal Bounty: RJR backend did not initialize")
elseif type(ENV.Config) == "table" and type(Backend.ApplyExternalConfig) == "function" then
    Backend:ApplyExternalConfig(ENV.Config)
end

if type(ENV.__NidalBountyMenuRuntime) == "table" then
    local oldRuntime = ENV.__NidalBountyMenuRuntime
    if type(oldRuntime.Stop) == "function" then
        pcall(oldRuntime.Stop)
    end
end

local Runtime = { Alive = true, Connections = {}, Threads = {} }
ENV.__NidalBountyMenuRuntime = Runtime

local function TrackConnection(connection)
    if connection then
        Runtime.Connections[#Runtime.Connections + 1] = connection
    end
    return connection
end

local function TrackThread(thread)
    if thread then
        Runtime.Threads[#Runtime.Threads + 1] = thread
    end
    return thread
end

local function New(className, parent, properties)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function AddCorner(parent, radius)
    return New("UICorner", parent, { CornerRadius = UDim.new(0, radius or 8) })
end

local function AddStroke(parent, color, transparency)
    return New("UIStroke", parent, {
        Color = color or Color3.fromRGB(104, 119, 151),
        Transparency = transparency or 0.4,
        Thickness = 1,
    })
end

local function BuildMenu()
    local state = {
        ActiveCategory = "Bounty",
        Rows = {},
        CategoryButtons = {},
        Drag = { Active = false, Input = nil, Origin = nil, Position = nil },
    }

    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
    local previousGui = PlayerGui:FindFirstChild("NidalAutoBountyGui")
    if previousGui then previousGui:Destroy() end

    local Screen = New("ScreenGui", PlayerGui, {
        Name = "NidalAutoBountyGui",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 90,
    })
    Runtime.Screen = Screen

    local Panel = New("Frame", Screen, {
        Name = "MainPanel",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.51),
        Size = UDim2.fromOffset(650, 485),
        BackgroundColor3 = Color3.fromRGB(17, 23, 33),
        BorderSizePixel = 0,
    })
    state.Panel = Panel
    AddCorner(Panel, 15)
    local PanelStroke = AddStroke(Panel, Color3.fromRGB(112, 121, 171), 0.15)
    New("UIGradient", PanelStroke, {
        Color = ColorSequence.new(Color3.fromRGB(151, 105, 255), Color3.fromRGB(30, 211, 235)),
    })
    New("UIGradient", Panel, {
        Rotation = 24,
        Color = ColorSequence.new(Color3.fromRGB(29, 37, 51), Color3.fromRGB(14, 19, 29)),
    })

    local Header = New("Frame", Panel, {
        Name = "Header",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 0, 53),
        BackgroundTransparency = 1,
    })
    state.Header = Header

    New("TextLabel", Header, {
        Position = UDim2.fromOffset(17, 7),
        Size = UDim2.fromOffset(275, 25),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = "NIDAL  AUTO  BOUNTY",
        TextColor3 = Color3.fromRGB(242, 245, 255),
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    New("TextLabel", Header, {
        Position = UDim2.fromOffset(18, 30),
        Size = UDim2.fromOffset(300, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "RJR ENGINE  ·  NIDAL INTERFACE",
        TextColor3 = Color3.fromRGB(132, 148, 181),
        TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    local Status = New("TextLabel", Header, {
        Position = UDim2.new(1, -253, 0, 15),
        Size = UDim2.fromOffset(130, 23),
        BackgroundColor3 = Color3.fromRGB(48, 40, 82),
        BorderSizePixel = 0,
        Font = Enum.Font.GothamBold,
        Text = "●  STARTING",
        TextColor3 = Color3.fromRGB(199, 183, 255),
        TextSize = 9,
    })
    AddCorner(Status, 8)
    state.Status = Status

    local RunButton = New("TextButton", Header, {
        Position = UDim2.new(1, -113, 0, 11),
        Size = UDim2.fromOffset(78, 30),
        BackgroundColor3 = Color3.fromRGB(39, 93, 79),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "START",
        TextColor3 = Color3.fromRGB(225, 255, 242),
        TextSize = 10,
    })
    AddCorner(RunButton, 8)
    AddStroke(RunButton, Color3.fromRGB(92, 207, 172), 0.42)
    state.RunButton = RunButton

    local HideButton = New("TextButton", Header, {
        Position = UDim2.new(1, -30, 0, 11),
        Size = UDim2.fromOffset(25, 30),
        BackgroundColor3 = Color3.fromRGB(70, 43, 58),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "×",
        TextColor3 = Color3.fromRGB(255, 207, 221),
        TextSize = 17,
    })
    AddCorner(HideButton, 8)

    local CategoryBar = New("Frame", Panel, {
        Position = UDim2.fromOffset(12, 57),
        Size = UDim2.new(1, -24, 0, 34),
        BackgroundTransparency = 1,
    })
    local CategoryNames = { "Bounty", "Attacks", "Skills", "ESP", "Server", "Settings" }
    for index, category in ipairs(CategoryNames) do
        local button = New("TextButton", CategoryBar, {
            Name = "Category_" .. category,
            Position = UDim2.fromOffset((index - 1) * 104, 2),
            Size = UDim2.fromOffset(98, 29),
            BackgroundColor3 = Color3.fromRGB(35, 42, 57),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = category,
            TextColor3 = Color3.fromRGB(170, 184, 209),
            TextSize = 9,
        })
        AddCorner(button, 8)
        AddStroke(button, Color3.fromRGB(85, 104, 139), 0.58)
        state.CategoryButtons[category] = button
    end

    local Scroll = New("ScrollingFrame", Panel, {
        Name = "OptionsScroll",
        Position = UDim2.fromOffset(12, 99),
        Size = UDim2.new(1, -24, 1, -132),
        BackgroundColor3 = Color3.fromRGB(23, 30, 42),
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Color3.fromRGB(104, 126, 163),
        CanvasSize = UDim2.new(0, 0, 0, 0),
    })
    AddCorner(Scroll, 10)
    local List = New("UIListLayout", Scroll, {
        Padding = UDim.new(0, 5),
        SortOrder = Enum.SortOrder.LayoutOrder,
    })
    New("UIPadding", Scroll, {
        PaddingTop = UDim.new(0, 8),
        PaddingBottom = UDim.new(0, 8),
        PaddingLeft = UDim.new(0, 8),
        PaddingRight = UDim.new(0, 8),
    })
    TrackConnection(List:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        Scroll.CanvasSize = UDim2.new(0, 0, 0, List.AbsoluteContentSize.Y + 18)
    end))

    local Footer = New("TextLabel", Panel, {
        Position = UDim2.new(0, 17, 1, -24),
        Size = UDim2.new(1, -34, 0, 14),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = "Original RJR automation core · Nidal menu layer",
        TextColor3 = Color3.fromRGB(112, 130, 163),
        TextSize = 8,
        TextXAlignment = Enum.TextXAlignment.Left,
    })

    local function ClearRows()
        for _, child in ipairs(Scroll:GetChildren()) do
            if child ~= List and not child:IsA("UIPadding") then
                child:Destroy()
            end
        end
        Scroll.CanvasPosition = Vector2.zero
    end

    local function AddSection(title)
        local row = New("Frame", Scroll, {
            Size = UDim2.new(1, -6, 0, 24),
            BackgroundTransparency = 1,
            LayoutOrder = #state.Rows + 1,
        })
        table.insert(state.Rows, row)
        New("TextLabel", row, {
            Position = UDim2.fromOffset(7, 2),
            Size = UDim2.new(1, -14, 1, -2),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            Text = string.upper(title),
            TextColor3 = Color3.fromRGB(123, 194, 215),
            TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        return row
    end

    local function AddRow(title, height, titleWidth)
        local row = New("Frame", Scroll, {
            Size = UDim2.new(1, -6, 0, height or 36),
            BackgroundColor3 = Color3.fromRGB(34, 42, 55),
            BackgroundTransparency = 0.06,
            BorderSizePixel = 0,
            LayoutOrder = #state.Rows + 1,
        })
        AddCorner(row, 7)
        table.insert(state.Rows, row)
        New("TextLabel", row, {
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(0, titleWidth or 365, 1, 0),
            BackgroundTransparency = 1,
            Font = Enum.Font.Gotham,
            Text = title,
            TextColor3 = Color3.fromRGB(220, 229, 244),
            TextSize = 10,
            TextXAlignment = Enum.TextXAlignment.Left,
        })
        return row
    end

    local function InvokeControl(id, value)
        local ok, err = Backend:SetControl(id, value)
        if not ok then
            warn("[Nidal Bounty UI] " .. tostring(err))
            Footer.Text = "Control error: " .. tostring(err)
        end
        return ok
    end

    local function AddToggle(title, settingKey, controlId)
        local row = AddRow(title)
        local button = New("TextButton", row, {
            Position = UDim2.new(1, -93, 0.5, -12),
            Size = UDim2.fromOffset(80, 24),
            BackgroundColor3 = Color3.fromRGB(52, 58, 72),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = "OFF",
            TextColor3 = Color3.fromRGB(181, 190, 207),
            TextSize = 9,
        })
        AddCorner(button, 7)
        local function Refresh()
            local enabled = Backend.Settings[settingKey] == true
            button.Text = enabled and "ON" or "OFF"
            button.BackgroundColor3 = enabled and Color3.fromRGB(24, 105, 90) or Color3.fromRGB(53, 58, 68)
            button.TextColor3 = enabled and Color3.fromRGB(220, 255, 242) or Color3.fromRGB(180, 190, 203)
        end
        TrackConnection(button.Activated:Connect(function()
            InvokeControl(controlId, Backend.Settings[settingKey] ~= true)
            Refresh()
        end))
        Refresh()
    end

    local function AddStepper(title, getter, controlId, minimum, maximum, step, suffix)
        local row = AddRow(title)
        local minus = New("TextButton", row, {
            Position = UDim2.new(1, -184, 0.5, -12),
            Size = UDim2.fromOffset(31, 24),
            BackgroundColor3 = Color3.fromRGB(48, 57, 72),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = "−",
            TextColor3 = Color3.fromRGB(220, 230, 246),
            TextSize = 13,
        })
        AddCorner(minus, 6)
        local valueLabel = New("TextLabel", row, {
            Position = UDim2.new(1, -148, 0, 0),
            Size = UDim2.fromOffset(77, 36),
            BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold,
            TextColor3 = Color3.fromRGB(231, 238, 250),
            TextSize = 10,
        })
        local plus = New("TextButton", row, {
            Position = UDim2.new(1, -58, 0.5, -12),
            Size = UDim2.fromOffset(31, 24),
            BackgroundColor3 = Color3.fromRGB(48, 57, 72),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = "+",
            TextColor3 = Color3.fromRGB(220, 230, 246),
            TextSize = 13,
        })
        AddCorner(plus, 6)
        local function Refresh()
            local value = tonumber(getter()) or minimum
            valueLabel.Text = tostring(value) .. (suffix or "")
        end
        local function Change(delta)
            local current = tonumber(getter()) or minimum
            local value = math.clamp(math.floor((current + delta) / step + 0.5) * step, minimum, maximum)
            InvokeControl(controlId, value)
            Refresh()
        end
        TrackConnection(minus.Activated:Connect(function() Change(-step) end))
        TrackConnection(plus.Activated:Connect(function() Change(step) end))
        Refresh()
    end

    local function AddCycle(title, getter, controlId, choices)
        local row = AddRow(title)
        local button = New("TextButton", row, {
            Position = UDim2.new(1, -205, 0.5, -12),
            Size = UDim2.fromOffset(192, 24),
            BackgroundColor3 = Color3.fromRGB(48, 58, 73),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamMedium,
            Text = "",
            TextColor3 = Color3.fromRGB(220, 232, 247),
            TextSize = 9,
        })
        AddCorner(button, 7)
        local function Refresh()
            button.Text = tostring(getter()) .. "   ▾"
        end
        TrackConnection(button.Activated:Connect(function()
            local currentIndex = table.find(choices, getter()) or 0
            local nextValue = choices[currentIndex % #choices + 1]
            InvokeControl(controlId, nextValue)
            Refresh()
        end))
        Refresh()
    end

    local function AddAction(title, buttonText, actionTitle)
        local row = AddRow(title)
        local button = New("TextButton", row, {
            Position = UDim2.new(1, -190, 0.5, -12),
            Size = UDim2.fromOffset(178, 24),
            BackgroundColor3 = Color3.fromRGB(49, 73, 94),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = buttonText,
            TextColor3 = Color3.fromRGB(221, 240, 255),
            TextSize = 9,
        })
        AddCorner(button, 7)
        TrackConnection(button.Activated:Connect(function()
            local ok, err = Backend:InvokeAction(actionTitle)
            if not ok then Footer.Text = tostring(err) end
        end))
    end

    local function AddSkillGroup(title, prefix, settingsKey, weaponTip, availableKeys)
        AddSection(title .. " skills")
        local row = AddRow("Enabled skill keys", 42, 150)
        local chipWidth = 37
        for index, skillKey in ipairs(availableKeys) do
            local chip = New("TextButton", row, {
                Position = UDim2.fromOffset(170 + (index - 1) * 43, 8),
                Size = UDim2.fromOffset(chipWidth, 26),
                BackgroundColor3 = Color3.fromRGB(47, 55, 74),
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Font = Enum.Font.GothamBold,
                Text = skillKey,
                TextColor3 = Color3.fromRGB(190, 202, 223),
                TextSize = 9,
            })
            AddCorner(chip, 6)
            local function Refresh()
                local enabled = table.find(Backend.Settings[settingsKey] or {}, skillKey) ~= nil
                chip.BackgroundColor3 = enabled and Color3.fromRGB(55, 39, 91) or Color3.fromRGB(47, 55, 74)
                chip.TextColor3 = enabled and Color3.fromRGB(235, 228, 255) or Color3.fromRGB(190, 202, 223)
            end
            TrackConnection(chip.Activated:Connect(function()
                local nextKeys = {}
                for _, key in ipairs(Backend.Settings[settingsKey] or {}) do
                    if key ~= skillKey then table.insert(nextKeys, key) end
                end
                if table.find(Backend.Settings[settingsKey] or {}, skillKey) == nil then
                    table.insert(nextKeys, skillKey)
                end
                table.sort(nextKeys)
                InvokeControl(prefix .. "Skills", nextKeys)
                Refresh()
            end))
            Refresh()
        end

        local v4Row = AddRow(title .. " · V4 only")
        local v4Button = New("TextButton", v4Row, {
            Position = UDim2.new(1, -93, 0.5, -12),
            Size = UDim2.fromOffset(80, 24),
            BackgroundColor3 = Color3.fromRGB(52, 58, 72),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = Enum.Font.GothamBold,
            Text = "OFF",
            TextColor3 = Color3.fromRGB(181, 190, 207),
            TextSize = 9,
        })
        AddCorner(v4Button, 7)
        local function RefreshV4()
            local enabled = Backend.Settings.V4Only[weaponTip] == true
            v4Button.Text = enabled and "ON" or "OFF"
            v4Button.BackgroundColor3 = enabled and Color3.fromRGB(24, 105, 90) or Color3.fromRGB(53, 58, 68)
            v4Button.TextColor3 = enabled and Color3.fromRGB(220, 255, 242) or Color3.fromRGB(180, 190, 203)
        end
        TrackConnection(v4Button.Activated:Connect(function()
            InvokeControl(prefix .. "V4Only", Backend.Settings.V4Only[weaponTip] ~= true)
            RefreshV4()
        end))
        RefreshV4()
        -- Use the original RJR slider controls for every supported hold value.
        for _, skillKey in ipairs(availableKeys) do
            local controlId = prefix .. "Hold" .. skillKey
            if Backend.Controls[controlId] then
                AddStepper(title .. " · " .. skillKey .. " hold",
                    function() return Backend.Settings.Hold[weaponTip][skillKey] end,
                    controlId, 0.1, 1, 0.1, "s")
            end
        end
    end

    local function RenderCategory(category)
        state.ActiveCategory = category
        state.Rows = {}
        ClearRows()
        for name, button in pairs(state.CategoryButtons) do
            local selected = name == category
            button.BackgroundColor3 = selected and Color3.fromRGB(55, 43, 89) or Color3.fromRGB(35, 42, 57)
            button.TextColor3 = selected and Color3.fromRGB(224, 214, 255) or Color3.fromRGB(170, 184, 209)
        end

        if category == "Bounty" then
            AddSection("Bounty hunting")
            AddToggle("Auto Bounty", "AutoBounty", "AutoBounty")
            AddStepper("Lock Time", function() return Backend.Settings.LockTime end,
                "LockTimeBounty", 60, 150, 1, "s")
            AddCycle("Hold Weapon", function() return Backend.Settings.HoldWeapon end,
                "HoldWeapon", { "Melee", "Sword", "Blox Fruit", "Gun" })
            AddCycle("Select Team", function() return Backend.Settings.SelectTeam end,
                "SelectTeam", { "Pirates", "Marines" })

        elseif category == "Attacks" then
            AddSection("Attack options")
            AddToggle("Fast Attack", "FastAttack", "FastAttack")
            AddToggle("Fruit M1", "FruitM1", "FruitM1")
            AddToggle("Dragonstorm", "Dragonstorm", "Dragonstorm")
            AddToggle("Void Fruit M1", "VoidFruitM1", "VoidFruitM1")
            AddSection("Combat assist")
            AddToggle("Auto Enable PvP", "AutoEnablePVP", "AutoEnablePVP")
            AddToggle("Auto Haki", "AutoHaki", "AutoHaki")
            AddToggle("Auto Ken / Instinct", "AutoKen", "AutoKen")
            AddToggle("Auto V3", "AutoV3", "AutoV3")
            AddToggle("Auto Soru", "AutoSoru", "AutoSoru")
            AddToggle("Gravity F Teleport", "GravityTP", "GravityTP")
            AddToggle("Auto Flee", "AutoFlee", "AutoFlee")
            AddStepper("Flee HP threshold", function() return Backend.Settings.AutoFleeHP end,
                "AutoFleeHP", 1, 100, 1, "%")

        elseif category == "Skills" then
            AddSkillGroup("Melee", "Melee", "MeleeSkills", "Melee", { "Z", "X", "C" })
            AddSkillGroup("Sword", "Sword", "SwordSkills", "Sword", { "Z", "X" })
            AddSkillGroup("Fruit", "Fruit", "FruitSkills", "Blox Fruit", { "Z", "X", "C", "V", "F" })
            AddSkillGroup("Gun", "Gun", "GunSkills", "Gun", { "Z", "X" })

        elseif category == "ESP" then
            AddSection("Player ESP")
            AddToggle("Enable ESP", "ESP", "ESP")
            AddToggle("Show Name", "ESP_ShowName", "ESP_ShowName")
            AddToggle("Show Level", "ESP_ShowLevel", "ESP_ShowLevel")
            AddToggle("Show Health", "ESP_ShowHealth", "ESP_ShowHealth")
            AddToggle("Show Distance", "ESP_ShowDistance", "ESP_ShowDistance")
            AddToggle("Show PvP Status", "ESP_ShowPVP", "ESP_ShowPVP")
            AddStepper("Font Size", function() return Backend.Settings.ESP_FontSize end,
                "ESP_FontSize", 8, 28, 1, "")

        elseif category == "Server" then
            AddSection("Server filters")
            AddCycle("Server Region", function() return Backend.Settings.ServerRegion end,
                "ServerRegion", { "Random", "Oregon", "Florida", "Texas", "California", "Hong Kong", "Germany", "Brazil", "Singapore" })
            AddCycle("Hop Player Range", function() return Backend.Settings.HopPlayerRange end,
                "HopPlayerRange", { "1-12", "3-12", "5-12", "7-12", "9-12" })
            AddCycle("Hop Bounty Range", function() return Backend.Settings.HopBountyRange end,
                "HopBountyRange", { ">3m", ">5m", ">10m", ">15m", ">25m", ">35m", ">50m" })
            AddStepper("Max Stay Per Server", function() return Backend.Settings.MaxStaySeconds end,
                "MaxStaySeconds", 60, 1800, 30, "s")
            AddAction("Change server", "MANUAL HOP", "Manual Hop")

        elseif category == "Settings" then
            AddSection("Movement and performance")
            AddToggle("Water Walk", "WaterWalk", "WaterWalk")
            AddToggle("FPS Boost", "FPSBoost", "FPSBoost")
            AddSection("Configuration")
            AddToggle("Auto Save Config", "AutoSaveConfig", "AutoSaveConfig")
            AddToggle("Auto Load Config", "AutoLoadConfig", "AutoLoadConfig")
            AddAction("Export getgenv().Config", "COPY CONFIG", "Export Config to Clipboard")
            AddAction("Load saved configuration", "LOAD", "Load Config")
            AddAction("Delete saved configuration", "DELETE", "Delete Config")
        end

        task.defer(function()
            if Scroll and Scroll.Parent then
                Scroll.CanvasPosition = Vector2.zero
            end
        end)
    end

    for category, button in pairs(state.CategoryButtons) do
        TrackConnection(button.Activated:Connect(function()
            RenderCategory(category)
        end))
    end

    TrackConnection(RunButton.Activated:Connect(function()
        Backend:SetControl("AutoBounty", Backend.Settings.AutoBounty ~= true)
    end))

    local OpenButton
    TrackConnection(HideButton.Activated:Connect(function()
        Panel.Visible = false
        OpenButton.Visible = true
    end))

    OpenButton = New("TextButton", Screen, {
        Name = "OpenNidalMenu",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 16, 0.5, 0),
        Size = UDim2.fromOffset(42, 42),
        BackgroundColor3 = Color3.fromRGB(48, 39, 80),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "N",
        TextColor3 = Color3.fromRGB(231, 221, 255),
        TextSize = 18,
        Visible = false,
    })
    AddCorner(OpenButton, 13)
    AddStroke(OpenButton, Color3.fromRGB(151, 105, 255), 0.15)
    TrackConnection(OpenButton.Activated:Connect(function()
        Panel.Visible = true
        OpenButton.Visible = false
    end))

    local UserInputService = game:GetService("UserInputService")
    TrackConnection(Header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            state.Drag.Active = true
            state.Drag.Origin = input.Position
            state.Drag.Position = Panel.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then state.Drag.Active = false end
            end)
        end
    end))
    TrackConnection(Header.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            state.Drag.Input = input
        end
    end))
    TrackConnection(UserInputService.InputChanged:Connect(function(input)
        if state.Drag.Active and input == state.Drag.Input then
            local delta = input.Position - state.Drag.Origin
            local position = state.Drag.Position
            Panel.Position = UDim2.new(position.X.Scale, position.X.Offset + delta.X,
                position.Y.Scale, position.Y.Offset + delta.Y)
        end
    end))

    RenderCategory(state.ActiveCategory)

    TrackThread(task.spawn(function()
        while Runtime.Alive and Screen.Parent do
            task.wait(0.3)
            local enabled = Backend.Settings.AutoBounty == true
            RunButton.Text = enabled and "PAUSE" or "START"
            RunButton.BackgroundColor3 = enabled and Color3.fromRGB(75, 43, 61) or Color3.fromRGB(39, 93, 79)
            Status.Text = enabled and "●  HUNTING" or "●  PAUSED"
            Status.BackgroundColor3 = enabled and Color3.fromRGB(22, 53, 66) or Color3.fromRGB(48, 40, 82)
            Status.TextColor3 = enabled and Color3.fromRGB(111, 226, 239) or Color3.fromRGB(199, 183, 255)
        end
    end))
end

function Runtime.Stop()
    if not Runtime.Alive then return end
    Runtime.Alive = false
    for _, connection in ipairs(Runtime.Connections) do
        pcall(function() connection:Disconnect() end)
    end
    for _, thread in ipairs(Runtime.Threads) do
        pcall(function() task.cancel(thread) end)
    end
    if Runtime.Screen and Runtime.Screen.Parent then
        Runtime.Screen:Destroy()
    end
    if ENV.__NidalBountyMenuRuntime == Runtime then
        ENV.__NidalBountyMenuRuntime = nil
    end
end

BuildMenu()
print("[Nidal Bounty] Nidal interface loaded with the original RJR bounty engine.")
