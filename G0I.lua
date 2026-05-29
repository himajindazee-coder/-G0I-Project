local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- 既存GUIの徹底破棄
for _, v in ipairs(CoreGui:GetChildren()) do
    if v.Name == "G0I_FINAL_ABYSS" or v.Name == "G0I_Toggle_Abyss" or v.Name == "G0I_Sensor_Gui" or v.Name == "G0I_Notification" or v.Name == "G0I_Anchor_Gui" or v.Name == "G0I_Exploit_Gui" then 
        v:Destroy() 
    end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "G0I_FINAL_ABYSS"
ScreenGui.Parent = CoreGui
ScreenGui.IgnoreGuiInset = true
ScreenGui.ResetOnSpawn = false

-- 【座標ロック用変数】
local MainAnchorPos = UDim2.new(0.5, -175, 0.5, -110)
local SensorAnchorPos = UDim2.new(0.5, -110, 0.8, 0)
local AnchorPanelPos = UDim2.new(0.5, 120, 0.5, -50)
local MainDragging = false
local SensorDragging = false
local AnchorDragging = false

-- 【空間跳躍：精密化・2段階指定用変数】
local PointA, PointB = nil, nil
local SelectingA, SelectingB = false, false

-- 【ピン（マーカー）の生成】
local function CreatePin(color)
    local p = Instance.new("Part", workspace)
    p.Name = "G0I_Pin"; p.Size = Vector3.new(1, 1, 1); p.Anchored = true; p.CanCollide = false; p.Color = color; p.Material = Enum.Material.Neon; p.Shape = Enum.PartType.Ball; p.Transparency = 1
    local b = Instance.new("SelectionBox", p); b.Adornee = p; b.Color3 = color; b.LineThickness = 0.05; b.Transparency = 1
    return p, b
end
local PinA, BoxA = CreatePin(Color3.fromRGB(255, 0, 0))
local PinB, BoxB = CreatePin(Color3.fromRGB(0, 255, 255))
local VisualLine = Instance.new("Part", workspace); VisualLine.Anchored = true; VisualLine.CanCollide = false; VisualLine.Color = Color3.fromRGB(255, 0, 0); VisualLine.Material = Enum.Material.Neon; VisualLine.Transparency = 1; VisualLine.Size = Vector3.new(0.2, 0.2, 1)

-- 【対人探知パネルの先行生成】
local SensorGui = Instance.new("Frame", ScreenGui); SensorGui.Name = "G0I_Sensor_Gui"; SensorGui.Size = UDim2.new(0, 220, 0, 45); SensorGui.Position = SensorAnchorPos; SensorGui.BackgroundColor3 = Color3.fromRGB(5, 0, 0); SensorGui.Visible = false; Instance.new("UICorner", SensorGui).CornerRadius = UDim.new(0, 5)
local SStroke = Instance.new("UIStroke", SensorGui); SStroke.Color = Color3.fromRGB(255, 0, 0); SStroke.Thickness = 2
local SLabel = Instance.new("TextLabel", SensorGui); SLabel.Size = UDim2.new(1, 0, 1, 0); SLabel.BackgroundTransparency = 1; SLabel.TextColor3 = Color3.fromRGB(255, 255, 255); SLabel.Font = Enum.Font.Code; SLabel.TextSize = 12; SLabel.Text = "対人探知：待機中"; SLabel.TextWrapped = true

-- 【空間跳躍アンカーパネルの先行生成】
local AnchorGui = Instance.new("Frame", ScreenGui); AnchorGui.Name = "G0I_Anchor_Gui"; AnchorGui.Size = UDim2.new(0, 150, 0, 160); AnchorGui.Position = AnchorPanelPos; AnchorGui.BackgroundColor3 = Color3.fromRGB(10, 0, 0); AnchorGui.Visible = false; Instance.new("UICorner", AnchorGui).CornerRadius = UDim.new(0, 5); AnchorGui.ClipsDescendants = true
local AStroke = Instance.new("UIStroke", AnchorGui); AStroke.Color = Color3.fromRGB(255, 0, 0); AStroke.Thickness = 2
local AHeader = Instance.new("TextLabel", AnchorGui); AHeader.Size = UDim2.new(1, 0, 0, 25); AHeader.BackgroundTransparency = 1; AHeader.Text = " 空間跳躍：制御"; AHeader.TextColor3 = Color3.fromRGB(255, 0, 0); AHeader.Font = Enum.Font.GothamBold; AHeader.TextSize = 11; AHeader.TextXAlignment = Enum.TextXAlignment.Left

-- 【追加：アンカーパネル格納用トグルボタン】
local AnchorToggleBtn = Instance.new("TextButton", AnchorGui)
AnchorToggleBtn.Size = UDim2.new(0, 25, 0, 25)
AnchorToggleBtn.Position = UDim2.new(1, -25, 0, 0)
AnchorToggleBtn.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
AnchorToggleBtn.TextColor3 = Color3.fromRGB(255, 0, 0)
AnchorToggleBtn.Text = "-"
AnchorToggleBtn.TextSize = 18
AnchorToggleBtn.Font = Enum.Font.SourceSansBold
AnchorToggleBtn.ZIndex = 12

local isAnchorCollapsed = false
AnchorToggleBtn.MouseButton1Click:Connect(function()
    isAnchorCollapsed = not isAnchorCollapsed
    if isAnchorCollapsed then
        AnchorGui:TweenSize(UDim2.new(0, 150, 0, 25), "Out", "Quad", 0.3, true)
        AnchorToggleBtn.Text = "+"
    else
        AnchorGui:TweenSize(UDim2.new(0, 150, 0, 160), "Out", "Quad", 0.3, true)
        AnchorToggleBtn.Text = "-"
    end
end)

