-- Yui Hub | Roblox LocalScript for StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Storage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local previous = playerGui:FindFirstChild("Yui Hub")
if previous then previous:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name = "Yui Hub"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = playerGui
local connections = {}
local function listen(signal, callback)
    table.insert(connections, signal:Connect(callback))
end
local function rounded(object)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 9)
    corner.Parent = object
end
local panel = Instance.new("Frame")
panel.Position = UDim2.fromOffset(8, 8)
panel.Size = UDim2.new(0.9, 0, 0.76, 0)
panel.BackgroundColor3 = Color3.fromRGB(30, 25, 42)
panel.Parent = gui
rounded(panel)
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(310, 405)
limit.Parent = panel
local scroll = Instance.new("ScrollingFrame")
scroll.Position = UDim2.fromOffset(8, 8)
scroll.Size = UDim2.new(1, -16, 1, -16)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.CanvasSize = UDim2.new()
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = panel
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 4)
layout.Parent = scroll
local rowNumber = 0
local function row(class, content, height)
    rowNumber += 1
    local node = Instance.new(class)
    node.LayoutOrder = rowNumber
    node.Size = UDim2.new(1, -6, 0, height)
    node.Text = content
    node.TextColor3 = Color3.fromRGB(252, 243, 253)
    node.BackgroundColor3 = Color3.fromRGB(65, 50, 78)
    node.BackgroundTransparency = class == "TextLabel" and 1 or 0
    node.Font = Enum.Font.GothamMedium
    node.TextWrapped = true
    node.TextSize = 15
    node.Parent = scroll
    rounded(node)
    return node
end
row("TextLabel", "Yui Hub", 24).TextSize = 20
local scanner = row("TextLabel", "Looking for a round...", 80)
local manual = row("TextButton", "Manual repeat: OFF", 45)
local hint = row("TextLabel", "Tap or press F to toggle the equipped tool.", 32)
local fov = row("TextButton", "Camera FOV: game default", 44)
local graphics = row("TextButton", "Low graphics: OFF", 44)
local hit = row("TextButton", "Parry sound: OFF", 44)
local collapse = row("TextButton", "Minimize", 44)
local reopen = Instance.new("TextButton")
reopen.Position = panel.Position
reopen.Size = UDim2.fromOffset(108, 44)
reopen.Text = "Yui Hub"
reopen.TextSize = 16
reopen.Font = Enum.Font.GothamBold
reopen.TextColor3 = manual.TextColor3
reopen.BackgroundColor3 = manual.BackgroundColor3
reopen.Visible = false
reopen.Parent = gui
rounded(reopen)
listen(collapse.Activated, function() panel.Visible = false; reopen.Visible = true end)
listen(reopen.Activated, function() reopen.Visible = false; panel.Visible = true end)

local tool, held
local elapsed = 0
local function release()
    if held and tool and tool.Parent then tool:Deactivate() end
    held = false
end
local function stop(message)
    release()
    tool = nil
    manual.Text = "Manual repeat: OFF"
    hint.Text = message or "Tap or press F to toggle the equipped tool."
end
local function toggle()
    if tool then stop(); return end
    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    local equipped = char and char:FindFirstChildOfClass("Tool")
    if not humanoid or humanoid.Health <= 0 or not equipped then
        stop("Equip a Tool with an activation action first.")
        return
    end
    tool = equipped
    elapsed = 0.18
    manual.Text = "Manual repeat: ON"
    hint.Text = "Tap or press F again to stop."
end
listen(manual.Activated, toggle)
listen(Input.InputBegan, function(key, processed)
    if not processed and not Input:GetFocusedTextBox() and key.KeyCode == Enum.KeyCode.F then toggle() end
end)
listen(Input.WindowFocusReleased, function() stop() end)
listen(player.CharacterRemoving, function() stop() end)

