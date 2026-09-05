local Live = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Self = Live.LocalPlayer
local PlayerGui = Self:WaitForChild("PlayerGui")

local VoiceChatInternal = game:FindService("VoiceChatInternal")
local VoiceChatService = game:FindService("VoiceChatService")

local Objects = {
    Muted = false,
    Analyzer = nil,
    StateConn = nil,
    DisabledConns = {},
    Sucess = false
}

-- ── local mic analyzer ────────────────────────────────────────────
local SetupAudio = function()
    pcall(function()
        for _, child in pairs(Self:GetChildren()) do
            if child.Name == "NewAnalyzer" or child.Name == "NewWire" then
                child:Destroy()
            end
        end

        local Input = Self:FindFirstChildOfClass("AudioDeviceInput")
        if not Input then
            Input = Instance.new("AudioDeviceInput")
            Input.Player = Self
            Input.Parent = Self
        end

        local Analyzer = Instance.new("AudioAnalyzer")
        Analyzer.Name = "NewAnalyzer"
        Analyzer.Parent = Self

        local Wire = Instance.new("Wire")
        Wire.Name = "NewWire"
        Wire.SourceInstance = Input
        Wire.TargetInstance = Analyzer
        Wire.Parent = Self

        Objects.Analyzer = Analyzer
    end)
end

task.spawn(SetupAudio)

-- ── mute ui ───────────────────────────────────────────────────────
local function buildMuteUI()
    local existing = PlayerGui:FindFirstChild("VoiceMuteUI")
    if existing then existing:Destroy() end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "VoiceMuteUI"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.IgnoreGuiInset = true
    screenGui.Parent = PlayerGui

    local pill = Instance.new("Frame")
    pill.Size = UDim2.new(0, 120, 0, 44)
    pill.Position = UDim2.new(0.5, -60, 1, -90)
    pill.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    pill.BackgroundTransparency = 0.35
    pill.BorderSizePixel = 0
    pill.Active = true
    pill.Parent = screenGui

    local pillCorner = Instance.new("UICorner")
    pillCorner.CornerRadius = UDim.new(1, 0)
    pillCorner.Parent = pill

    local micIcon = Instance.new("ImageLabel")
    micIcon.Size = UDim2.new(0, 24, 0, 24)
    micIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    micIcon.Position = UDim2.new(0.33, 0, 0.5, 0)
    micIcon.BackgroundTransparency = 1
    micIcon.Image = "rbxassetid://6031068420"
    micIcon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    micIcon.Parent = pill

    local slash = Instance.new("Frame")
    slash.Size = UDim2.new(0, 2, 0, 30)
    slash.AnchorPoint = Vector2.new(0.5, 0.5)
    slash.Position = UDim2.new(0.33, 0, 0.5, 0)
    slash.Rotation = -45
    slash.BackgroundColor3 = Color3.fromRGB(255, 65, 65)
    slash.BorderSizePixel = 0
    slash.Visible = false
    slash.ZIndex = 3
    slash.Parent = pill

    local slashCorner = Instance.new("UICorner")
    slashCorner.CornerRadius = UDim.new(1, 0)
    slashCorner.Parent = slash

    local divider = Instance.new("Frame")
    divider.Size = UDim2.new(0, 1, 0.55, 0)
    divider.AnchorPoint = Vector2.new(0.5, 0.5)
    divider.Position = UDim2.new(0.6, 0, 0.5, 0)
    divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    divider.BackgroundTransparency = 0.7
    divider.BorderSizePixel = 0
    divider.Parent = pill

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0, 44, 1, 0)
    label.Position = UDim2.new(1, -48, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = "Live"
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextSize = 13
    label.Font = Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.Parent = pill

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.ZIndex = 5
    btn.Parent = pill

    -- ── mute logic ────────────────────────────────────────────────
    local TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Quad)

    local function setMute(muted)
        Objects.Muted = muted
        VoiceChatInternal.PublishPause(VoiceChatInternal, muted)

        slash.Visible = muted
        label.Text = muted and "Muted" or "Live"

        TweenService:Create(pill, TWEEN_INFO, {
            BackgroundColor3 = muted
                and Color3.fromRGB(30, 30, 30)
                or  Color3.fromRGB(0, 0, 0)
        }):Play()

        TweenService:Create(micIcon, TWEEN_INFO, {
            ImageColor3 = muted
                and Color3.fromRGB(160, 160, 160)
                or  Color3.fromRGB(255, 255, 255)
        }):Play()
    end

    -- ── drag with click guard (distance threshold) ────────────────
    local dragStart = nil
    local startPos  = nil
    local wasDrag   = false
    local DRAG_THRESHOLD = 6

    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            dragStart = input.Position
            startPos  = pill.Position
            wasDrag   = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragStart and (
            input.UserInputType == Enum.UserInputType.MouseMovement or
            input.UserInputType == Enum.UserInputType.Touch
        ) then
            local delta = input.Position - dragStart
            if not wasDrag and delta.Magnitude > DRAG_THRESHOLD then
                wasDrag = true
            end
            if wasDrag then
                pill.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + delta.X,
                    startPos.Y.Scale,
                    startPos.Y.Offset + delta.Y
                )
            end
        end
    end)

    btn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
            if not wasDrag then
                setMute(not Objects.Muted)
            end
            dragStart = nil
            wasDrag   = false
        end
    end)

    -- M key stays in sync
    UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if input.KeyCode == Enum.KeyCode.M then
            setMute(not Objects.Muted)
        end
    end)