-- 【スライド通知システム：音響拡張版】
local function SendNotify(message)
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://452267918"
    s.Volume = 0.5
    s.Parent = game:GetService("SoundService")
    s:Play()
    s.Ended:Connect(function() s:Destroy() end)

    local nFrame = Instance.new("Frame", ScreenGui)
    nFrame.Name = "G0I_Notification"; nFrame.Size = UDim2.new(0, 350, 0, 50); nFrame.Position = UDim2.new(1, 10, 0.85, 0); nFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0); nFrame.BorderSizePixel = 0
    local nStroke = Instance.new("UIStroke", nFrame); nStroke.Color = Color3.fromRGB(255, 0, 0); nStroke.Thickness = 2
    local nText = Instance.new("TextLabel", nFrame); nText.Size = UDim2.new(1, -20, 1, 0); nText.Position = UDim2.new(0, 10, 0, 0); nText.BackgroundTransparency = 1; nText.Text = "Last_will GUIからの通知：" .. message; nText.TextColor3 = Color3.fromRGB(255, 0, 0); nText.Font = Enum.Font.SpecialElite; nText.TextSize = 13; nText.TextXAlignment = Enum.TextXAlignment.Left; nText.TextWrapped = true
    TweenService:Create(nFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {Position = UDim2.new(1, -360, 0.85, 0)}):Play()
    task.delay(5.5, function()
        TweenService:Create(nFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {Position = UDim2.new(1, 10, 0.85, 0), BackgroundTransparency = 1}):Play()
        task.wait(0.5); if nFrame.Parent then nFrame:Destroy() end
    end)
end

-- 【漂流修正版ドラッグエンジン】
local function EnablePerfectDrag(obj, callback)
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    obj.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; 
            if obj.Name == "Main" then MainDragging = true 
            elseif obj.Name == "G0I_Sensor_Gui" then SensorDragging = true 
            elseif obj.Name == "G0I_Anchor_Gui" then AnchorDragging = true end
            local moved = false; dragStart = input.Position; startPos = obj.Position
            
            local connection; connection = UserInputService.InputEnded:Connect(function(endInput)
                if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    dragging = false; 
                    if obj.Name == "Main" then MainDragging = false 
                    elseif obj.Name == "G0I_Sensor_Gui" then SensorDragging = false 
                    elseif obj.Name == "G0I_Anchor_Gui" then AnchorDragging = false end
                    connection:Disconnect()
                    if obj.Name == "Main" then MainAnchorPos = obj.Position 
                    elseif obj.Name == "G0I_Sensor_Gui" then SensorAnchorPos = obj.Position 
                    elseif obj.Name == "G0I_Anchor_Gui" then AnchorPanelPos = obj.Position end
                    if not moved and callback then callback() end 
                end
            end)
            input.Changed:Connect(function() if dragging then if (input.Position - dragStart).Magnitude > 5 then moved = true end end end)
        end
    end)
    obj.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
    RunService.RenderStepped:Connect(function() if dragging and dragInput then local delta = dragInput.Position - dragStart; obj.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y) end end)
end

EnablePerfectDrag(SensorGui)
EnablePerfectDrag(AnchorGui)

-- メインパネル構築
local Main = Instance.new("Frame", ScreenGui); Main.Name = "Main"; Main.BackgroundColor3 = Color3.fromRGB(0, 0, 0); Main.BorderSizePixel = 0; Main.Position = MainAnchorPos; Main.Size = UDim2.new(0, 350, 0, 310); Main.Visible = false; Main.ClipsDescendants = true
local MStroke = Instance.new("UIStroke", Main); MStroke.Color = Color3.fromRGB(255, 0, 0); MStroke.Thickness = 2.5
EnablePerfectDrag(Main)
local Header = Instance.new("TextLabel", Main); Header.Name = "Header"; Header.Text = "Last_will GUI"; Header.Size = UDim2.new(1, 0, 0, 40); Header.TextColor3 = Color3.fromRGB(255, 0, 0); Header.BackgroundTransparency = 1; Header.Font = Enum.Font.SpecialElite; Header.TextSize = 24; Header.ZIndex = 10

-- エフェクトロジック
task.spawn(function()
    local lastGhost = tick()
    while Main do
        if Main.Visible then
            local now = tick()
            if not MainDragging then Main.Position = MainAnchorPos + UDim2.new(0, math.random(-2, 2), 0, math.random(-2, 2)) end
            MStroke.Thickness = 2 + math.sin(now * 12) * 1.5
            if math.random() > 0.6 then
                local GL = Instance.new("Frame", Main); GL.BackgroundColor3 = Color3.fromRGB(255, 0, 0); GL.BackgroundTransparency = 0.4; GL.Size = UDim2.new(1, 0, 0, math.random(1, 4)); GL.Position = UDim2.new(0, 0, math.random(), 0); GL.ZIndex = 4
                task.delay(0.08, function() if GL then GL:Destroy() end end)
            end
            if now - lastGhost > 0.04 then
                lastGhost = now
                local Ghost = Instance.new("Frame", ScreenGui); Ghost.BackgroundColor3 = Main.BackgroundColor3; Ghost.BorderSizePixel = 0; Ghost.Position = Main.Position; Ghost.Size = Main.Size; Ghost.BackgroundTransparency = 0.9; Ghost.ZIndex = 1
                Instance.new("UIStroke", Ghost).Color = Color3.fromRGB(255, 0, 0)
                TweenService:Create(Ghost, TweenInfo.new(0.4), {BackgroundTransparency = 1, Size = Main.Size + UDim2.new(0, 15, 0, 15)}):Play()
                task.delay(0.4, function() Ghost:Destroy() end)
            end
        end
        RunService.RenderStepped:Wait()
    end
end)

