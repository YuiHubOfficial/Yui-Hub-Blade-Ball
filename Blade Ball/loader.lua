-- Yui Hub (Blade Ball)
-- Stealth standalone build: zero VirtualInputManager, zero startup hooks, zero ball tampering, zero Spotify/Base64.

local cloneref = (type(cloneref) == "function" and cloneref) or function(obj) return obj end
local getgenv = (type(getgenv) == "function" and getgenv) or function() return _G end

local Players           = cloneref(game:GetService("Players"))
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local UserInputService  = cloneref(game:GetService("UserInputService"))
local RunService        = cloneref(game:GetService("RunService"))
local TweenService      = cloneref(game:GetService("TweenService"))
local Stats             = cloneref(game:GetService("Stats"))
local Debris            = cloneref(game:GetService("Debris"))
local HttpService       = cloneref(game:GetService("HttpService"))
local Workspace         = cloneref(game:GetService("Workspace"))

local CoreGui = nil
pcall(function()
    CoreGui = cloneref(game:GetService("CoreGui"))
end)

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
    LocalPlayer = Players.LocalPlayer
end

local Mouse = nil
pcall(function()
    Mouse = LocalPlayer:GetMouse()
end)

local function getGuiContainers()
    local list = {}
    if type(gethui) == "function" then
        local ok, hui = pcall(gethui)
        if ok and hui then table.insert(list, hui) end
    end
    if CoreGui then
        table.insert(list, CoreGui)
    end
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if pg then
        table.insert(list, pg)
    end
    return list
end

local function parentScreenGui(gui)
    for _, container in ipairs(getGuiContainers()) do
        local ok = pcall(function()
            gui.Parent = container
        end)
        if ok and gui.Parent == container then
            return container
        end
    end
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
    if pg then
        pcall(function() gui.Parent = pg end)
        return pg
    end
    return nil
end

local function findExistingGui(name)
    for _, container in ipairs(getGuiContainers()) do
        local ok, found = pcall(function() return container:FindFirstChild(name) end)
        if ok and found then
            return found
        end
    end
    return nil
end

local function destroyExistingGui(name)
    for _, container in ipairs(getGuiContainers()) do
        pcall(function()
            local found = container:FindFirstChild(name)
            if found then found:Destroy() end
        end)
    end
end

local Alive   = Workspace:FindFirstChild("Alive")
local Runtime = Workspace:FindFirstChild("Runtime")

local function getAliveFolder()
    if not Alive or not Alive.Parent then
        Alive = Workspace:FindFirstChild("Alive")
    end
    return Alive
end

local function getRuntimeFolder()
    if not Runtime or not Runtime.Parent then
        Runtime = Workspace:FindFirstChild("Runtime")
    end
    return Runtime
end

local function getSleitnickNetFolder()
    local packages = ReplicatedStorage:FindFirstChild("Packages")
    local index = packages and packages:FindFirstChild("_Index")
    if not index then return nil end
    local exact = index:FindFirstChild("sleitnick_net@0.1.0")
    if exact and exact:FindFirstChild("net") then
        return exact:FindFirstChild("net")
    end
    for _, child in ipairs(index:GetChildren()) do
        if child.Name:find("sleitnick_net", 1, true) then
            local net = child:FindFirstChild("net")
            if net then return net end
        end
    end
    return nil
end

local function safeConnect(getter, callback)
    local ok, signal = pcall(getter)
    if ok and signal and typeof(signal) == "RBXScriptSignal" then
        return signal:Connect(callback)
    end
    return nil
end

local _cachedBlockButton = nil
local _inputWarned = false

local function getHudParryButton()
    if _cachedBlockButton and _cachedBlockButton.Parent then
        return _cachedBlockButton
    end
    local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if not pg then return nil end

    local hotbar = pg:FindFirstChild("Hotbar")
    if hotbar then
        for _, childName in ipairs({"Block", "Parry"}) do
            local node = hotbar:FindFirstChild(childName)
            if node then
                if node:IsA("GuiButton") then
                    _cachedBlockButton = node
                    return node
                end
                local btn = node:FindFirstChildWhichIsA("GuiButton", true)
                if btn then
                    _cachedBlockButton = btn
                    return btn
                end
            end
        end
        for _, desc in ipairs(hotbar:GetDescendants()) do
            if desc:IsA("GuiButton") then
                local nm = desc.Name:lower()
                local pnm = desc.Parent and desc.Parent.Name:lower() or ""
                if nm:find("block", 1, true) or nm:find("parry", 1, true)
                    or pnm:find("block", 1, true) or pnm:find("parry", 1, true) then
                    _cachedBlockButton = desc
                    return desc
                end
            end
        end
    end
    return nil
end

local function fireGuiSignal(sig)
    if not sig then return false end
    if type(firesignal) == "function" then
        local ok = pcall(firesignal, sig)
        if ok then return true end
    end
    if type(getconnections) == "function" then
        local ok, conns = pcall(getconnections, sig)
        if ok and type(conns) == "table" and #conns > 0 then
            local firedAny = false
            for _, conn in ipairs(conns) do
                local okFire = pcall(function()
                    if type(conn.Fire) == "function" then
                        conn:Fire()
                    elseif type(conn.Function) == "function" then
                        conn.Function()
                    end
                end)
                if okFire then firedAny = true end
            end
            return firedAny
        end
    end
    return false
end

-- Zero-VirtualInputManager input trigger:
-- Uses OS-level keypress/mouse1 on PC, or HUD Block button signal on mobile/executors without OS input.
local function sendParryKeypress()
    local holdTime = 0.024 + (math.random() * 0.022)

    if type(keypress) == "function" and type(keyrelease) == "function" then
        local ok = pcall(function()
            keypress(0x46) -- F key
            task.delay(holdTime, function()
                pcall(keyrelease, 0x46)
            end)
        end)
        if ok then return true end
    end

    if type(mouse1press) == "function" and type(mouse1release) == "function" then
        local ok = pcall(function()
            mouse1press()
            task.delay(holdTime, function()
                pcall(mouse1release)
            end)
        end)
        if ok then return true end
    end

    if type(mouse1click) == "function" then
        local ok = pcall(mouse1click)
        if ok then return true end
    end

    local btn = getHudParryButton()
    if btn then
        local firedDown = fireGuiSignal(btn.MouseButton1Down)
        local firedClick = fireGuiSignal(btn.Activated) or fireGuiSignal(btn.MouseButton1Click)
        if firedDown then
            task.delay(holdTime, function()
                fireGuiSignal(btn.MouseButton1Up)
            end)
        end
        if firedDown or firedClick then
            return true
        end
    end

    return false
end

local function detectMobile()  
    local touch = UserInputService.TouchEnabled  
    local mouse = UserInputService.MouseEnabled  
    local keyboard = UserInputService.KeyboardEnabled  
    if touch and not keyboard then return true end  
    if touch and not mouse then return true end  
    return false  
end  
  
local function Notify(title, content, duration)  
    duration = duration or 2  
    task.spawn(function()  
        pcall(function()  
            local gui = findExistingGui("YuiHub_Notifications")
            if not gui then
                gui = Instance.new("ScreenGui")
                gui.Name = "YuiHub_Notifications"
                gui.ResetOnSpawn = false
                gui.IgnoreGuiInset = true
                gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
                if not parentScreenGui(gui) then return end
            end
  
            local holder = gui:FindFirstChild("Holder")  
            if not holder then  
                holder = Instance.new("Frame")  
                holder.Name = "Holder"  
                holder.AnchorPoint = Vector2.new(1, 0)  
                holder.Position = UDim2.new(1, -18, 0, 18)  
                holder.Size = UDim2.fromOffset(320, 0)  
                holder.BackgroundTransparency = 1  
                holder.Parent = gui  
  
                local layout = Instance.new("UIListLayout")  
                layout.Padding = UDim.new(0, 8)  
                layout.HorizontalAlignment = Enum.HorizontalAlignment.Right  
                layout.VerticalAlignment = Enum.VerticalAlignment.Top  
                layout.Parent = holder  
            end  
  
            local frame = Instance.new("Frame")  
            frame.Name = "Notification"  
            frame.Size = UDim2.fromOffset(320, 72)  
            frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)  
            frame.BackgroundTransparency = 0.03  
            frame.BorderSizePixel = 0  
            frame.ClipsDescendants = true  
            frame.Parent = holder  
  
            local corner = Instance.new("UICorner")  
            corner.CornerRadius = UDim.new(0, 12)  
            corner.Parent = frame  
  
            local gradient = Instance.new("UIGradient")  
            gradient.Color = ColorSequence.new({  
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),  
                ColorSequenceKeypoint.new(0.5, Color3.fromRGB(145, 145, 145)),  
                ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 20, 20))  
            })  
            gradient.Rotation = 0  
            gradient.Parent = frame  
  
            local stroke = Instance.new("UIStroke")  
            stroke.Color = Color3.fromRGB(255, 255, 255)  
            stroke.Transparency = 0.35  
            stroke.Thickness = 1  
            stroke.Parent = frame  
  
            local titleLabel = Instance.new("TextLabel")  
            titleLabel.BackgroundTransparency = 1  
            titleLabel.Position = UDim2.fromOffset(14, 10)  
            titleLabel.Size = UDim2.new(1, -28, 0, 20)  
            titleLabel.Font = Enum.Font.GothamBold  
            titleLabel.Text = tostring(title)  
            titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)  
            titleLabel.TextSize = 14  
            titleLabel.TextXAlignment = Enum.TextXAlignment.Left  
            titleLabel.Parent = frame  
  
            local contentLabel = Instance.new("TextLabel")  
            contentLabel.BackgroundTransparency = 1  
            contentLabel.Position = UDim2.fromOffset(14, 32)  
            contentLabel.Size = UDim2.new(1, -28, 0, 30)  
            contentLabel.Font = Enum.Font.Gotham  
            contentLabel.Text = tostring(content)  
            contentLabel.TextColor3 = Color3.fromRGB(245, 245, 245)  
            contentLabel.TextSize = 12  
            contentLabel.TextWrapped = true  
            contentLabel.TextXAlignment = Enum.TextXAlignment.Left  
            contentLabel.TextYAlignment = Enum.TextYAlignment.Top  
            contentLabel.Parent = frame  
  
            frame.Position = UDim2.new(1, 25, 0, 0)  
            TweenService:Create(frame, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {  
                Position = UDim2.new(0, 0, 0, 0)  
            }):Play()  
  
            task.wait(duration)  
            local out = TweenService:Create(frame, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {  
                Position = UDim2.new(1, 25, 0, 0),  
                BackgroundTransparency = 1  
            })  
            out:Play()  
            out.Completed:Wait()  
            frame:Destroy()  
        end)  
    end)  
end  
  
local System = {  
    __properties = {  
        __autoparry_enabled = false,  
        __manual_spam_enabled = false,  
        __auto_spam_enabled = false,  
        __play_animation = false,  
        __accuracy = 50,  
        __divisor_multiplier = 1.1,  
        __parried = false,  
        __training_parried = false,  
        __spam_threshold = 1.5,  
        __parries = 0,  
        __parry_key = nil,  
        __grab_animation = nil,  
        __tornado_time = tick(),  
        __first_parry_done = false,  
        __connections = {},  
        __reverted_remotes = {},  
        __spam_accumulator = 0,  
        __spam_rate = 340,  
        __infinity_active = false,  
        __deathslash_active = false,  
        __timehole_active = false,  
        __slashesoffury_active = false,  
        __slashesoffury_count = 0,  
        __is_mobile = detectMobile(),  
        __mobile_guis = {},  
        __randomized_accuracy_enabled = false,  
        __speed_display_enabled = false,  
        __auto_jump_enabled = false,  
        __ball_speed = 0,  
        __peak_ball_speed = 0,  
        __headless_enabled = false,  
        __korblox_enabled = false,  
        __thunder_dash_enabled = false  
    },  
    __config = {  
        __detections = {  
            __infinity=false,__deathslash=false,  
            __timehole=false,__slashesoffury=false,__phantom=false  
        }  
    }  
}  
  
local function update_divisor()  
    System.__properties.__divisor_multiplier = 0.7 + (System.__properties.__accuracy - 1) * (0.9/99)  
end  
  
local function update_randomized_accuracy()  
    if not System.__properties.__randomized_accuracy_enabled then return end  
    local okPing, pingVal = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    local ping = (okPing and tonumber(pingVal)) or 0
    local new_accuracy  
    if ping >= 90 then new_accuracy = 4  
    elseif ping <= 50 then new_accuracy = math.random(70, 100)  
    else new_accuracy = System.__properties.__accuracy end  
    if new_accuracy then System.__properties.__accuracy = new_accuracy; update_divisor() end  
end  
  
task.spawn(function()  
    while task.wait(1) do  
        if System.__properties.__randomized_accuracy_enabled then update_randomized_accuracy() end  
    end  
end)  
  


local _token = nil
local _tokenFound = false
local _reverted = {}
local _captured = nil
local _capturedRemote = nil
local _capturedArgs = nil
local _capturedEventSampleType = nil
local _capturedAimSampleType = nil
local _remoteModeInitialized = false
local _setUiStatus = nil

local function _isSuspiciousRemote(remote)
    if typeof(remote) ~= "Instance" then return true end
    local name = tostring(remote.Name or ""):lower()
    local okFull, fullName = pcall(function() return remote:GetFullName() end)
    local path = (okFull and tostring(fullName) or name):lower()
    for _, kw in ipairs({"bac", "ban", "kick", "cheat", "detect", "report", "sanity", "security", "verify", "anticheat", "flag", "telemetry"}) do
        if name:find(kw, 1, true) or path:find(kw, 1, true) then
            return true
        end
    end
    return false
end

local function _is_valid(remote, args)
    if _isSuspiciousRemote(remote) then return false end
    if type(args) ~= "table" or #args < 7 then return false end
    if typeof(args[5]) ~= "CFrame" then return false end
    if type(args[6]) ~= "table" then return false end
    if type(args[7]) ~= "table" and typeof(args[7]) ~= "Vector2" then return false end
    return true
end

local function _recordCapturedRemote(remote, args)
    if _capturedRemote then return end
    if _is_valid(remote, args) and not _reverted[remote] then
        _reverted[remote] = args
        _captured = { remote = remote, args = args }
        _capturedRemote = remote
        _capturedArgs = args

        -- Inspect real captured schema types so outgoing packets match the live build exactly
        for _, sampleVal in pairs(args[6]) do
            _capturedEventSampleType = typeof(sampleVal)
            break
        end
        _capturedAimSampleType = typeof(args[7])

        if type(_setUiStatus) == "function" then
            pcall(_setUiStatus, "REMOTE READY")
        end
        Notify("Yui Hub", "Remote mode ready", 2)
    end
end

local function scanParryToken()
    if _tokenFound then return true end
    if type(getgc) ~= "function" then return false end
    local getUpvals = (debug and debug.getupvalues) or getupvalues
    if type(getUpvals) ~= "function" then return false end

    local okGc, gcList = pcall(getgc, false)
    if not okGc or type(gcList) ~= "table" then return false end

    for _, fn in pairs(gcList) do
        if type(fn) ~= "function" then continue end
        if type(islclosure) == "function" then
            local okL, isL = pcall(islclosure, fn)
            if not okL or not isL then continue end
        end

        local okSrc, src = pcall(debug.info, fn, "s")
        if not okSrc or type(src) ~= "string" or not src:find("PRY", 1, true) then
            continue
        end

        local okUp, upvals = pcall(getUpvals, fn)
        if okUp and type(upvals) == "table" then
            for _, value in pairs(upvals) do
                if type(value) == "function" then
                    _token = value
                    _tokenFound = true
                    return true
                end
            end
        end
    end
    return false
end

local function _tokenize(_remote_uid)
    if type(_token) ~= "function" then return nil end
    local nowStr = tostring(math.floor(Workspace:GetServerTimeNow() * 100))
    local ok, key = pcall(_token, _remote_uid, "TIME")
    if not ok or type(key) ~= "string" or #key == 0 then return nil end
    local characters = table.create(#nowStr)
    for index = 1, #nowStr do
        characters[index] = string.char(bit32.bxor(
            (string.byte(nowStr, index) + index) % 256,
            string.byte(key, (index - 1) % #key + 1)
        ))
    end
    local out = table.concat(characters)
    if #out == 0 then return nil end
    return out
end

-- Opt-in only: installs a single minimal __namecall observer ONLY when user switches to Remote mode
local function enableRemoteParryMode()
    if _remoteModeInitialized then return end
    _remoteModeInitialized = true

    local instanceIsA = game.IsA
    local wrap = (type(newcclosure) == "function" and newcclosure) or function(fn) return fn end
    local isCaller = (type(checkcaller) == "function" and checkcaller) or function() return false end

    if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
        pcall(function()
            local oldNamecall
            oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
                if not _capturedRemote and not isCaller() then
                    local method = getnamecallmethod()
                    if method == "FireServer" or method == "InvokeServer" then
                        local expectedClass = (method == "FireServer") and "RemoteEvent" or "RemoteFunction"
                        local okClass, isRemote = pcall(instanceIsA, self, expectedClass)
                        if okClass and isRemote then
                            pcall(_recordCapturedRemote, self, { ... })
                        end
                    end
                end
                return oldNamecall(self, ...)
            end))
        end)
    end

    task.spawn(function()
        for _ = 1, 10 do
            if _tokenFound then break end
            if scanParryToken() then
                if type(_setUiStatus) == "function" and _capturedRemote then
                    pcall(_setUiStatus, "REMOTE READY")
                end
                break
            end
            task.wait(2.5)
        end
    end)
end

local function isFiniteCFrame(cf)
    if typeof(cf) ~= "CFrame" then return false end
    local comps = { cf:GetComponents() }
    for i = 1, #comps do
        local v = comps[i]
        if v ~= v or v == math.huge or v == -math.huge then
            return false
        end
    end
    return true
end

local function fireParryRemote(curveCF)
    if not _capturedRemote or not _capturedArgs or not _tokenFound then
        return false
    end

    local tokenized = _tokenize(_capturedArgs[2])
    if not tokenized or tokenized == "" then
        return false
    end

    local cam = Workspace.CurrentCamera
    if not cam then return false end
    local is_mobile = System.__properties.__is_mobile
    local aimX, aimY

    if is_mobile then
        local vp = cam.ViewportSize
        aimX, aimY = math.floor(vp.X / 2), math.floor(vp.Y / 2)
    else
        local ok, mouse = pcall(function() return UserInputService:GetMouseLocation() end)
        if ok and mouse then
            aimX, aimY = math.floor(mouse.X), math.floor(mouse.Y)
        else
            local vp = cam.ViewportSize
            aimX, aimY = math.floor(vp.X / 2), math.floor(vp.Y / 2)
        end
    end

    local aim_target = (_capturedAimSampleType == "Vector2")
        and Vector2.new(aimX, aimY)
        or { aimX, aimY }

    local event_data = {}
    local aliveFolder = getAliveFolder()
    if aliveFolder then
        for _, entity in pairs(aliveFolder:GetChildren()) do
            if entity.PrimaryPart then
                local ok, sp = pcall(function() return cam:WorldToScreenPoint(entity.PrimaryPart.Position) end)
                if ok and sp then
                    if _capturedEventSampleType == "Vector2" then
                        event_data[entity.Name] = Vector2.new(sp.X, sp.Y)
                    elseif _capturedEventSampleType == "table" then
                        event_data[entity.Name] = { sp.X, sp.Y }
                    else
                        event_data[entity.Name] = sp
                    end
                end
            end
        end
    end

    local safeCF = (curveCF and isFiniteCFrame(curveCF)) and curveCF or cam.CFrame
    local packet = {
        _capturedArgs[1],
        _capturedArgs[2],
        tokenized,
        _capturedArgs[4] or 0.5,
        safeCF,
        event_data,
        aim_target,
        false
    }

    local okFire = pcall(function()
        if _capturedRemote:IsA("RemoteEvent") then
            _capturedRemote:FireServer(unpack(packet))
        elseif _capturedRemote:IsA("RemoteFunction") then
            _capturedRemote:InvokeServer(unpack(packet))
        end
    end)
    return okFire == true
end

System.animation = {}  
  
local SwordAPI = nil
local function loadSwordAPI()
    if SwordAPI and SwordAPI.Parent then return SwordAPI end
    pcall(function()
        local sh = ReplicatedStorage:FindFirstChild("Shared")
        if sh then
            SwordAPI = sh:FindFirstChild("SwordAPI")
        end
    end)
    return SwordAPI
end
local LastPlayedd = 0  
local Sword_CP = false  
local Sword_Spped = 1  
local Grab_Parry = nil  
local AnimFix_Cache = {}  
  
local function GetParryAnimation(swordName)
    local api = loadSwordAPI()
    if not api or not api:FindFirstChild("Collection") then return nil end
    local defaultCol = api.Collection:FindFirstChild("Default")
    if not swordName or swordName == "" then
        return defaultCol and defaultCol:FindFirstChild("GrabParry") or nil
    end
    if AnimFix_Cache[swordName] then return AnimFix_Cache[swordName] end  
    local ok, swordData = pcall(function()  
        return ReplicatedStorage.Shared.ReplicatedInstances.Swords.GetSword:Invoke(swordName)  
    end)  
    if not ok or not swordData or type(swordData) ~= "table" or not swordData.AnimationType then  
        AnimFix_Cache[swordName] = (defaultCol and defaultCol:FindFirstChild("GrabParry") or nil)  
        return AnimFix_Cache[swordName]  
    end  
    for _, obj in pairs(api.Collection:GetChildren()) do  
        if obj.Name == swordData.AnimationType then  
            local anim = obj:FindFirstChild("GrabParry") or obj:FindFirstChild("Grab")  
            if anim then  
                AnimFix_Cache[swordName] = anim  
                return anim  
            end  
        end  
    end  
    AnimFix_Cache[swordName] = (defaultCol and defaultCol:FindFirstChild("GrabParry") or nil)  
    return AnimFix_Cache[swordName]  
end  
  
local function GrabParryPlay(track)  
    if not track then return end  
    pcall(function()  
        track:Play(  
            track:GetAttribute("PlayFadeTime") or 0,  
            track:GetAttribute("PlayWeight") or 1,  
            track:GetAttribute("PlaySpeed") or 1  
        )  
    end)  
end  
  
local function GrabParryStop(track)  
    if not track then return end  
    pcall(function()  
        track:Stop(track:GetAttribute("StopFadeTime") or 0.1)  
    end)  
end  
  
function System.animation.play_grab_parry()  
    if not System.__properties.__play_animation then return end  
    if not ((os.clock() - LastPlayedd) >= (Sword_Spped - 0.8) or Sword_CP) then return end  
    LastPlayedd = os.clock()  
    Sword_CP = false  
    local char = LocalPlayer.Character  
    if not char then return end  
    local humanoid = char:FindFirstChildOfClass("Humanoid")  
    if not humanoid then return end  
    local currentSword  
    if getgenv().skinChanger then  
        currentSword = (getgenv().swordAnimations ~= "" and getgenv().swordAnimations)  
                    or (getgenv().swordModel ~= "" and getgenv().swordModel)  
                    or char:GetAttribute("CurrentlyEquippedSword")  
    else  
        currentSword = char:GetAttribute("CurrentlyEquippedSword")  
    end  
    local animation = GetParryAnimation(currentSword)
    if not animation then return end
    local animator = humanoid:FindFirstChildOfClass("Animator")
    if not animator then return end
    for _, track in pairs(animator:GetPlayingAnimationTracks()) do
        if track.Name == "GrabParry" or track.Name == "Grab" then  
            track.TimePosition = 0  
            GrabParryStop(track)  
        elseif track.Name == "SuccessParry" or track.Name == "Success" then  
            GrabParryStop(track)  
        end  
    end  
    Grab_Parry = animator:LoadAnimation(animation)  
    GrabParryPlay(Grab_Parry)  
end  
  
System.ball = {}
function System.ball.get()
    local balls = Workspace:FindFirstChild("Balls")
    if not balls then return nil end
    for _, ball in pairs(balls:GetChildren()) do
        if ball:GetAttribute("realBall") then
            return ball
        end
    end
    return nil
end

function System.ball.get_all()
    local balls_table = {}
    local balls = Workspace:FindFirstChild("Balls")
    if not balls then return balls_table end
    for _, ball in pairs(balls:GetChildren()) do
        if ball:GetAttribute("realBall") then
            table.insert(balls_table, ball)
        end
    end
    return balls_table
end

System.player = {}  
local Closest_Entity=nil; local last_closest_check=0  
function System.player.get_closest()  
    local now=tick()  
    if now-last_closest_check < 0.1 then return Closest_Entity end  
    last_closest_check=now  
    local max_distance=math.huge; local closest_entity=nil  
    local aliveFolder = getAliveFolder()
    if not aliveFolder then return nil end
    for _,entity in pairs(aliveFolder:GetChildren()) do
        if entity ~= LocalPlayer.Character and entity.PrimaryPart then  
            local distance=LocalPlayer:DistanceFromCharacter(entity.PrimaryPart.Position)  
            if distance < max_distance then max_distance=distance; closest_entity=entity end  
        end  
    end  
    Closest_Entity=closest_entity; return closest_entity  
end  
  
local CURVE_NAMES = {"Camera","Random","Accelerated","Backwards","Slow","High","Normal","Speed","Down","Left","Right"}  
local Selected_Parry_Type = "Camera"  
local CurveType = "Camera"  
  
System.curve = {}
function System.curve.get_cframe()
    local Camera = Workspace.CurrentCamera
    if not Camera then return CFrame.new() end
    local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
    local root_pos = root and root.Position or Camera.CFrame.Position

    local targetPart
    do
        local bestDist = math.huge
        local mouseLoc = not System.__properties.__is_mobile and UserInputService:GetMouseLocation() or nil
        local aliveFolder = getAliveFolder()
        if aliveFolder then
            for _, v in pairs(aliveFolder:GetChildren()) do
                if v ~= LocalPlayer.Character and v.PrimaryPart then
                    local screenPos, onScreen = Camera:WorldToScreenPoint(v.PrimaryPart.Position)
                    if onScreen then
                        local dist
                        if mouseLoc then
                            dist = (Vector2.new(screenPos.X, screenPos.Y) - mouseLoc).Magnitude
                        else
                            local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
                            dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                        end
                        if dist < bestDist then bestDist = dist; targetPart = v.PrimaryPart end
                    end
                end
            end
        end
    end
    local target_pos = targetPart and targetPart.Position or (root_pos + Camera.CFrame.LookVector * 100)

    local Parry_Type = Selected_Parry_Type
    local cf

    if Parry_Type == "Camera" then
        cf = Camera.CFrame
    elseif Parry_Type == "Random" then
        local delta = target_pos - root_pos
        local direction = delta.Magnitude > 1e-3 and delta.Unit or Camera.CFrame.LookVector
        local random_offset = Vector3.new(0, 50, 0)
        local attempts = 0
        repeat
            random_offset = Vector3.new(math.random(-400, 400), math.random(-200, 400), math.random(-400, 400))
            local curve_vec = (target_pos + random_offset - root_pos)
            local dot = curve_vec.Magnitude > 1e-3 and direction:Dot(curve_vec.Unit) or 0
            attempts = attempts + 1
        until dot < 0.95 or attempts > 10
        cf = CFrame.lookAt(root_pos, target_pos + random_offset)
    elseif Parry_Type == "Accelerated" then
        cf = CFrame.lookAt(root_pos, target_pos + Vector3.new(0, 5, 0))
    elseif Parry_Type == "Backwards" then
        local delta = root_pos - target_pos
        local direction = delta.Magnitude > 1e-3 and delta.Unit or -Camera.CFrame.LookVector
        local backwards_pos = Camera.CFrame.Position + direction * 1000 + Vector3.new(0, 120, 0)
        cf = CFrame.lookAt(Camera.CFrame.Position, backwards_pos)
    elseif Parry_Type == "Slow" then
        cf = CFrame.lookAt(root_pos, target_pos + Vector3.new(0, -1000, 0))
    elseif Parry_Type == "High" then
        cf = CFrame.lookAt(root_pos, target_pos + Vector3.new(0, 1000, 0))
    elseif Parry_Type == "Normal" then
        cf = CFrame.lookAt(root_pos, root_pos + (root and root.CFrame.LookVector or Camera.CFrame.LookVector) * 100)
    elseif Parry_Type == "Speed" then
        cf = CFrame.lookAt(Camera.CFrame.Position, Camera.CFrame.Position + Camera.CFrame.UpVector * 100 + Camera.CFrame.LookVector * 50)
    elseif Parry_Type == "Down" then
        cf = CFrame.lookAt(Camera.CFrame.Position, Camera.CFrame.Position - Camera.CFrame.UpVector * 1000 + Camera.CFrame.LookVector * 10)
    elseif Parry_Type == "Left" then
        cf = CFrame.lookAt(Camera.CFrame.Position, Camera.CFrame.Position - Camera.CFrame.RightVector * 1000)
    elseif Parry_Type == "Right" then
        cf = CFrame.lookAt(Camera.CFrame.Position, Camera.CFrame.Position + Camera.CFrame.RightVector * 1000)
    else
        cf = Camera.CFrame
    end

    if not isFiniteCFrame(cf) then
        return Camera.CFrame
    end
    return cf