-- Rank real balls targeting this player first. Estimate time only for a straight
-- relative trajectory that intersects the combined ball and player bounds.
local scanSerial = 0
local samples = setmetatable({}, {__mode = "k"})
local function scan(dt)
    local folder = workspace:FindFirstChild("Balls")
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not folder then scanner.Text = "Waiting for the Balls folder"; return end
    if not root then scanner.Text = "Waiting for your character"; return end
    local count, bestRank, bestTime, bestDistance = 0, math.huge, math.huge, math.huge
    local selected
    for _, ball in ipairs(folder:GetChildren()) do
        if ball:IsA("BasePart") and ball:GetAttribute("realBall") then
            count += 1
            local pos = ball.Position
            local velocity = ball.AssemblyLinearVelocity
            local old = samples[ball]
            if old and old.serial == scanSerial - 1 and dt > 0 and velocity.Magnitude < 0.01 then
                velocity = (pos - old.pos) / dt
            end
            samples[ball] = {pos = pos, serial = scanSerial}
            local offset = pos - root.Position
            local relative = velocity - root.AssemblyLinearVelocity
            local radius = math.max(ball.Size.X, ball.Size.Y, ball.Size.Z) / 2 + root.Size.Magnitude / 2
            local a, b, c = relative:Dot(relative), offset:Dot(relative), offset:Dot(offset) - radius * radius
            local disc = b*b - a*c
            local eta = math.huge
            if c <= 0 then eta = 0
            elseif a > 0.0001 and b < 0 and disc >= 0 then eta = c / (-b + math.sqrt(disc)) end
            local target = ball:GetAttribute("target")
            local rank = target == player.Name and 0 or 1
            local distance = offset.Magnitude
            if rank < bestRank or (rank == bestRank and (eta < bestTime or (eta == bestTime and distance < bestDistance))) then
                bestRank, bestTime, bestDistance = rank, eta, distance
                selected = {speed = velocity.Magnitude, target = rank == 0 and "you" or (target and "another target" or "unknown")}
            end
        end
    end
    if not selected then scanner.Text = "Waiting for a real ball"; return end
    local time = bestTime < math.huge and string.format("%.2f s", bestTime) or "off path"
    scanner.Text = string.format("%d real ball(s)  |  Target: %s\n%.0f studs  |  %.0f studs/s\nProjected contact: %s", count, selected.target, bestDistance, selected.speed, time)
end
local scanElapsed = 0
listen(Run.Heartbeat, function(dt)
    if tool then
        local char = player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 or tool.Parent ~= char then stop()
        else
            elapsed += dt
            if held then release()
            elseif elapsed >= 0.18 and tool.Enabled then
                elapsed = 0
                held = true
                tool:Activate()
            end
        end
    end
    scanElapsed += dt
    if scanElapsed >= 0.1 and panel.Visible then
        scanSerial += 1
        scan(scanElapsed)
        scanElapsed = 0
    elseif not panel.Visible then
        scanSerial += 1
        scanElapsed = 0
    end
end)

local presets = {0, 50, 60, 70, 80, 90, 100, 110, 120}
local index = 1
local savedCamera, savedFov
local function restoreCamera()
    if savedCamera and savedCamera.Parent then savedCamera.FieldOfView = savedFov end
    savedCamera = nil
end
local function applyCamera()
    local camera = workspace.CurrentCamera
    if camera ~= savedCamera or index == 1 then restoreCamera() end
    if index > 1 and camera then
        if not savedCamera then savedCamera, savedFov = camera, camera.FieldOfView end
        camera.FieldOfView = presets[index]
    end
end
listen(fov.Activated, function()
    index = index % #presets + 1
    applyCamera()
    fov.Text = index == 1 and "Camera FOV: game default" or "Camera FOV: " .. presets[index]
end)
listen(workspace:GetPropertyChangedSignal("CurrentCamera"), applyCamera)
local shadows
listen(graphics.Activated, function()
    if shadows == nil then
        shadows = Lighting.GlobalShadows
        Lighting.GlobalShadows = false
        graphics.Text = "Low graphics: ON (shadows off)"
    else
        Lighting.GlobalShadows = shadows
        shadows = nil
        graphics.Text = "Low graphics: OFF"
    end
end)
local sound = Instance.new("Sound")
sound.SoundId = "rbxassetid://6607204501"
sound.Volume = 0.45
sound.Parent = gui
local soundEnabled = false
local soundEvent, soundConnection
local function syncSound()
    local folder = Storage:FindFirstChild("Remotes")
    local event = folder and folder:FindFirstChild("ParrySuccess")
    if event and not event:IsA("RemoteEvent") then event = nil end
    if soundEvent ~= event then
        if soundConnection then soundConnection:Disconnect(); soundConnection = nil end
        soundEvent = event
        if event then soundConnection = event.OnClientEvent:Connect(function()
            if soundEnabled then sound:Play() end
        end) end
    end
    hit.Text = not soundEnabled and "Parry sound: OFF" or (event and "Parry sound: ON" or "Parry sound: waiting for round event")
end
listen(hit.Activated, function() soundEnabled = not soundEnabled; syncSound() end)
listen(Storage.DescendantAdded, function(obj)
    if obj.Name == "Remotes" or obj.Name == "ParrySuccess" then syncSound() end
end)
listen(Storage.DescendantRemoving, function(obj)
    if obj == soundEvent or (soundEvent and obj == soundEvent.Parent) then task.defer(function() if gui.Parent then syncSound() end end) end
end)
syncSound()
listen(gui.Destroying, function()
    for _, connection in ipairs(connections) do connection:Disconnect() end
    if soundConnection then soundConnection:Disconnect() end
    stop()
    restoreCamera()
    if shadows ~= nil then Lighting.GlobalShadows = shadows end
end)