-- トグル
local Toggle_Void = Instance.new("TextButton", ScreenGui); Toggle_Void.Name = "G0I_Toggle_Abyss"; Toggle_Void.Size = UDim2.new(0, 65, 0, 65); Toggle_Void.Position = UDim2.new(0.88, 0, 0.15, 0); Toggle_Void.BackgroundTransparency = 1; Toggle_Void.Text = ""; Toggle_Void.Active = true; Toggle_Void.ZIndex = 100
local Heart = Instance.new("Frame", Toggle_Void); Heart.Size = UDim2.new(1, 0, 1, 0); Heart.Position = UDim2.new(0, 0, 0, 0); Heart.BackgroundColor3 = Color3.fromRGB(5, 0, 0); Heart.BackgroundTransparency = 0.01; Instance.new("UICorner", Heart).CornerRadius = UDim.new(1, 0)
local HeartStroke = Instance.new("UIStroke", Heart); HeartStroke.Color = Color3.fromRGB(255, 0, 0); HeartStroke.Thickness = 3
local G0ILabel = Instance.new("TextLabel", Heart); G0ILabel.Size = UDim2.new(1, 0, 1, 0); G0ILabel.BackgroundTransparency = 1; G0ILabel.Text = "G0I"; G0ILabel.TextColor3 = Color3.fromRGB(255, 0, 0); G0ILabel.Font = Enum.Font.Code; G0ILabel.TextSize = 18
EnablePerfectDrag(Toggle_Void, function() Main.Visible = not Main.Visible end)
task.spawn(function() while Heart do local beat = math.abs(math.sin(tick() * 4)); local scale = 0.9 + (beat * 0.1); Heart.Size = UDim2.new(scale, 0, scale, 0); Heart.Position = UDim2.new((1-scale)/2, 0, (1-scale)/2, 0); HeartStroke.Thickness = 2 + (beat * 3); task.wait() end end)

-- UI内部
local Welcome = Instance.new("TextLabel", Main); Welcome.Text = "────── Last_will、ようこそ。──────"; Welcome.Position = UDim2.new(0, 0, 0, 35); Welcome.Size = UDim2.new(1, 0, 0, 25); Welcome.TextColor3 = Color3.fromRGB(255, 255, 255); Welcome.BackgroundTransparency = 1; Welcome.Font = Enum.Font.GothamBold; Welcome.TextSize = 12; Welcome.ZIndex = 5
local Sidebar = Instance.new("Frame", Main); Sidebar.Position = UDim2.new(0, 10, 0, 65); Sidebar.Size = UDim2.new(0, 95, 0, 230); Sidebar.BackgroundTransparency = 1
local Viewport = Instance.new("Frame", Main); Viewport.Position = UDim2.new(0, 110, 0, 65); Viewport.Size = UDim2.new(0, 230, 0, 230); Viewport.BackgroundTransparency = 1; Viewport.ClipsDescendants = true
local Tabs = {}
local function CreateTab(name) local f = Instance.new("ScrollingFrame", Viewport); f.Size = UDim2.new(1, 0, 1, 0); f.BackgroundTransparency = 1; f.Visible = false; f.ScrollBarThickness = 2; f.CanvasSize = UDim2.new(0,0,5.8,0); f.ZIndex = 5; Tabs[name] = f; return f end
local TabInfo = CreateTab("説明"); local TabTarget = CreateTab("標的指定"); local TabPhys = CreateTab("物理的能力"); TabInfo.Visible = true

local function AddNav(name, target, y)
    local b = Instance.new("TextButton", Sidebar); b.Size = UDim2.new(1, 0, 0, 35); b.Position = UDim2.new(0, 0, 0, y); b.Text = name; b.BackgroundColor3 = Color3.fromRGB(15, 15, 15); b.TextColor3 = (name == "スクリプト説明") and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(150, 150, 150); b.Font = Enum.Font.GothamBold; b.TextSize = 11; b.ZIndex = 6
    b.MouseButton1Click:Connect(function() for _, t in pairs(Tabs) do t.Visible = false end; for _, v in pairs(Sidebar:GetChildren()) do if v:IsA("TextButton") then v.TextColor3 = Color3.fromRGB(150, 150, 150) end end; target.Visible = true; b.TextColor3 = Color3.fromRGB(255, 0, 0) end)
end
AddNav("スクリプト説明", TabInfo, 0); AddNav("標的指定", TabTarget, 40); AddNav("物理的能力", TabPhys, 80)

-- 【制作プロフィール】
local CreatorFrame = Instance.new("Frame", TabInfo); CreatorFrame.Size = UDim2.new(1, -10, 0, 100); CreatorFrame.Position = UDim2.new(0, 5, 0, 5); CreatorFrame.BackgroundTransparency = 1; CreatorFrame.ZIndex = 6
local CreatorIcon = Instance.new("ImageLabel", CreatorFrame); CreatorIcon.Size = UDim2.new(0, 80, 0, 80); CreatorIcon.Position = UDim2.new(0.5, -40, 0, 0); CreatorIcon.BackgroundColor3 = Color3.fromRGB(0, 0, 0); CreatorIcon.Image = "rbxassetid://5141930751"; CreatorIcon.ZIndex = 7; local CI_Corner = Instance.new("UICorner", CreatorIcon); CI_Corner.CornerRadius = UDim.new(0, 8); local CI_Stroke = Instance.new("UIStroke", CreatorIcon); CI_Stroke.Color = Color3.fromRGB(255, 0, 0); CI_Stroke.Thickness = 2
local CreatorText = Instance.new("TextLabel", CreatorFrame); CreatorText.Size = UDim2.new(1, 0, 0, 20); CreatorText.Position = UDim2.new(0, 0, 0, 85); CreatorText.BackgroundTransparency = 1; CreatorText.TextColor3 = Color3.fromRGB(255, 255, 255); CreatorText.Font = Enum.Font.GothamBold; CreatorText.TextSize = 11; CreatorText.TextXAlignment = Enum.TextXAlignment.Center; CreatorText.ZIndex = 7; CreatorText.TextWrapped = true

