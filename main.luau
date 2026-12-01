local ps = game:GetService("Players")
local p = ps.LocalPlayer

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local PlayerGui = p:WaitForChild("PlayerGui")

local VoiceChatInternal = game:FindService("VoiceChatInternal")
local VoiceChatService = game:FindService("VoiceChatService")

local mutedUI = "rbxasset://textures/ui/VoiceChat/MicLight/Muted.png"
local unmutedUI = "rbxasset://textures/ui/VoiceChat/MicLight/Unmuted0.png"

local bar = game:GetService("CoreGui").TopBarApp.TopBarApp.UnibarLeftFrame.UnibarMenu["2"].Unibar["2"]

if VoiceChatInternal:IsPublishPaused() then
    return print("please unmute your mic")
end

local Objects = {
    Muted = false,
    Analyzer = nil,
    StateConn = nil,
    DisabledConns = {},
    Sucess = false
}
    
local SetupAudio = function()
    for _, child in pairs(p:GetChildren()) do
        if child.Name == "NewAnalyzer" or child.Name == "NewWire" then
            child:Destroy()
        end
    end
    
    
    local Input = p:FindFirstChildOfClass("AudioDeviceInput")
    if not Input then
        Input = Instance.new("AudioDeviceInput")
        Input.Player = p
        Input.Parent = p
    end
    
    local Analyzer = Instance.new("AudioAnalyzer")
    Analyzer.Name = "NewAnalyzer"
    Analyzer.Parent = p
    
    local Wire = Instance.new("Wire")
    Wire.Name = "NewWire"
    Wire.SourceInstance = Input
    Wire.TargetInstance = Analyzer
    Wire.Parent = p
    
    Objects.Analyzer = Analyzer
end
    
task.spawn(SetupAudio)

local function indicator( character )
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local existing = hrp:FindFirstChild("VoiceIndicator")
    if existing then existing:Destroy() end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "VoiceIndicator"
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
    icon.Image = unmutedUI
    icon.ImageColor3 = Color3.fromRGB(255, 255, 255)
    icon.ImageTransparency = 1
    icon.Parent = circle

    return circle, icon
end

local TWEEN_IN  = TweenInfo.new(0.1,  Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_OUT = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function hook(player)
    if player == Self then return end

    local function onCharacter(character)
        character:WaitForChild("HumanoidRootPart", 10)

        local circle, icon = indicator(character)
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
            local isSpeaking = level > 0.01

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

                TweenService:Create(circle, TWEEN_IN, {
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

local function start()
    for _, p in ps:GetPlayers() do
        task.spawn(hook, p)
    end
    ps.PlayerAdded:Connect(hook)
end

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
        local Converted = tostring(new)
        if Converted:find("Joined") then
            Objects.Sucess = true
        end
    end)
    
    task.wait(1)
    VoiceChatService.joinVoice(VoiceChatService)
    task.wait(3)

    if not Objects.Sucess then 
        
        if Objects.StateConn then Objects.StateConn:Disable(); Objects.StateConn = nil end
        for _, c in pairs(Objects.DisabledConns) do pcall(function() c:Enable() end) end
        Objects.DisabledConns = {}
        return
    end

    Objects.Muted = false

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "MicToggle"
    screenGui.ResetOnSpawn = false
    screenGui.IgnoreGuiInset = true
    screenGui.Parent = PlayerGui

    local mainButton = Instance.new("ImageButton")
    mainButton.BackgroundTransparency = 1
    mainButton.Size = UDim2.fromOffset(36, 36)
    mainButton.Position = UDim2.new(0, 85, 0, 5)
    mainButton.Image = unmutedUI
    mainButton.Parent = game:GetService("CoreGui").TopBarApp.TopBarApp.UnibarLeftFrame.UnibarMenu["2"].Unibar["3"]
    mainButton.ZIndex = 3

    bar.Size = UDim2.new(1.3, 0, 1, 0)

    mainButton.MouseButton1Click:Connect(function()
        Objects.Muted = not Objects.Muted
        if Objects.Muted then
            mainButton.Image = mutedUI
        else
            mainButton.Image = unmutedUI
        end

        VoiceChatInternal.PublishPause(VoiceChatInternal, Objects.Muted)
    end)

    pcall(function()
        if game:GetService("CoreGui").TopBarApp.TopBarApp.UnibarLeftFrame.StackedElements.Padding then
            game:GetService("CoreGui").TopBarApp.TopBarApp.UnibarLeftFrame.StackedElements.Padding.PaddingLeft = UDim.new(0, 50)
        end
    end)

    start()
    print("Finished...")
end

task.spawn(Bypass)