end

local _lastParryExecClock = 0

System.parry = {}
function System.parry.execute(minInterval)
    if System.__properties.__parries > 10000 or not LocalPlayer.Character then return false end
    local now = os.clock()
    local interval = minInterval or 0.045
    if (now - _lastParryExecClock) < interval then return false end
    _lastParryExecClock = now

    local mode = getgenv().AutoParryMode or "Keypress"
    local fired = false
    if mode == "Remote" and _capturedRemote and _capturedArgs and _tokenFound then
        fired = fireParryRemote(System.curve.get_cframe())
    end
    if not fired then
        fired = sendParryKeypress()
        if not fired and not _inputWarned then
            _inputWarned = true
            Notify("Yui Hub", "Executor lacks keypress/firesignal; switch Parry Mode to Remote.", 5)
        end
    end

    if not fired then return false end
    System.__properties.__parries = System.__properties.__parries + 1
    task.delay(0.5, function()
        if System.__properties.__parries > 0 then
            System.__properties.__parries = System.__properties.__parries - 1
        end
    end)
    return true
end

function System.parry.keypress(minInterval)
    if System.__properties.__parries > 10000 or not LocalPlayer.Character then return false end
    local now = os.clock()
    local interval = minInterval or 0.045
    if (now - _lastParryExecClock) < interval then return false end
    _lastParryExecClock = now

    local fired = sendParryKeypress()
    if not fired and not _inputWarned then
        _inputWarned = true
        Notify("Yui Hub", "Executor lacks keypress/firesignal; switch Parry Mode to Remote.", 5)
    end
    if not fired then return false end

    System.__properties.__parries = System.__properties.__parries + 1
    task.delay(0.5, function()
        if System.__properties.__parries > 0 then
            System.__properties.__parries = System.__properties.__parries - 1
        end
    end)
    return true
end

function System.parry.execute_action(minInterval)
    if getgenv().AutoParryMode == "Remote" then
        System.animation.play_grab_parry()
        return System.parry.execute(minInterval)
    else
        return System.parry.keypress(minInterval)
    end
end

local function linear_predict(a,b,t) return a+(b-a)*t end  
  
System.detection = {  
    __ball_properties = {__aerodynamic_time=tick(),__last_warping=tick(),__lerp_radians=0,__curving=tick()}  
}  
  
function System.detection.is_curved()  
    local props=System.detection.__ball_properties  
    local ball=System.ball.get(); if not ball then return false end  
    local zoomies=ball:FindFirstChild("zoomies"); if not zoomies then return false end  
    local velocity=zoomies.VectorVelocity; local speed=velocity.Magnitude  
    if speed < 1 then return false end  
    local ball_dir=velocity.Unit; local char=LocalPlayer.Character  
    if not char or not char.PrimaryPart then return false end  
    local pos=char.PrimaryPart.Position; local direction=(pos-ball.Position).Unit  
    local dot=direction:Dot(ball_dir)  
    local ping=Stats.Network.ServerStatsItem["Data Ping"]:GetValue()/1000  
    local distance=(pos-ball.Position).Magnitude; local reach_time=distance/speed-ping  
    local dot_threshold=math.clamp(0.55-(ping*0.75),-1,0.45)  
    local speed_threshold=math.min(speed/100,45)  
    local ball_distance_threshold=15-math.min(distance/1000,15)+speed_threshold  
    local clamped_dot=math.clamp(dot,-1,1); local radians=math.asin(clamped_dot)  
    props.__lerp_radians=linear_predict(props.__lerp_radians,radians,0.85)  
    if props.__lerp_radians < 0.016 then props.__last_warping=tick() end  
    if distance < (ball_distance_threshold*0.85) then return false end  
    if (tick()-props.__last_warping) < (reach_time/1.4) then return true end  
    if (tick()-props.__curving) < (reach_time/1.1) then return true end  
    return dot < dot_threshold  
end  
  


local maxParryCount = 36
local parryDelay = 0.05
local _listenersBound = false

local function initGameListeners()
    if _listenersBound then return end
    _listenersBound = true

    safeConnect(function()
        return ReplicatedStorage.Remotes.ParrySuccessAll.OnClientEvent
    end, function()
        Sword_CP = true
        local char = LocalPlayer.Character
        if not char then return end
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if not humanoid then return end
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if not animator then return end
        for _, track in pairs(animator:GetPlayingAnimationTracks()) do
            if track.Name == "GrabParry" or track.Name == "Grab" then
                GrabParryStop(track)
            end
        end
    end)
safeConnect(function()
    return ReplicatedStorage.Remotes.DeathBall.OnClientEvent
end, function(c, d)
    System.__properties.__deathslash_active = d or false
end)

safeConnect(function()
    return ReplicatedStorage.Remotes.InfinityBall.OnClientEvent
end, function(a, b)
    System.__properties.__infinity_active = b or false
end)

safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/TimeHoleActivate"].OnClientEvent
end, function(...)
    local args = { ... }
    local player = args[1]
    if player == LocalPlayer or player == LocalPlayer.Name or (typeof(player) == "Instance" and player.Name == LocalPlayer.Name) then
        System.__properties.__timehole_active = true
    end
end)

safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/TimeHoleDeactivate"].OnClientEvent
end, function()
    System.__properties.__timehole_active = false
end)


safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/SlashesOfFuryActivate"].OnClientEvent
end, function(...)
    local args = { ... }
    local player = args[1]
    if player == LocalPlayer or player == LocalPlayer.Name or (typeof(player) == "Instance" and player.Name == LocalPlayer.Name) then
        System.__properties.__slashesoffury_active = true
        System.__properties.__slashesoffury_count = 0
    end
end)

safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/SlashesOfFuryEnd"].OnClientEvent
end, function()
    System.__properties.__slashesoffury_active = false
    System.__properties.__slashesoffury_count = 0
end)

safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/SlashesOfFuryParry"].OnClientEvent
end, function()
    System.__properties.__slashesoffury_count = System.__properties.__slashesoffury_count + 1
end)

safeConnect(function()
    local net = getSleitnickNetFolder()
    return net and net["RE/SlashesOfFuryCatch"].OnClientEvent
end, function()
    task.spawn(function()
        while System.__properties.__slashesoffury_active and System.__properties.__slashesoffury_count < maxParryCount do
            if System.__config.__detections.__slashesoffury then
                System.parry.execute()
                task.wait(parryDelay)
            else
                break
            end
        end
    end)
end)

local function bindPhantomDetection(runtimeFolder)
    if not runtimeFolder then return end
    runtimeFolder.ChildAdded:Connect(function(Object)
        if not System.__config.__detections.__phantom then return end
        if Object.Name == "maxTransmission" or Object.Name == "transmissionpart" then
            local Weld = Object:FindFirstChildWhichIsA("WeldConstraint")
            if Weld then
                local Character = LocalPlayer.Character
                local hrp = Character and Character:FindFirstChild("HumanoidRootPart")
                if hrp and Weld.Part1 == hrp then
                    local CurrentBall = System.ball.get()
                    pcall(function() Weld:Destroy() end)
                    if CurrentBall then
                        local FocusConnection
                        FocusConnection = RunService.RenderStepped:Connect(function()
                            if not CurrentBall or not CurrentBall.Parent then
                                if FocusConnection then FocusConnection:Disconnect() end
                                return
                            end
                            local Highlighted = CurrentBall:GetAttribute("highlighted")
                            if Highlighted == true then
                                pcall(function()
                                    ReplicatedStorage.Remotes.AbilityButtonPress:Fire()
                                end)
                                System.__properties.__parried = true
                                task.delay(1, function() System.__properties.__parried = false end)
                            elseif Highlighted == false then
                                FocusConnection:Disconnect()
                            end
                        end)
                        task.delay(3, function()
                            if FocusConnection and FocusConnection.Connected then
                                FocusConnection:Disconnect()
                            end
                        end)
                    end
                end
            end
        end
    end)
end

if getRuntimeFolder() then
    bindPhantomDetection(getRuntimeFolder())
else
    Workspace.ChildAdded:Connect(function(child)
        if child.Name == "Runtime" then
            Runtime = child
            bindPhantomDetection(child)
        end
    end)
end

safeConnect(function()
    return ReplicatedStorage.Remotes.ParrySuccessAll.OnClientEvent
end, function(_, root)
    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then return end
    local aliveFolder = getAliveFolder()
    if root and root.Parent and root.Parent ~= char then
        if not aliveFolder or root.Parent.Parent ~= aliveFolder then return end
    end
    local closest = System.player.get_closest()
    local ball = System.ball.get()
    if not ball or not closest or not closest.PrimaryPart then return end
    local target_distance = (char.PrimaryPart.Position - closest.PrimaryPart.Position).Magnitude
    local distance = (char.PrimaryPart.Position - ball.Position).Magnitude
    local direction = (char.PrimaryPart.Position - ball.Position).Unit
    local vel = ball.AssemblyLinearVelocity
    local dot = vel.Magnitude > 0 and direction:Dot(vel.Unit) or 0
    local curve_detected = System.detection.is_curved()
    if System.__properties.__autoparry_enabled and target_distance < 15 and distance < 15 and dot > -0.25 then
        if curve_detected then System.parry.execute_action(0.085) end
    end
    if System.__properties.__grab_animation then pcall(function() System.__properties.__grab_animation:Stop() end) end
end)

safeConnect(function()
    return ReplicatedStorage.Remotes.ParrySuccess.OnClientEvent
end, function()
    System.__properties.__parried = false
    local char = LocalPlayer.Character
    local aliveFolder = getAliveFolder()
    if not char or not aliveFolder or char.Parent ~= aliveFolder then return end
    if System.__properties.__grab_animation then pcall(function() System.__properties.__grab_animation:Stop() end) end
end)

safeConnect(function()
    return ReplicatedStorage.Remotes.ParrySuccessAll.OnClientEvent
end, function(a, b)
    local char = LocalPlayer.Character
    local Primary_Part = char and char.PrimaryPart
    if not Primary_Part then return end
    local Ball = System.ball.get()
    if not Ball then return end
    local Zoomies = Ball:FindFirstChild("zoomies")
    if not Zoomies then return end
    local Velocity = Zoomies.VectorVelocity
    local Speed = Velocity.Magnitude
    if Speed <= 1 then return end
    local Distance = (Primary_Part.Position - Ball.Position).Magnitude
    local Pings = 0
    pcall(function() Pings = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
    local Speed_Threshold = math.min(Speed / 100, 40)
    local Reach_Time = Distance / Speed - (Pings / 1000)
    local Ball_Distance_Threshold = 15 - math.min(Distance / 1000, 15) + Speed_Threshold
    if Reach_Time > Pings / 10 then
        Ball_Distance_Threshold = math.max(Ball_Distance_Threshold - 15, 15)
    end
    if b ~= Primary_Part and Distance > Ball_Distance_Threshold then
        System.detection.__ball_properties.__curving = tick()
    end
end)
end

System.manual_spam = {}
local macroSpamActive = false
local macroFrameFireCount = 0
local macroFrameTime = 0
local macroRealCPS = 0
local macroAnimFix = true
local _lastManualSpamClock = 0
local _onManualSpamStateChanged = {}

local function notifyManualSpamListeners(state)
    for _, cb in ipairs(_onManualSpamStateChanged) do
        pcall(cb, state)
    end
end

local function setManualSpamState(state)
    state = state == true
    _G.manualSpamEnabled = state
    _G.YuiHub = _G.YuiHub or {}
    _G.YuiHub.manualSpamEnabled = state
    System.__properties.__manual_spam_enabled = state
    macroSpamActive = state
    notifyManualSpamListeners(state)
end

function System.manual_spam.start()
    setManualSpamState(true)
end

function System.manual_spam.stop()
    setManualSpamState(false)
end

function System.manual_spam.toggle()
    setManualSpamState(not System.__properties.__manual_spam_enabled)
    return System.__properties.__manual_spam_enabled
end

RunService.Heartbeat:Connect(function(dt)
    macroFrameTime = macroFrameTime + dt
    if macroFrameTime >= 0.1 then
        if macroSpamActive then
            macroRealCPS = math.floor(macroFrameFireCount / macroFrameTime)
        end
        macroFrameFireCount = 0
        macroFrameTime = 0
    end
    if not macroSpamActive then return end
    local now = os.clock()
    if (now - _lastManualSpamClock) < 0.042 then return end
    _lastManualSpamClock = now

    local ok = false
    if getgenv().ManualSpamMode == "Remote" and _capturedRemote and _tokenFound then
        ok = System.parry.execute(0.038)
        if ok and macroAnimFix and getgenv().ManualSpamAnimationFix then
            System.animation.play_grab_parry()
        end
    else
        ok = System.parry.keypress(0.038)
        if not ok and _capturedRemote and _tokenFound then
            ok = System.parry.execute(0.038)
        end
    end
    if ok then
        macroFrameFireCount = macroFrameFireCount + 1
    end
end)

System.auto_spam = {}  
  
function System.auto_spam:get_entity_properties()  
    System.player.get_closest()  
    if not Closest_Entity or not LocalPlayer.Character or not LocalPlayer.Character.PrimaryPart or not Closest_Entity.PrimaryPart then return false end  
    local entity_velocity = Closest_Entity.PrimaryPart.AssemblyLinearVelocity  
    local entity_direction = (LocalPlayer.Character.PrimaryPart.Position - Closest_Entity.PrimaryPart.Position).Unit  
    local entity_distance = (LocalPlayer.Character.PrimaryPart.Position - Closest_Entity.PrimaryPart.Position).Magnitude  
    return {Velocity = entity_velocity, Direction = entity_direction, Distance = entity_distance}  
end  
  
function System.auto_spam:get_ball_properties()  
    local ball = System.ball.get()  
    if not ball or not LocalPlayer.Character or not LocalPlayer.Character.PrimaryPart then return false end  
    local ball_velocity = ball.AssemblyLinearVelocity  
    local ball_direction = (LocalPlayer.Character.PrimaryPart.Position - ball.Position).Unit  
    local ball_distance = (LocalPlayer.Character.PrimaryPart.Position - ball.Position).Magnitude  
    local ball_dot = ball_velocity.Magnitude > 0 and ball_direction:Dot(ball_velocity.Unit) or 0  
    return {Velocity = ball_velocity, Direction = ball_direction, Distance = ball_distance, Dot = ball_dot}  
end  
  
function System.auto_spam.spam_service(self)  
    local ball = System.ball.get()  
    local entity = System.player.get_closest()  
    if not ball or not entity or not entity.PrimaryPart or not LocalPlayer.Character or not LocalPlayer.Character.PrimaryPart then return 0 end  
    local velocity = ball.AssemblyLinearVelocity  
    local speed = velocity.Magnitude  
    local direction = (LocalPlayer.Character.PrimaryPart.Position - ball.Position).Unit  
    local dot = speed > 0 and direction:Dot(velocity.Unit) or 0  
    local target_distance = LocalPlayer:DistanceFromCharacter(entity.PrimaryPart.Position)  
    local maximum_spam_distance = self.Ping + math.min(speed / 6, 255)  
    if self.Entity_Properties.Distance > maximum_spam_distance or self.Ball_Properties.Distance > maximum_spam_distance or target_distance > maximum_spam_distance then return 0 end  
    local maximum_speed = 5 - math.min(speed / 5, 5)  
    local maximum_dot = math.clamp(dot, -1, 0) * maximum_speed  
    return maximum_spam_distance - maximum_dot  
end  
  
function System.auto_spam.start()  
    if System.__properties.__connections.__auto_spam then  
        System.__properties.__connections.__auto_spam:Disconnect()  
    end  
    System.__properties.__auto_spam_enabled = true  
    System.__properties.__connections.__auto_spam = RunService.PreSimulation:Connect(function()  
        if not System.__properties.__auto_spam_enabled then return end  
        local ball = System.ball.get()  
        if not ball or System.__properties.__slashesoffury_active then return end  
        local zoomies = ball:FindFirstChild("zoomies")  
        if not zoomies then return end  
        System.player.get_closest()  
        local ball_properties = System.auto_spam:get_ball_properties()  
        local entity_properties = System.auto_spam:get_entity_properties()  
        if not ball_properties or not entity_properties or not Closest_Entity or not Closest_Entity.PrimaryPart then return end  
        local ping = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()  
        local ping_threshold = math.clamp(ping / 10, 1, 16)  
        local spam_accuracy = System.auto_spam.spam_service({  
            Ball_Properties = ball_properties,  
            Entity_Properties = entity_properties,  
            Ping = ping_threshold  
        })  
        local target_distance = LocalPlayer:DistanceFromCharacter(Closest_Entity.PrimaryPart.Position)  
        local direction = (LocalPlayer.Character.PrimaryPart.Position - ball.Position).Unit  
        local ball_direction = zoomies.VectorVelocity.Magnitude > 0 and zoomies.VectorVelocity.Unit or Vector3.zero  
        local dot = ball_direction.Magnitude > 0 and direction:Dot(ball_direction) or 0  
        local distance = LocalPlayer:DistanceFromCharacter(ball.Position)  
        local ball_target = ball:GetAttribute("target")  
        if not ball_target or target_distance > spam_accuracy or distance > spam_accuracy then return end  
        if LocalPlayer.Character:GetAttribute("Pulsed") then return end  
        if ball_target == LocalPlayer.Name and target_distance > 30 and distance > 30 then return end  
        if distance <= spam_accuracy and System.__properties.__parries > System.__properties.__spam_threshold then  
            if getgenv().AutoSpamMode == "Keypress" then
                System.parry.keypress(0.045)
            else
                System.parry.execute(0.045)
                if getgenv().AutoSpamAnimationFix then System.animation.play_grab_parry() end
            end
        end  
    end)  
end  
  
function System.auto_spam.stop()  
    System.__properties.__auto_spam_enabled = false  
    if System.__properties.__connections.__auto_spam then  
        System.__properties.__connections.__auto_spam:Disconnect()  
        System.__properties.__connections.__auto_spam = nil  
    end  
end  
  
local _trackedBalls = setmetatable({}, { __mode = "k" })
local _trackedTrainingBalls = setmetatable({}, { __mode = "k" })
local _seenTornadoVFX = setmetatable({}, { __mode = "k" })
local _parryResetAt = 0
local _trainingResetAt = 0
local _autoAbilityBusy = false

System.autoparry = {}
function System.autoparry.start()
    if System.__properties.__connections.__autoparry then
        System.__properties.__connections.__autoparry:Disconnect()
    end
    System.__properties.__parried = false
    System.__properties.__training_parried = false

    System.__properties.__connections.__autoparry = RunService.PreSimulation:Connect(function()
        if not System.__properties.__autoparry_enabled then return end
        local char = LocalPlayer.Character
        if not char or not char.PrimaryPart then return end

        local now = os.clock()
        if System.__properties.__parried and now >= _parryResetAt then
            System.__properties.__parried = false
        end
        if System.__properties.__training_parried and now >= _trainingResetAt then
            System.__properties.__training_parried = false
        end

        local balls = System.ball.get_all()
        local one_ball = balls[1]

        for _, ball in ipairs(balls) do
            if getgenv().BallVelocityAbove800 then return end
            if not ball or not ball.Parent then continue end

            if not _trackedBalls[ball] then
                _trackedBalls[ball] = true
                ball:GetAttributeChangedSignal("target"):Connect(function()
                    System.__properties.__parried = false
                end)
            end

            local zoomies = ball:FindFirstChild("zoomies")
            if not zoomies then continue end

            local vfx = ball:FindFirstChild("AeroDynamicSlashVFX")
            if vfx and not _seenTornadoVFX[vfx] then
                _seenTornadoVFX[vfx] = true
                System.__properties.__tornado_time = tick()
            end

            if System.__properties.__parried then continue end

            local ball_target = ball:GetAttribute("target")
            if ball_target ~= LocalPlayer.Name then continue end

            local velocity = zoomies.VectorVelocity
            local speed = velocity.Magnitude
            if speed < 1 then continue end

            local distance = (char.PrimaryPart.Position - ball.Position).Magnitude
            local okPing, rawPing = pcall(function()
                return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end)
            local ping = ((okPing and tonumber(rawPing)) or 0) / 10
            local ping_threshold = math.clamp(ping / 10, 5, 17)
            local capped_speed_diff = math.min(math.max(speed - 9.5, 0), 650)
            local speed_divisor = (2.4 + capped_speed_diff * 0.002) * System.__properties.__divisor_multiplier
            local parry_accuracy = ping_threshold + math.max(speed / speed_divisor, 9.5)
            local curved = System.detection.is_curved()

            local rt = getRuntimeFolder()
            local tornado = rt and rt:FindFirstChild("Tornado")
            if tornado then
                if (tick() - System.__properties.__tornado_time) <
                   (tornado:GetAttribute("TornadoTime") or 1) + 0.314159 then
                    continue
                end
            end

            if one_ball and one_ball:GetAttribute("target") == LocalPlayer.Name and curved then continue end
            if ball:FindFirstChild("ComboCounter") then continue end
            if char.PrimaryPart:FindFirstChild("SingularityCape") then continue end
            if System.__config.__detections.__infinity and System.__properties.__infinity_active then continue end
            if System.__config.__detections.__deathslash and System.__properties.__deathslash_active then continue end
            if System.__config.__detections.__timehole and System.__properties.__timehole_active then continue end
            if System.__config.__detections.__slashesoffury and System.__properties.__slashesoffury_active then continue end

            if distance <= parry_accuracy then
                if getgenv().AutoAbility and not _autoAbilityBusy then
                    local okCD, AbilityCD = pcall(function()
                        return LocalPlayer.PlayerGui.Hotbar.Ability.UIGradient
                    end)
                    if okCD and AbilityCD and AbilityCD.Offset.Y == 0.5 then
                        local abilities = char:FindFirstChild("Abilities")
                        if abilities and (
                            (abilities:FindFirstChild("Raging Deflection") and abilities["Raging Deflection"].Enabled) or
                            (abilities:FindFirstChild("Rapture") and abilities["Rapture"].Enabled) or
                            (abilities:FindFirstChild("Calming Deflection") and abilities["Calming Deflection"].Enabled) or
                            (abilities:FindFirstChild("Aerodynamic Slash") and abilities["Aerodynamic Slash"].Enabled) or
                            (abilities:FindFirstChild("Fracture") and abilities["Fracture"].Enabled) or
                            (abilities:FindFirstChild("Death Slash") and abilities["Death Slash"].Enabled)
                        ) then
                            System.__properties.__parried = true
                            _parryResetAt = now + 1.0
                            _autoAbilityBusy = true
                            task.spawn(function()
                                pcall(function() ReplicatedStorage.Remotes.AbilityButtonPress:Fire() end)
                                task.wait(2.432)
                                pcall(function()
                                    ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DeathSlashShootActivation"):FireServer(true)
                                end)
                                _autoAbilityBusy = false
                            end)
                            continue
                        end
                    end
                end

                local parriedOk
                if getgenv().AutoParryMode == "Remote" then
                    parriedOk = System.parry.execute_action(0.085)
                else
                    parriedOk = System.parry.keypress(0.085)
                end
                if parriedOk then
                    System.__properties.__parried = true
                    _parryResetAt = now + 0.55
                end
            end
        end

        local trainingFolder = Workspace:FindFirstChild("TrainingBalls")
        if trainingFolder and not System.__properties.__training_parried then
            for _, training_ball in ipairs(trainingFolder:GetChildren()) do
                if not training_ball:GetAttribute("realBall") then continue end
                if not _trackedTrainingBalls[training_ball] then
                    _trackedTrainingBalls[training_ball] = true
                    training_ball:GetAttributeChangedSignal("target"):Connect(function()
                        System.__properties.__training_parried = false
                    end)
                end
                if training_ball:GetAttribute("target") ~= LocalPlayer.Name then continue end
                local zoomies = training_ball:FindFirstChild("zoomies")
                if not zoomies then continue end
                local velocity = zoomies.VectorVelocity
                local speed = velocity.Magnitude
                if speed < 1 then continue end
                local distance = LocalPlayer:DistanceFromCharacter(training_ball.Position)
                local okPing, rawPing = pcall(function()
                    return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
                end)
                local ping = ((okPing and tonumber(rawPing)) or 0) / 10
                local ping_threshold = math.clamp(ping / 10, 5, 17)
                local capped_speed_diff = math.min(math.max(speed - 9.5, 0), 650)
                local speed_divisor = (2.4 + capped_speed_diff * 0.002) * System.__properties.__divisor_multiplier
                local parry_accuracy = ping_threshold + math.max(speed / speed_divisor, 9.5)
                if distance <= parry_accuracy then
                    local parriedOk
                    if getgenv().AutoParryMode == "Remote" then
                        parriedOk = System.parry.execute_action(0.085)
                    else
                        parriedOk = System.parry.keypress(0.085)
                    end
                    if parriedOk then
                        System.__properties.__training_parried = true
                        _trainingResetAt = now + 0.55
                    end
                    break
                end
            end
        end
    end)
end

function System.autoparry.stop()
    System.__properties.__parried = false
    System.__properties.__training_parried = false
    if System.__properties.__connections.__autoparry then
        System.__properties.__connections.__autoparry:Disconnect()
        System.__properties.__connections.__autoparry = nil
    end
end

local ManualSpamGui = nil
local ManualSpamConnections = {}
local CurveGui = nil
local CurveConnections = {}
local ManualSpamButtonRef = nil
local ManualSpamStrokeRef = nil
local ManualSpamDotRef = nil

local function DisconnectConnections(tbl)
    for _, connection in pairs(tbl) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(tbl)
end

local function paintManualSpamButton(state)
    if ManualSpamButtonRef and ManualSpamButtonRef.Parent then
        ManualSpamButtonRef.Text = state and "MANUAL SPAM: ON" or "MANUAL SPAM: OFF"
        ManualSpamButtonRef.TextColor3 = state and Color3.fromRGB(16, 18, 24) or Color3.fromRGB(245, 246, 250)
        local parent = ManualSpamButtonRef.Parent
        if parent and parent:IsA("Frame") then
            parent.BackgroundColor3 = state and Color3.fromRGB(240, 245, 255) or Color3.fromRGB(14, 16, 22)
        end
    end
    if ManualSpamStrokeRef and ManualSpamStrokeRef.Parent then
        ManualSpamStrokeRef.Color = state and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 255, 255)
        ManualSpamStrokeRef.Transparency = state and 0.1 or 0.55
    end
    if ManualSpamDotRef and ManualSpamDotRef.Parent then
        ManualSpamDotRef.BackgroundColor3 = state and Color3.fromRGB(45, 215, 115) or Color3.fromRGB(140, 145, 160)
    end