task.spawn(function()
    CreatorIcon.Image = Players:GetUserThumbnailAsync(5141930751, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
    CreatorText.Text = "開発者：LAST_WILL (@tjgapjmjtmg)"
end)

local InfoTitle = Instance.new("TextLabel", TabInfo); InfoTitle.Size = UDim2.new(1, -10, 0, 25); InfoTitle.Position = UDim2.new(0, 5, 0, 115); InfoTitle.BackgroundTransparency = 1; InfoTitle.TextColor3 = Color3.fromRGB(128, 0, 0); InfoTitle.TextSize = 13; InfoTitle.Font = Enum.Font.GothamBold; InfoTitle.TextXAlignment = Enum.TextXAlignment.Left; InfoTitle.Text = "【Last_will_EXECUTOR 1.0 運用手引き】"; InfoTitle.ZIndex = 6
local InfoBody = Instance.new("TextLabel", TabInfo); InfoBody.Size = UDim2.new(1, -10, 0, 350); InfoBody.Position = UDim2.new(0, 5, 0, 140); InfoBody.BackgroundTransparency = 1; InfoBody.TextColor3 = Color3.fromRGB(200, 200, 200); InfoBody.TextSize = 12; InfoBody.Font = Enum.Font.GothamMedium; InfoBody.TextXAlignment = Enum.TextXAlignment.Left; InfoBody.TextYAlignment = Enum.TextYAlignment.Top; InfoBody.TextWrapped = true; InfoBody.ZIndex = 6
InfoBody.Text = "\n■標的指定\n対象の名前を入力してロックオン。離脱時は通知が作動。\n\n■物理的能力\n無限跳躍、物体透過、透視、視点貫通、照射、X-ray、空間跳躍等を制御可能。\n\n■対人探知\n接近者をリアルタイムで監視。\n\n◆あなただけのスクリプトを楽ししてください！"

-- 標的指定ロジック
local Input = Instance.new("TextBox", TabTarget); Input.Size = UDim2.new(0.65, 0, 0, 30); Input.Position = UDim2.new(0,0,0,5); Input.BackgroundColor3 = Color3.fromRGB(20, 0, 0); Input.TextColor3 = Color3.fromRGB(255, 255, 255); Input.PlaceholderText = "対象の名前..."; Input.Font = Enum.Font.GothamBold; Input.ZIndex = 6
local pFrame = Instance.new("Frame", TabTarget); pFrame.Size = UDim2.new(0, 52, 0, 52); pFrame.Position = UDim2.new(0.68, 5, 0, -2); pFrame.BackgroundColor3 = Color3.fromRGB(15, 0, 0); pFrame.BorderSizePixel = 0; pFrame.ZIndex = 6
local pStroke = Instance.new("UIStroke", pFrame); pStroke.Color = Color3.fromRGB(255, 0, 0); pStroke.Thickness = 1.5
local pIcon = Instance.new("ImageLabel", pFrame); pIcon.Size = UDim2.new(1, 0, 1, 0); pIcon.BackgroundTransparency = 1; pIcon.Image = ""; pIcon.ZIndex = 7; Instance.new("UICorner", pIcon).CornerRadius = UDim.new(0, 4)
local LockStatus = Instance.new("TextLabel", TabTarget); LockStatus.Size = UDim2.new(0.65, 0, 0, 20); LockStatus.Position = UDim2.new(0,0,0,35); LockStatus.BackgroundTransparency = 1; LockStatus.Text = "ロックオン：未発動"; LockStatus.TextColor3 = Color3.fromRGB(150, 150, 150); LockStatus.Font = Enum.Font.GothamBold; LockStatus.TextSize = 10; LockStatus.ZIndex = 6
local HealthBG = Instance.new("Frame", TabTarget); HealthBG.Size = UDim2.new(0, 52, 0, 6); HealthBG.Position = UDim2.new(0.68, 5, 0, 54); HealthBG.BackgroundColor3 = Color3.fromRGB(50, 0, 0); HealthBG.BorderSizePixel = 0; HealthBG.ZIndex = 6
local HealthBar = Instance.new("Frame", HealthBG); HealthBar.Size = UDim2.new(0, 0, 1, 0); HealthBar.BackgroundColor3 = Color3.fromRGB(255, 0, 0); HealthBar.BorderSizePixel = 0; HealthBar.ZIndex = 7
local HealthText = Instance.new("TextLabel", TabTarget); HealthText.Size = UDim2.new(0, 52, 0, 15); HealthText.Position = UDim2.new(0.68, 5, 0, 62); HealthText.BackgroundTransparency = 1; HealthText.TextColor3 = Color3.fromRGB(255, 255, 255); HealthText.Font = Enum.Font.Code; HealthText.TextSize = 10; HealthText.Text = "HP: --"; HealthText.ZIndex = 6

local CurrentTarget = nil
local TargetHighlightActive = false
local TargetCharConnection = nil

-- 【改善：標的限定ハイライト管理関数群】
local function RemoveTargetHighlight()
    if TargetCharConnection then
        TargetCharConnection:Disconnect()
        TargetCharConnection = nil
    end
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character and p.Character:FindFirstChild("G0I_TargetESP") then
            p.Character.G0I_TargetESP:Destroy()
        end
    end
end

local function ApplyTargetHighlight(character)
    if not character then return end
    -- 重複を徹底排除
    local existing = character:FindFirstChild("G0I_TargetESP")
    if existing then existing:Destroy() end

    if TargetHighlightActive and CurrentTarget then
        local th = Instance.new("Highlight")
        th.Name = "G0I_TargetESP"
        th.FillColor = Color3.fromRGB(255, 0, 0)
        th.FillTransparency = 0.3
        th.OutlineColor = Color3.fromRGB(255, 255, 255)
        th.OutlineTransparency = 0
        th.Adornee = character
        th.Parent = character
    end
end

local function UpdateProfileIcon(player) 
    if player then 
        task.spawn(function() 
            local content = Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
            pIcon.Image = content 
        end) 
    else 
        pIcon.Image = "" 
    end 
end

local function IsTargetLoaded(t) return t and t.Character and t.Character:FindFirstChild("HumanoidRootPart") and t.Character:FindFirstChild("Humanoid") end

RunService.Heartbeat:Connect(function() 
    if CurrentTarget then 
        if IsTargetLoaded(CurrentTarget) then 
            local hum = CurrentTarget.Character.Humanoid
            LockStatus.Text = "ロックオン：捕捉完了 ["..CurrentTarget.DisplayName.."]"
            LockStatus.TextColor3 = Color3.fromRGB(255, 0, 0)
            local hp = math.max(0, math.floor(hum.Health))
            HealthText.Text = "HP: "..hp
            local percent = math.clamp(hp / hum.MaxHealth, 0, 1)
            HealthBar.Size = UDim2.new(percent, 0, 1, 0)
            HealthBar.BackgroundColor3 = Color3.fromHSV(percent * 0.35, 1, 1) 
        else 
            LockStatus.Text = "ロックオン：未実体化（射程外） ["..CurrentTarget.DisplayName.."]"
            LockStatus.TextColor3 = Color3.fromRGB(255, 165, 0)
            HealthText.Text = "HP: --"
            HealthBar.Size = UDim2.new(0, 0, 1, 0) 
        end 
    else 
        HealthText.Text = "HP: --"
        HealthBar.Size = UDim2.new(0, 0, 1, 0) 
    end 
end)

Players.PlayerRemoving:Connect(function(player) 
    if CurrentTarget and player == CurrentTarget then 
        SendNotify("対象が退出しました。")
        RemoveTargetHighlight()
        CurrentTarget = nil
        UpdateProfileIcon(nil)
        Camera.CameraSubject = LocalPlayer.Character.Humanoid 
    end 
end)

Input:GetPropertyChangedSignal("Text"):Connect(function() 
    local n = Input.Text:lower()
    RemoveTargetHighlight()
    CurrentTarget = nil 
    
    if n ~= "" then 
        for _, p in ipairs(Players:GetPlayers()) do 
            if p ~= LocalPlayer and (p.Name:lower():find(n) or p.DisplayName:lower():find(n)) then 
                CurrentTarget = p
                break 
            end 
        end 
    end 
    
    UpdateProfileIcon(CurrentTarget)
    
    if CurrentTarget then
        if CurrentTarget.Character then
            ApplyTargetHighlight(CurrentTarget.Character)
        end
        TargetCharConnection = CurrentTarget.CharacterAdded:Connect(function(char)
            task.wait(0.5) -- キャラクターモデル完全ロードのための僅かなディレイ
            ApplyTargetHighlight(char)
        end)
    else 
        LockStatus.Text = "ロックオン：未発動"
        LockStatus.TextColor3 = Color3.fromRGB(150, 150, 150) 
    end 
end)

local function CreateBtn(p, t, y, c) local b = Instance.new("TextButton", p); b.Text = t; b.Position = UDim2.new(0, 0, 0, y); b.Size = UDim2.new(0.9, 0, 0, 30); b.BackgroundColor3 = Color3.fromRGB(30, 0, 0); b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.ZIndex = 6; b.MouseButton1Click:Connect(c); return b end
local W_Loop; CreateBtn(TabTarget, "視点監視：切り替え", 85, function() if W_Loop then W_Loop:Disconnect(); W_Loop = nil; Camera.CameraSubject = LocalPlayer.Character.Humanoid else if IsTargetLoaded(CurrentTarget) then W_Loop = RunService.RenderStepped:Connect(function() if IsTargetLoaded(CurrentTarget) then Camera.CameraSubject = CurrentTarget.Character.Humanoid end end) else SendNotify("対象が未実体化のため捕捉不能。") end end end)
CreateBtn(TabTarget, "転送", 120, function() if IsTargetLoaded(CurrentTarget) then LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.HumanoidRootPart.CFrame else SendNotify("対象が未実体化のため捕捉不能。") end end)
CreateBtn(TabTarget, "背後転送", 155, function() if IsTargetLoaded(CurrentTarget) then LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3) else SendNotify("対象が未実体化のため捕捉不能。") end end)
local FollowC; CreateBtn(TabTarget, "背後密着：切替", 190, function() if FollowC then FollowC:Disconnect(); FollowC = nil else if IsTargetLoaded(CurrentTarget) then FollowC = RunService.Heartbeat:Connect(function() if IsTargetLoaded(CurrentTarget) then LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 1) end end) else SendNotify("対象が未実体化のため捕捉不能") end end end)
local FollowD; CreateBtn(TabTarget, "背後追跡：切替", 225, function() if FollowD then FollowD:Disconnect(); FollowD = nil else if IsTargetLoaded(CurrentTarget) then FollowD = RunService.Heartbeat:Connect(function() if IsTargetLoaded(CurrentTarget) then LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 10) end end) else SendNotify("対象が未実体化のため捕捉不能") end end end)
local SitC; CreateBtn(TabTarget, "頭上に座る：切替", 260, function() local hum = LocalPlayer.Character:FindFirstChildOfClass("Humanoid") if SitC then SitC:Disconnect(); SitC = nil; hum.Sit = false else if IsTargetLoaded(CurrentTarget) then SitC = RunService.Heartbeat:Connect(function() if IsTargetLoaded(CurrentTarget) then hum.Sit = true; LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.Head.CFrame * CFrame.new(0, 1.8, 0) end end) else SendNotify("対象が未実体化のため捕捉不能") end end end)