end

-- ── other players mic indicators ──────────────────────────────────
local SPEAKING_THRESHOLD = 0.01
local TAG = "VoiceIndicator"

local TWEEN_IN  = TweenInfo.new(0.1,  Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_OUT = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function makeIndicator(character)
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local existing = hrp:FindFirstChild(TAG)
    if existing then existing:Destroy() end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = TAG
    billboard.Size = UDim2.new(0, 44, 0, 44)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = false
    billboard.ResetOnSpawn = false
    billboard.LightInfluence = 0
    billboard.Parent = hrp

    local circle = Instance.new("Frame")
    circle.Size = UDim2.new(1, 0, 1, 0)
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Position = UDim2.new(0.5, 0, 0.5, 0)
    circle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    circle.BackgroundTransparency = 1
    circle.BorderSizePixel = 0
    circle.Parent = billboard

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = circle

    local icon = Instance.new("ImageLabel")
    icon.Size = UDim2.new(0.6, 0, 0.6, 0)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.new(0.5, 0, 0.5, 0)
    icon.BackgroundTransparency = 1
    icon.Image = "rbxassetid://6031068420"
    icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    icon.ImageTransparency = 1
    icon.Parent = circle

    return circle, icon
end

local function hookPlayer(player)
    if player == Self then return end

    local function onCharacter(character)
        character:WaitForChild("HumanoidRootPart", 10)

        local circle, icon = makeIndicator(character)
        if not circle then return end

        local analyzer, wire, conn = nil, nil, nil
        local speaking = false

        local function setupAnalyzer()
            local input = player:FindFirstChildOfClass("AudioDeviceInput")
            if not input then return end
            if analyzer then analyzer:Destroy() end
            if wire then wire:Destroy() end

            analyzer = Instance.new("AudioAnalyzer")
            analyzer.Parent = player

            wire = Instance.new("Wire")
            wire.SourceInstance = input
            wire.TargetInstance = analyzer
            wire.Parent = player
        end

        setupAnalyzer()

        player.ChildAdded:Connect(function(child)
            if child:IsA("AudioDeviceInput") then
                task.wait(0.1)
                setupAnalyzer()
            end
        end)

        conn = RunService.Heartbeat:Connect(function()
            if not character.Parent then
                conn:Disconnect()
                if analyzer then analyzer:Destroy() end
                if wire then wire:Destroy() end
                return
            end

            if not analyzer then return end
            local level = analyzer.PeakLevel
            local isSpeaking = level > SPEAKING_THRESHOLD

            if isSpeaking and not speaking then
                speaking = true
                TweenService:Create(circle, TWEEN_IN, {
                    BackgroundTransparency = 0.35
                }):Play()
                TweenService:Create(icon, TWEEN_IN, {
                    ImageTransparency = 0
                }):Play()

            elseif not isSpeaking and speaking then
                speaking = false
                TweenService:Create(circle, TWEEN_OUT, {
                    BackgroundTransparency = 1
                }):Play()
                TweenService:Create(icon, TWEEN_OUT, {
                    ImageTransparency = 1
                }):Play()
            end
        end)
    end

    if player.Character then
        task.spawn(onCharacter, player.Character)
    end
    player.CharacterAdded:Connect(onCharacter)
end

local function startIndicators()
    for _, p in Live:GetPlayers() do
        task.spawn(hookPlayer, p)
    end
    Live.PlayerAdded:Connect(hookPlayer)
end

-- ── bypass ────────────────────────────────────────────────────────
local Bypass = function()
    VoiceChatInternal.PublishPause(VoiceChatInternal, false)
    task.wait(4)

    VoiceChatService.leaveVoice(VoiceChatService)
    task.wait(2)

    Objects.DisabledConns = getconnections(VoiceChatInternal.StateChanged)
    for _, conn in pairs(Objects.DisabledConns) do
        conn:Disable()
    end

    Objects.StateConn = VoiceChatInternal.StateChanged:Connect(function(old, new)
        if tostring(new):find("Joined") then
            Objects.Sucess = true
        end
    end)

    task.wait(1)
    VoiceChatService.joinVoice(VoiceChatService)
    task.wait(3)

    if not Objects.Sucess then
        if Objects.StateConn then Objects.StateConn:Disable() Objects.StateConn = nil end
        for _, c in pairs(Objects.DisabledConns) do pcall(function() c:Enable() end) end
        Objects.DisabledConns = {}
        return
    end

    Objects.Muted = false
    print("Finished")

    buildMuteUI()
    startIndicators()
end

task.spawn(Bypass)

print("Starting....")