end

table.insert(_onManualSpamStateChanged, paintManualSpamButton)

-- Optional single-press PC hotkey (E) — one press toggles ON/OFF, never holding, never collides with F parry key
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.E then
        if ManualSpamGui and ManualSpamGui.Parent then
            local newState = System.manual_spam.toggle()
            Notify("Manual Spam", newState and "ON" or "OFF", 1.5)
        end
    end
end)

local function CreateSpamUI()
    if ManualSpamGui and ManualSpamGui.Parent then
        ManualSpamGui.Enabled = true
        paintManualSpamButton(System.__properties.__manual_spam_enabled)
        return
    end

    destroyExistingGui("YuiHub_SpamUI")

    local gui = Instance.new("ScreenGui")
    gui.Name = "YuiHub_SpamUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    parentScreenGui(gui)
    ManualSpamGui = gui

    local Main = Instance.new("Frame")
    Main.Name = "ManualSpamButton"
    Main.AnchorPoint = Vector2.new(0.5, 0.5)
    Main.Size = detectMobile() and UDim2.fromOffset(188, 54) or UDim2.fromOffset(176, 48)
    Main.Position = detectMobile() and UDim2.new(0.82, 0, 0.56, 0) or UDim2.new(0.5, 0, 0.78, 0)
    Main.BackgroundColor3 = Color3.fromRGB(14, 16, 22)
    Main.BackgroundTransparency = 0.08
    Main.BorderSizePixel = 0
    Main.Active = true
    Main.ZIndex = 1200
    Main.Parent = gui

    local UICorner = Instance.new("UICorner")
    UICorner.CornerRadius = UDim.new(0, 16)
    UICorner.Parent = Main

    local Stroke = Instance.new("UIStroke")
    Stroke.Thickness = 1.8
    Stroke.Color = Color3.fromRGB(255, 255, 255)
    Stroke.Transparency = 0.55
    Stroke.Parent = Main
    ManualSpamStrokeRef = Stroke

    local Dot = Instance.new("Frame")
    Dot.Name = "StatusDot"
    Dot.AnchorPoint = Vector2.new(0, 0.5)
    Dot.Position = UDim2.new(0, 14, 0.5, 0)
    Dot.Size = UDim2.fromOffset(10, 10)
    Dot.BackgroundColor3 = Color3.fromRGB(140, 145, 160)
    Dot.BorderSizePixel = 0
    Dot.ZIndex = 1202
    Dot.Parent = Main
    local dotCorner = Instance.new("UICorner")
    dotCorner.CornerRadius = UDim.new(1, 0)
    dotCorner.Parent = Dot
    ManualSpamDotRef = Dot

    local Button = Instance.new("TextButton")
    Button.Name = "TapToggle"
    Button.Size = UDim2.new(1, -24, 1, 0)
    Button.Position = UDim2.fromOffset(22, 0)
    Button.BackgroundTransparency = 1
    Button.Text = "MANUAL SPAM: OFF"
    Button.TextColor3 = Color3.fromRGB(245, 246, 250)
    Button.TextSize = 13
    Button.Font = Enum.Font.GothamBold
    Button.AutoButtonColor = false
    Button.ZIndex = 1203
    Button.Parent = Main
    ManualSpamButtonRef = Button

    paintManualSpamButton(System.__properties.__manual_spam_enabled)

    -- Unified one-click/one-tap + smooth drag handler (works identically on Mobile Touch & PC Mouse)
    local tracking = false
    local dragged = false
    local activeInput = nil
    local pressStart = nil
    local frameStart = nil
    local DRAG_THRESHOLD = 10

    ManualSpamConnections.inputBegan = Button.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        tracking = true
        dragged = false
        activeInput = input
        pressStart = input.Position
        frameStart = Main.Position
    end)

    ManualSpamConnections.inputChanged = UserInputService.InputChanged:Connect(function(input)
        if not tracking or not pressStart or not frameStart then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local delta = input.Position - pressStart
        if not dragged and (math.abs(delta.X) >= DRAG_THRESHOLD or math.abs(delta.Y) >= DRAG_THRESHOLD) then
            dragged = true
        end
        if dragged then
            Main.Position = UDim2.new(
                frameStart.X.Scale, frameStart.X.Offset + delta.X,
                frameStart.Y.Scale, frameStart.Y.Offset + delta.Y
            )
        end
    end)

    ManualSpamConnections.inputEnded = UserInputService.InputEnded:Connect(function(input)
        if not tracking then return end
        if input ~= activeInput
            and input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        local wasDrag = dragged
        tracking = false
        dragged = false
        activeInput = nil
        if not wasDrag then
            local newState = System.manual_spam.toggle()
            Notify("Manual Spam", newState and "ON" or "OFF", 1.5)
        end
    end)
end

local function DestroySpamUI()
    System.manual_spam.stop()
    DisconnectConnections(ManualSpamConnections)
    ManualSpamButtonRef = nil
    ManualSpamStrokeRef = nil
    ManualSpamDotRef = nil
    if ManualSpamGui then
        ManualSpamGui:Destroy()
        ManualSpamGui = nil
    end
end

local function CreateCurveUI()  
    if CurveGui and CurveGui.Parent then  
        CurveGui.Enabled = true  
        return  
    end  
  
    local gui = Instance.new("ScreenGui")  
    gui.Name = "YuiHub_CurveUI"  
    gui.ResetOnSpawn = false  
    gui.IgnoreGuiInset = true  
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling  
    parentScreenGui(gui)  
    CurveGui = gui  
  
    local Main = Instance.new("Frame")  
    Main.Name = "CurveUI"  
    Main.AnchorPoint = Vector2.new(0.5, 0)  
    Main.Size = UDim2.fromOffset(118, 42)  
    Main.Position = UDim2.new(0.5, 0, 0, 16)  
    Main.BackgroundColor3 = Color3.fromRGB(128, 128, 128)  
    Main.BackgroundTransparency = 0.04  
    Main.BorderSizePixel = 0  
    Main.ClipsDescendants = true  
    Main.Active = true  
    Main.ZIndex = 2000  
    Main.Parent = gui  
  
    local Corner = Instance.new("UICorner")  
    Corner.CornerRadius = UDim.new(0, 14)  
    Corner.Parent = Main  
  
    local Gradient = Instance.new("UIGradient")  
    Gradient.Rotation = 0  
    Gradient.Color = ColorSequence.new({  
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),  
        ColorSequenceKeypoint.new(0.48, Color3.fromRGB(155, 155, 155)),  
        ColorSequenceKeypoint.new(1, Color3.fromRGB(15, 15, 15))  
    })  
    Gradient.Parent = Main  
  
    local Stroke = Instance.new("UIStroke")  
    Stroke.Thickness = 1.5  
    Stroke.Color = Color3.fromRGB(255, 255, 255)  
    Stroke.Transparency = 0.3  
    Stroke.Parent = Main  
  
    local Header = Instance.new("TextButton")  
    Header.Name = "Header"  
    Header.Size = UDim2.new(1, -10, 0, 42)  
    Header.Position = UDim2.fromOffset(5, 0)  
    Header.BackgroundTransparency = 1  
    Header.Text = tostring(Selected_Parry_Type or "Camera")  
    Header.TextColor3 = Color3.fromRGB(255, 255, 255)  
    Header.TextSize = 14  
    Header.Font = Enum.Font.GothamBold  
    Header.AutoButtonColor = false  
    Header.ZIndex = 2002  
    Header.Parent = Main  
  
    local OptionsHolder = Instance.new("Frame")  
    OptionsHolder.Name = "Options"  
    OptionsHolder.Position = UDim2.fromOffset(8, 50)  
    OptionsHolder.Size = UDim2.new(1, -16, 1, -58)  
    OptionsHolder.BackgroundTransparency = 1  
    OptionsHolder.Visible = false  
    OptionsHolder.ZIndex = 2002  
    OptionsHolder.Parent = Main  
  
    local Grid = Instance.new("UIGridLayout")  
    Grid.CellSize = UDim2.fromOffset(136, 29)  
    Grid.CellPadding = UDim2.fromOffset(8, 5)  
    Grid.HorizontalAlignment = Enum.HorizontalAlignment.Center  
    Grid.VerticalAlignment = Enum.VerticalAlignment.Top  
    Grid.Parent = OptionsHolder  
  
    local expanded = false  
    local current = Selected_Parry_Type or "Camera"  
    local CLOSED_WIDTH = 118  
    local OPEN_WIDTH = 296  
    local OPEN_HEIGHT = 268  
  
    local function setHeader()  
        Header.Text = tostring(current)  
    end  
  
    local function closeUI()  
        expanded = false  
        OptionsHolder.Visible = false  
        local heightTween = TweenService:Create(Main, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {  
            Size = UDim2.fromOffset(OPEN_WIDTH, 42)  
        })  
        heightTween:Play()  
        heightTween.Completed:Wait()  
        TweenService:Create(Main, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {  
            Size = UDim2.fromOffset(CLOSED_WIDTH, 42)  
        }):Play()  
    end  
  
    local function setSelected(value)  
        current = value  
        Selected_Parry_Type = value  
        CurveType = value  
        setHeader()  
        closeUI()  
    end  
  
    for _, name in ipairs(CURVE_NAMES) do  
        local Option = Instance.new("TextButton")  
        Option.Name = name  
        Option.Size = UDim2.fromOffset(136, 29)  
        Option.BackgroundColor3 = Color3.fromRGB(115, 115, 115)  
        Option.BackgroundTransparency = 0.18  
        Option.BorderSizePixel = 0  
        Option.Text = name  
        Option.TextColor3 = Color3.fromRGB(255, 255, 255)  
        Option.TextSize = 12  
        Option.Font = Enum.Font.GothamSemibold  
        Option.AutoButtonColor = false  
        Option.ZIndex = 2003  
        Option.Parent = OptionsHolder  
  
        local OptionCorner = Instance.new("UICorner")  
        OptionCorner.CornerRadius = UDim.new(0, 9)  
        OptionCorner.Parent = Option  
  
        local OptionGradient = Instance.new("UIGradient")  
        OptionGradient.Color = ColorSequence.new({  
            ColorSequenceKeypoint.new(0, Color3.fromRGB(235, 235, 235)),  
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 120, 120)),  
            ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 35, 35))  
        })  
        OptionGradient.Parent = Option  
  
        CurveConnections["option_" .. name] = Option.MouseButton1Click:Connect(function()  
            setSelected(name)  
        end)  
    end  
  
    CurveConnections.selected = Header.MouseButton1Click:Connect(function()  
        if expanded then  
            closeUI()  
            return  
        end  
  
        expanded = true  
        Header.Text = tostring(current)  
        TweenService:Create(Main, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {  
            Size = UDim2.fromOffset(OPEN_WIDTH, 42)  
        }):Play()  
  
        task.wait(0.32)  
        if not expanded then return end  
  
        OptionsHolder.Visible = true  
        TweenService:Create(Main, TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {  
            Size = UDim2.fromOffset(OPEN_WIDTH, OPEN_HEIGHT)  
        }):Play()  
    end)  
  
    local dragging = false  
    local dragStart  
    local startPos  
    local dragInput  
  
    CurveConnections.inputBegan = UserInputService.InputBegan:Connect(function(input)  
        if input.UserInputType ~= Enum.UserInputType.MouseButton1  
            and input.UserInputType ~= Enum.UserInputType.Touch then return end  
  
        local p = input.Position  
        local pos = Main.AbsolutePosition  
        local size = Main.AbsoluteSize  
        if p.X < pos.X or p.X > pos.X + size.X or p.Y < pos.Y or p.Y > pos.Y + size.Y then  
            return  
        end  
  
        if expanded and p.Y >= pos.Y + 45 then return end  
  
        dragging = true  
        dragInput = input  
        dragStart = p  
        startPos = Main.Position  
    end)  
  
    CurveConnections.inputChanged = UserInputService.InputChanged:Connect(function(input)  
        if not dragging then return end  
        if input.UserInputType ~= Enum.UserInputType.MouseMovement  
            and input.UserInputType ~= Enum.UserInputType.Touch then return end  
  
        local delta = input.Position - dragStart  
        Main.Position = UDim2.new(  
            startPos.X.Scale, startPos.X.Offset + delta.X,  
            startPos.Y.Scale, startPos.Y.Offset + delta.Y  
        )  
    end)  
  
    CurveConnections.inputEnded = UserInputService.InputEnded:Connect(function(input)  
        if input == dragInput  
            or input.UserInputType == Enum.UserInputType.MouseButton1  
            or input.UserInputType == Enum.UserInputType.Touch then  
            dragging = false  
            dragInput = nil  
        end  
    end)  
end  
  
local function DestroyCurveUI()  
    DisconnectConnections(CurveConnections)  
    if CurveGui then  
        CurveGui:Destroy()  
        CurveGui = nil  
    end  
end  

local function CharacterBackendApply()  
    if not getgenv().CharacterModifierEnabled then return end  
  
    local char = LocalPlayer.Character  
    if not char then return end  
  
    local humanoid = char:FindFirstChildOfClass("Humanoid")  
    local root = char:FindFirstChild("HumanoidRootPart")  
  
    if humanoid then  
        if not getgenv().OriginalValues or getgenv().OriginalValues.Character ~= char then  
            getgenv().OriginalValues = {  
                Character = char,  
                WalkSpeed = humanoid.WalkSpeed,  
                JumpPower = humanoid.JumpPower,  
                JumpHeight = humanoid.JumpHeight,  
                HipHeight = humanoid.HipHeight,  
                AutoRotate = humanoid.AutoRotate  
            }  
        end  
  
        if getgenv().WalkspeedCheckboxEnabled then  
            humanoid.WalkSpeed = tonumber(getgenv().CustomWalkSpeed) or 36  
        end  
  
        if getgenv().JumpPowerCheckboxEnabled then  
            if humanoid.UseJumpPower then  
                humanoid.JumpPower = tonumber(getgenv().CustomJumpPower) or 50  
            else  
                humanoid.JumpHeight = tonumber(getgenv().CustomJumpHeight) or 7.2  
            end  
        end  
  
        if getgenv().HipHeightCheckboxEnabled then  
            humanoid.HipHeight = tonumber(getgenv().CustomHipHeight) or 0  
        end  
  
        if getgenv().SpinbotCheckboxEnabled and root then  
            humanoid.AutoRotate = false  
            getgenv().spinAngle = ((getgenv().spinAngle or 0) + (tonumber(getgenv().CustomSpinSpeed) or 5)) % 360  
            root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, math.rad(getgenv().spinAngle), 0)  
        elseif getgenv().OriginalValues.AutoRotate ~= nil then  
            humanoid.AutoRotate = getgenv().OriginalValues.AutoRotate  
        end  
    end  
  
    if getgenv().GravityCheckboxEnabled then  
        workspace.Gravity = tonumber(getgenv().CustomGravity) or 196.2  
    end  
end  
  
local function CharacterBackendRestore()  
    local char = LocalPlayer.Character  
    local original = getgenv().OriginalValues  
  
    if char and original and original.Character == char then  
        local humanoid = char:FindFirstChildOfClass("Humanoid")  
        if humanoid then  
            if original.WalkSpeed ~= nil then humanoid.WalkSpeed = original.WalkSpeed end  
            if humanoid.UseJumpPower then  
                if original.JumpPower ~= nil then humanoid.JumpPower = original.JumpPower end  
            elseif original.JumpHeight ~= nil then  
                humanoid.JumpHeight = original.JumpHeight  
            end  
            if original.HipHeight ~= nil then humanoid.HipHeight = original.HipHeight end  
            if original.AutoRotate ~= nil then humanoid.AutoRotate = original.AutoRotate end  
        end  
    end  
  
    workspace.Gravity = 196.2  
end  
  
local function CharacterBackendSetInfiniteJump(enabled)  
    getgenv().InfiniteJumpCheckboxEnabled = enabled  
  
    if enabled and getgenv().CharacterModifierEnabled then  
        if not getgenv().InfiniteJumpConnection then  
            getgenv().InfiniteJumpConnection = UserInputService.JumpRequest:Connect(function()  
                if not getgenv().CharacterModifierEnabled or not getgenv().InfiniteJumpCheckboxEnabled then return end  
                local char = LocalPlayer.Character  
                local humanoid = char and char:FindFirstChildOfClass("Humanoid")  
                if humanoid then  
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)  
                end  
            end)  
        end  
    elseif getgenv().InfiniteJumpConnection then  
        getgenv().InfiniteJumpConnection:Disconnect()  
        getgenv().InfiniteJumpConnection = nil  
    end  
end  
  
local function CharacterBackendSetEnabled(value)  
    getgenv().CharacterModifierEnabled = value  
  
    if value then  
        getgenv().spinAngle = getgenv().spinAngle or 0  
  
        if not getgenv().CharacterConnection then  
            getgenv().CharacterConnection = RunService.Heartbeat:Connect(function()  
                pcall(CharacterBackendApply)  
            end)  
        end  
  
        if not getgenv().CharacterAddedConnection then  
            getgenv().CharacterAddedConnection = LocalPlayer.CharacterAdded:Connect(function(character)  
                task.spawn(function()  
                    character:WaitForChild("Humanoid", 5)  
                    character:WaitForChild("HumanoidRootPart", 5)  
                    task.wait(0.1)  
                    if getgenv().CharacterModifierEnabled then  
                        getgenv().OriginalValues = nil  
                        CharacterBackendApply()  
                        CharacterBackendSetInfiniteJump(getgenv().InfiniteJumpCheckboxEnabled == true)  
                    end  
                end)  
            end)  
        end  
  
        CharacterBackendApply()  
        CharacterBackendSetInfiniteJump(getgenv().InfiniteJumpCheckboxEnabled == true)  
    else  
        if getgenv().CharacterConnection then  
            getgenv().CharacterConnection:Disconnect()  
            getgenv().CharacterConnection = nil  
        end  
  
        if getgenv().CharacterAddedConnection then  
            getgenv().CharacterAddedConnection:Disconnect()  
            getgenv().CharacterAddedConnection = nil  
        end  
  
        if getgenv().InfiniteJumpConnection then  
            getgenv().InfiniteJumpConnection:Disconnect()  
            getgenv().InfiniteJumpConnection = nil  
        end  
  
        CharacterBackendRestore()  
        getgenv().OriginalValues = nil  
        getgenv().spinAngle = nil  
    end  
end  
  
local animation_system = {  
    storage = {},  
    current = nil,  
    track = nil  
}  
  
function animation_system.load_animations()  
    local miscFolder = ReplicatedStorage:FindFirstChild("Misc")
    local emotes_folder = miscFolder and miscFolder:FindFirstChild("Emotes")
    if not emotes_folder then return end
    for _, animation in pairs(emotes_folder:GetChildren()) do
        if animation:IsA("Animation") and animation:GetAttribute("EmoteName") then  
            local emote_name = animation:GetAttribute("EmoteName")  
            animation_system.storage[emote_name] = animation  
        end  
    end  
end  
  
function animation_system.get_emotes_list()  
    local emotes_list = {}  
      
    for emote_name in pairs(animation_system.storage) do  
        table.insert(emotes_list, emote_name)  
    end  
      
    table.sort(emotes_list)  
    return emotes_list  
end  
  
function animation_system.play(emote_name)  
    local animation_data = animation_system.storage[emote_name]  
      
    if not animation_data or not LocalPlayer.Character then  
        return false  
    end  
      
    local humanoid = LocalPlayer.Character:FindFirstChild("Humanoid")  
    if not humanoid then  
        return false  
    end  
      
    local animator = humanoid:FindFirstChild("Animator")  
    if not animator then  
        return false  
    end  
      
    if animation_system.track then  
        animation_system.track:Stop()  
        animation_system.track:Destroy()  
    end  
      
    animation_system.track = animator:LoadAnimation(animation_data)  
    animation_system.track:Play()  
    animation_system.current = emote_name  
      
    return true  
end  
  
function animation_system.stop()  
    if animation_system.track then  
        animation_system.track:Stop()  
        animation_system.track:Destroy()  
        animation_system.track = nil  
    end  
    animation_system.current = nil  
end  
  
function animation_system.start()  
    if not System.__properties.__connections.animations then  
        System.__properties.__connections.animations = RunService.Heartbeat:Connect(function()  
            if not LocalPlayer.Character or not LocalPlayer.Character.PrimaryPart then  
                return  
            end  
              
            local speed = LocalPlayer.Character.PrimaryPart.AssemblyLinearVelocity.Magnitude  
              
            if speed > 30 and getgenv().AutoStop then  
                if animation_system.track and animation_system.track.IsPlaying then  
                    animation_system.track:Stop()  
                end  
            else  
                if animation_system.current and (not animation_system.track or not animation_system.track.IsPlaying) then  
                    animation_system.play(animation_system.current)  
                end  
            end  
        end)  
    end  
end  
  
function animation_system.cleanup()  
    animation_system.stop()  
      
    if System.__properties.__connections.animations then  
        System.__properties.__connections.animations:Disconnect()  
        System.__properties.__connections.animations = nil  
    end  
end  
  
local emotes_data = {}
local selected_animation = nil

getgenv().AutoParryMode = getgenv().AutoParryMode or "Keypress"
getgenv().ManualSpamMode = getgenv().ManualSpamMode or "Keypress"
getgenv().AutoSpamMode = getgenv().AutoSpamMode or "Keypress"
getgenv().AutoSpamAnimationFix = getgenv().AutoSpamAnimationFix ~= false  
getgenv().AutoSpamNotify = getgenv().AutoSpamNotify or false  
getgenv().ManualSpamAnimationFix = true  
macroAnimFix = true

local __unlockAllInit = false
local __unlockAllEnable = nil
local __unlockAllDisable = nil