-- 位置同期 ＆ ハイライトロジック
local PositionSyncConnection = nil

local SyncBtn = CreateBtn(TabTarget, "位置同期：無効", 295, function()
    if PositionSyncConnection then
        PositionSyncConnection:Disconnect()
        PositionSyncConnection = nil
        TabTarget:FindFirstChild("位置同期：無効").Text = "位置同期：無効"
        TabTarget:FindFirstChild("位置同期：無効").TextColor3 = Color3.fromRGB(255, 255, 255)
        SendNotify("位置同期を停止しました。")
    else
        if IsTargetLoaded(CurrentTarget) then
            PositionSyncConnection = RunService.Heartbeat:Connect(function()
                if IsTargetLoaded(CurrentTarget) and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
                    LocalPlayer.Character.HumanoidRootPart.CFrame = CurrentTarget.Character.HumanoidRootPart.CFrame
                end
            end)
            TabTarget:FindFirstChild("位置同期：無効").Text = "位置同期：稼働中"
            TabTarget:FindFirstChild("位置同期：無効").TextColor3 = Color3.fromRGB(255, 0, 0)
            SendNotify("標的との完璧な位置同期を開始しました。")
        else
            SendNotify("対象が未実体化のため同期不能。")
        end
    end
end)
SyncBtn.Name = "位置同期：無効"

local HighlightBtn = CreateBtn(TabTarget, "ハイライト：無効", 330, function()
    TargetHighlightActive = not TargetHighlightActive
    if TargetHighlightActive then
        TabTarget:FindFirstChild("ハイライト：無効").Text = "ハイライト：稼働中"
        TabTarget:FindFirstChild("ハイライト：無効").TextColor3 = Color3.fromRGB(255, 0, 0)
        if CurrentTarget and CurrentTarget.Character then
            ApplyTargetHighlight(CurrentTarget.Character)
        end
        SendNotify("標的限定ハイライトを有効化しました。")
    else
        TabTarget:FindFirstChild("ハイライト：無効").Text = "ハイライト：無効"
        TabTarget:FindFirstChild("ハイライト：無効").TextColor3 = Color3.fromRGB(255, 255, 255)
        RemoveTargetHighlight()
        SendNotify("標的限定ハイライトを解除しました。")
    end
end)
HighlightBtn.Name = "ハイライト：無効"

-- 【最上段固定：スピード改変エンジンの構築】
local SpeedInput = Instance.new("TextBox", TabPhys)
SpeedInput.Size = UDim2.new(0.65, 0, 0, 30)
SpeedInput.Position = UDim2.new(0, 0, 0, 5)
SpeedInput.BackgroundColor3 = Color3.fromRGB(20, 0, 0)
SpeedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedInput.PlaceholderText = "速度数値を入力..."
SpeedInput.Text = ""
SpeedInput.Font = Enum.Font.GothamBold
SpeedInput.TextSize = 12
SpeedInput.ZIndex = 6

local SpeedResetBtn = Instance.new("TextButton", TabPhys)
SpeedResetBtn.Size = UDim2.new(0.23, 0, 0, 30)
SpeedResetBtn.Position = UDim2.new(0.67, 0, 0, 5)
SpeedResetBtn.BackgroundColor3 = Color3.fromRGB(40, 0, 0)
SpeedResetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
SpeedResetBtn.Font = Enum.Font.GothamBold
SpeedResetBtn.TextSize = 10
SpeedResetBtn.Text = "RESET"
SpeedResetBtn.ZIndex = 6

-- スピード適用・同期ロジック
local CustomSpeed = nil
local function ApplyCustomSpeed(speedValue)
    CustomSpeed = speedValue
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = speedValue
    end
end

SpeedInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        local num = tonumber(SpeedInput.Text)
        if num then
            ApplyCustomSpeed(num)
            SendNotify("移動速度を " .. num .. " に固定しました。")
        else
            SendNotify("無効な数値です。")
        end
    end
end)

SpeedResetBtn.MouseButton1Click:Connect(function()
    CustomSpeed = nil
    SpeedInput.Text = ""
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = 16
    end
    SendNotify("移動速度を標準値(16)に戻しました。")
end)

RunService.Heartbeat:Connect(function()
    if CustomSpeed and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        if LocalPlayer.Character.Humanoid.WalkSpeed ~= CustomSpeed then
            LocalPlayer.Character.Humanoid.WalkSpeed = CustomSpeed
        end
    end
end)

-- 物理的能力
local function CreatePhys(name, y, callback) local b = Instance.new("TextButton", TabPhys); b.Text = name .. "：無効"; b.Position = UDim2.new(0, 0, 0, y); b.Size = UDim2.new(0.9, 0, 0, 30); b.BackgroundColor3 = Color3.fromRGB(20, 20, 20); b.TextColor3 = Color3.fromRGB(200, 200, 200); b.Font = Enum.Font.GothamBold; b.ZIndex = 6; local active = false; b.MouseButton1Click:Connect(function() active = not active; b.Text = name .. (active and "：稼働中" or "：無効"); b.TextColor3 = active and Color3.fromRGB(255, 0, 0) or Color3.fromRGB(200, 200, 200); callback(active) end) return b end
local JumpC; CreatePhys("無限跳躍", 45, function(on) if JumpC then JumpC:Disconnect() end; if on then JumpC = UserInputService.JumpRequest:Connect(function() LocalPlayer.Character.Humanoid:ChangeState("Jumping") end) end end)
local NoclipC; CreatePhys("物体透過", 80, function(on) if NoclipC then NoclipC:Disconnect() end; if on then NoclipC = RunService.Stepped:Connect(function() if LocalPlayer.Character then for _, v in ipairs(LocalPlayer.Character:GetDescendants()) do if v:IsA("BasePart") then v.CanCollide = false end end end end) end end)
local ESP_Active = false; CreatePhys("透視能力", 115, function(on) ESP_Active = on; if on then task.spawn(function() while ESP_Active do for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer and p.Character then local h = p.Character:FindFirstChild("G0I_ESP") or Instance.new("Highlight", p.Character); h.Name = "G0I_ESP"; h.FillColor = Color3.fromRGB(255,0,0); h.FillTransparency = 0.5 end end; task.wait(1) end; for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character:FindFirstChild("G0I_ESP") then p.Character.G0I_ESP:Destroy() end end end) end end)