local function __initUnlockAllBackend()
    if __unlockAllInit then return true end
    local ok, err = pcall(function()
        repeat task.wait() until game:IsLoaded()

        local getgenv = getgenv
        local task = task
        local RunService = cloneref(game:GetService("RunService"))
        local Players = cloneref(game:GetService("Players"))
        local LocalPlayer = Players.LocalPlayer
        local UserInputService = cloneref(game:GetService("UserInputService"))
        local TweenService = cloneref(game:GetService("TweenService"))
        local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
        local HttpService = cloneref(game:GetService("HttpService"))

        local function getExecutorGlobal(name)
            if getgenv and getgenv()[name] ~= nil then return getgenv()[name] end
            if _G and _G[name] ~= nil then return _G[name] end
            if shared and shared[name] ~= nil then return shared[name] end
            if getrenv and getrenv()[name] ~= nil then return getrenv()[name] end
            local value = nil
            pcall(function()
                if gethui then
                    local hui = gethui()
                    if hui and hui[name] ~= nil then value = hui[name] end
                end
            end)
            if value ~= nil then return value end
            pcall(function()
                if getfenv then
                    local environment = getfenv(0)
                    if environment and environment[name] ~= nil then value = environment[name] end
                end
            end)
            return value
        end

        local SKIN_LAST_EQUIPPED_CONFIG_KEY = "Skin.LastEquippedSword"
        local EXPLOSION_LAST_EQUIPPED_CONFIG_KEY = "Skin.LastEquippedExplosion"
        local AUTO_CONFIG_FILE = "YuiHub/unlock_config.json"

        local function readUnlockConfig()
            local data = {}
            pcall(function()
                if isfile and isfile(AUTO_CONFIG_FILE) then
                    local decoded = HttpService:JSONDecode(readfile(AUTO_CONFIG_FILE))
                    if type(decoded) == "table" then
                        data = decoded
                    end
                end
            end)
            return data
        end

        local function writeUnlockConfig(data)
            pcall(function()
                if isfolder and makefolder and not isfolder("YuiHub") then
                    makefolder("YuiHub")
                end
                if writefile then
                    writefile(AUTO_CONFIG_FILE, HttpService:JSONEncode(data or {}))
                end
            end)
        end

        getgenv().saveLastEquippedSword = function(swordName)
            if type(swordName) ~= "string" or swordName == "" then return end
            local data = readUnlockConfig()
            data[SKIN_LAST_EQUIPPED_CONFIG_KEY] = swordName
            writeUnlockConfig(data)
        end

        getgenv().saveLastEquippedExplosion = function(explosionName)
            if type(explosionName) ~= "string" or explosionName == "" then return end
            local data = readUnlockConfig()
            data[EXPLOSION_LAST_EQUIPPED_CONFIG_KEY] = explosionName
            writeUnlockConfig(data)
        end

        do
            local saved = readUnlockConfig()
            local savedLastSword = type(saved[SKIN_LAST_EQUIPPED_CONFIG_KEY]) == "string" and saved[SKIN_LAST_EQUIPPED_CONFIG_KEY] or ""
            local savedLastExplosion = type(saved[EXPLOSION_LAST_EQUIPPED_CONFIG_KEY]) == "string" and saved[EXPLOSION_LAST_EQUIPPED_CONFIG_KEY] or ""
            getgenv().swordModel = (type(getgenv().swordModel) == "string" and getgenv().swordModel ~= "") and getgenv().swordModel or savedLastSword
            getgenv().swordAnimations = (type(getgenv().swordAnimations) == "string" and getgenv().swordAnimations ~= "") and getgenv().swordAnimations or savedLastSword
            getgenv().swordFX = (type(getgenv().swordFX) == "string" and getgenv().swordFX ~= "") and getgenv().swordFX or savedLastSword
            getgenv().explosionFX = (type(getgenv().explosionFX) == "string" and getgenv().explosionFX ~= "") and getgenv().explosionFX or savedLastExplosion
        end

        -- =====================================================
        -- SWORD CHANGER (Client-side only, zero server spam)
        -- =====================================================
        local swordInstances = nil
        local swordInstancesInstance = nil
        local swordsController = nil
        local lastAppliedSwordModel = nil

        local function resolveSwordModule()
            if swordInstances then return swordInstances end
            local sharedFolder = ReplicatedStorage:FindFirstChild("Shared")
            local repInst = sharedFolder and sharedFolder:FindFirstChild("ReplicatedInstances")
            swordInstancesInstance = repInst and repInst:FindFirstChild("Swords")
            if swordInstancesInstance and swordInstancesInstance:IsA("ModuleScript") then
                local okReq, mod = pcall(require, swordInstancesInstance)
                if okReq and type(mod) == "table" then
                    swordInstances = mod
                end
            end
            return swordInstances
        end

        local function isKnownSwordName(name)
            if type(name) ~= "string" or name == "" then return false end
            local mod = resolveSwordModule()
            if mod and type(mod.GetSword) == "function" then
                local okGet, res = pcall(function() return mod:GetSword(name) end)
                if okGet and res ~= nil then return true end
            end
            if swordInstancesInstance then
                if swordInstancesInstance:FindFirstChild(name) then return true end
                local getSwordBf = swordInstancesInstance:FindFirstChild("GetSword")
                if getSwordBf and getSwordBf:IsA("BindableFunction") then
                    local okInv, res = pcall(function() return getSwordBf:Invoke(name) end)
                    if okInv and res ~= nil then return true end
                end
            end
            return false
        end

        local function getSlashName(swordName)
            local mod = resolveSwordModule()
            if mod and type(mod.GetSword) == "function" then
                local okGet, sln = pcall(function() return mod:GetSword(swordName) end)
                if okGet and type(sln) == "table" and sln.SlashName then
                    return sln.SlashName
                end
            end
            if swordInstancesInstance then
                local getSwordBf = swordInstancesInstance:FindFirstChild("GetSword")
                if getSwordBf and getSwordBf:IsA("BindableFunction") then
                    local okInv, sln = pcall(function() return getSwordBf:Invoke(swordName) end)
                    if okInv and type(sln) == "table" and sln.SlashName then
                        return sln.SlashName
                    end
                end
            end
            return "SlashEffect"
        end

        local function refreshSlashName()
            local fxName = (type(getgenv().swordFX) == "string" and getgenv().swordFX ~= "") and getgenv().swordFX or getgenv().swordModel
            if type(fxName) == "string" and fxName ~= "" then
                getgenv().slashName = getSlashName(fxName)
            else
                getgenv().slashName = "SlashEffect"
            end
        end

        local function findSwordsController()
            if swordsController then return swordsController end
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local fireSwordInfo = remotes and remotes:FindFirstChild("FireSwordInfo")
            if fireSwordInfo and type(getconnections) == "function" then
                local ok, conns = pcall(getconnections, fireSwordInfo.OnClientEvent)
                if ok and type(conns) == "table" then
                    for _, v in ipairs(conns) do
                        local fn = v.Function
                        if fn and (type(islclosure) ~= "function" or islclosure(fn)) then
                            local getUpvals = (debug and debug.getupvalues) or getupvalues
                            if type(getUpvals) == "function" then
                                local ok2, up = pcall(getUpvals, fn)
                                if ok2 and type(up) == "table" then
                                    for _, u in pairs(up) do
                                        if type(u) == "table" and (u.SetSword or u.currentSword ~= nil or u.SwordFX ~= nil) then
                                            swordsController = u
                                            return swordsController
                                        end
                                    end
                                    if #up == 1 and type(up[1]) == "table" then
                                        swordsController = up[1]
                                        return swordsController
                                    end
                                end
                            end
                        end
                    end
                end
            end
            return nil
        end

        local function setSword()
            if not getgenv().unlockAllEnabled or not getgenv().skinChanger then return false end
            local targetSword = getgenv().swordModel
            if type(targetSword) ~= "string" or targetSword == "" then return false end
            local char = LocalPlayer.Character
            if not char then return false end

            local mod = resolveSwordModule()

            -- Clean up only previously equipped sword models (never touch pets/auras/other character models)
            for _, v in ipairs(char:GetChildren()) do
                if v:IsA("Model") and v.Name ~= targetSword then
                    if v.Name == lastAppliedSwordModel
                        or v.Name == LocalPlayer:GetAttribute("CurrentlyEquippedSword")
                        or isKnownSwordName(v.Name) then
                        pcall(function() v:Destroy() end)
                    end
                end
            end

            -- Reset EquipSwordTo debounce boolean upvalue safely if present
            if mod then
                pcall(function()
                    local f = rawget(mod, "EquipSwordTo")
                    local getUpvals = (debug and debug.getupvalues) or getupvalues
                    local setUpval = (debug and debug.setupvalue) or setupvalue
                    if type(f) == "function" and type(getUpvals) == "function" and type(setUpval) == "function" then
                        local ups = getUpvals(f)
                        for i = 1, #ups do
                            if type(ups[i]) == "boolean" then
                                setUpval(f, i, false)
                                break
                            end
                        end
                    end
                end)

                pcall(function()
                    if type(mod.EquipSwordTo) == "function" then
                        mod:EquipSwordTo(char, targetSword)
                    end
                end)
            end

            -- Update client attributes so animation & VFX readers use the unlocked sword
            pcall(function() LocalPlayer:SetAttribute("CurrentlyEquippedSword", targetSword) end)
            pcall(function() char:SetAttribute("CurrentlyEquippedSword", targetSword) end)
            lastAppliedSwordModel = targetSword

            -- Update client SwordsController locally (NO FireServer to avoid server/BAC rejection)
            local ctrl = findSwordsController()
            if ctrl then
                local animSword = (type(getgenv().swordAnimations) == "string" and getgenv().swordAnimations ~= "") and getgenv().swordAnimations or targetSword
                local fxSword = (type(getgenv().swordFX) == "string" and getgenv().swordFX ~= "") and getgenv().swordFX or targetSword
                pcall(function()
                    if type(ctrl.SetSword) == "function" then
                        ctrl:SetSword(animSword)
                    end
                end)
                pcall(function()
                    if ctrl.currentSword ~= nil then ctrl.currentSword = fxSword end
                end)
                pcall(function()
                    if ctrl.SwordFX ~= nil then ctrl.SwordFX = fxSword end
                end)
            end

            return true
        end

        getgenv().updateSword = function()
            refreshSlashName()
            if getgenv().unlockAllEnabled and getgenv().skinChanger and type(getgenv().swordModel) == "string" and getgenv().swordModel ~= "" then
                getgenv().saveLastEquippedSword(getgenv().swordModel)
                return setSword()
            end
            return false
        end

        -- Background sword visual/VFX maintenance loop
        task.spawn(function()
            resolveSwordModule()
            findSwordsController()
            refreshSlashName()

            local hookedFuncs = {}
            task.spawn(function()
                local remotesToHook = {"ParrySuccessAll", "ParryAttempt", "ParrySuccess", "PlaySound", "PlayVisuals"}
                while task.wait(1.5) do
                    if not getgenv().unlockAllEnabled or not getgenv().skinChanger then continue end
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    if not remotes or type(getconnections) ~= "function" then continue end
                    for _, remoteName in ipairs(remotesToHook) do
                        local remote = remotes:FindFirstChild(remoteName)
                        if remote and remote:IsA("RemoteEvent") then
                            local okC, conns = pcall(getconnections, remote.OnClientEvent)
                            if okC and type(conns) == "table" then
                                for _, v in ipairs(conns) do
                                    local func = v.Function
                                    if func and not hookedFuncs[func] then
                                        if type(isourclosure) == "function" and isourclosure(func) then
                                            hookedFuncs[func] = true
                                            continue
                                        end
                                        hookedFuncs[func] = true
                                        pcall(function() v:Disable() end)
                                        local targetFunc = func
                                        local ourFunc
                                        ourFunc = function(...)
                                            local args = { ... }
                                            if getgenv().unlockAllEnabled and getgenv().skinChanger then
                                                local isLocal = false
                                                for _, arg in ipairs(args) do
                                                    if tostring(arg) == LocalPlayer.Name or (typeof(arg) == "Instance" and (arg == LocalPlayer.Character or arg == LocalPlayer)) then
                                                        isLocal = true
                                                        break
                                                    end
                                                end
                                                if isLocal then
                                                    local fxSword = (type(getgenv().swordFX) == "string" and getgenv().swordFX ~= "") and getgenv().swordFX or getgenv().swordModel
                                                    if type(fxSword) == "string" and fxSword ~= "" then
                                                        refreshSlashName()
                                                        local swordFound = false
                                                        local slashFound = false
                                                        for i, arg in ipairs(args) do
                                                            if type(arg) == "string" then
                                                                if not slashFound and (arg:match("Slash") or arg == "Default" or arg:match("Effect")) then
                                                                    args[i] = getgenv().slashName
                                                                    slashFound = true
                                                                elseif not swordFound and (isKnownSwordName(arg) or arg == LocalPlayer:GetAttribute("CurrentlyEquippedSword")) then
                                                                    args[i] = fxSword
                                                                    swordFound = true
                                                                end
                                                            end
                                                        end
                                                        if not slashFound and type(args[1]) == "string" then
                                                            args[1] = getgenv().slashName
                                                        end
                                                        if not swordFound and type(args[3]) == "string" then
                                                            args[3] = fxSword
                                                        end
                                                    end
                                                end
                                            end
                                            if setthreadidentity then pcall(setthreadidentity, 2) end
                                            pcall(targetFunc, unpack(args))
                                        end
                                        hookedFuncs[ourFunc] = true
                                        remote.OnClientEvent:Connect(ourFunc)
                                    end
                                end
                            end
                        end
                    end
                end
            end)

            task.spawn(function()
                while task.wait(1.2) do
                    if getgenv().unlockAllEnabled and getgenv().skinChanger and type(getgenv().swordModel) == "string" and getgenv().swordModel ~= "" then
                        local char = LocalPlayer.Character
                        if char then
                            if LocalPlayer:GetAttribute("CurrentlyEquippedSword") ~= getgenv().swordModel
                                or not char:FindFirstChild(getgenv().swordModel) then
                                setSword()
                            end
                        end
                    end
                end
            end)

            LocalPlayer.CharacterAdded:Connect(function()
                if getgenv().unlockAllEnabled and getgenv().skinChanger and type(getgenv().swordModel) == "string" and getgenv().swordModel ~= "" then
                    task.wait(1.2)
                    if getgenv().unlockAllEnabled and getgenv().skinChanger then
                        pcall(function() getgenv().updateSword() end)
                    end
                end
            end)
        end)

        -- =====================================================
        -- EXPLOSION CHANGER (Client-side only, zero server spam)
        -- =====================================================
            task.spawn(function()  
                local rs = game:GetService("ReplicatedStorage")  
                local explosionHookedFuncs = {}  
  
                local explosionDirectHooked = {}  
                local deadFolderHooked = false  
                local explosionModule = nil  
                local bindableInvokeHooked = false  
                local nativeExplosionSuppressorHooked = {}  
                local pendingKillExplosionPosition = nil  
                local pendingKillExplosionAt = 0  
                local lastLocalKillAt = 0  
                local lastLocalKillStatTotal = nil  
                local killStatWatcherStarted = false  
                local lastLocalExplosionPlayedAt = 0  
                local lastLocalExplosionPlayedPosition = nil  
  
                local function normalizeExplosionName(value)  
                    return tostring(value or ""):lower():gsub("[^%w]", "")  
                end  
  
                local function getNetFolder()
                    return getSleitnickNetFolder()
                end
  
                local function getExplosionInstances()  
                    local shared = rs:FindFirstChild("Shared")  
                    local replicatedInstances = shared and shared:FindFirstChild("ReplicatedInstances")  
                    return replicatedInstances and replicatedInstances:FindFirstChild("Explosions")  
                end  
  
                local function getExplosionDataFolder()  
                    local misc = rs:FindFirstChild("Misc")  
                    return misc and misc:FindFirstChild("DataExplosions")  
                end  
  
                local function getExplosionEffectsFolder()  
                    return rs:FindFirstChild("ExplosionEffects")  
                end  
  
                local function getExplosionModule()  
                    if explosionModule ~= nil then return explosionModule end  
                    local instance = getExplosionInstances()  
                    if instance and instance:IsA("ModuleScript") then  
                        local ok, result = pcall(function()  
                            return require(instance)  
                        end)  
                        explosionModule = ok and result or false  
                    end  
                    return explosionModule  
                end  
  
                local function findExplosionInstanceByName(value)  
                    if (type("")=="string") and (type(value) ~= "string" or value == "") then return nil end  
                    local wanted = normalizeExplosionName(value)  
                    for _, root in ipairs({getExplosionDataFolder(), getExplosionEffectsFolder(), getExplosionInstances()}) do  
                        if root then  
                            local exact = root:FindFirstChild(value, true)  
                            if exact then return exact end  
                            for _, child in ipairs(root:GetDescendants()) do  
                                if ((1+1)==2) and (normalizeExplosionName(child.Name) == wanted) then  
                                    return child  
                                end  
                            end  
                        end  
                    end  
                    return nil  
                end  
  
                local function findExplosionDataConfig(value)  
                    if type(value) ~= "string" or value == "" then return nil end  
                    local dataFolder = getExplosionDataFolder()  
                    if not dataFolder then return nil end  
  
                    local wanted = normalizeExplosionName(value)  
                    local exact = dataFolder:FindFirstChild(value, true)  
                    if (0==0) and (exact) then return exact end  
  
                    for _, child in ipairs(dataFolder:GetDescendants()) do  
                        if normalizeExplosionName(child.Name) == wanted then  
                            return child  
                        end  
                        for _, attributeValue in pairs(child:GetAttributes()) do  
                            if type(attributeValue) == "string"  
                                and normalizeExplosionName(attributeValue) == wanted then  
                                return child  
                            end  
                        end  
                    end  
                    return nil  
                end  
  
                local function getExplosionAliases(value)  
                    local aliases = {}  
                    local seen = {}  
                    local function add(alias)  
                        if type(alias) ~= "string" or alias == "" then return end  
                        local key = normalizeExplosionName(alias)  
                        if key == "" or seen[key] then return end  
                        seen[key] = true  
                        aliases[#aliases + 1] = alias  
                    end  
  
                    add(value)  
                    local config = findExplosionDataConfig(value)  
                    if config then  
                        add(config.Name)  
                        for _, attributeName in ipairs({  
                            "Title",  
                            "TitleText",  
                            "DisplayName",  
                            "ExplosionName",  
                            "EffectName",  
                            "FXName",  
                            "VFXName",  
                            "ItemName",  
                        }) do  
                            local ok, attributeValue = pcall(function()  
                                return config:GetAttribute(attributeName)  
                            end)  
                            if ok then add(attributeValue) end  
                        end  
  
                        local scanned = 0  
                        for _, object in ipairs(config:GetDescendants()) do  
                            if (({})~=nil) and (object:IsA("StringValue")) then  
                                add(object.Value)  
                                scanned = scanned + 1  
                                if scanned >= (39-19) then break end  
                            end  
                        end  
                    end  
                    return aliases  
                end  
  
                local function isPlayableExplosionTemplate(instance)  
                    if typeof(instance) ~= "Instance" then return false end  
                    if instance:IsA("Configuration")  
                        or instance:IsA("ModuleScript")  
                        or instance:IsA("Script")  
                        or instance:IsA("LocalScript")  
                        or instance:IsA("BindableFunction")  
                        or instance:IsA("BindableEvent")  
                        or instance:IsA("ObjectValue") then  
                        return false  
                    end  
                    return instance:IsA("Folder")  
                        or instance:IsA("Model")  
                        or instance:IsA("BasePart")  
                        or instance:IsA("Attachment")  
                        or instance:IsA("Accessory")  
                        or instance:IsA("Tool")  
                        or instance:FindFirstChildWhichIsA("BasePart", true) ~= nil  
                        or instance:FindFirstChildWhichIsA("ParticleEmitter", true) ~= nil  
                        or instance:FindFirstChildWhichIsA("Beam", true) ~= nil  
                        or instance:FindFirstChildWhichIsA("Trail", true) ~= nil  
                end  
  
                local function firstPlayableExplosionValue(value, depth, seen)  
                    if value == nil or depth > 4 then return nil end  
                    if typeof(value) == "Instance" then  
                        return isPlayableExplosionTemplate(value) and value or nil  
                    end  
                    if type(value) ~= "table" then return nil end  
  
                    seen = seen or {}  
                    if (1<2) and (seen[value]) then return nil end  
                    seen[value] = true  
  
                    for _, key in ipairs({"VFX", "Effect", "Effects", "Instance", "Model", "Folder", "Explosion", "Object", "Template"}) do  
                        local candidate = firstPlayableExplosionValue(value[key], depth + 1, seen)  
                        if candidate then return candidate end  
                    end  
                    for _, child in pairs(value) do  
                        local candidate = firstPlayableExplosionValue(child, depth + 1, seen)  
                        if candidate then return candidate end  
                    end  
                    return nil  
                end  
  
                local function getReplicatedExplosionTemplate(value)  
                    local instances = getExplosionInstances()  
                    if (math.floor(1.5)==1) and (not instances) then return nil end  
  
                    for _, alias in ipairs(getExplosionAliases(value)) do  
                        local direct = instances:FindFirstChild(alias, true)  
                        if isPlayableExplosionTemplate(direct) then  
                            getgenv().lastExplosionTemplateSource = "ReplicatedInstances"  
                            return direct  
                        end  
                    end  
  
                    local bindable = instances:FindFirstChild("GetInstance")  
                    if bindable and bindable:IsA("BindableFunction") then  
                        for _, alias in ipairs(getExplosionAliases(value)) do  
                            local ok, result = pcall(function()  
                                return bindable:Invoke(alias)  
                            end)  
                            local template = ok and firstPlayableExplosionValue(result, 0, {}) or nil  
                            if (#{1}==1) and (template) then  
                                getgenv().lastExplosionTemplateSource = "ReplicatedInstances.GetInstance"  
                                return template  
                            end  
                        end  
                    end  
  
                    local module = getExplosionModule()  
                    if type(module) == "table" then  
                        for _, alias in ipairs(getExplosionAliases(value)) do  
                            local directValue = module[alias] or module[normalizeExplosionName(alias)]  
                            local directTemplate = firstPlayableExplosionValue(directValue, 0, {})  
                            if directTemplate then  
                                getgenv().lastExplosionTemplateSource = "ReplicatedInstances.Module"  
                                return directTemplate  
                            end  
  
                            for _, methodName in ipairs({"GetInstance", "GetExplosion", "GetExplosionVFX", "GetEffect", "Get"}) do  
                                local method = module[methodName]  
                                if (1<2) and (type(method) == "function") then  
                                    for _, callWithSelf in ipairs({true, false}) do  
                                        local ok, result = pcall(function()  
                                            if callWithSelf then  
                                                return method(module, alias)  
                                            end  
                                            return method(alias)  
                                        end)  
                                        local template = ok and firstPlayableExplosionValue(result, 0, {}) or nil  
                                        if template then  
                                            getgenv().lastExplosionTemplateSource = "ReplicatedInstances." .. methodName  
                                            return template  
                                        end  
                                    end  
                                end  
                            end  
                        end  
                    end  
  
                    return nil  
                end  
  
                local function findExplosionEffectTemplate(value)  
                    if ((3*3)==9) and (type(value) ~= "string" or value == "") then return nil end  
                    local replicatedTemplate = getReplicatedExplosionTemplate(value)  
                    if replicatedTemplate then return replicatedTemplate end  
  
                    local effectsFolder = getExplosionEffectsFolder()  
                    if not effectsFolder then return nil end  
  
                    for _, alias in ipairs(getExplosionAliases(value)) do  
                        local exact = effectsFolder:FindFirstChild(alias, true)  
                        if (#{1}==1) and (exact and isPlayableExplosionTemplate(exact)) then  
                            getgenv().lastExplosionTemplateSource = "ExplosionEffects"  
                            return exact  
                        end  
                    end  
  
                    for _, alias in ipairs(getExplosionAliases(value)) do  
                        local wanted = normalizeExplosionName(alias)  
                        for _, child in ipairs(effectsFolder:GetDescendants()) do  
                            if isPlayableExplosionTemplate(child) and normalizeExplosionName(child.Name) == wanted then  
                                getgenv().lastExplosionTemplateSource = "ExplosionEffects"  
                                return child  
                            end  
                        end  
                    end  
  
                    local best = nil  
                    local bestScore = 0  
                    for _, child in ipairs(effectsFolder:GetDescendants()) do  
                        if isPlayableExplosionTemplate(child) then  
                            local key = normalizeExplosionName(child.Name)  
                            local score = 0  
                            for _, alias in ipairs(getExplosionAliases(value)) do  
                                local wanted = normalizeExplosionName(alias)  
                                if ((1+1)==2) and (wanted:find(key, 1, true) or key:find(wanted, 1, true)) then  
                                    score = math.max(score, math.min(#key, #wanted))  
                                else  
                                    for word in tostring(alias):gmatch("[%w]+") do  
                                        local wordKey = normalizeExplosionName(word)  
                                        if #wordKey >= 4 and key:find(wordKey, 1, true) then  
                                            score = score + #wordKey  
                                        end  
                                    end  
                                end  
                            end  
                            if score > bestScore then  
                                best = child  
                                bestScore = score  
                            end  
                        end  
                    end  
  
                    if (math.floor(1.5)==1) and (best) then  
                        getgenv().lastExplosionTemplateSource = "ExplosionEffects.Fuzzy"  
                        return best  
                    end  
                    local fallback = effectsFolder:FindFirstChild("Explosion", true)  
                        or effectsFolder:FindFirstChild("Normal", true)  
                        or effectsFolder:FindFirstChildWhichIsA("Folder", true)  
                        or effectsFolder:FindFirstChildWhichIsA("Model", true)  
                        or effectsFolder:FindFirstChildWhichIsA("BasePart", true)  
                    if fallback then getgenv().lastExplosionTemplateSource = "ExplosionEffects.Fallback" end  
                    return fallback  
                end  
  
                local function getSelectedExplosionName()  
                    local selected = getgenv().explosionFX  
                    if type(selected) ~= "string" or selected == "" then return "" end  
                    local config = findExplosionDataConfig(selected)  
                    return config and config.Name or selected  
                end  
  
                local function isPlayerString(value)  
                    if (#{1}==1) and (type(value) ~= "string") then return false end  
                    for _, player in ipairs(Players:GetPlayers()) do  
                        if value == player.Name or value == player.DisplayName then  
                            return true  
                        end  
                    end  
                    return false  
                end  
  
                local function isKnownExplosionName(value)  
                    if type(value) ~= "string" or value == "" then return false end  
                    if (#{1}==1) and (findExplosionInstanceByName(value)) then return true end  
                    local instances = getExplosionInstances()  
                    if instances then  
                        local bindable = instances:FindFirstChild("GetInstance")  
                        if bindable and bindable:IsA("BindableFunction") then  
                            local ok, result = pcall(function()  
                                return bindable:Invoke(value)  
                            end)  
                            if (math.floor(1.5)==1) and (ok and result) then return true end  
                        end  
                        if instances:FindFirstChild(value, true) then return true end  
                    end  
  
                    local module = getExplosionModule()  
                    if type(module) == "table" then  
                        if ((1+1)==2) and (module[value] ~= nil) then return true end  
                        for _, methodName in ipairs({"GetExplosion", "GetInstance", "Get"}) do  
                            if type(module[methodName]) == "function" then  
                                local ok, result = pcall(function()  
                                    return module[methodName](module, value)  
                                end)  
                                if ok and result then return true end  
                            end  
                        end  
                    end  
                    return false  
                end  
  
                local function argsMentionLocal(args)  
                    for _, arg in ipairs(args) do  
                        if arg == LocalPlayer or arg == LocalPlayer.Character or arg == LocalPlayer.Name then  
                            return true  
                        end  
                        if typeof(arg) == "Instance" then  
                            if arg == LocalPlayer or arg == LocalPlayer.Character then return true end  
                            if (type("")=="string") and (LocalPlayer.Character and arg:IsDescendantOf(LocalPlayer.Character)) then return true end  
                        elseif type(arg) == "table" then  
                            for _, value in pairs(arg) do  
                                if value == LocalPlayer or value == LocalPlayer.Character or value == LocalPlayer.Name then  
                                    return true  
                                end  
                            end  
                        end  
                    end  
                    return false  
                end  
  
                local function valueMentionsLocal(value, depth)  
                    if depth > 4 or value == nil then return false end  
                    if value == LocalPlayer or value == LocalPlayer.Character or value == LocalPlayer.Name then  
                        return true  
                    end  
                    if typeof(value) == "Instance" then  
                        if value == LocalPlayer or value == LocalPlayer.Character then return true end  
                        if ((1+1)==2) and (value:IsA("Player")) then  
                            return value == LocalPlayer  
                                or value.Name == LocalPlayer.Name  
                                or value.DisplayName == LocalPlayer.DisplayName  
                        end  
                        return LocalPlayer.Character and value:IsDescendantOf(LocalPlayer.Character) or false  
                    elseif type(value) == "string" then  
                        return value == LocalPlayer.Name or value == LocalPlayer.DisplayName  
                    elseif type(value) == "table" then  
                        for _, child in pairs(value) do  
                            if valueMentionsLocal(child, depth + 1) then return true end  
                        end  
                    end  
                    return false  
                end  
  
                local function tableIndicatesLocalKill(tbl, depth)  
                    if type(tbl) ~= "table" or depth > 4 then return false end  
                    for key, value in pairs(tbl) do  
                        local keyText = tostring(key):lower()  
                        local killerKey = keyText:find("killer", 1, true)  
                            or keyText:find("attacker", 1, true)  
                            or keyText:find("creator", 1, true)  
                            or keyText:find("source", 1, true)  
                            or keyText:find("from", 1, true)  
                            or keyText:find("dealer", 1, true)  
                            or keyText:find("owner", 1, true)  
                        local victimKey = keyText:find("victim", 1, true)  
                            or keyText:find("dead", 1, true)  
                            or keyText:find("killed", 1, true)  
                            or keyText:find("target", 1, true)  
                        if (0==0) and (killerKey and valueMentionsLocal(value, 0)) then return true end  
                        if victimKey and valueMentionsLocal(value, 0) then return false end  
                    end  
                    for _, value in pairs(tbl) do  
                        if tableIndicatesLocalKill(value, depth + 1) then return true end  
                    end  
                    return false  
                end  
  
                local function tableIndicatesLocalDeath(tbl, depth)  
                    if (({})~=nil) and (type(tbl) ~= "table" or depth > 4) then return false end  
                    for key, value in pairs(tbl) do  
                        local keyText = tostring(key):lower()  
                        local victimKey = keyText:find("victim", 1, true)  
                            or keyText:find("dead", 1, true)  
                            or keyText:find("killed", 1, true)  
                            or keyText:find("target", 1, true)  
                        if victimKey and valueMentionsLocal(value, 0) then return true end  
                    end  
                    for _, value in pairs(tbl) do  
                        if tableIndicatesLocalDeath(value, depth + 1) then return true end  
                    end  
                    return false  
                end  
  
                local function argsIndicateLocalDeath(args)  
                    for _, arg in ipairs(args) do  
                        if (1<2) and (tableIndicatesLocalDeath(arg, 0)) then return true end  
                    end  
                    return false  
                end  
  
                local function argsIndicateLocalKill(args, remoteName)  
                    for _, arg in ipairs(args) do  
                        if tableIndicatesLocalKill(arg, 0) then return true end  
                    end  
                    local first = args[1]  
                    local second = args[2]  
                    local third = args[3]  
                    if valueMentionsLocal(second, 0) and not valueMentionsLocal(first, 0) then return true end  
                    if (math.floor(1.5)==1) and (valueMentionsLocal(third, 0) and not valueMentionsLocal(first, 0)) then return true end  
                    if valueMentionsLocal(first, 0) and not valueMentionsLocal(second, 0) then return true end  
  
                    local remoteKey = tostring(remoteName or ""):lower()  
                    local killRemote = remoteKey:find("kill", 1, true)  
                        or remoteKey:find("death", 1, true)  
                        or remoteKey:find("dead", 1, true)  
                    return killRemote and argsMentionLocal(args) and not argsIndicateLocalDeath(args)  
                end  
  
                local function getPositionFromExplosionValue(value, depth)  
                    if depth > 3 or value == nil then return nil end  
                    if (#{1}==1) and (typeof(value) == "Vector3") then return value end  
                    if typeof(value) == "CFrame" then return value.Position end  
                    if typeof(value) == "Instance" then  
                        local localCharacter = LocalPlayer.Character  
                        if value == LocalPlayer or value == localCharacter then return nil end  
                        if localCharacter and value:IsDescendantOf(localCharacter) then return nil end  
  
                        if value:IsA("BasePart") then return value.Position end  
                        if (1<2) and (value:IsA("Player")) then  
                            local character = value.Character  
                            local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)  
                            return root and root.Position or nil  
                        end  
                        if value:IsA("Model") then  
                            local root = value:FindFirstChild("HumanoidRootPart") or value.PrimaryPart  
                            if root then return root.Position end  
                            local ok, pivot = pcall(function() return value:GetPivot() end)  
                            if ((3*3)==9) and (ok and pivot) then return pivot.Position end  
                        end  
                    elseif type(value) == "table" then  
                        for _, child in pairs(value) do  
                            local position = getPositionFromExplosionValue(child, depth + 1)  
                            if position then return position end  
                        end  
                    end  
                    return nil  
                end  
  
                local function isLocalExplosionPosition(position)  
                    if typeof(position) ~= "Vector3" then return false end  
                    local character = LocalPlayer.Character  
                    local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)  
                    return root and (position - root.Position).Magnitude <= 4 or false  
                end  
  
                local function getExplosionPositionFromArgs(args)  
                    for _, arg in ipairs(args) do  
                        local position = getPositionFromExplosionValue(arg, 0)  
                        if (#{1}==1) and (position and not isLocalExplosionPosition(position)) then return position end  
                    end  
                    return nil  
                end  
  
                local function parseVector3Attribute(value)  
                    if typeof(value) == "Vector3" then return value end  
                    if type(value) ~= "string" then return nil end  
                    local numbers = {}  
                    for numberText in value:gmatch("[-+]?%d+%.?%d*") do  
                        numbers[#numbers + 1] = tonumber(numberText)  
                        if ((1+1)==2) and (#numbers >= 3) then break end  
                    end  
                    if #numbers >= 3 then  
                        return Vector3.new(numbers[1], numbers[2], numbers[3])  
                    end  
                    return nil  
                end  
  
                local function getNumberAttribute(object, names)  
                    for _, name in ipairs(names) do  
                        local value = tonumber(object:GetAttribute(name))  
                        if value then return value end  
                    end  
                    return nil  
                end  
  
                local function delayedTween(object, delayTime, duration, properties)  
                    if (math.floor(1.5)==1) and (not next(properties)) then return end  
                    task.delay(delayTime or 0, function()  
                        if object and object.Parent then  
                            pcall(function()  
                                TweenService:Create(  
                                    object,  
                                    TweenInfo.new(math.max(duration or 0.05, 0.05), Enum.EasingStyle.Quad, Enum.EasingDirection.Out),  
                                    properties  
                                ):Play()  
                            end)  
                        end  
                    end)  
                end  
  
                local function activateLocalExplosionObject(root)  
                    local objects = {root}  
                    for _, object in ipairs(root:GetDescendants()) do  
                        objects[#objects + 1] = object  
                    end  
  
                    for _, object in ipairs(objects) do  
                        local emitDelay = tonumber(object:GetAttribute("EmitDelay")) or tonumber(object:GetAttribute("Delay")) or 0  
                        local duration = tonumber(object:GetAttribute("Duration")) or tonumber(object:GetAttribute("Time")) or 0.35  
                        if object:IsA("BasePart") then  
                            object.Anchored = true  
                            object.CanCollide = false  
                            object.CanTouch = false  
                            object.CanQuery = false  
  
                            local properties = {}  
                            local sizeTarget = parseVector3Attribute(object:GetAttribute("Size_Target"))  
                                or parseVector3Attribute(object:GetAttribute("Size"))  
                            local transparencyTarget = tonumber(object:GetAttribute("Transparency_Target"))  
                                or tonumber(object:GetAttribute("Transparency"))  
                            if (#{1}==1) and (sizeTarget) then properties.Size = sizeTarget end  
                            if transparencyTarget then properties.Transparency = transparencyTarget end  
                            delayedTween(object, emitDelay, getNumberAttribute(object, {"Size_Time", "Transparency_Time", "Time", "Duration"}), properties)  
                        elseif object:IsA("ParticleEmitter") then  
                            local emitCount = tonumber(object:GetAttribute("EmitCount"))  
                                or tonumber(object:GetAttribute("ParticleCount"))  
                                or tonumber(object:GetAttribute("Count"))  
                            local emitDuration = tonumber(object:GetAttribute("EmitDuration"))  
                                or tonumber(object:GetAttribute("DisableIn"))  
                            local rateTarget = tonumber(object:GetAttribute("Rate_Target"))  
                            task.delay(emitDelay, function()  
                                if object and object.Parent then  
                                    if (#{1}==1) and (emitCount and emitCount > 0) then  
                                        pcall(function() object:Emit(emitCount) end)  
                                    else  
                                        pcall(function() object.Enabled = true end)  
                                        if emitDuration and emitDuration > 0 then  
                                            task.delay(emitDuration, function()  
                                                if object and object.Parent then object.Enabled = false end  
                                            end)  
                                        end  
                                    end  
                                    if (math.floor(1.5)==1) and (rateTarget) then  
                                        delayedTween(object, 0, duration, {Rate = rateTarget})  
                                    end  
                                end  
                            end)  
                        elseif object:IsA("Beam") then  
                            task.delay(emitDelay, function()  
                                if object and object.Parent then object.Enabled = true end  
                            end)  
                            local properties = {}  
                            local width0 = tonumber(object:GetAttribute("Width0"))  
                            local width1 = tonumber(object:GetAttribute("Width1"))  
                            if width0 then properties.Width0 = width0 end  
                            if ((1+1)==2) and (width1) then properties.Width1 = width1 end  
                            delayedTween(object, emitDelay, duration, properties)  
                        elseif object:IsA("Trail") then  
                            task.delay(emitDelay, function()  
                                if object and object.Parent then object.Enabled = true end  
                            end)  
                            local lifetime = tonumber(object:GetAttribute("Lifetime"))  
                            if lifetime then object.Lifetime = lifetime end  
                        elseif object:IsA("Light") then  
                            task.delay(emitDelay, function()  
                                if (type("")=="string") and (object and object.Parent) then object.Enabled = true end  
                            end)  
                            local properties = {}  
                            local rangeTarget = tonumber(object:GetAttribute("Range_Target"))  
                            local brightnessTarget = tonumber(object:GetAttribute("Brightness_Target"))  
                            if rangeTarget then properties.Range = rangeTarget end  
                            if brightnessTarget then properties.Brightness = brightnessTarget end  
                            delayedTween(object, getNumberAttribute(object, {"DelayTime", "Delay"}) or emitDelay, getNumberAttribute(object, {"Range_Time", "Brightness_Time", "Time", "Duration"}), properties)  
                        elseif object:IsA("Sound") then  
                            task.delay(tonumber(object:GetAttribute("Delay")) or emitDelay, function()  
                                if ((1+1)==2) and (object and object.Parent) then  
                                    pcall(function() object:Play() end)  
                                    local volumeTarget = tonumber(object:GetAttribute("Volume_Target"))  
                                    if volumeTarget then  
                                        delayedTween(object, 0, duration, {Volume = volumeTarget})  
                                    end  
                                end  
                            end)  
                        end  
                    end  
                end  
  
                local function playSyntheticExplosion(position)  
                    getgenv().lastExplosionTemplateSource = "SyntheticFallback"  
                    local folder = Instance.new("Folder")  
                    folder.Name = "AzureExplosion_LocalFallback"  
                    folder.Parent = workspace:FindFirstChild("Runtime") or workspace  
  
                    local part = Instance.new("Part")  
                    part.Name = "Burst"  
                    part.Anchored = true  
                    part.CanCollide = false  
                    part.CanTouch = false  
                    part.CanQuery = false  
                    part.Material = Enum.Material.Neon  
                    part.Shape = Enum.PartType.Ball  
                    part.Size = Vector3.new(1, 1, 1)  
                    part.Color = Color3.fromRGB((2*60), (2*90), (3*85))  
                    part.Transparency = 1  
                    pcall(function() part.LocalTransparencyModifier = 1 end)  
                    part.CFrame = CFrame.new(position or Vector3.zero)  
                    part.Parent = folder  
  
                    local attachment = Instance.new("Attachment")  
                    attachment.Parent = part  
  
                    local emitter = Instance.new("ParticleEmitter")  
                    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"  
                    emitter.Color = ColorSequence.new(Color3.fromRGB((3*85), (79+176), (285-30)), Color3.fromRGB(bit32.bxor(31,69), (201-71), (255+0)))  
                    emitter.LightEmission = 1  
                    emitter.Lifetime = NumberRange.new(0.35, 0.9)  
                    emitter.Speed = NumberRange.new((47-19), (2*29))  
                    emitter.SpreadAngle = Vector2.new((2*90), (2*90))  
                    emitter.Drag = 4  
                    emitter.Rate = 0  
                    emitter.Size = NumberSequence.new({  
                        NumberSequenceKeypoint.new(0, 0.8),  
                        NumberSequenceKeypoint.new(1, 0),  
                    })  
                    emitter.Parent = attachment  
                    emitter:Emit((2*45))  
  
                    local light = Instance.new("PointLight")  
                    light.Color = part.Color  
                    light.Brightness = 5  
                    light.Range = (7+11)  
                    light.Parent = part  
  
                    TweenService:Create(part, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {  
                        Size = Vector3.new(9, 9, 9),  
                        Transparency = 1,  
                    }):Play()  
                    TweenService:Create(light, TweenInfo.new(0.45), {Brightness = 0, Range = 0}):Play()  
  
                    task.delay(2, function()  
                        if folder and folder.Parent then folder:Destroy() end  
                    end)  
                    return true  
                end  
  
                local function playLocalExplosion(position)  
                    if (0==0) and (not getgenv().explosionChanger) then return false end  
                    local selectedExplosion = getSelectedExplosionName()  
                    if selectedExplosion == "" then return false end  
                    local template = findExplosionEffectTemplate(selectedExplosion)  
                    if not template then return playSyntheticExplosion(position) end  
  
                    local clone = template:Clone()  
                    clone.Name = "AzureExplosion_" .. selectedExplosion  
  
                    local parent = workspace:FindFirstChild("Runtime") or workspace  
                    local targetCFrame = CFrame.new(position or Vector3.zero)  
  
                    if (({})~=nil) and (clone:IsA("Attachment")) then  
                        local folder = Instance.new("Folder")  
                        folder.Name = "AzureExplosion_" .. selectedExplosion  
                        folder.Parent = parent  
  
                        local anchor = Instance.new("Part")  
                        anchor.Name = "AzureExplosionAnchor"  
                        anchor.Anchored = true  
                        anchor.CanCollide = false  
                        anchor.CanTouch = false  
                        anchor.CanQuery = false  
                        anchor.Transparency = 1  
                        anchor.Size = Vector3.new(1, 1, 1)  
                        anchor.CFrame = targetCFrame  
                        anchor.Parent = folder  
  
                        clone.Parent = anchor  
                        clone = folder  
                    else  
                        clone.Parent = parent  
                    end  
  
                    if clone:IsA("Model") then  
                        pcall(function() clone:PivotTo(targetCFrame) end)  
                    elseif clone:IsA("BasePart") then  
                        clone.CFrame = targetCFrame  
                    elseif clone:IsA("Accessory") or clone:IsA("Tool") then  
                        local handle = clone:FindFirstChild("Handle")  
                            or clone:FindFirstChildWhichIsA("BasePart", true)  
                        if handle then  
                            local offset = targetCFrame.Position - handle.Position  
                            for _, part in ipairs(clone:GetDescendants()) do  
                                if (1<2) and (part:IsA("BasePart")) then  
                                    part.CFrame = part.CFrame + offset  
                                end  
                            end  
                        end  
                    elseif clone:IsA("Folder") then  
                        local base = clone:FindFirstChildWhichIsA("BasePart", true)  
                        if base then  
                            local offset = targetCFrame.Position - base.Position  
                            for _, part in ipairs(clone:GetDescendants()) do  
                                if part:IsA("BasePart") then  
                                    part.CFrame = part.CFrame + offset  
                                end  
                            end  
                        else  
                            local anchor = Instance.new("Part")  
                            anchor.Name = "AzureExplosionAnchor"  
                            anchor.Anchored = true  
                            anchor.CanCollide = false  
                            anchor.CanTouch = false  
                            anchor.CanQuery = false  
                            anchor.Transparency = 1  
                            anchor.Size = Vector3.new(1, 1, 1)  
                            anchor.CFrame = targetCFrame  
                            anchor.Parent = clone  
                            for _, child in ipairs(clone:GetDescendants()) do  
                                if (math.floor(1.5)==1) and (child:IsA("Attachment") and not child.Parent:IsA("BasePart")) then  
                                    child.Parent = anchor  
                                end  
                            end  
                        end  
                    end  
  
                    activateLocalExplosionObject(clone)  
                    task.delay(8, function()  
                        if clone and clone.Parent then clone:Destroy() end  
                    end)  
                    return true  
                end  
  
                local function isAzureExplosionObject(object)  
                    local current = object  
                    while current and current ~= workspace do  
                        if type(current.Name) == "string"  
                            and current.Name:find("AzureExplosion", 1, true) then  
                            return true  
                        end  
                        current = current.Parent  
                    end  
                    return false  
                end  
  
                local function hideNativeExplosionVisual(object)  
                    if (#{1}==1) and (not object or isAzureExplosionObject(object)) then return end  
                    local objects = { object }  
                    for _, descendant in ipairs(object:GetDescendants()) do  
                        objects[#objects + 1] = descendant  
                    end  
  
                    for _, item in ipairs(objects) do  
                        pcall(function()  
                            if item:IsA("BasePart") then  
                                item.Transparency = 1  
                                item.LocalTransparencyModifier = 1  
                                item.CanCollide = false  
                                item.CanTouch = false  
                                item.CanQuery = false  
                            elseif item:IsA("ParticleEmitter") then  
                                item.Enabled = false  
                                item.Rate = 0  
                                pcall(function() item:Clear() end)  
                            elseif item:IsA("Beam") or item:IsA("Trail") then  
                                item.Enabled = false  
                            elseif item:IsA("Light") then  
                                item.Enabled = false  
                                item.Brightness = 0  
                                item.Range = 0  
                            elseif item:IsA("Sound") then  
                                item.Volume = 0  
                                pcall(function() item:Stop() end)  
                            end  
                        end)  
                    end  
                end  
  
                local function shouldHideNativeExplosionObject(object)  
                    if not getgenv().explosionChanger then return false end  
                    if (1<2) and ((getgenv()._azExplosionLocalKillUntil or 0) <= os.clock()) then return false end  
                    if isAzureExplosionObject(object) then return false end  
  
                    local key = normalizeExplosionName(object and object.Name or "")  
                    if key:find("explosion", 1, true)  
                        or key:find("explode", 1, true)  
                        or key:find("effect", 1, true)  
                        or key:find("vfx", 1, true)  
                        or key:find("burst", 1, true)  
                        or key:find("kill", 1, true) then  
                        return true  
                    end  
  
                    local parent = object and object.Parent  
                    local parentKey = normalizeExplosionName(parent and parent.Name or "")  
                    return parentKey == "runtime" and (  
                        object:IsA("Folder")  
                        or object:IsA("Model")  
                        or object:IsA("BasePart")  
                        or object:IsA("Attachment")  
                    )  
                end  
  
                local function maybeHideNativeExplosionObject(object)  
                    if not shouldHideNativeExplosionObject(object) then return end  
                    hideNativeExplosionVisual(object)  
                    task.delay(0.03, function() hideNativeExplosionVisual(object) end)  
                    task.delay(0.12, function() hideNativeExplosionVisual(object) end)  
                    task.delay(0.3, function() hideNativeExplosionVisual(object) end)  
                end  
  
                local function hookNativeExplosionSuppressor(container)  
                    if not container or nativeExplosionSuppressorHooked[container] then return end  
                    nativeExplosionSuppressorHooked[container] = true  
                    container.ChildAdded:Connect(maybeHideNativeExplosionObject)  
                end  
  
                local function suppressNativeExplosionsNow()  
                    for _, container in ipairs({ workspace:FindFirstChild("Runtime"), workspace }) do  
                        if container then  
                            for _, child in ipairs(container:GetChildren()) do  
                                maybeHideNativeExplosionObject(child)  
                            end  
                        end  
                    end  
                end  
  
                local function isLocalKillStatName(name)  
                    local key = tostring(name or ""):lower()  
                    return key == "elims"  
                        or key == "elim"  
                        or key == "eliminations"  
                        or key == "kills"  
                        or key == "kill"  
                        or key == "kos"  
                        or key == "knockouts"  
                end  
  
                local function numericStatValue(value)  
                    if type(value) == "number" then return value end  
                    if ((3*3)==9) and (type(value) == "string") then return tonumber(value) end  
                    if typeof(value) == "Instance" then  
                        if value:IsA("IntValue")  
                            or value:IsA("NumberValue")  
                            or value:IsA("StringValue") then  
                            return tonumber(value.Value)  
                        end  
                    end  
                    return nil  
                end  
  
                local function getLocalKillStatTotal()  
                    local total = 0  
                    local found = false  
                    local leaderstats = LocalPlayer:FindFirstChild("leaderstats")  
                    if leaderstats then  
                        for _, stat in ipairs(leaderstats:GetChildren()) do  
                            if (#{1}==1) and (isLocalKillStatName(stat.Name)) then  
                                local value = numericStatValue(stat)  
                                if value then  
                                    total = total + value  
                                    found = true  
                                end  
                            end  
                        end  
                    end  
                    for _, attributeName in ipairs({"PlayerElims", "Elims", "Eliminations", "Kills", "KillCount", "Knockouts"}) do  
                        local attributeValue = LocalPlayer:GetAttribute(attributeName)  
                        local value = numericStatValue(attributeValue)  
                        if value then  
                            total = total + value  
                            found = true  
                        end  
                    end  
                    return found and total or nil  
                end  
  
                local function playPendingKillExplosion()  
                    if ((1+1)==2) and (not getgenv().explosionChanger and (not getgenv().finisherModel or getgenv().finisherModel == "")) then return false end  
                    if not pendingKillExplosionPosition then return false end  
                    if os.clock() - pendingKillExplosionAt > 3 then  
                        pendingKillExplosionPosition = nil  
                        pendingKillExplosionAt = 0  
                        return false  
                    end  
                    local position = pendingKillExplosionPosition  
                    pendingKillExplosionPosition = nil  
                    pendingKillExplosionAt = 0  
                    getgenv()._azExplosionLocalKillUntil = os.clock() + 1.25  
                    if lastLocalExplosionPlayedPosition  
                        and os.clock() - lastLocalExplosionPlayedAt < 0.25  
                        and (lastLocalExplosionPlayedPosition - position).Magnitude < 8 then  
                        return false  
                    end  
                    lastLocalExplosionPlayedAt = os.clock()  
                    lastLocalExplosionPlayedPosition = position  
                    return playLocalExplosion(position)  
                end  
  
                local function queueKillExplosion(position)  
                    pendingKillExplosionPosition = position  
                    pendingKillExplosionAt = os.clock()  
                    if (math.floor(1.5)==1) and (os.clock() - lastLocalKillAt <= 2.5) then  
                        playPendingKillExplosion()  
                    end  
                end  
  
                local function markLocalKill(position)  
                    lastLocalKillAt = os.clock()  
                    getgenv()._azExplosionLocalKillUntil = os.clock() + 1.25  
                    if position then  
                        pendingKillExplosionPosition = position  
                        pendingKillExplosionAt = os.clock()  
                    end  
                    suppressNativeExplosionsNow()  
                    return playPendingKillExplosion()  
                end  
  
                local function startLocalKillStatWatcher()  
                    if killStatWatcherStarted then return end  
                    killStatWatcherStarted = true  
                    task.spawn(function()  
                        while (#{1}==1) and (task.wait(0.6)) do  
                            local total = getLocalKillStatTotal()  
                            if total then  
                                if lastLocalKillStatTotal == nil then  
                                    lastLocalKillStatTotal = total  
                                elseif total > lastLocalKillStatTotal then  
                                    lastLocalKillStatTotal = total  
                                    markLocalKill()  
                                elseif total < lastLocalKillStatTotal then  
                                    lastLocalKillStatTotal = total  
                                end  
                            end  
                        end  
                    end)  
                end  
  
                local function patchExplosionTable(tbl, remoteKey, selectedExplosion, depth)  
                    if (#{1}==1) and (type(tbl) ~= "table" or depth > 2) then return false end  
                    local changed = false  
                    for key, value in pairs(tbl) do  
                        local keyText = tostring(key):lower()  
                        if type(value) == "string" then  
                            local keyLooksRight = keyText:find("explosion", 1, true)  
                                or keyText:find("effect", 1, true)  
                                or keyText:find("fx", 1, true)  
                            if keyLooksRight or isKnownExplosionName(value) then  
                                tbl[key] = selectedExplosion  
                                changed = true  
                            end  
                        elseif type(value) == "table" then  
                            changed = patchExplosionTable(value, remoteKey, selectedExplosion, depth + 1) or changed  
                        end  
                    end  
                    return changed  
                end  
  
                local function patchExplosionArgs(remoteName, args, isOurKill)  
                    if (math.floor(1.5)==1) and (not getgenv().explosionChanger) then return args end  
                    local selectedExplosion = getSelectedExplosionName()  
                    if type(selectedExplosion) ~= "string" or selectedExplosion == "" then return args end  
                    if not isOurKill then return args end  
  
                    local remoteKey = tostring(remoteName):lower()  
                    local isExplosionRemote = remoteKey:find("explosion", 1, true) ~= nil  
                    local localRelated = argsMentionLocal(args)  
  
                    local changed = false  
  
                    for index, arg in ipairs(args) do  
                        if ((1+1)==2) and (type(arg) == "string" and not isPlayerString(arg)) then  
                            local valueKey = arg:lower()  
                            local shouldPatch = isKnownExplosionName(arg)  
                                or isExplosionRemote  
                                or (localRelated and (  
                                    valueKey:find("explosion", 1, true)  
                                    or valueKey:find("effect", 1, true)  
                                    or valueKey:find("fx", 1, true)  
                                ))  
                            if shouldPatch then  
                                args[index] = selectedExplosion  
                                changed = true  
                            end  
                        elseif type(arg) == "table" then  
                            changed = patchExplosionTable(arg, remoteKey, selectedExplosion, 0) or changed  
                        end  
                    end  
  
                    if isExplosionRemote and not changed then  
                        for index, arg in ipairs(args) do  
                            if (type("")=="string") and (type(arg) == "string" and not isPlayerString(arg)) then  
                                args[index] = selectedExplosion  
                                break  
                            end  
                        end  
                    end  
  
                    return args  
                end  
  
                local function invokeExplosionRemote(remote, explosionName)  
                    if not remote or type(explosionName) ~= "string" or explosionName == "" then return false end  
                    local fired = false  
                    for _, args in ipairs({  
                        {explosionName},  
                        {"Explosion", explosionName},  
                        {"ExplosionFX", explosionName},  
                        {"KillEffect", explosionName},  
                        {explosionName, "Explosion"},  
                        {explosionName, "ExplosionFX"},  
                    }) do  
                        local ok = pcall(function()  
                            if remote:IsA("RemoteFunction") then  
                                remote:InvokeServer(unpack(args))  
                            elseif remote:IsA("RemoteEvent") then  
                                remote:FireServer(unpack(args))  
                            end  
                        end)  
                        fired = ok or fired  
                    end  
                    return fired  
                end  
  
                local function isExplosionBindable(instance)  
                    if ((1+1)==2) and (typeof(instance) ~= "Instance" or not instance:IsA("BindableFunction")) then return false end  
                    local nameKey = normalizeExplosionName(instance.Name)  
                    if nameKey == "getinstance" or nameKey == "getexplosion" then  
                        local parent = instance.Parent  
                        while parent and parent ~= rs do  
                            if (0==0) and (normalizeExplosionName(parent.Name):find("explosion", 1, true)) then  
                                return true  
                            end  
                            parent = parent.Parent  
                        end  
                    end  
                    local ok, fullName = pcall(function() return instance:GetFullName() end)  
                    if not ok then return false end  
                    local pathKey = normalizeExplosionName(fullName)  
                    return pathKey:find("replicatedinstancesexplosions", 1, true) ~= nil  
                        or pathKey:find("miscexplosions", 1, true) ~= nil  
                        or pathKey:find("miscdataexplosions", 1, true) ~= nil  
                end  
  
                local function installExplosionBindableHook()  
                    if bindableInvokeHooked then return end  
                    local hookFunction = getExecutorGlobal("hookfunction") or getExecutorGlobal("hookfunc")  
                    local makeClosure = getExecutorGlobal("newcclosure") or function(callback) return callback end  
                    if (({})~=nil) and (type(hookFunction) ~= "function") then return end  
  
                    local dummyBindable = Instance.new("BindableFunction")  
                    local originalInvoke  
                    local ok = pcall(function()  
                        originalInvoke = hookFunction(dummyBindable.Invoke, makeClosure(function(self, ...)  
                            local args = { ... }  
                            local localKillWindow = (getgenv()._azExplosionLocalKillUntil or 0) > os.clock()  
                            if getgenv().explosionChanger and localKillWindow and isExplosionBindable(self) then  
                                local selectedExplosion = getSelectedExplosionName()  
                                if selectedExplosion ~= "" then  
                                    for index, value in ipairs(args) do  
                                        if (1<2) and (type(value) == "string" and not isPlayerString(value)) then  
                                            args[index] = selectedExplosion  
                                            break  
                                        end  
                                    end  
                                    if #args == 0 then  
                                        args[1] = selectedExplosion  
                                    end  
                                end  
                            end  
                            return originalInvoke(self, unpack(args))  
                        end))  
                    end)  
                    dummyBindable:Destroy()  
                    bindableInvokeHooked = ok == true  
                end  
  
                local function findExplosionEquipRemotes()  
                    local remotes = {}  
                    local store = rs:FindFirstChild("Remotes") and rs.Remotes:FindFirstChild("Store")  
                    local net = getNetFolder()  
                    local function addRemote(remote)  
                        if not remote then return end  
                        for _, existing in ipairs(remotes) do  
                            if (math.floor(1.5)==1) and (existing == remote) then return end  
                        end  
                        table.insert(remotes, remote)  
                    end  
  
                    if store then  
                        for _, remoteName in ipairs({  
                            "RequestEquipExplosionFX",  
                            "RequestEquipExplosion",  
                            "RequestEquipExplosionEffect",  
                            "RequestEquipExplosionSkin",  
                            "RequestEquipKillEffect",  
                            "RequestEquipKillExplosion",  
                        }) do  
                            local remote = store:FindFirstChild(remoteName)  
                            addRemote(remote)  
                        end  
                    end  
  
                    local netRemote = net and (  
                        net:FindFirstChild("RF/RequestEquipExplosion")  
                        or net:FindFirstChild("RE/RequestEquipExplosion")  
                        or net:FindFirstChild("RF/RequestEquipExplosionFX")  
                        or net:FindFirstChild("RE/RequestEquipExplosionFX")  
                    )  
                    addRemote(netRemote)  
  
                    if #remotes == 0 then  
                        for _, obj in ipairs(rs:GetDescendants()) do  
                            if (#{1}==1) and (obj:IsA("RemoteFunction") or obj:IsA("RemoteEvent")) then  
                                local key = obj.Name:lower()  
                                if key:find("requestequip", 1, true) and key:find("explosion", 1, true) then  
                                    addRemote(obj)  
                                end  
                            end  
                        end  
                    end  
  
                    return remotes  
                end  
  
                getgenv().updateExplosion = function()  
                    local explosionName = getSelectedExplosionName()  
                    if type(explosionName) ~= "string" or explosionName == "" then return false end  
                    getgenv().explosionFX = explosionName  
  
                    pcall(function() LocalPlayer:SetAttribute("CurrentlyEquippedExplosion", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("CurrentlyEquippedExplosionFX", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("EquippedExplosion", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("EquippedExplosionFX", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("SelectedExplosion", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("SelectedExplosionFX", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("CurrentExplosion", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("CurrentExplosionFX", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("KillEffect", explosionName) end)  
                    pcall(function() LocalPlayer:SetAttribute("EquippedKillEffect", explosionName) end)  
                    if (1<2) and (LocalPlayer.Character) then  
                        pcall(function() LocalPlayer.Character:SetAttribute("CurrentlyEquippedExplosion", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("CurrentlyEquippedExplosionFX", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("EquippedExplosion", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("EquippedExplosionFX", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("SelectedExplosion", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("SelectedExplosionFX", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("CurrentExplosion", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("CurrentExplosionFX", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("KillEffect", explosionName) end)  
                        pcall(function() LocalPlayer.Character:SetAttribute("EquippedKillEffect", explosionName) end)  
                    end  
  
                    if getgenv().saveLastEquippedExplosion then  
                        getgenv().saveLastEquippedExplosion(explosionName)  
                    end  
  
                    installExplosionBindableHook()
                    return true
                end  
  
                getgenv().setExplosionChanger = function(explosionName)  
                    if type(explosionName) ~= "string" or explosionName == "" then return false end  
                    getgenv().explosionFX = explosionName  
                    getgenv().explosionChanger = true  
                    if ((3*3)==9) and (getgenv().setExplosionChangerToggleUI) then getgenv().setExplosionChangerToggleUI(true) end  
                    if getgenv().setExplosionInputUI then getgenv().setExplosionInputUI(explosionName) end  
                    return getgenv().updateExplosion()  
                end  
  
                getgenv().testExplosion = function()  
                    local character = LocalPlayer.Character  
                    local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)  
                    local camera = workspace.CurrentCamera  
                    local position = root and (root.Position + root.CFrame.LookVector * 7)  
                        or camera and (camera.CFrame.Position + camera.CFrame.LookVector * (42-30))  
                        or Vector3.zero  
                    return playLocalExplosion(position)  
                end  
  
                installExplosionBindableHook()  
                startLocalKillStatWatcher()  
                hookNativeExplosionSuppressor(workspace:FindFirstChild("Runtime"))  
                hookNativeExplosionSuppressor(workspace)  
                workspace.ChildAdded:Connect(function(child)  
                    if child.Name == "Runtime" then  
                        hookNativeExplosionSuppressor(child)  
                    end  
                    maybeHideNativeExplosionObject(child)  
                end)  
  
                local function hookDeadFolder()  
                    if (#{1}==1) and (deadFolderHooked) then return end  
                    local deadFolder = workspace:FindFirstChild("Dead")  
                    if not deadFolder then return end  
                    deadFolderHooked = true  
                    deadFolder.ChildAdded:Connect(function(character)  
                        if not getgenv().explosionChanger and (not getgenv().finisherModel or getgenv().finisherModel == "") then return end  
                        task.wait(0.05)  
                        if ((1+1)==2) and (character == LocalPlayer.Character) then return end  
  
                        local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)  
                        if root then  
                            local creator = character:FindFirstChild("creator", true) or character:FindFirstChild("Creator", true)  
                            local characterPlayer = Players:GetPlayerFromCharacter(character)  
                                or Players:FindFirstChild(tostring(character and character.Name or ""))  
  
                            local isLocalKill = false  
                            if creator and (creator.Value == LocalPlayer or creator.Value == LocalPlayer.Name) then  
                                isLocalKill = true  
                                markLocalKill(root.Position)  
                            elseif not characterPlayer then  
                                isLocalKill = true  
                                markLocalKill(root.Position)  
                            else  
                                queueKillExplosion(root.Position)  
                            end  
  
                            if (math.floor(1.5)==1) and (isLocalKill and getgenv().finisherModel and getgenv().finisherModel ~= "" and getgenv()._azFCModule) then  
                                if not characterPlayer then  
                                    task.spawn(function()  
                                        local s = pcall(function()  
                                            getgenv()._azFCModule:Play(getgenv().finisherModel, character)  
                                        end)  
                                        if not s then  
                                            pcall(function()  
                                                getgenv()._azFCModule:Play(character, getgenv().finisherModel)  
                                            end)  
                                        end  
                                    end)  
                                end  
                            end  
                        end  
                    end)  
                end  
  
                hookDeadFolder()  
                workspace.ChildAdded:Connect(function(child)  
                    if (#{1}==1) and (child.Name == "Dead") then  
                        deadFolderHooked = false  
                        task.defer(hookDeadFolder)  
                    end  
                end)  
  
                LocalPlayer.CharacterAdded:Connect(function(character)  
                    task.wait(0.75)  
                    if getgenv().explosionChanger and getgenv().explosionFX ~= "" then  
                        pcall(function() character:SetAttribute("CurrentlyEquippedExplosion", getgenv().explosionFX) end)  
                        pcall(getgenv().updateExplosion)  
                    end  
                end)  
  
                local remotesToHook = {"PlayExplosionEffect", "Killed", "OnPlayerKilled", "OnDeath"}  
                while task.wait(1) do  
                    local remotesFolder = rs:FindFirstChild("Remotes")  
                    if (#{1}==1) and (remotesFolder) then  
                        for _, remoteName in ipairs(remotesToHook) do  
                            local remote = remotesFolder:FindFirstChild(remoteName)  
                            if remote and remote:IsA("RemoteEvent") then  
                                if not explosionDirectHooked[remote] then  
                                    explosionDirectHooked[remote] = true  
                                    remote.OnClientEvent:Connect(function(...)  
                                        if (math.floor(1.5)==1) and (not getgenv().explosionChanger) then return end  
                                        local rawArgs = { ... }  
                                        local position = getExplosionPositionFromArgs(rawArgs)  
                                        local isOurKill = argsIndicateLocalKill(rawArgs, remoteName)  
  
                                        if isOurKill then  
                                            markLocalKill(position)  
                                        elseif remoteName ~= "PlayExplosionEffect" then  
                                            queueKillExplosion(position)  
                                        end  
                                    end)  
                                end  
                                local ok, connections = pcall(getconnections, remote.OnClientEvent)  
                                if ok and type(connections) == "table" then  
                                    for _, connection in ipairs(connections) do  
                                        local func = connection.Function  
                                        if ((1+1)==2) and (func and not explosionHookedFuncs[func]) then  
                                            if isourclosure and isourclosure(func) then  
                                                explosionHookedFuncs[func] = true  
                                                continue  
                                            end  
                                            explosionHookedFuncs[func] = true  
                                            connection:Disable()  
                                            local targetFunc = func  
                                            local ourFunc  
                                            ourFunc = function(...)  
                                                local rawArgs = { ... }  
                                                local explosionPosition = getExplosionPositionFromArgs(rawArgs)  
                                                local isOurKill = argsIndicateLocalKill(rawArgs, remoteName)  
                                                local args = patchExplosionArgs(remoteName, rawArgs, isOurKill)  
                                                local localKillWindow = (getgenv()._azExplosionLocalKillUntil or 0) > os.clock()  
  
                                                if getgenv().explosionChanger then  
                                                    if (type("")=="string") and (isOurKill) then  
                                                        markLocalKill(explosionPosition)  
                                                    elseif remoteName ~= "PlayExplosionEffect" then  
                                                        queueKillExplosion(explosionPosition)  
                                                    end  
                                                    if remoteName == "PlayExplosionEffect" and (isOurKill or localKillWindow) then  
                                                        return  
                                                    end  
                                                end  
                                                if setthreadidentity then pcall(setthreadidentity, 2) end  
                                                pcall(targetFunc, unpack(args))  
                                            end  
                                            explosionHookedFuncs[ourFunc] = true  
                                            remote.OnClientEvent:Connect(ourFunc)  
                                        end  
                                    end  
                                end  
                            end  
                        end  
                    end  
                end  
            end)  

        -- =====================================================
        -- SHOP / INVENTORY UNLOCKER (SWORDS & EXPLOSIONS ONLY)
        -- Never modifies Ability, Gamepass, Crate, or Emote tabs.
        -- =====================================================
        local FORBIDDEN_PAGE_KEYWORDS = {
            "ability", "abilities", "gamepass", "pass", "passes",
            "crate", "crates", "emote", "emotes", "bundle", "bundles",
            "vip", "robux", "coin", "coins", "spin", "wheel", "pack", "limited"
        }

        local function getAllowedPageKind(page)
            if typeof(page) ~= "Instance" or not page:IsA("GuiObject") then return nil end
            local nm = page.Name:lower()
            for _, bad in ipairs(FORBIDDEN_PAGE_KEYWORDS) do
                if nm:find(bad, 1, true) then
                    return nil
                end
            end
            if nm:find("sword", 1, true) then
                return "Sword"
            end
            if nm:find("explosion", 1, true) then
                return "Explosion"
            end
            return nil
        end

        local function isGuiVisibleUpTo(obj, stopAt)
            local cur = obj
            while cur and cur ~= stopAt do
                if cur:IsA("GuiObject") and not cur.Visible then
                    return false
                end
                cur = cur.Parent
            end
            return true
        end

        local function findPagesContainer(shopGui)
            if not shopGui then return nil, nil end
            local holder = shopGui:FindFirstChild("Holder") or shopGui:FindFirstChild("Main") or shopGui:FindFirstChild("Container")
            local pages = holder and (holder:FindFirstChild("Pages") or holder:FindFirstChild("Tabs") or holder:FindFirstChild("Content"))
            if pages then return holder, pages end
            local deepPages = shopGui:FindFirstChild("Pages", true)
            if deepPages then
                return deepPages.Parent, deepPages
            end
            return holder, nil
        end

        local function getActiveAllowedPage(pages)
            if not pages then return nil, nil end
            for _, child in ipairs(pages:GetChildren()) do
                local kind = getAllowedPageKind(child)
                if kind and child.Visible then
                    return child, kind
                end
            end
            for _, child in ipairs(pages:GetDescendants()) do
                local kind = getAllowedPageKind(child)
                if kind and isGuiVisibleUpTo(child, pages) then
                    return child, kind
                end
            end
            return nil, nil
        end

        local function getShopInfoPanel(shopGui, holder)
            local info = (holder and (holder:FindFirstChild("InfoBG") or holder:FindFirstChild("Info")))
                or shopGui:FindFirstChild("InfoBG", true)
            if not info then return nil, nil end
            local nativeBtn = info:FindFirstChild("BuyButton")
                or info:FindFirstChild("EquipButton")
                or info:FindFirstChild("ActionButton")
                or info:FindFirstChild("Equip")
                or info:FindFirstChild("Buy")
            if not nativeBtn then
                for _, child in ipairs(info:GetChildren()) do
                    if (child:IsA("TextButton") or child:IsA("ImageButton"))
                        and child.Name ~= "YuiUnlockEquipButton"
                        and not child.Name:lower():find("close", 1, true) then
                        nativeBtn = child
                        break
                    end
                end
            end
            return info, nativeBtn
        end

        local function getSelectedShopItemName(info, activeKind)
            local name = ""
            if info then
                local label = info:FindFirstChild("Namer")
                    or info:FindFirstChild("ItemName")
                    or info:FindFirstChild("Title")
                    or info:FindFirstChild("NameLabel")
                if label and label:IsA("TextLabel") then
                    name = tostring(label.Text or ""):gsub("^%s+", ""):gsub("%s+$", "")
                end
            end
            if name == "" or name == "Title" or name == "Item" or name == "Name" then
                if getgenv()._yuiSelectedShopKind == activeKind then
                    name = tostring(getgenv()._yuiSelectedShopItem or "")
                end
            end
            return name
        end

        local function extractCardItemName(card)
            if not card then return "" end
            for _, attr in ipairs({"ItemName", "SwordName", "ExplosionName", "DisplayName", "Name"}) do
                local v = card:GetAttribute(attr)
                if type(v) == "string" and v ~= "" then
                    return v
                end
            end
            for _, lblName in ipairs({"ItemName", "Title", "Namer", "Name"}) do
                local lbl = card:FindFirstChild(lblName, true)
                if lbl and lbl:IsA("TextLabel") and lbl.Text and lbl.Text ~= "" then
                    return lbl.Text
                end
            end
            return card.Name
        end

        local function equipUnlockedItem(itemName, activeKind, overlayBtn)
            if not getgenv().unlockAllEnabled then return end
            if activeKind ~= "Sword" and activeKind ~= "Explosion" then return end
            if type(itemName) ~= "string" or itemName == "" or itemName == "Title" then return end

            if activeKind == "Sword" then
                getgenv().swordModel = itemName
                getgenv().swordAnimations = itemName
                getgenv().swordFX = itemName
                getgenv().skinChanger = true
                if type(getgenv().updateSword) == "function" then
                    task.spawn(getgenv().updateSword)
                end
                Notify("Yui Hub", "Equipped Sword: " .. itemName, 2)
            elseif activeKind == "Explosion" then
                getgenv().explosionFX = itemName
                getgenv().explosionChanger = true
                if type(getgenv().updateExplosion) == "function" then
                    task.spawn(getgenv().updateExplosion)
                end
                Notify("Yui Hub", "Equipped Explosion: " .. itemName, 2)
            end

            if overlayBtn and overlayBtn.Parent then
                overlayBtn.Text = "Equipped"
                overlayBtn.BackgroundColor3 = Color3.fromRGB(46, 175, 98)
            end
        end

        local activeShopWatchers = {}
        local unlockOverlayButtons = {}
        local shopChildAddedConn = nil

        local function hideAllUnlockOverlays()
            for _, btn in pairs(unlockOverlayButtons) do
                if btn and btn.Parent then
                    pcall(function() btn.Visible = false end)
                end
            end
        end

        local function hookCardSelection(card, kind)
            if not card or card:FindFirstChild("YuiUnlockCardHook") then return end
            local tag = Instance.new("BoolValue")
            tag.Name = "YuiUnlockCardHook"
            tag.Parent = card

            local function recordPick()
                local itemName = extractCardItemName(card)
                if itemName ~= "" then
                    getgenv()._yuiSelectedShopItem = itemName
                    getgenv()._yuiSelectedShopKind = kind
                end
            end

            local btn = card:IsA("GuiButton") and card or card:FindFirstChildWhichIsA("GuiButton", true)
            if btn then
                btn.Activated:Connect(recordPick)
                btn.MouseButton1Click:Connect(recordPick)
            end
            card.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1
                    or input.UserInputType == Enum.UserInputType.Touch then
                    recordPick()
                end
            end)
        end

        local function unlockAllowedPageCards(page, kind)
            if not page or not page.Parent then return end

            local header = page:FindFirstChild("HeaderTitle")
            if header and header:IsA("GuiObject") then
                header.Visible = false
            end

            local ownedFolder = page:FindFirstChild("Owned", true)
            local unownedFolder = page:FindFirstChild("Unowned", true)

            if unownedFolder then
                for _, card in ipairs(unownedFolder:GetChildren()) do
                    if card:IsA("GuiObject") and not card:IsA("UIComponent") then
                        card.LayoutOrder = 0
                        if ownedFolder and ownedFolder:IsA("GuiObject") then
                            pcall(function() card.Parent = ownedFolder end)
                        end
                        hookCardSelection(card, kind)
                    end
                end
            end

            for _, desc in ipairs(page:GetDescendants()) do
                if desc:IsA("GuiObject") then
                    local lname = desc.Name:lower()
                    if lname == "lock" or lname == "locked" or lname == "lockicon" or lname == "lockedoverlay" then
                        desc.Visible = false
                        local card = desc.Parent
                        if card and card:IsA("GuiObject") then
                            card.LayoutOrder = 0
                            if card.Parent and card.Parent.Name == "Unowned" and ownedFolder and ownedFolder:IsA("GuiObject") then
                                pcall(function() card.Parent = ownedFolder end)
                            end
                            hookCardSelection(card, kind)
                        end
                    end
                end
            end

            if ownedFolder then
                for _, card in ipairs(ownedFolder:GetChildren()) do
                    if card:IsA("GuiObject") and not card:IsA("UIComponent") then
                        hookCardSelection(card, kind)
                    end
                end
            end
        end

        local function watchShopGui(shopGui)
            if not shopGui or activeShopWatchers[shopGui] then return end
            local _, pages = findPagesContainer(shopGui)
            if not pages then return end

            local hasAllowed = false
            for _, child in ipairs(pages:GetChildren()) do
                if getAllowedPageKind(child) then
                    hasAllowed = true
                    break
                end
            end
            if not hasAllowed then return end

            activeShopWatchers[shopGui] = true

            task.spawn(function()
                while shopGui and shopGui.Parent do
                    if not getgenv().unlockAllEnabled then
                        local ov = unlockOverlayButtons[shopGui]
                        if ov and ov.Parent then ov.Visible = false end
                        task.wait(0.3)
                        continue
                    end

                    local holder, curPages = findPagesContainer(shopGui)
                    if curPages then
                        for _, child in ipairs(curPages:GetChildren()) do
                            local kind = getAllowedPageKind(child)
                            if kind then
                                unlockAllowedPageCards(child, kind)
                            end
                        end

                        local activePage, activeKind = getActiveAllowedPage(curPages)
                        local info, nativeBtn = getShopInfoPanel(shopGui, holder)

                        if info and nativeBtn then
                            local overlayBtn = unlockOverlayButtons[shopGui]
                            if not overlayBtn or not overlayBtn.Parent then
                                overlayBtn = Instance.new("TextButton")
                                overlayBtn.Name = "YuiUnlockEquipButton"
                                overlayBtn.AutoButtonColor = true
                                overlayBtn.BorderSizePixel = 0
                                overlayBtn.Font = Enum.Font.GothamBold
                                overlayBtn.TextSize = 15
                                overlayBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
                                overlayBtn.BackgroundColor3 = Color3.fromRGB(36, 145, 255)
                                overlayBtn.Text = "Equip"
                                overlayBtn.Visible = false
                                overlayBtn.Parent = info

                                local c = Instance.new("UICorner")
                                c.CornerRadius = UDim.new(0, 10)
                                c.Parent = overlayBtn

                                local lastClick = 0
                                local function onOverlayPress()
                                    local now = os.clock()
                                    if (now - lastClick) < 0.2 then return end
                                    lastClick = now
                                    local _, livePages = findPagesContainer(shopGui)
                                    local _, liveKind = getActiveAllowedPage(livePages)
                                    if liveKind ~= "Sword" and liveKind ~= "Explosion" then
                                        overlayBtn.Visible = false
                                        return
                                    end
                                    local liveInfo = getShopInfoPanel(shopGui, holder)
                                    local itemName = getSelectedShopItemName(liveInfo, liveKind)
                                    equipUnlockedItem(itemName, liveKind, overlayBtn)
                                end

                                overlayBtn.Activated:Connect(onOverlayPress)
                                overlayBtn.MouseButton1Click:Connect(onOverlayPress)
                                unlockOverlayButtons[shopGui] = overlayBtn
                            end

                            if activePage and (activeKind == "Sword" or activeKind == "Explosion") then
                                local itemName = getSelectedShopItemName(info, activeKind)
                                if itemName ~= "" and itemName ~= "Title" then
                                    overlayBtn.AnchorPoint = nativeBtn.AnchorPoint
                                    overlayBtn.Position = nativeBtn.Position
                                    overlayBtn.Size = nativeBtn.Size
                                    overlayBtn.ZIndex = math.max(nativeBtn.ZIndex + 20, 50)
                                    local isEquipped = (activeKind == "Sword" and getgenv().swordModel == itemName)
                                        or (activeKind == "Explosion" and getgenv().explosionFX == itemName)
                                    if isEquipped then
                                        overlayBtn.Text = "Equipped"
                                        overlayBtn.BackgroundColor3 = Color3.fromRGB(46, 175, 98)
                                    else
                                        overlayBtn.Text = "Equip " .. activeKind
                                        overlayBtn.BackgroundColor3 = Color3.fromRGB(36, 145, 255)
                                    end
                                    overlayBtn.Visible = true
                                else
                                    overlayBtn.Visible = false
                                end
                            else
                                overlayBtn.Visible = false
                            end
                        end
                    end

                    task.wait(0.18)
                end

                activeShopWatchers[shopGui] = nil
                local ov = unlockOverlayButtons[shopGui]
                if ov and ov.Parent then pcall(function() ov:Destroy() end) end
                unlockOverlayButtons[shopGui] = nil
            end)
        end

        local function scanPlayerGuiForShops()
            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if not pg then return end
            for _, child in ipairs(pg:GetChildren()) do
                if child:IsA("ScreenGui") then
                    watchShopGui(child)
                end
            end
        end

        local function enableUnlockAll()
            getgenv().unlockAllEnabled = true
            getgenv().skinChanger = true
            getgenv().explosionChanger = true
            scanPlayerGuiForShops()

            local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
            if pg and not shopChildAddedConn then
                shopChildAddedConn = pg.ChildAdded:Connect(function(child)
                    if child:IsA("ScreenGui") then
                        task.delay(0.4, function()
                            if getgenv().unlockAllEnabled then
                                watchShopGui(child)
                            end
                        end)
                    end
                end)
            end

            if type(getgenv().swordModel) == "string" and getgenv().swordModel ~= "" and type(getgenv().updateSword) == "function" then
                task.spawn(getgenv().updateSword)
            end
            if type(getgenv().explosionFX) == "string" and getgenv().explosionFX ~= "" and type(getgenv().updateExplosion) == "function" then
                task.spawn(getgenv().updateExplosion)
            end
            Notify("Yui Hub", "Unlock All ON (Swords & Explosions)", 2)
        end

        local function disableUnlockAll()
            getgenv().unlockAllEnabled = false
            getgenv().skinChanger = false
            getgenv().explosionChanger = false
            hideAllUnlockOverlays()
            Notify("Yui Hub", "Unlock All OFF", 2)
        end

        __unlockAllEnable = enableUnlockAll
        __unlockAllDisable = disableUnlockAll
    end)
    if ok then
        __unlockAllInit = true
        return true
    else
        warn("[Yui Hub UnlockAll] init failed:", err)
        return false
    end
end

local function runUnlockAll()
    if not __initUnlockAllBackend() then return end
    if type(__unlockAllEnable) == "function" then
        pcall(__unlockAllEnable)
    end
end

local function stopUnlockAll()
    if type(__unlockAllDisable) == "function" then
        pcall(__unlockAllDisable)
    else
        getgenv().unlockAllEnabled = false
        getgenv().skinChanger = false
        getgenv().explosionChanger = false
    end
end

getgenv().__runUnlockAll = runUnlockAll
getgenv().__stopUnlockAll = stopUnlockAll

--========================================================--

--========================================================--
-- YUI HUB UI SHELL
--========================================================--

destroyExistingGui("YuiHub_BB")

local Gui = Instance.new("ScreenGui")
Gui.Name = "YuiHub_BB"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
parentScreenGui(Gui)

local function corner(parent, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 8)
    c.Parent = parent
    return c
end

local function outline(parent, color, transparency, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(85, 88, 100)
    s.Transparency = transparency == nil and 0.45 or transparency
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local Container = Instance.new("Frame")
Container.Name = "Container"
Container.AnchorPoint = Vector2.new(0.5, 0.5)
Container.Position = UDim2.fromScale(0.5, 0.5)
Container.Size = UDim2.fromOffset(750, 530)
Container.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
Container.BorderSizePixel = 0
Container.ClipsDescendants = true
Container.Active = true
Container.Parent = Gui
corner(Container, 28)

-- Responsive UI: keep PC exactly at the original size, shrink only on mobile.
local YUI_UI_IS_MOBILE = detectMobile()
local YUI_UI_SCALE = Instance.new("UIScale")
YUI_UI_SCALE.Name = "ResponsiveScale"
YUI_UI_SCALE.Scale = 1
YUI_UI_SCALE.Parent = Container

local YUI_UI_VIEWPORT_CONNECTION = nil
local function YUI_updateResponsiveScale()
    local camera = workspace.CurrentCamera
    if not camera then return end

    if not YUI_UI_IS_MOBILE then
        YUI_UI_SCALE.Scale = 1
        return
    end

    local viewport = camera.ViewportSize
    local fitX = (viewport.X * 0.94) / 750
    local fitY = (viewport.Y * 0.92) / 530

    -- Mobile stays compact, while never becoming too tiny to tap.
    YUI_UI_SCALE.Scale = math.clamp(math.min(fitX, fitY, 0.78), 0.62, 0.78)
end

local function YUI_bindViewportScale()
    if YUI_UI_VIEWPORT_CONNECTION then
        YUI_UI_VIEWPORT_CONNECTION:Disconnect()
        YUI_UI_VIEWPORT_CONNECTION = nil
    end

    local camera = workspace.CurrentCamera
    if camera then
        YUI_updateResponsiveScale()
        YUI_UI_VIEWPORT_CONNECTION = camera:GetPropertyChangedSignal("ViewportSize"):Connect(YUI_updateResponsiveScale)
    end
end

YUI_bindViewportScale()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    task.defer(YUI_bindViewportScale)
end)

local Border = outline(Container, Color3.fromRGB(255, 255, 255), 0.2, 2)
local EdgeGlow = outline(Container, Color3.fromRGB(255, 255, 255), 0.82, 3)
EdgeGlow.Name = "YuiHub_EdgeGlow"

-- Safe animated white highlight around the existing edge.
-- Wrapped in pcall so the UI still loads even if an executor does not support it.
pcall(function()
    local EdgeGradient = Instance.new("UIGradient")
    EdgeGradient.Name = "YuiHub_MovingEdgeLight"
    EdgeGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
    EdgeGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 1.00),
        NumberSequenceKeypoint.new(0.38, 1.00),
        NumberSequenceKeypoint.new(0.47, 0.18),
        NumberSequenceKeypoint.new(0.50, 0.00),
        NumberSequenceKeypoint.new(0.53, 0.18),
        NumberSequenceKeypoint.new(0.62, 1.00),
        NumberSequenceKeypoint.new(1.00, 1.00),
    })
    EdgeGradient.Rotation = 0
    EdgeGradient.Parent = EdgeGlow

    task.spawn(function()
        while EdgeGradient and EdgeGradient.Parent do
            pcall(function()
                EdgeGradient.Rotation = (EdgeGradient.Rotation + 1.8) % 360
            end)
            RunService.RenderStepped:Wait()
        end
    end)
end)


local Shade = Instance.new("Frame")
Shade.Name = "YuiHub_BackgroundShade"
Shade.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Shade.BackgroundTransparency = 0.4
Shade.BorderSizePixel = 0
Shade.Size = UDim2.fromScale(1, 1)
Shade.ZIndex = 2
Shade.Parent = Container
corner(Shade, 28)

local Header = Instance.new("Frame")
Header.Name = "Header"
Header.BackgroundTransparency = 1
Header.Size = UDim2.new(1, 0, 0, 58)
Header.ZIndex = 10
Header.Active = true
Header.Parent = Container

local BrandIcon = Instance.new("TextLabel")
BrandIcon.Name = "BrandIcon"
BrandIcon.BackgroundColor3 = Color3.fromRGB(245, 245, 248)
BrandIcon.BackgroundTransparency = 0.08
BrandIcon.BorderSizePixel = 0
BrandIcon.Position = UDim2.new(0, 16, 0, 16)
BrandIcon.Size = UDim2.fromOffset(24, 24)
BrandIcon.Font = Enum.Font.GothamBold
BrandIcon.Text = "Y"
BrandIcon.TextColor3 = Color3.fromRGB(12, 13, 18)
BrandIcon.TextSize = 14
BrandIcon.ZIndex = 12
BrandIcon.Parent = Header
corner(BrandIcon, 8)

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.BackgroundTransparency = 1
Title.Position = UDim2.new(0, 48, 0, 16)
Title.Size = UDim2.new(0, 130, 0, 24)
Title.Font = Enum.Font.GothamBold
Title.Text = "Yui Hub"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.ZIndex = 12
Title.Parent = Header

-- Compact stats shown only when the panel is minimized.
local MiniStats = Instance.new("TextLabel")
MiniStats.Name = "MiniStats"
MiniStats.BackgroundTransparency = 1
MiniStats.Position = UDim2.new(0, 48, 0, 16)
MiniStats.Size = UDim2.new(1, -58, 0, 24)
MiniStats.Font = Enum.Font.GothamSemibold
MiniStats.Text = "FPS 0  •  PING 0 ms"
MiniStats.TextColor3 = Color3.fromRGB(245, 245, 245)
MiniStats.TextSize = 11
MiniStats.TextXAlignment = Enum.TextXAlignment.Left
MiniStats.TextTruncate = Enum.TextTruncate.AtEnd
MiniStats.Visible = false
MiniStats.ZIndex = 12
MiniStats.Parent = Header

local __fpsFrames = 0
local __fpsElapsed = 0
local __fpsValue = 0

RunService.RenderStepped:Connect(function(dt)
    __fpsFrames += 1
    __fpsElapsed += dt

    if __fpsElapsed >= 0.5 then
        __fpsValue = math.floor((__fpsFrames / __fpsElapsed) + 0.5)
        __fpsFrames = 0
        __fpsElapsed = 0

        local ping = 0
        pcall(function()
            ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)

        MiniStats.Text = string.format("FPS %d  •  PING %d ms", __fpsValue, ping)
    end
end)

local StatusText = Instance.new("TextLabel")
StatusText.BackgroundTransparency = 1
StatusText.AnchorPoint = Vector2.new(1, 0.5)
StatusText.Position = UDim2.new(1, -52, 0, 29)
StatusText.Size = UDim2.fromOffset(250, 20)
StatusText.Font = Enum.Font.GothamMedium
StatusText.Text = "READY"
StatusText.TextColor3 = Color3.fromRGB(160, 165, 178)
StatusText.TextSize = 10
StatusText.TextXAlignment = Enum.TextXAlignment.Right
StatusText.ZIndex = 12
StatusText.Parent = Header

local SearchIcon = Instance.new("Frame")
SearchIcon.Name = "StatusDot"
SearchIcon.AnchorPoint = Vector2.new(1, 0.5)
SearchIcon.Position = UDim2.new(1, -18, 0, 29)
SearchIcon.Size = UDim2.fromOffset(10, 10)
SearchIcon.BackgroundColor3 = Color3.fromRGB(245, 245, 248)
SearchIcon.BorderSizePixel = 0
SearchIcon.ZIndex = 12
SearchIcon.Parent = Header
corner(SearchIcon, 5)

local Minimize = Instance.new("TextButton")
Minimize.Name = "Minimize"
Minimize.BackgroundTransparency = 1
Minimize.BorderSizePixel = 0
Minimize.AutoButtonColor = false
Minimize.Text = ""
Minimize.Position = UDim2.new(0, 14, 0, 14)
Minimize.Size = UDim2.fromOffset(28, 28)
Minimize.ZIndex = 15
Minimize.Parent = Header

-- Larger invisible touch target on mobile so open/close is easy to tap.
-- PC keeps the original 28x28 button unchanged.
if YUI_UI_IS_MOBILE then
    Minimize.Position = UDim2.fromOffset(4, 3)
    Minimize.Size = UDim2.fromOffset(52, 52)
end

local SideBar = Instance.new("Frame")
SideBar.Name = "SideBar"
SideBar.BackgroundTransparency = 1
SideBar.Position = UDim2.fromOffset(18, 70)
SideBar.Size = UDim2.fromOffset(140, 430)
SideBar.ZIndex = 10
SideBar.Parent = Container

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 4)
SideLayout.SortOrder = Enum.SortOrder.LayoutOrder
SideLayout.Parent = SideBar

local Divider = Instance.new("Frame")
Divider.Name = "Divider"
Divider.Position = UDim2.fromOffset(168, 68)
Divider.Size = UDim2.fromOffset(1, 438)
Divider.BorderSizePixel = 0
Divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
Divider.BackgroundTransparency = 0.68
Divider.ZIndex = 10
Divider.Parent = Container

local PagesRoot = Instance.new("Frame")
PagesRoot.Name = "Pages"
PagesRoot.BackgroundTransparency = 1
PagesRoot.Position = UDim2.fromOffset(184, 76)
PagesRoot.Size = UDim2.fromOffset(548, 426)
PagesRoot.ZIndex = 10
PagesRoot.Parent = Container

local function setStatus(text)
    StatusText.Text = string.upper(tostring(text or "READY"))
end

local tabs = {}
local currentTab = nil

local function createTab(name)
    local button = Instance.new("TextButton")
    button.Name = name .. "TabButton"
    button.Size = UDim2.fromOffset(129, 38)
    button.BackgroundTransparency = 1
    button.BackgroundColor3 = Color3.fromRGB(220, 220, 220)
    button.BorderSizePixel = 0
    button.Text = ""
    button.AutoButtonColor = false
    button.ZIndex = 11
    button.Parent = SideBar
    corner(button, 12)

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.new(0, 18, 0, 0)
    label.Size = UDim2.new(1, -18, 1, 0)
    label.Font = Enum.Font.GothamBold
    label.Text = name
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextTransparency = 0.62
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 12
    label.Parent = button

    local indicator = Instance.new("Frame")
    indicator.Name = "Indicator"
    indicator.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    indicator.BackgroundTransparency = 1
    indicator.BorderSizePixel = 0
    indicator.Position = UDim2.new(0, 0, 0.2, 0)
    indicator.Size = UDim2.new(0, 2, 0.6, 0)
    indicator.ZIndex = 12
    indicator.Parent = button

    local page = Instance.new("Frame")
    page.Name = name .. "Page"
    page.BackgroundTransparency = 1
    page.Size = UDim2.fromScale(1, 1)
    page.Visible = false
    page.ZIndex = 10
    page.Parent = PagesRoot

    local left = Instance.new("ScrollingFrame")
    left.Name = "Left"
    left.BackgroundTransparency = 1
    left.BorderSizePixel = 0
    left.Position = UDim2.fromOffset(22, 0)
    left.Size = UDim2.fromOffset(250, 426)
    left.CanvasSize = UDim2.new()
    left.AutomaticCanvasSize = Enum.AutomaticSize.Y
    left.ScrollBarThickness = 0
    left.ZIndex = 10
    left.Parent = page

    local ll = Instance.new("UIListLayout")
    ll.Padding = UDim.new(0, 10)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.HorizontalAlignment = Enum.HorizontalAlignment.Center
    ll.Parent = left

    local right = Instance.new("ScrollingFrame")
    right.Name = "Right"
    right.BackgroundTransparency = 1
    right.BorderSizePixel = 0
    right.Position = UDim2.fromOffset(276, 0)
    right.Size = UDim2.fromOffset(250, 426)
    right.CanvasSize = UDim2.new()
    right.AutomaticCanvasSize = Enum.AutomaticSize.Y
    right.ScrollBarThickness = 0
    right.ZIndex = 10
    right.Parent = page

    local rl = Instance.new("UIListLayout")
    rl.Padding = UDim.new(0, 10)
    rl.SortOrder = Enum.SortOrder.LayoutOrder
    rl.HorizontalAlignment = Enum.HorizontalAlignment.Center
    rl.Parent = right

    local entry = {button=button, label=label, indicator=indicator, page=page, left=left, right=right}
    tabs[name] = entry

    local function activate()
        for tabName, t in pairs(tabs) do
            local selected = tabName == name
            t.page.Visible = selected
            TweenService:Create(t.button, TweenInfo.new(0.18), {
                BackgroundTransparency = selected and 0.85 or 1
            }):Play()
            TweenService:Create(t.label, TweenInfo.new(0.18), {
                TextTransparency = selected and 0.28 or 0.62
            }):Play()
            TweenService:Create(t.indicator, TweenInfo.new(0.18), {
                BackgroundTransparency = selected and 0.48 or 1
            }):Play()
        end
        currentTab = name
    end

    button.MouseButton1Click:Connect(activate)
    entry.activate = activate
    return entry
end


--========================================================--
-- Player / Visual / Misc Feature Controllers (grouped in FeatureCtrl to keep top-level locals low)
--========================================================--
local FeatureCtrl = {}

do
    -- FOV
    FeatureCtrl.fovEnabled = false
    FeatureCtrl.fovValue = 90
    local fovConnection = nil

    function FeatureCtrl.setFOVEnabled(state)
        FeatureCtrl.fovEnabled = state == true
        local camera = Workspace.CurrentCamera
        if not camera then return end

        if FeatureCtrl.fovEnabled then
            camera.FieldOfView = FeatureCtrl.fovValue
            if not fovConnection then
                fovConnection = RunService.RenderStepped:Connect(function()
                    if FeatureCtrl.fovEnabled and Workspace.CurrentCamera then
                        Workspace.CurrentCamera.FieldOfView = FeatureCtrl.fovValue
                    end
                end)
            end
        else
            if fovConnection then
                fovConnection:Disconnect()
                fovConnection = nil
            end
            camera.FieldOfView = 70
        end
    end

    -- Player Cosmetics (Headless + Korblox)
    local cosmetics = {
        enabled = false,
        charConn = nil,
        headTransparency = nil,
        faceTexture = nil,
        faceName = nil,
    }

    local function getRightLeg(character)
        if not character then return nil end
        return character:FindFirstChild("RightLowerLeg")
            or character:FindFirstChild("Right Leg")
            or character:FindFirstChild("RightUpperLeg")
    end

    local function applyCosmetics(character)
        if not character then return end

        local leg = getRightLeg(character)
        if leg and not leg:FindFirstChild("Yui_KorbloxMesh") then
            local mesh = Instance.new("SpecialMesh")
            mesh.Name = "Yui_KorbloxMesh"
            mesh.MeshType = Enum.MeshType.FileMesh
            mesh.MeshId = "http://www.roblox.com/asset/?id=101851696"
            mesh.TextureId = "http://www.roblox.com/asset/?id=101851254"
            mesh.Parent = leg
        end

        local head = character:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            if cosmetics.headTransparency == nil then
                cosmetics.headTransparency = head.Transparency
            end
            local face = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
            if face and not cosmetics.faceTexture then
                cosmetics.faceTexture = face.Texture
                cosmetics.faceName = face.Name
            end
            if face then
                face.Texture = ""
            end
            head.Transparency = 1
            for _, child in ipairs(head:GetChildren()) do
                if child:IsA("SpecialMesh") then
                    if child:GetAttribute("Yui_OriginalScale") == nil then
                        child:SetAttribute("Yui_OriginalScale", child.Scale)
                    end
                    child.Scale = Vector3.new(0, 0, 0)
                end
            end
        end
    end

    local function restoreCosmetics(character)
        if not character then return end

        local leg = getRightLeg(character)
        if leg then
            local mesh = leg:FindFirstChild("Yui_KorbloxMesh")
            if mesh then mesh:Destroy() end
        end

        local head = character:FindFirstChild("Head")
        if head and head:IsA("BasePart") then
            if cosmetics.headTransparency ~= nil then
                head.Transparency = cosmetics.headTransparency
            else
                head.Transparency = 0
            end

            for _, child in ipairs(head:GetChildren()) do
                if child:IsA("SpecialMesh") then
                    local original = child:GetAttribute("Yui_OriginalScale")
                    if typeof(original) == "Vector3" then
                        child.Scale = original
                        child:SetAttribute("Yui_OriginalScale", nil)
                    end
                end
            end

            if cosmetics.faceTexture then
                local face = head:FindFirstChild(cosmetics.faceName or "face") or head:FindFirstChildOfClass("Decal")
                if not face then
                    face = Instance.new("Decal")
                    face.Name = cosmetics.faceName or "face"
                    face.Face = Enum.NormalId.Front
                    face.Parent = head
                end
                face.Texture = cosmetics.faceTexture
            end
        end
    end

    function FeatureCtrl.setCosmetics(state)
        cosmetics.enabled = state == true
        if cosmetics.charConn then
            cosmetics.charConn:Disconnect()
            cosmetics.charConn = nil
        end

        if cosmetics.enabled then
            if LocalPlayer.Character then
                applyCosmetics(LocalPlayer.Character)
            end
            cosmetics.charConn = LocalPlayer.CharacterAdded:Connect(function(character)
                task.wait(0.2)
                if cosmetics.enabled then
                    applyCosmetics(character)
                end
            end)
        else
            if LocalPlayer.Character then
                restoreCosmetics(LocalPlayer.Character)
            end
        end
    end

    -- Auto Play
    getgenv().AutoPlay = getgenv().AutoPlay or false
    getgenv().AutoPlayAntiAFK = getgenv().AutoPlayAntiAFK or false
    getgenv().AutoPlayJumpingEnabled = getgenv().AutoPlayJumpingEnabled or false
    getgenv().AutoVote = getgenv().AutoVote or false
    getgenv().AutoPlayDistance = getgenv().AutoPlayDistance or 18
    getgenv().AutoPlayMultiplierThreshold = getgenv().AutoPlayMultiplierThreshold or 45
    getgenv().AutoPlayTransversing = getgenv().AutoPlayTransversing or 8
    getgenv().AutoPlayDirection = getgenv().AutoPlayDirection or 1
    getgenv().AutoPlayOffsetFactor = getgenv().AutoPlayOffsetFactor or 0.4
    getgenv().AutoPlayMovementDuration = getgenv().AutoPlayMovementDuration or 0.75
    getgenv().AutoPlayGenerationThreshold = getgenv().AutoPlayGenerationThreshold or 0.25
    getgenv().AutoPlayJumpPercentage = getgenv().AutoPlayJumpPercentage or 20
    getgenv().AutoPlayDoubleJumpPercentage = getgenv().AutoPlayDoubleJumpPercentage or 10

    local autoPlay = {
        enabled = false,
        connection = nil,
        characterConnection = nil,
        antiAfkConnection = nil,
        doubleJumped = false,
        ball = nil,
        controlPoint = nil,
        elapsed = 0,
        lastGeneration = 0,
    }

    local function getRealBall()
        local balls = Workspace:FindFirstChild("Balls")
        if not balls then return nil end
        for _, ball in ipairs(balls:GetChildren()) do
            if ball:IsA("BasePart") and ball:GetAttribute("realBall") then
                return ball
            end
        end
        return nil
    end

    local function getFloor()
        local map = Workspace:FindFirstChild("Map")
        if not map then return nil end
        local ballCollision = map:FindFirstChild("BALL_COLLISION")
        if ballCollision then
            return ballCollision:FindFirstChild("FLOOR")
        end
        return nil
    end

    local function percentageCheck(limit)
        if tick() - autoPlay.lastGeneration < (getgenv().AutoPlayGenerationThreshold or 0.25) then
            return false
        end
        local chance = math.random(0, 100)
        autoPlay.lastGeneration = tick()
        return chance < (limit or 0)
    end

    local function autoPlayCurve(startPosition, finishPosition, delta)
        autoPlay.elapsed += delta
        local duration = math.max(getgenv().AutoPlayMovementDuration or 0.75, 0.05)
        local timeElapsed = math.clamp(autoPlay.elapsed / duration, 0, 1)

        if timeElapsed >= 1 then
            autoPlay.elapsed = 0
            autoPlay.controlPoint = nil
            return finishPosition
        end

        if not autoPlay.controlPoint then
            local midpoint = (startPosition + finishPosition) / 2
            local directionVector = finishPosition - startPosition
            local direction = directionVector.Magnitude > 0 and directionVector.Unit or Vector3.new(1, 0, 0)

            local leftOffset = Vector3.new(-direction.Z, 0, direction.X)
            local rightOffset = Vector3.new(direction.Z, 0, -direction.X)

            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local excludeList = {}
            if LocalPlayer.Character then table.insert(excludeList, LocalPlayer.Character) end
            if Workspace:FindFirstChild("Balls") then table.insert(excludeList, Workspace.Balls) end
            params.FilterDescendantsInstances = excludeList

            local offset = leftOffset
            if Workspace:Raycast(startPosition, leftOffset * 10, params) then
                offset = rightOffset
            end

            autoPlay.controlPoint =
                midpoint + offset * ((startPosition - finishPosition).Magnitude * (getgenv().AutoPlayOffsetFactor or 0.4))
        end

        local firstLerp = startPosition + (autoPlay.controlPoint - startPosition) * timeElapsed
        local secondLerp = autoPlay.controlPoint + (finishPosition - autoPlay.controlPoint) * timeElapsed
        return firstLerp + (secondLerp - firstLerp) * timeElapsed
    end

    local function autoPlayTarget()
        local floor = getFloor()
        local ball = getRealBall() or autoPlay.ball
        local character = LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")

        if not floor or not ball or not hrp then
            return nil
        end

        autoPlay.ball = ball
        local ballPosition = ball.Position
        local distance = (hrp.Position - ballPosition).Magnitude
        local distanceFromBall = getgenv().AutoPlayDistance or 18
        local offset = (hrp.Position - ballPosition)
        if offset.Magnitude == 0 then
            offset = Vector3.new(1, 0, 0)
        end

        local horizontal = Vector3.new(offset.X, 0, offset.Z)
        if horizontal.Magnitude == 0 then
            horizontal = Vector3.new(1, 0, 0)
        end
        horizontal = horizontal.Unit

        local velocity = ball.AssemblyLinearVelocity.Magnitude
        local multiplierThreshold = getgenv().AutoPlayMultiplierThreshold or 45
        if velocity > multiplierThreshold then
            distanceFromBall = distanceFromBall * (1 + (velocity - multiplierThreshold) / 100)
        end

        local target = ballPosition + horizontal * distanceFromBall
        local transversing = getgenv().AutoPlayTransversing or 8
        local dirSign = getgenv().AutoPlayDirection or 1
        local perp = Vector3.new(-horizontal.Z, 0, horizontal.X) * transversing * dirSign
        target = target + perp

        local halfSize = floor.Size / 2
        local minX = floor.Position.X - halfSize.X + 4
        local maxX = floor.Position.X + halfSize.X - 4
        local minZ = floor.Position.Z - halfSize.Z + 4
        local maxZ = floor.Position.Z + halfSize.Z - 4

        return Vector3.new(
            math.clamp(target.X, minX, maxX),
            hrp.Position.Y,
            math.clamp(target.Z, minZ, maxZ)
        )
    end

    local function autoPlayStep(deltaTime)
        if not autoPlay.enabled then return end
        local character = LocalPlayer.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if not humanoid or not hrp then return end

        local aliveFolder = getAliveFolder()
        if aliveFolder and character.Parent ~= aliveFolder then
            return
        end

        if humanoid.FloorMaterial ~= Enum.Material.Air then
            autoPlay.doubleJumped = false
        end

        local target = autoPlayTarget()
        if target then
            local path = autoPlayCurve(hrp.Position, target, deltaTime or 0.016)
            humanoid:MoveTo(path)

            if getgenv().AutoPlayJumpingEnabled then
                if humanoid.FloorMaterial ~= Enum.Material.Air
                    and percentageCheck(getgenv().AutoPlayJumpPercentage or 20) then
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                    task.delay(0.1, function()
                        if humanoid and humanoid.Parent then
                            humanoid.Jump = true
                        end
                    end)
                elseif not autoPlay.doubleJumped
                    and percentageCheck(getgenv().AutoPlayDoubleJumpPercentage or 10) then
                    humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
                    task.delay(0.1, function()
                        if humanoid and humanoid.Parent then
                            humanoid.Jump = true
                        end
                    end)
                    autoPlay.doubleJumped = true
                end
            end
        end
    end

    function FeatureCtrl.setAntiAFK(state)
        getgenv().AutoPlayAntiAFK = state == true

        if autoPlay.antiAfkConnection then
            autoPlay.antiAfkConnection:Disconnect()
            autoPlay.antiAfkConnection = nil
        end

        if state then
            autoPlay.antiAfkConnection = LocalPlayer.Idled:Connect(function()
                pcall(function()
                    local virtualUser = game:GetService("VirtualUser")
                    virtualUser:CaptureController()
                    virtualUser:ClickButton2(Vector2.new())
                end)
            end)
        end
    end

    function FeatureCtrl.setAutoPlay(state)
        autoPlay.enabled = state == true
        getgenv().AutoPlay = autoPlay.enabled

        if autoPlay.connection then
            autoPlay.connection:Disconnect()
            autoPlay.connection = nil
        end

        if autoPlay.characterConnection then
            autoPlay.characterConnection:Disconnect()
            autoPlay.characterConnection = nil
        end

        if autoPlay.enabled then
            autoPlay.connection = RunService.RenderStepped:Connect(autoPlayStep)
            autoPlay.characterConnection = LocalPlayer.CharacterAdded:Connect(function()
                autoPlay.doubleJumped = false
                autoPlay.ball = nil
                autoPlay.controlPoint = nil
                autoPlay.elapsed = 0
                autoPlay.lastGeneration = 0
            end)
        end
    end

    -- Hit Sounds
    FeatureCtrl.hitSoundEnabled = false
    local hitSoundFolder = Workspace:FindFirstChild("YuiHub_HitSounds")
    if not hitSoundFolder then
        hitSoundFolder = Instance.new("Folder")
        hitSoundFolder.Name = "YuiHub_HitSounds"
        hitSoundFolder.Parent = Workspace
    end

    local hitSound = hitSoundFolder:FindFirstChild("HitSound")
    if not hitSound then
        hitSound = Instance.new("Sound")
        hitSound.Name = "HitSound"
        hitSound.Parent = hitSoundFolder
    end
    hitSound.Volume = 5
    FeatureCtrl.hitSound = hitSound

    FeatureCtrl.hitSoundOptions = {
        "Medal",
        "Fatality",
        "Skeet",
        "Switches",
        "Rust Headshot",
        "Neverlose Sound",
        "Bubble",
        "Laser",
        "Steve",
        "Call of Duty",
        "Bat",
        "TF2 Critical",
        "Saber",
        "Bameware",
    }

    local hitSoundIds = {
        Medal = "rbxassetid://6607336718",
        Fatality = "rbxassetid://6607113255",
        Skeet = "rbxassetid://6607204501",
        Switches = "rbxassetid://6607173363",
        ["Rust Headshot"] = "rbxassetid://138750331387064",
        ["Neverlose Sound"] = "rbxassetid://110168723447153",
        Bubble = "rbxassetid://6534947588",
        Laser = "rbxassetid://7837461331",
        Steve = "rbxassetid://4965083997",
        ["Call of Duty"] = "rbxassetid://5952120301",
        Bat = "rbxassetid://3333907347",
        ["TF2 Critical"] = "rbxassetid://296102734",
        Saber = "rbxassetid://8415678813",
        Bameware = "rbxassetid://3124331820",
    }

    function FeatureCtrl.setHitSoundType(name)
        local id = hitSoundIds[name]
        if id then
            hitSound.SoundId = id
        end
    end
    FeatureCtrl.setHitSoundType("Skeet")

    pcall(function()
        local remotes = ReplicatedStorage:FindFirstChild("Remotes")
        local parrySuccess = remotes and remotes:FindFirstChild("ParrySuccess")
        if parrySuccess and not getgenv().YuiHub_HitSoundConnected then
            getgenv().YuiHub_HitSoundConnected = true
            parrySuccess.OnClientEvent:Connect(function()
                if FeatureCtrl.hitSoundEnabled then
                    hitSound:Play()
                end
            end)
        end
    end)

    -- No Render
    local noRenderConnection = nil
    function FeatureCtrl.setNoRender(state)
        getgenv().No_Render = state

        local playerScripts = LocalPlayer:FindFirstChild("PlayerScripts")
        local effectScripts = playerScripts and playerScripts:FindFirstChild("EffectScripts")
        local clientFX = effectScripts and effectScripts:FindFirstChild("ClientFX")
        if clientFX then
            pcall(function() clientFX.Disabled = state end)
        end

        if state then
            if not noRenderConnection then
                local rt = getRuntimeFolder()
                if rt then
                    noRenderConnection = rt.ChildAdded:Connect(function(value)
                        Debris:AddItem(value, 0)
                    end)
                end
            end
        else
            if noRenderConnection then
                noRenderConnection:Disconnect()
                noRenderConnection = nil
            end
        end
    end

    -- FPS Booster (optimized: applies once + DescendantAdded instead of full GetDescendants() every Heartbeat)
    local perfLighting = cloneref(game:GetService("Lighting"))
    local originalFogEnd = 100000
    local originalFogStart = 0
    pcall(function()
        originalFogEnd = perfLighting.FogEnd
        originalFogStart = perfLighting.FogStart
    end)
    local postProcessingBackup = {}
    local decalsBackup = {}
    local sceneBackup = {}
    local lightingBackup = nil
    local fogBackup = nil
    local fpsBoostDescConn = nil
    local fpsBoostEnabled = false

    local function applyDisableFog(state)
        if state then
            perfLighting.FogEnd = math.huge
            perfLighting.FogStart = math.huge
        else
            perfLighting.FogEnd = originalFogEnd
            perfLighting.FogStart = originalFogStart
        end
    end

    local function applyDisablePostProcessing(state)
        if state then
            for _, v in ipairs(perfLighting:GetDescendants()) do
                if v:IsA("PostEffect") then
                    postProcessingBackup[v] = v.Enabled
                    v.Enabled = false
                end
            end
            fogBackup = {
                FogEnd = perfLighting.FogEnd,
                FogStart = perfLighting.FogStart,
                FogColor = perfLighting.FogColor,
            }
            perfLighting.FogEnd = math.huge
            perfLighting.FogStart = math.huge
            perfLighting.FogColor = Color3.new(0, 0, 0)
        else
            for v, enabled in pairs(postProcessingBackup) do
                pcall(function()
                    if v and v.Parent then v.Enabled = enabled end
                end)
            end
            postProcessingBackup = {}
            if fogBackup then
                pcall(function()
                    perfLighting.FogEnd = fogBackup.FogEnd
                    perfLighting.FogStart = fogBackup.FogStart
                    perfLighting.FogColor = fogBackup.FogColor
                end)
                fogBackup = nil
            end
        end
    end

    local function applyRemoveDecals(state)
        if state then
            for _, v in ipairs(Workspace:GetDescendants()) do
                if v:IsA("Decal") or v:IsA("Texture") then
                    decalsBackup[v] = { Parent = v.Parent, Transparency = v.Transparency }
                    pcall(function() v.Transparency = 1 end)
                end
            end
        else
            for v, data in pairs(decalsBackup) do
                pcall(function()
                    if v and v.Parent then v.Transparency = data.Transparency end
                end)
            end
            decalsBackup = {}
        end
    end

    local function isCharacterObject(obj)
        if not obj then return false end
        local localChar = LocalPlayer.Character
        if localChar and obj:IsDescendantOf(localChar) then return true end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character and obj:IsDescendantOf(player.Character) then
                return true
            end
        end
        return false
    end

    local function optimizeSceneObject(obj)
        pcall(function()
            if not obj or not obj.Parent or isCharacterObject(obj) then return end
            if obj:IsA("Trail")
                or obj:IsA("Beam")
                or obj:IsA("Highlight")
                or obj:IsA("SurfaceGui")
                or obj:IsA("BillboardGui")
                or obj:IsA("ParticleEmitter")
                or obj:IsA("Fire")
                or obj:IsA("Smoke")
                or obj:IsA("Sparkles") then
                if not sceneBackup[obj] then
                    sceneBackup[obj] = { Enabled = obj.Enabled }
                end
                obj.Enabled = false
            elseif obj:IsA("BasePart") then
                if not sceneBackup[obj] then
                    sceneBackup[obj] = { CastShadow = obj.CastShadow, Material = obj.Material }
                end
                obj.CastShadow = false
                obj.Material = Enum.Material.SmoothPlastic
            elseif obj:IsA("Atmosphere") then
                if not sceneBackup[obj] then
                    sceneBackup[obj] = { Density = obj.Density }
                end
                obj.Density = 0
            end
        end)
    end

    function FeatureCtrl.setFPSBooster(state)
        fpsBoostEnabled = state == true
        if fpsBoostDescConn then
            fpsBoostDescConn:Disconnect()
            fpsBoostDescConn = nil
        end

        if not fpsBoostEnabled then
            applyDisableFog(false)
            applyDisablePostProcessing(false)
            applyRemoveDecals(false)
            if lightingBackup then
                pcall(function()
                    perfLighting.Technology = lightingBackup.Technology
                    perfLighting.Brightness = lightingBackup.Brightness
                    perfLighting.ExposureCompensation = lightingBackup.ExposureCompensation
                    perfLighting.GlobalShadows = lightingBackup.GlobalShadows
                    perfLighting.OutdoorAmbient = lightingBackup.OutdoorAmbient
                    perfLighting.Ambient = lightingBackup.Ambient
                    perfLighting.ColorShift_Bottom = lightingBackup.ColorShift_Bottom
                    perfLighting.ColorShift_Top = lightingBackup.ColorShift_Top
                    perfLighting.ClockTime = lightingBackup.ClockTime
                    perfLighting.ShadowSoftness = lightingBackup.ShadowSoftness
                end)
                lightingBackup = nil
            end
            for obj, values in pairs(sceneBackup) do
                pcall(function()
                    if obj and obj.Parent then
                        if values.Enabled ~= nil then obj.Enabled = values.Enabled end
                        if values.CastShadow ~= nil then obj.CastShadow = values.CastShadow end
                        if values.Material ~= nil then obj.Material = values.Material end
                        if values.Density ~= nil then obj.Density = values.Density end
                    end
                end)
            end
            sceneBackup = {}
            return
        end

        applyDisableFog(true)
        applyDisablePostProcessing(true)
        applyRemoveDecals(true)

        lightingBackup = {
            Technology = perfLighting.Technology,
            Brightness = perfLighting.Brightness,
            ExposureCompensation = perfLighting.ExposureCompensation,
            GlobalShadows = perfLighting.GlobalShadows,
            OutdoorAmbient = perfLighting.OutdoorAmbient,
            Ambient = perfLighting.Ambient,
            ColorShift_Bottom = perfLighting.ColorShift_Bottom,
            ColorShift_Top = perfLighting.ColorShift_Top,
            ClockTime = perfLighting.ClockTime,
            ShadowSoftness = perfLighting.ShadowSoftness,
        }

        pcall(function() perfLighting.Technology = Enum.Technology.Compatibility end)
        pcall(function()
            perfLighting.Brightness = 0.18
            perfLighting.ExposureCompensation = -1.2
            perfLighting.GlobalShadows = false
            perfLighting.OutdoorAmbient = Color3.fromRGB(35, 35, 35)
            perfLighting.Ambient = Color3.fromRGB(35, 35, 35)
            perfLighting.ColorShift_Bottom = Color3.new(0, 0, 0)
            perfLighting.ColorShift_Top = Color3.new(0, 0, 0)
            perfLighting.ClockTime = 14
            perfLighting.ShadowSoftness = 0
        end)

        for _, obj in ipairs(Workspace:GetDescendants()) do
            optimizeSceneObject(obj)
        end

        fpsBoostDescConn = Workspace.DescendantAdded:Connect(function(obj)
            if fpsBoostEnabled then
                optimizeSceneObject(obj)
            end
        end)
    end

    -- Low Graphics
    local lowGraphicsOriginalQuality = nil
    function FeatureCtrl.setLowGraphics(state)
        if state then
            pcall(function()
                lowGraphicsOriginalQuality = settings().Rendering.QualityLevel
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            end)
            pcall(function()
                perfLighting.GlobalShadows = false
                perfLighting.FogEnd = 9e9
            end)
        else
            pcall(function()
                if lowGraphicsOriginalQuality then
                    settings().Rendering.QualityLevel = lowGraphicsOriginalQuality
                end
            end)
            pcall(function()
                perfLighting.GlobalShadows = true
            end)
        end
    end
end

local CombatTab = createTab("Combat")
local VisualTab = createTab("Visual")
local MiscTab = createTab("Misc")

;(function()
-- COMBAT
local function createGroupedPanel(parent, title)
    local panel = Instance.new("Frame")
    panel.Name = (title:gsub("%s+", "")) .. "Panel"
    panel.Size = UDim2.new(1, -6, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
    panel.BackgroundTransparency = 0.08
    panel.BorderSizePixel = 0
    panel.ZIndex = 11
    panel.Parent = parent
    corner(panel, 22)
    outline(panel, Color3.fromRGB(255, 255, 255), 0.7, 1)

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 14)
    padding.PaddingRight = UDim.new(0, 14)
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingBottom = UDim.new(0, 12)
    padding.Parent = panel

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = panel

    local header = Instance.new("TextLabel")
    header.BackgroundTransparency = 1
    header.Size = UDim2.new(1, 0, 0, 16)
    header.Font = Enum.Font.GothamMedium
    header.Text = tostring(title)
    header.TextColor3 = Color3.fromRGB(173, 177, 190)
    header.TextSize = 10
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.ZIndex = 12
    header.Parent = panel

    return panel
end

local function groupedToggle(parent, title, default, callback, description)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, description and description ~= "" and 42 or 32)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.ZIndex = 12
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(0, 0)
    label.Size = UDim2.new(1, -58, 0, 20)
    label.Font = Enum.Font.GothamMedium
    label.Text = tostring(title)
    label.TextColor3 = Color3.fromRGB(245, 246, 250)
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 13
    label.Parent = row

    if description and description ~= "" then
        local sub = Instance.new("TextLabel")
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.fromOffset(0, 18)
        sub.Size = UDim2.new(1, -58, 0, 16)
        sub.Font = Enum.Font.Gotham
        sub.Text = tostring(description)
        sub.TextColor3 = Color3.fromRGB(148, 152, 166)
        sub.TextSize = 9
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.TextTruncate = Enum.TextTruncate.AtEnd
        sub.ZIndex = 13
        sub.Parent = row
    end

    local hit = Instance.new("TextButton")
    hit.BackgroundTransparency = 1
    hit.Size = UDim2.fromScale(1, 1)
    hit.Text = ""
    hit.AutoButtonColor = false
    hit.ZIndex = 14
    hit.Parent = row

    local track = Instance.new("Frame")
    track.AnchorPoint = Vector2.new(1, 0.5)
    track.Position = UDim2.new(1, 0, 0.5, 0)
    track.Size = UDim2.fromOffset(42, 22)
    track.BackgroundColor3 = Color3.fromRGB(48, 51, 60)
    track.BorderSizePixel = 0
    track.ZIndex = 13
    track.Parent = row
    corner(track, 11)
    local trackStroke = outline(track, Color3.fromRGB(255, 255, 255), 0.76, 1)

    local gloss = Instance.new("Frame")
    gloss.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    gloss.BackgroundTransparency = 0.9
    gloss.BorderSizePixel = 0
    gloss.Position = UDim2.fromOffset(1, 1)
    gloss.Size = UDim2.new(1, -2, 0.48, 0)
    gloss.ZIndex = 13
    gloss.Parent = track
    corner(gloss, 10)

    local knobShadow = Instance.new("Frame")
    knobShadow.AnchorPoint = Vector2.new(0.5, 0.5)
    knobShadow.Size = UDim2.fromOffset(20, 20)
    knobShadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    knobShadow.BackgroundTransparency = 0.82
    knobShadow.BorderSizePixel = 0
    knobShadow.ZIndex = 13
    knobShadow.Parent = track
    corner(knobShadow, 10)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Size = UDim2.fromOffset(18, 18)
    knob.BorderSizePixel = 0
    knob.BackgroundColor3 = Color3.fromRGB(248, 249, 252)
    knob.ZIndex = 14
    knob.Parent = track
    corner(knob, 9)
    outline(knob, Color3.fromRGB(255, 255, 255), 0.88, 1)

    local state = default == true
    local function paint(noTween)
        local targetColor = state and Color3.fromRGB(245, 245, 245) or Color3.fromRGB(48, 51, 60)
        local strokeColor = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(255, 255, 255)
        local strokeTransparency = state and 0.56 or 0.8
        local knobColor = state and Color3.fromRGB(20, 20, 20) or Color3.fromRGB(245, 245, 245)
        local pos = state and UDim2.new(1, -11, 0.5, 0) or UDim2.new(0, 11, 0.5, 0)
        if noTween then
            track.BackgroundColor3 = targetColor
            trackStroke.Color = strokeColor
            trackStroke.Transparency = strokeTransparency
            knob.BackgroundColor3 = knobColor
            knob.Position = pos
            knobShadow.Position = UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + 1)
        else
            TweenService:Create(track, TweenInfo.new(0.18), {BackgroundColor3=targetColor}):Play()
            TweenService:Create(trackStroke, TweenInfo.new(0.18), {Color=strokeColor, Transparency=strokeTransparency}):Play()
            TweenService:Create(knob, TweenInfo.new(0.18), {Position=pos, BackgroundColor3=knobColor}):Play()
            TweenService:Create(knobShadow, TweenInfo.new(0.18), {Position=UDim2.new(pos.X.Scale, pos.X.Offset, pos.Y.Scale, pos.Y.Offset + 1)}):Play()
        end
    end
    paint(true)

    local function set(value, fire)
        state = value == true
        paint(false)
        if fire ~= false and type(callback) == "function" then
            pcall(callback, state)
        end
    end

    hit.MouseButton1Click:Connect(function()
        set(not state, true)
    end)

    return {Get=function() return state end, Set=set, Instance=row}
end

local function groupedDropdown(parent, title, options, default, callback, description)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, description and description ~= "" and 72 or 56)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.ZIndex = 12
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(0, 0)
    label.Size = UDim2.new(1, 0, 0, 18)
    label.Font = Enum.Font.GothamMedium
    label.Text = tostring(title)
    label.TextColor3 = Color3.fromRGB(245, 246, 250)
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 13
    label.Parent = row

    if description and description ~= "" then
        local sub = Instance.new("TextLabel")
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.fromOffset(0, 16)
        sub.Size = UDim2.new(1, 0, 0, 14)
        sub.Font = Enum.Font.Gotham
        sub.Text = tostring(description)
        sub.TextColor3 = Color3.fromRGB(148, 152, 166)
        sub.TextSize = 9
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.ZIndex = 13
        sub.Parent = row
    end

    local button = Instance.new("TextButton")
    button.Position = UDim2.new(0, 0, 1, -30)
    button.Size = UDim2.new(1, 0, 0, 30)
    button.BackgroundColor3 = Color3.fromRGB(36, 38, 49)
    button.BackgroundTransparency = 0.12
    button.BorderSizePixel = 0
    button.AutoButtonColor = false
    button.Text = ""
    button.ZIndex = 13
    button.Parent = row
    corner(button, 12)
    outline(button, Color3.fromRGB(255, 255, 255), 0.84, 1)

    local current = default or (options and options[1]) or "None"
    local valueLabel = Instance.new("TextLabel")
    valueLabel.BackgroundTransparency = 1
    valueLabel.Position = UDim2.fromOffset(12, 0)
    valueLabel.Size = UDim2.new(1, -28, 1, 0)
    valueLabel.Font = Enum.Font.GothamMedium
    valueLabel.Text = tostring(current)
    valueLabel.TextColor3 = Color3.fromRGB(240, 241, 246)
    valueLabel.TextSize = 12
    valueLabel.TextXAlignment = Enum.TextXAlignment.Left
    valueLabel.ZIndex = 14
    valueLabel.Parent = button

    local arrow = Instance.new("TextLabel")
    arrow.BackgroundTransparency = 1
    arrow.AnchorPoint = Vector2.new(1, 0.5)
    arrow.Position = UDim2.new(1, -10, 0.5, 0)
    arrow.Size = UDim2.fromOffset(16, 16)
    arrow.Font = Enum.Font.GothamBold
    arrow.Text = "↕"
    arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
    arrow.TextSize = 13
    arrow.ZIndex = 14
    arrow.Parent = button

    local state = tostring(current)
    button.MouseButton1Click:Connect(function()
        local index = table.find(options, state) or 1
        index += 1
        if index > #options then index = 1 end
        state = tostring(options[index])
        valueLabel.Text = state
        if type(callback) == "function" then pcall(callback, state) end
    end)

    return {Get=function() return state end, Set=function(v, fire)
        state = tostring(v)
        valueLabel.Text = state
        if fire ~= false and type(callback) == "function" then pcall(callback, state) end
    end, Instance=row}
end

local function groupedSlider(parent, title, minValue, maxValue, defaultValue, increment, callback, description)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, description and description ~= "" and 72 or 58)
    row.BackgroundTransparency = 1
    row.BorderSizePixel = 0
    row.ZIndex = 12
    row.Parent = parent

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position = UDim2.fromOffset(0, 0)
    label.Size = UDim2.new(1, -64, 0, 18)
    label.Font = Enum.Font.GothamMedium
    label.Text = tostring(title)
    label.TextColor3 = Color3.fromRGB(245, 246, 250)
    label.TextSize = 13
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 13
    label.Parent = row

    local valueLabel = Instance.new("TextLabel")
    valueLabel.BackgroundTransparency = 1
    valueLabel.AnchorPoint = Vector2.new(1, 0)
    valueLabel.Position = UDim2.new(1, 0, 0, 0)
    valueLabel.Size = UDim2.fromOffset(44, 18)
    valueLabel.Font = Enum.Font.GothamMedium
    valueLabel.Text = tostring(defaultValue)
    valueLabel.TextColor3 = Color3.fromRGB(240, 241, 246)
    valueLabel.TextSize = 12
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.ZIndex = 13
    valueLabel.Parent = row

    if description and description ~= "" then
        local sub = Instance.new("TextLabel")
        sub.BackgroundTransparency = 1
        sub.Position = UDim2.fromOffset(0, 16)
        sub.Size = UDim2.new(1, 0, 0, 14)
        sub.Font = Enum.Font.Gotham
        sub.Text = tostring(description)
        sub.TextColor3 = Color3.fromRGB(148, 152, 166)
        sub.TextSize = 9
        sub.TextXAlignment = Enum.TextXAlignment.Left
        sub.ZIndex = 13
        sub.Parent = row
    end

    local track = Instance.new("Frame")
    track.Position = UDim2.new(0, 0, 1, -12)
    track.Size = UDim2.new(1, 0, 0, 4)
    track.BackgroundColor3 = Color3.fromRGB(52, 55, 64)
    track.BorderSizePixel = 0
    track.ZIndex = 13
    track.Parent = row
    corner(track, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(245, 245, 245)
    fill.BorderSizePixel = 0
    fill.ZIndex = 14
    fill.Parent = track
    corner(fill, 4)

    local knob = Instance.new("Frame")
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Size = UDim2.fromOffset(16, 16)
    knob.BackgroundColor3 = Color3.fromRGB(246, 247, 251)
    knob.BorderSizePixel = 0
    knob.ZIndex = 15
    knob.Parent = track
    corner(knob, 8)
    outline(knob, Color3.fromRGB(255, 255, 255), 0.88, 1)

    local value = defaultValue
    local draggingSlider = false

    local function quantize(raw)
        local q = math.floor(((raw - minValue) / increment) + 0.5) * increment + minValue
        return math.clamp(q, minValue, maxValue)
    end

    local function paint()
        local alpha = (value - minValue) / math.max(maxValue - minValue, 1e-6)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        if math.abs(value - math.floor(value)) < 1e-6 then
            valueLabel.Text = tostring(math.floor(value))
        else
            valueLabel.Text = string.format("%.1f", value)
        end
    end

    local function set(v, fire)
        value = quantize(tonumber(v) or value)
        paint()
        if fire ~= false and type(callback) == "function" then pcall(callback, value) end
    end

    local function updateFromX(x)
        local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        set(minValue + (maxValue - minValue) * alpha, true)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = true
            updateFromX(input.Position.X)
        end
    end)
    track.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            draggingSlider = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if draggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            updateFromX(input.Position.X)
        end
    end)

    paint()
    return {Get=function() return value end, Set=set, Instance=row}
end

local combatAutoParryPanel = createGroupedPanel(CombatTab.left, "Auto Parry")
groupedToggle(combatAutoParryPanel, "Auto Parry", false, function(state)
    System.__properties.__autoparry_enabled = state
    System.__properties.__play_animation = state
    if state then
        System.autoparry.start()
    else
        System.autoparry.stop()
    end
    setStatus("Auto Parry " .. (state and "ON" or "OFF"))
    Notify("Auto Parry", state and "Enabled" or "Disabled", 2)
end)
groupedDropdown(combatAutoParryPanel, "Parry Mode", {"Keypress", "Remote"}, "Keypress", function(value)
    getgenv().AutoParryMode = value
    getgenv().AutoSpamMode = value
    getgenv().ManualSpamMode = value
    if value == "Remote" then
        enableRemoteParryMode()
        setStatus("PARRY MODE: REMOTE (PARRY ONCE TO SYNC)")
        Notify("Yui Hub", "Remote mode enabled — parry once manually to sync.", 3)
    else
        setStatus("PARRY MODE: KEYPRESS (SAFE)")
    end
end, "Keypress (Safe) / Remote")
groupedSlider(combatAutoParryPanel, "Accuracy", 1, 100, 50, 1, function(value)
    System.__properties.__accuracy = value
    if type(update_divisor) == "function" then pcall(update_divisor) end
    setStatus("Accuracy: " .. tostring(value))
end, "Parry accuracy")
groupedToggle(combatAutoParryPanel, "Randomize Accuracy", false, function(state)
    System.__properties.__randomized_accuracy_enabled = state
    if state and type(update_randomized_accuracy) == "function" then
        pcall(update_randomized_accuracy)
    end
    setStatus("Random Accuracy " .. (state and "ON" or "OFF"))
end)
groupedToggle(combatAutoParryPanel, "Auto Ability", false, function(state)
    getgenv().AutoAbility = state
    setStatus("Auto Ability " .. (state and "ON" or "OFF"))
end)

local combatSpamPanel = createGroupedPanel(CombatTab.left, "Manual Spam")
groupedToggle(combatSpamPanel, "Auto Spam", false, function(state)
    if state then System.auto_spam.start() else System.auto_spam.stop() end
    setStatus("Auto Spam " .. (state and "ON" or "OFF"))
end)
local manualSpamToggleHandle
manualSpamToggleHandle = groupedToggle(combatSpamPanel, "Manual Spam", false, function(state)
    if state then
        System.manual_spam.start()
    else
        System.manual_spam.stop()
    end
    setStatus("Manual Spam " .. (state and "ON" or "OFF"))
end, "One-click toggle (PC key: E)")
table.insert(_onManualSpamStateChanged, function(state)
    if manualSpamToggleHandle and manualSpamToggleHandle.Get() ~= state then
        manualSpamToggleHandle.Set(state, false)
    end
end)
groupedToggle(combatSpamPanel, "Manual Spam UI", false, function(state)
    if state then
        CreateSpamUI()
        setStatus("Manual Spam Button ON")
        Notify("Manual Spam", "Floating one-click button enabled", 2)
    else
        DestroySpamUI()
        setStatus("Manual Spam Button OFF")
    end
end, "Floating one-tap button (Mobile & PC)")

local combatCurvePanel = createGroupedPanel(CombatTab.right, "Curve UI")
groupedToggle(combatCurvePanel, "Curve UI", false, function(state)
    if state then
        CreateCurveUI()
        Notify("Curve UI", "Enabled", 2)
    else
        DestroyCurveUI()
        Notify("Curve UI", "Disabled", 2)
    end
end)
groupedToggle(combatCurvePanel, "Random Curve", false, function(state)
    if state then
        if not System.__properties.__connections.__random_curve then
            System.__properties.__connections.__random_curve = RunService.PreSimulation:Connect(function()
                Selected_Parry_Type = CURVE_NAMES[math.random(1, #CURVE_NAMES)]
            end)
        end
    elseif System.__properties.__connections.__random_curve then
        System.__properties.__connections.__random_curve:Disconnect()
        System.__properties.__connections.__random_curve = nil
        Selected_Parry_Type = CurveType
    end
    setStatus("Random Curve " .. (state and "ON" or "OFF"))
end)

local combatDetectionPanel = createGroupedPanel(CombatTab.right, "Detection")
groupedToggle(combatDetectionPanel, "Infinity", false, function(state)
    System.__config.__detections.__infinity = state
end)
groupedToggle(combatDetectionPanel, "Death Slash", false, function(state)
    System.__config.__detections.__deathslash = state
end)
groupedToggle(combatDetectionPanel, "Time Hole", false, function(state)
    System.__config.__detections.__timehole = state
end)
groupedToggle(combatDetectionPanel, "Slashes Of Fury", false, function(state)
    System.__config.__detections.__slashesoffury = state
end)
groupedToggle(combatDetectionPanel, "Phantom", false, function(state)
    System.__config.__detections.__phantom = state
end)

-- VISUAL
local visualFovPanel = createGroupedPanel(VisualTab.left, "FOV")
groupedToggle(visualFovPanel, "FOV", false, function(state)
    FeatureCtrl.setFOVEnabled(state)
    setStatus("FOV " .. (state and "ON" or "OFF"))
end, "Changes camera FOV")

groupedSlider(visualFovPanel, "Camera FOV", 50, 120, 90, 1, function(value)
    FeatureCtrl.fovValue = value
    if FeatureCtrl.fovEnabled and Workspace.CurrentCamera then
        Workspace.CurrentCamera.FieldOfView = value
    end
end, "FOV amount")

groupedToggle(visualFovPanel, "Player Cosmetics", false, function(state)
    FeatureCtrl.setCosmetics(state)
    setStatus("Player Cosmetics " .. (state and "ON" or "OFF"))
end, "Apply Headless and Korblox")

local function YUI_setControlGroupVisible(group, visible)
    for _, handle in ipairs(group) do
        if handle and handle.Instance then
            handle.Instance.Visible = visible == true
        end
    end
end

local visualAutoPlayPanel = createGroupedPanel(VisualTab.right, "Auto Play")
local autoPlayControls = {}

groupedToggle(visualAutoPlayPanel, "Auto Play", false, function(state)
    FeatureCtrl.setAutoPlay(state)
    YUI_setControlGroupVisible(autoPlayControls, state)
    setStatus("Auto Play " .. (state and "ON" or "OFF"))
end, "Automatically plays game")

table.insert(autoPlayControls, groupedToggle(visualAutoPlayPanel, "Anti AFK", false, function(state)
    FeatureCtrl.setAntiAFK(state)
end, "Prevent idle kick"))

table.insert(autoPlayControls, groupedToggle(visualAutoPlayPanel, "Enable Jumping", false, function(state)
    getgenv().AutoPlayJumpingEnabled = state
end, "Allow jump and double jump"))

table.insert(autoPlayControls, groupedToggle(visualAutoPlayPanel, "Auto Vote", false, function(state)
    getgenv().AutoVote = state
end, "Auto vote flag"))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Distance From Ball", 5, 100, 18, 1, function(value)
    getgenv().AutoPlayDistance = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Speed Multiplier", 10, 200, 45, 1, function(value)
    getgenv().AutoPlayMultiplierThreshold = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Transversing", 0, 100, 8, 1, function(value)
    getgenv().AutoPlayTransversing = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Direction", -1, 1, 1, 0.1, function(value)
    getgenv().AutoPlayDirection = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Offset Factor", 0.1, 1, 0.4, 0.1, function(value)
    getgenv().AutoPlayOffsetFactor = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Movement Duration", 0.1, 1, 0.75, 0.05, function(value)
    getgenv().AutoPlayMovementDuration = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Generation Threshold", 0.1, 0.5, 0.25, 0.05, function(value)
    getgenv().AutoPlayGenerationThreshold = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Jump Chance", 0, 100, 20, 1, function(value)
    getgenv().AutoPlayJumpPercentage = value
end))

table.insert(autoPlayControls, groupedSlider(visualAutoPlayPanel, "Double Jump Chance", 0, 100, 10, 1, function(value)
    getgenv().AutoPlayDoubleJumpPercentage = value
end))

YUI_setControlGroupVisible(autoPlayControls, false)

local visualHitSoundPanel = createGroupedPanel(VisualTab.right, "Hit Sounds")
local hitSoundControls = {}

groupedToggle(visualHitSoundPanel, "Hit Sounds", false, function(state)
    FeatureCtrl.hitSoundEnabled = state
    YUI_setControlGroupVisible(hitSoundControls, state)
    setStatus("Hit Sounds " .. (state and "ON" or "OFF"))
end, "Toggles hit sounds")

table.insert(hitSoundControls, groupedSlider(visualHitSoundPanel, "Volume", 1, 10, 5, 1, function(value)
    FeatureCtrl.hitSound.Volume = value
end))

table.insert(hitSoundControls, groupedDropdown(
    visualHitSoundPanel,
    "Hit Sound Type",
    FeatureCtrl.hitSoundOptions,
    "Skeet",
    function(value)
        FeatureCtrl.setHitSoundType(value)
    end
))

YUI_setControlGroupVisible(hitSoundControls, false)

-- MISC
local miscPerformancePanel = createGroupedPanel(MiscTab.left, "Performance")

groupedToggle(miscPerformancePanel, "No Render", false, function(state)
    FeatureCtrl.setNoRender(state)
    setStatus("No Render " .. (state and "ON" or "OFF"))
end, "Disables rendering of effects")

groupedToggle(miscPerformancePanel, "FPS Booster", false, function(state)
    FeatureCtrl.setFPSBooster(state)
    setStatus("FPS Booster " .. (state and "ON" or "OFF"))
end, "Lower graphics to improve FPS")

groupedToggle(miscPerformancePanel, "Low Graphics", false, function(state)
    FeatureCtrl.setLowGraphics(state)
    setStatus("Low Graphics " .. (state and "ON" or "OFF"))
end, "Reduce rendering quality and shadows")

groupedToggle(miscPerformancePanel, "Unlock All", false, function(state)
    getgenv().unlockAllEnabled = state
    if state and getgenv().__runUnlockAll then
        task.spawn(getgenv().__runUnlockAll)
        setStatus("Unlock All ON (Swords & Explosions)")
    else
        if getgenv().__stopUnlockAll then
            task.spawn(getgenv().__stopUnlockAll)
        end
        setStatus("Unlock All OFF")
    end
end, "Unlock all Swords and Explosions only")

-- Open first tab.
CombatTab.activate()

-- Drag panel by the header.
local dragging = false
local dragStart = nil
local startPosition = nil

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = Container.Position
    end
end)

Header.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging or not dragStart or not startPosition then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        local delta = input.Position - dragStart
        Container.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

-- Panel open/close toggle behavior.
local panelOpen = true
local function setPanelOpen(state)
    panelOpen = state == true

    if panelOpen then
        SideBar.Visible = true
        Divider.Visible = true
        PagesRoot.Visible = true
        SearchIcon.Visible = true
        StatusText.Visible = true

        -- Normal header while open.
        Title.Visible = true
        MiniStats.Visible = false
    else
        SideBar.Visible = false
        Divider.Visible = false
        PagesRoot.Visible = false
        SearchIcon.Visible = false
        StatusText.Visible = false

        -- Minimized header: hide title and show live FPS/Ping.
        Title.Visible = false
        MiniStats.Visible = true
    end

    local target = panelOpen and UDim2.fromOffset(750, 530) or UDim2.fromOffset(198, 56)
    TweenService:Create(
        Container,
        TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        {Size = target}
    ):Play()
end

local function togglePanel()
    setPanelOpen(not panelOpen)
end

Minimize.MouseButton1Click:Connect(togglePanel)
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.LeftControl then
        togglePanel()
    end
end)

Notify("Yui Hub", "Loaded", 2)

_setUiStatus = setStatus

-- Clean zero-hook startup: no metatable hooks, no VirtualInputManager, no getgc scans in default Keypress mode
task.spawn(function()
    pcall(loadSwordAPI)
    pcall(function()
        animation_system.load_animations()
        emotes_data = animation_system.get_emotes_list()
        selected_animation = emotes_data[1]
    end)
    pcall(initGameListeners)
    if getgenv().AutoParryMode == "Remote" then
        enableRemoteParryMode()
        setStatus("REMOTE MODE (SYNCING)")
    else
        setStatus("READY (SAFE INPUT)")
    end
end)
end)()