-- TP-TOOL配備システム
local TOOL_NAME = "[G0I] TP-TOOL"
local ToolActive = false

local function CleanOldTools()
    if LocalPlayer:FindFirstChild("Backpack") then
        local old = LocalPlayer.Backpack:FindFirstChild(TOOL_NAME)
        if old then old:Destroy() end
    end
    if LocalPlayer.Character then
        local old = LocalPlayer.Character:FindFirstChild(TOOL_NAME)
        if old then old:Destroy() end
    end
end

local function CreateUltimateTpTool()
    CleanOldTools()
    if not ToolActive then return end
    
    local Tool = Instance.new("Tool")
    Tool.Name = TOOL_NAME
    Tool.RequiresHandle = false
    Tool.ToolTip = "クリックした座標へ瞬時に空間跳躍します"
    
    Tool.Activated:Connect(function()
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root then
            local mouseLocation = UserInputService:GetMouseLocation()
            local unitRay = Camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {character, Tool}
            
            local raycastResult = workspace:Raycast(unitRay.Origin, unitRay.Direction * 2500, params)
            if raycastResult then
                root.CFrame = CFrame.new(raycastResult.Position + Vector3.new(0, 3, 0))
            end
        end
    end)
    
    if LocalPlayer:FindFirstChild("Backpack") then
        Tool.Parent = LocalPlayer.Backpack
    end
end

CreatePhys("TP-TOOL供給", 150, function(on)
    ToolActive = on
    if on then
        CreateUltimateTpTool()
        SendNotify("TP-TOOLをバックパックに配備しました。")
    else
        CleanOldTools()
        SendNotify("TP-TOOLを回収しました。")
    end
end)

if _G.G0I_TpToolConnection then _G.G0I_TpToolConnection:Disconnect() end
_G.G0I_TpToolConnection = LocalPlayer.CharacterAdded:Connect(function(char)
    char:WaitForChild("HumanoidRootPart")
    task.wait(0.5)
    if ToolActive then CreateUltimateTpTool() end
end)

local Light; CreatePhys("照射", 185, function(on) if Light then Light:Destroy(); Light = nil end; if on then local head = LocalPlayer.Character:FindFirstChild("Head") if head then Light = Instance.new("SpotLight", head); Light.Brightness = 5; Light.Range = 100; Light.Angle = 60; Light.Face = Enum.NormalId.Front; end end end)
local SensorActive = false; CreatePhys("対人探知", 220, function(on) SensorActive = on; SensorGui.Visible = on end)

-- 視点貫通
CreatePhys("視点貫通", 255, function(on)
    if on then
        LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
    else
        LocalPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Zoom
    end
end)

local OriginalTransparencies = {}
CreatePhys("X-ray", 290, function(on) 
    if on then 
        OriginalTransparencies = {} 
        for _, v in ipairs(workspace:GetDescendants()) do 
            if v:IsA("BasePart") then 
                local isPlayerPart = false 
                for _, p in ipairs(Players:GetPlayers()) do 
                    if p.Character and v:IsDescendantOf(p.Character) then isPlayerPart = true; break end 
                end 
                if not isPlayerPart then OriginalTransparencies[v] = v.Transparency; v.Transparency = 0.7 end 
            end 
        end 
    else 
        for part, originalValue in pairs(OriginalTransparencies) do if part and part.Parent then part.Transparency = originalValue end end 
        OriginalTransparencies = {} 
    end 
end)

local AnchorActive = false
CreatePhys("空間跳躍：アンカー", 325, function(on) AnchorActive = on; AnchorGui.Visible = on; if not on then VisualLine.Transparency = 1 end end)

local NameHighlightActive = false
CreatePhys("ユーザネームのハイライト", 360, function(on)
    NameHighlightActive = on
    if not on then for _, p in ipairs(Players:GetPlayers()) do if p.Character and p.Character:FindFirstChild("Head") then local b = p.Character.Head:FindFirstChild("G0I_NameBillboard"); if b then b:Destroy() end end end end
end)

-- 【追加：暗視装置（NVG）機能の完全模倣（ドローン仕様改善版）】
local Lighting = game:GetService("Lighting")
local NVG_ColorCorr = nil
local OriginalExposure = Lighting.ExposureCompensation

CreatePhys("暗視装置（NVG）", 395, function(on)
    if on then
        -- 視覚強化のためのカラーコレクト生成
        if not NVG_ColorCorr then 
            NVG_ColorCorr = Instance.new("ColorCorrectionEffect", Lighting) 
            NVG_ColorCorr.Name = "G0I_NVG_Effect"
        end
        NVG_ColorCorr.Brightness = 0.2
        NVG_ColorCorr.Contrast = 0.4
        NVG_ColorCorr.Saturation = -0.5
        NVG_ColorCorr.TintColor = Color3.fromRGB(150, 255, 150)
        
        -- 露出補正による視界の強制確保
        OriginalExposure = Lighting.ExposureCompensation
        Lighting.ExposureCompensation = 3.5
        
        SendNotify("暗視装置（NVG）：高視認モード起動")
    else
        -- 補正の解除
        if NVG_ColorCorr then 
            NVG_ColorCorr:Destroy() 
            NVG_ColorCorr = nil 
        end
        Lighting.ExposureCompensation = OriginalExposure
        SendNotify("暗視装置（NVG）を停止しました。")
    end
end)

-- 精密座標取得関数
local function GetStrictPoint()
    local mouseLoc = UserInputService:GetMouseLocation()
    local ray = Camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
    local params = RaycastParams.new(); params.FilterType = Enum.RaycastFilterType.Exclude; params.FilterDescendantsInstances = {LocalPlayer.Character, PinA, PinB, VisualLine}
    local result = workspace:Raycast(ray.Origin, ray.Direction * 2500, params)
    return result and result.Position or nil
end

local function UpdateAnchorVisual()
    if PointA and PointB then
        local dist = (PointA - PointB).Magnitude; VisualLine.Size = Vector3.new(0.2, 0.2, dist); VisualLine.CFrame = CFrame.new(PointA:Lerp(PointB, 0.5), PointB); VisualLine.Transparency = 0.3
    else VisualLine.Transparency = 1 end
end

local function StrictTeleport(pos)
    if not pos then return end
    local root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    if root then root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
end

local function CreateAnchorBtn(t, y, c)
    local b = Instance.new("TextButton", AnchorGui); b.Size = UDim2.new(0.9, 0, 0, 25); b.Position = UDim2.new(0.05, 0, 0, y); b.BackgroundColor3 = Color3.fromRGB(25, 0, 0); b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 10; b.Text = t; b.ZIndex = 11; b.MouseButton1Click:Connect(c)
end

CreateAnchorBtn("地点Aを登録", 30, function() SelectingA = true; SendNotify("地点Aを確定してください。") end)
CreateAnchorBtn("地点Bを登録", 60, function() SelectingB = true; SendNotify("地点Bを確定してください。") end)
CreateAnchorBtn("Aへ跳躍", 90, function() if PointA then StrictTeleport(PointA) else SendNotify("地点Aが未設定です。") end end)
CreateAnchorBtn("Bへ跳躍", 120, function() if PointB then StrictTeleport(PointB) else SendNotify("地点Bが未設定です。") end end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if SelectingA or SelectingB then
            local pos = GetStrictPoint()
            if pos then
                if SelectingA then PointA = pos; PinA.Position = pos; PinA.Transparency = 0.5; BoxA.Transparency = 0; SelectingA = false; SendNotify("地点A：登録完了")
                elseif SelectingB then PointB = pos; PinB.Position = pos; PinB.Transparency = 0.5; BoxB.Transparency = 0; SelectingB = false; SendNotify("地点B：登録完了") end
                UpdateAnchorVisual()
            else SendNotify("無を開：空中にアンカーは置けません。") end
        end
    end
end)

-- 描画ループ
RunService.RenderStepped:Connect(function() 
    if NameHighlightActive then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                local head = p.Character.Head
                local billboard = head:FindFirstChild("G0I_NameBillboard")
                if not billboard then
                    billboard = Instance.new("BillboardGui", head); billboard.Name = "G0I_NameBillboard"; billboard.Size = UDim2.new(0, 200, 0, 50); billboard.AlwaysOnTop = true; billboard.StudsOffset = Vector3.new(0, 3, 0)
                    local label = Instance.new("TextLabel", billboard); label.Size = UDim2.new(1, 0, 1, 0); label.BackgroundTransparency = 1; label.TextColor3 = Color3.fromRGB(255, 0, 0); label.Font = Enum.Font.GothamBold; label.TextSize = 14; label.Text = p.DisplayName .. " (@" .. p.Name .. ")"
                    local stroke = Instance.new("UIStroke", label); stroke.Color = Color3.fromRGB(0, 0, 0); stroke.Thickness = 1.5
                end
            end
        end
    end

    -- 【改善：標的限定ハイライトのカラーパルス演出】
    if TargetHighlightActive and CurrentTarget and CurrentTarget.Character then
        local th = CurrentTarget.Character:FindFirstChild("G0I_TargetESP")
        if th and th:IsA("Highlight") then
            local pulse = (math.sin(tick() * 5) + 1) / 2 -- 0 から 1 の間でなめらかに往復
            th.FillTransparency = 0.2 + (pulse * 0.2)      -- 透明度を 0.2 ～ 0.4 でブレ
            th.OutlineTransparency = pulse * 0.4          -- アウトラインのシャープさを変動
        end
    end

    if SensorActive and not SensorDragging then
        local closest = math.huge; local targetPlayer = nil
        for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then local d = (LocalPlayer.Character.HumanoidRootPart.Position - p.Character.HumanoidRootPart.Position).Magnitude; if d < closest then closest = d; targetPlayer = p end end end
        if targetPlayer then local alpha = math.clamp(1 - (closest / 60), 0, 1); SLabel.TextColor3 = Color3.fromRGB(255, 255 - (255 * alpha), 255 - (255 * alpha)); SLabel.Text = string.format("距離：%dスタッド\n対象名：%s", math.floor(closest), targetPlayer.DisplayName) else SLabel.TextColor3 = Color3.fromRGB(255, 255, 255); SLabel.Text = "対象：未検知" end
        SensorGui.Position = SensorAnchorPos
    end

    if AnchorActive then
        if not AnchorDragging then AnchorGui.Position = AnchorPanelPos end
    else
        PinA.Transparency = 1; PinB.Transparency = 1; BoxA.Transparency = 1; BoxB.Transparency = 1; VisualLine.Transparency = 1
    end
end)

-- 【初期起動通知の自動実行処理】
task.spawn(function()
    task.wait(0.5)
    SendNotify("システムが正常に起動しました。")
end)
