--[[
	WARNING: Heads up! This script has not been verified by ScriptBlox. Use at your own risk!
]]
if not game:IsLoaded() then game.Loaded:Wait() end
local cloneref = cloneref or function(v) return v end
local getgenv = getgenv or function() return _G end
local newcclosure = newcclosure or function(f) return f end

if getgenv().VestaRS then
    local old = getgenv().VestaRS
    if old.ConnectionController and old.ConnectionController.Connections then
        for i, v in next, old.ConnectionController.Connections do
            pcall(function()
                if type(v) == "table" and v.Disconnect then
                    v:Disconnect()
                elseif typeof(v) == "RBXScriptConnection" then
                    v:Disconnect()
                end
            end)
            old.ConnectionController.Connections[i] = nil
        end
    end
    if old.TasksController and old.TasksController.Tasks then
        for i, v in next, old.TasksController.Tasks do
            pcall(function() task.cancel(v) end)
            old.TasksController.Tasks[i] = nil
        end
    end
    for _, name in ipairs({
        "VestaBallKeep", "VestaAntiRagdoll", "VestaRunSpeed", "VestaAutoPickup",
        "VestaGuard", "VestaBallReach", "VestaDribbleEvade", "VestaKeeper",
        "VestaBallTracker", "VestaPokeFace", "VestaSpeed", "VestaRS/ViewEarly", "VestaRS/ViewBegin", "VestaRS/ViewEnd"
    }) do
        pcall(function() game:GetService("RunService"):UnbindFromRenderStep(name) end)
    end
    pcall(function()
        local core = cloneref(game:GetService("CoreGui"))
        for _, sg in ipairs(core:GetChildren()) do
            if sg.Name == "VestaRS" or sg.Name == "Blossom" then
                sg:Destroy()
            end
        end
    end)
    pcall(function()
        local pg = game:GetService("Players").LocalPlayer
        if pg then
            pg = pg:FindFirstChildOfClass("PlayerGui")
            if pg then
                for _, sg in ipairs(pg:GetChildren()) do
                    if sg.Name == "VestaRS" or sg.Name == "Blossom" then
                        sg:Destroy()
                    end
                end
            end
        end
    end)
    getgenv().VestaRS = nil
    task.wait(0.15)
end

local CURRENT_VERSION = "v2.4"

local Services = setmetatable({}, {
    __index = function(self, Index)
        local ok, service = pcall(game.GetService, game, Index)
        if not ok or service == nil then
            ok, service = pcall(function() return game:FindService(Index) end)
        end
        if not ok or service == nil then
            ok, service = pcall(function() return game[Index] end)
        end
        if not ok or service == nil then return nil end
        local wrapped = service
        pcall(function() wrapped = cloneref(service) end)
        rawset(self, Index, wrapped)
        return wrapped
    end
})

for _, name in ipairs({ "Players", "RunService", "ReplicatedStorage", "CollectionService", "UserInputService", "ProximityPromptService", "MarketplaceService" }) do
    local _ = Services[name]
end

local Players = Services.Players
local RunService = Services.RunService
local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
    task.wait()
    LocalPlayer = Players.LocalPlayer
end

getgenv().VestaRS = {
    Meta = {
        Version = CURRENT_VERSION,
        Logo = nil,
        ServerName = "Vesta RS",
    },

    PlayerController = {
        Player = LocalPlayer,
        PlayerGui = LocalPlayer:WaitForChild("PlayerGui"),
    },

    UIController = {
        Window = nil,
        Tabs = {},
    },

    ConnectionController = {
        Connections = {},
    },

    TasksController = {
        Tasks = {},
    },

    Functions = {},
}

function VestaRS.ConnectionController.Insert(Connection)
    table.insert(VestaRS.ConnectionController.Connections, Connection)
end

function VestaRS.TasksController.Insert(Task)
    table.insert(VestaRS.TasksController.Tasks, Task)
end

getgenv().VestaSilentAim = getgenv().VestaSilentAim or { Enabled = false, Hooked = false, AutoChip = true }
getgenv().VestaMaxPower = getgenv().VestaMaxPower or { Enabled = false, Hooked = false }
local SilentAimState = getgenv().VestaSilentAim
if SilentAimState.OnlyGoalShots == nil then SilentAimState.OnlyGoalShots = true end
local MaxPowerState = getgenv().VestaMaxPower

function VestaRS.Functions.InstallMaxPower()
    local MP = getgenv().VestaMaxPower
    if MP.Hooked then return true end
    local ok, Rules = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Kick")).Rules
    end)
    if not ok or type(Rules) ~= "table" or type(Rules.charge) ~= "function" then return false end
    MP.Hooked = VestaRS.Functions.HookFunction(Rules, "charge", function(callOrig)
        return function(value)
            local state = getgenv().VestaMaxPower
            if state and state.Enabled then return 1 end
            return callOrig(value)
        end
    end)
    return MP.Hooked == true
end

getgenv().VestaReach = getgenv().VestaReach or { Enabled = false, Add = 3 }
getgenv().VestaReach.Enabled = false
getgenv().VestaAntiRagdoll = getgenv().VestaAntiRagdoll or {}
getgenv().VestaAntiRagdoll.Enabled = false
getgenv().VestaAntiRagdoll.Tackle = false
getgenv().VestaAntiRagdoll.GetUp = false
getgenv().VestaAntiRagdoll.Running = false

function VestaRS.Functions.InstallAntiRagdoll()
    local AR = getgenv().VestaAntiRagdoll
    if AR.Hooked2 then return true end
    local mod = VestaRS.Functions.MannequinClientModule()
    if not mod then return false end
    local okT, Tuning = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("MannequinAnimation"):WaitForChild("Tuning"))
    end)
    if okT and type(Tuning) == "table" and type(Tuning.Slide) == "table" then
        AR.Tuning = Tuning
        AR.SitDefault = AR.SitDefault or Tuning.Slide.SitTime
    end
    AR.Hooked = true
    AR.Hooked2 = true
    return true
end

function VestaRS.Functions.RecoveredRemote()
    local AR = getgenv().VestaAntiRagdoll
    if AR.Remote then return AR.Remote end
    local ok, remote = pcall(function()
        local Net = require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net"))
        return Net:RemoteEvent("MannequinRecovered")
    end)
    if ok and remote then
        AR.Remote = remote
        return remote
    end
    return nil
end

function VestaRS.Functions.InstantRecover(body)
    local AR = getgenv().VestaAntiRagdoll
    local remote = VestaRS.Functions.RecoveredRemote()
    if not body.mrWrapped then
        body.mrWrapped = true
        body.mrOrig = body.onRecovered
        body.onRecovered = function()
            if not remote then return end
            local wait = 0.65 - (os.clock() - (body.physicalAt or 0))
            if wait <= 0 then
                pcall(function() remote:FireServer() end)
            else
                task.delay(wait, function()
                    if not body.active then
                        pcall(function() remote:FireServer() end)
                    end
                end)
            end
        end
    end
    local mode = body.mode
    if mode == "Fall" or mode == "KickFall" or mode == "FrontFall" or mode == "Slide" then
        body.yaw = AR.Yaw or body.yaw or 0
    end
    body.pending = nil
    body.launch = nil
    body.fromKick = nil
    body.fromFront = nil
    body.seatPending = false
    body.driveOff = nil
    body.reseatPending = true
    local ok = pcall(body.reseat, body)
    if not ok then
        pcall(body.standNow, body)
    end
    if body.active then
        pcall(body.standNow, body)
    end
end

function VestaRS.Functions.StopBallKeep()
    pcall(function() RunService:UnbindFromRenderStep("VestaBallKeep") end)
end

function VestaRS.Functions.StartBallKeep()
    VestaRS.Functions.StopBallKeep()
    local AR = getgenv().VestaAntiRagdoll
    local st = { Had = 0 }
    RunService:BindToRenderStep("VestaBallKeep", Enum.RenderPriority.Input.Value + 9, function()
        if not AR.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if VestaRS.Functions.MatchPaused(char) then return end
        local id = char:GetAttribute("DribbleId")
        if type(id) ~= "number" or id == 0 then return end
        local ball = VestaRS.Functions.GetBall()
        if not ball then return end
        local now = os.clock()
        if ball:GetAttribute("Possessor") == id then
            st.Had = now
            return
        end
        if now - st.Had > 1.5 then return end
        if VestaRS.TrickActive or now < (VestaRS.ShotNext or 0) then return end
        local vel = ball.AssemblyLinearVelocity
        if Vector3.new(vel.X, 0, vel.Z).Magnitude > 40 then
            st.Had = 0
            return
        end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        local dx = ball.Position.X + vel.X * 0.12 - root.Position.X
        local dz = ball.Position.Z + vel.Z * 0.12 - root.Position.Z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance > 45 or distance < 1.2 then return end
        local direction = Vector3.new(dx / distance, 0, dz / distance)
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 31)
        cm.FacingDirection = direction
    end)
end

function VestaRS.Functions.StopAntiRagdoll()
    pcall(function() RunService:UnbindFromRenderStep("VestaAntiRagdoll") end)
    VestaRS.Functions.StopBallKeep()
    getgenv().VestaAntiRagdoll.Running = false
    pcall(function()
        local mod = VestaRS.MannequinClientRef
        local char = LocalPlayer.Character
        local animator = mod and char and mod.getAnimator(char)
        local body = animator and animator.body
        if body then
            if body.mrWrapped then
                body.onRecovered = body.mrOrig
                body.mrWrapped = nil
                body.mrOrig = nil
            end
            if body.mrTackleFn and body.onTackle == body.mrTackleFn then
                body.onTackle = body.mrTackleOrig
            end
            body.mrTackleFn = nil
            body.mrTackleOrig = nil
            body.mrHit = nil
            body.mrHitAt = nil
        end
    end)
end

function VestaRS.Functions.StartAntiRagdoll()
    local F = VestaRS.Functions
    F.StopAntiRagdoll()
    local mod = F.MannequinClientModule()
    if not mod then return false end
    local AR = getgenv().VestaAntiRagdoll
    F.StartBallKeep()
    local cachedChar, cachedAnimator
    RunService:BindToRenderStep("VestaAntiRagdoll", Enum.RenderPriority.Input.Value + 6, function()
        if not AR.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        local animator = cachedAnimator
        if char ~= cachedChar or not animator or not animator.body then
            local ok, result = pcall(mod.getAnimator, char)
            if not ok or not result then return end
            cachedChar, cachedAnimator = char, result
            animator = result
        end
        local body = animator.body
        if not body then return end
        if not body.active then
            local root = char:FindFirstChild("Root")
            if root then
                local look = root.CFrame.LookVector
                if look.X * look.X + look.Z * look.Z > 0.000001 then
                    AR.Yaw = math.atan2(-look.X, -look.Z)
                end
            end
            return
        end
        local mode = body.mode
        local now = os.clock()
        if mode == "Slide" or mode == "Dive" or mode == "Block" or mode == "KeyDive" then
            AR.OwnAt = now
            if mode ~= "Slide" or not AR.GetUp then return end
            local t = body.t or 0
            local hit = body.tackled ~= nil and next(body.tackled) ~= nil
            if t < 0.2 then return end
            if not (hit or body.slideEnd ~= nil or t >= 0.3) then return end
            F.InstantRecover(body)
            return
        end
        if not AR.Tackle then return end
        if now - (AR.OwnAt or -math.huge) < 0.6 then return end
        F.InstantRecover(body)
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopAntiRagdoll()
    end })
    AR.Running = true
    return true
end

function VestaRS.Functions.RefreshAntiRagdoll()
    local F = VestaRS.Functions
    local AR = getgenv().VestaAntiRagdoll
    AR.Enabled = AR.Tackle == true or AR.GetUp == true
    local T = AR.Tuning
    if T and T.Slide and AR.SitDefault then
        T.Slide.SitTime = AR.GetUp and 0.02 or AR.SitDefault
    end
    if AR.Enabled then
        if not AR.Running then
            F.StartAntiRagdoll()
        end
    elseif AR.Running then
        F.StopAntiRagdoll()
    end
end

function VestaRS.Functions.SetAntiTackle(state)
    getgenv().VestaAntiRagdoll.Tackle = state == true
    VestaRS.Functions.RefreshAntiRagdoll()
end

function VestaRS.Functions.SetInstantGetUp(state)
    getgenv().VestaAntiRagdoll.GetUp = state == true
    VestaRS.Functions.RefreshAntiRagdoll()
end

getgenv().VestaNoCooldown = getgenv().VestaNoCooldown or { Enabled = false }

function VestaRS.Functions.StopNoCooldown()
    local NC = getgenv().VestaNoCooldown
    if NC.Conns then
        for _, c in ipairs(NC.Conns) do
            pcall(function() c:Disconnect() end)
        end
        NC.Conns = nil
    end
    if NC.Tuning and NC.SlideDefault then
        NC.Tuning.Slide.Cooldown = NC.SlideDefault
    end
end

function VestaRS.Functions.StartNoCooldown()
    VestaRS.Functions.StopNoCooldown()
    local NC = getgenv().VestaNoCooldown
    local ok, tuning = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("MannequinAnimation"):WaitForChild("Tuning"))
    end)
    if ok and type(tuning) == "table" and type(tuning.Slide) == "table" then
        NC.Tuning = tuning
        NC.SlideDefault = NC.SlideDefault or tuning.Slide.Cooldown
        tuning.Slide.Cooldown = 0
    end
    local conns = {}
    NC.Conns = conns
    for _, name in ipairs({ "SlideReadyAt", "SlideCooldown", "PokeReadyAt" }) do
        local function clear()
            if not NC.Enabled then return end
            local v = LocalPlayer:GetAttribute(name)
            if v ~= nil and v ~= 0 then
                LocalPlayer:SetAttribute(name, 0)
            end
        end
        conns[#conns + 1] = LocalPlayer:GetAttributeChangedSignal(name):Connect(clear)
        clear()
    end
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopNoCooldown()
    end })
    return true
end

getgenv().VestaAutoPoke = getgenv().VestaAutoPoke or { Enabled = false, Range = 6 }

function VestaRS.Functions.GetPokeAction()
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local context = scripts and scripts:FindFirstChild("Poke")
    local action = context and context:FindFirstChild("Poke")
    if action and action:IsA("InputAction") then
        return action
    end
    return nil
end

function VestaRS.Functions.GetPokeBinding()
    local action = VestaRS.Functions.GetPokeAction()
    if not action then return nil end
    local binding = VestaRS.PokeBinding
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        binding = Instance.new("InputBinding")
        binding.Name = "VestaPoke"
        binding.Type = Enum.InputBindingType.Scriptable
        binding.Parent = action
        VestaRS.PokeBinding = binding
        VestaRS.ConnectionController.Insert({ Disconnect = function()
            pcall(function() binding:Destroy() end)
            VestaRS.PokeBinding = nil
        end })
    end
    return binding, action
end

function VestaRS.Functions.FirePoke()
    local binding, action = VestaRS.Functions.GetPokeBinding()
    if not binding then return false end
    local context = action.Parent
    if context and context:IsA("InputContext") and not context.Enabled then
        context.Enabled = true
    end
    binding:Fire(true)
    task.delay(0.08, function()
        pcall(function() binding:Fire(false) end)
    end)
    return true
end

function VestaRS.Functions.FindPokeTarget()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    if not root then return nil end
    local ball = VestaRS.Functions.GetBall()
    if not ball then return nil end
    local possessor = ball:GetAttribute("Possessor")
    local ownId = char:GetAttribute("DribbleId")
    if type(possessor) ~= "number" or possessor == 0 or possessor == ownId then return nil end
    local myTeam = char:GetAttribute("Team")
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
            local team = model:GetAttribute("Team")
            if myTeam ~= nil and team == myTeam then return nil end
            local otherRoot = model:FindFirstChild("Root")
            if not (otherRoot and otherRoot:IsA("BasePart")) then return nil end
            local bodyState = model:GetAttribute("BodyState")
            if bodyState ~= nil and bodyState ~= "Animated" then return nil end
            local diff = otherRoot.Position - root.Position
            return model, Vector3.new(diff.X, 0, diff.Z).Magnitude
        end
    end
    return nil
end

function VestaRS.Functions.IsTouch()
    local UIS = Services.UserInputService
    return UIS.TouchEnabled and not UIS.KeyboardEnabled
end

function VestaRS.Functions.ReleaseAllBindings()
    local B = VestaRS.Bindings
    if B then
        for _, b in pairs(B) do
            pcall(function() b:Fire(false) end)
        end
    end
    local AS = VestaRS.AutoShoot
    if AS and AS.Binding then
        pcall(function() AS.Binding:Fire(false) end)
    end
    local AP = VestaRS.AutoPoke
    if AP and AP.Binding then
        pcall(function() AP.Binding:Fire(false) end)
    end
    VestaRS.TrickActive = false
    VestaRS.ShotNext = 0
    local V = VestaRS.TrickView
    if V then V.Active = false end
    local F = VestaRS.Force
    if F then F.Until = 0 end
end

function VestaRS.Functions.PokeOpportunity(target, range)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local cm = char and char:FindFirstChildOfClass("ControllerManager")
    if not (root and cm and target) then return false end
    local gc = cm:FindFirstChild("GroundController")
    if not gc or cm.ActiveController ~= gc then return false end
    local ball = VestaRS.Functions.GetBall()
    if not ball or ball:GetAttribute("Possessor") ~= target:GetAttribute("DribbleId") then return false end
    local bp, bv = ball.Position, ball.AssemblyLinearVelocity
    local view = VestaRS.Functions.ClientModule("BallView")
    if view and type(view.freeState) == "function" then
        local ok, pos, vel = pcall(view.freeState)
        if ok and typeof(pos) == "Vector3" and typeof(vel) == "Vector3" then
            bp, bv = pos, vel
        end
    end
    local aim = bp + Vector3.new(bv.X, 0, bv.Z) * 0.14 - root.Position
    local flat = Vector3.new(aim.X, 0, aim.Z)
    local dist = flat.Magnitude
    if dist < 0.8 or dist > math.min(range, 7.4) then return false end
    local look = root.CFrame.LookVector
    local face = Vector3.new(look.X, 0, look.Z)
    if face.Magnitude < 0.01 or face.Unit:Dot(flat.Unit) < -0.17 then return false end
    if math.abs(bp.Y - root.Position.Y) > 6 then return false end
    return true
end

function VestaRS.Functions.StopAutoPoke()
    local state = VestaRS.AutoPoke
    VestaRS.AutoPoke = nil
    if state then
        if state.Conn then
            pcall(function() state.Conn:Disconnect() end)
        end
        if state.Binding then
            pcall(function() state.Binding:Fire(false) end)
            pcall(function() state.Binding:Destroy() end)
        end
    end
end

function VestaRS.Functions.StartAutoPoke()
    local F = VestaRS.Functions
    F.StopAutoPoke()
    F.GetPokeBinding()
    local st = { Acc = 0, Next = 0, Target = nil, Seen = 0 }
    VestaRS.AutoPoke = st
    st.Conn = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.03 then return end
        st.Acc = 0
        local cfg = getgenv().VestaAutoPoke
        if not cfg.Enabled then return end
        if cfg.Face == nil then cfg.Face = true end
        if cfg.Chase == nil then cfg.Chase = true end
        if cfg.Aggressive == nil then cfg.Aggressive = true end
        local now = os.clock()
        local char = LocalPlayer.Character
        if not char or F.MatchPaused(char) then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        if VestaRS.TrickActive or now < (VestaRS.ShotNext or 0) then return end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local ball = F.GetBall()
        local target, distance = F.FindPokeTarget()
        local maxHunt = (cfg.Range or 8.5) + (cfg.Aggressive and 4 or 2)
        if not target or not distance or distance > maxHunt then
            st.Target, st.Seen = nil, 0
            return
        end
        -- Face + step into the ball (standing tackle path, no slide)
        if (cfg.Face or cfg.Chase) and root and cm and ball then
            local bp = ball.Position
            local bv = ball.AssemblyLinearVelocity
            local lead = cfg.Aggressive and 0.2 or 0.12
            local aim = Vector3.new(bp.X + bv.X * lead - root.Position.X, 0, bp.Z + bv.Z * lead - root.Position.Z)
            if aim.Magnitude > 0.15 then
                local dir = aim.Unit
                if cfg.Face ~= false then
                    cm.FacingDirection = dir
                end
                if cfg.Chase ~= false and distance > 1.2 then
                    cm.MovingDirection = dir
                    pcall(function()
                        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, cfg.Aggressive and 30 or 26)
                    end)
                end
            end
        end
        if now < st.Next then return end
        local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
        if type(readyAt) == "number" and readyAt > workspace:GetServerTimeNow() + 0.02 then return end
        if st.Target ~= target then
            st.Target, st.Seen = target, now
            -- still allow near-instant poke when aggressive
            if not cfg.Aggressive then return end
            if now - st.Seen < 0.02 then return end
        end
        if not cfg.Aggressive and now - st.Seen < 0.04 then return end
        if not F.PokeOpportunity(target, cfg.Range or 8.5) then return end
        pcall(F.FirePoke)
        -- quick second poke attempt to win 50/50s
        if cfg.Aggressive then
            task.delay(0.11, function()
                if getgenv().VestaAutoPoke and getgenv().VestaAutoPoke.Enabled then
                    pcall(F.FirePoke)
                end
            end)
        end
        st.Next = now + (cfg.Aggressive and 0.22 or 0.35)
    end)
    -- Render step keeps facing locked onto ball while poke is active
    pcall(function() RunService:UnbindFromRenderStep("VestaPokeFace") end)
    RunService:BindToRenderStep("VestaPokeFace", Enum.RenderPriority.Input.Value + 4, function()
        local cfg = getgenv().VestaAutoPoke
        if not (cfg and cfg.Enabled and cfg.Face ~= false) then return end
        local char = LocalPlayer.Character
        if not char then return end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local ball = F.GetBall()
        if not (root and cm and ball) then return end
        local possessor = ball:GetAttribute("Possessor")
        local id = char:GetAttribute("DribbleId")
        if type(possessor) ~= "number" or possessor == 0 or possessor == id then return end
        local aim = ball.Position - root.Position
        local flat = Vector3.new(aim.X, 0, aim.Z)
        if flat.Magnitude < 0.2 or flat.Magnitude > 12 then return end
        cm.FacingDirection = flat.Unit
    end)
    VestaRS.ConnectionController.Insert(st.Conn)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        pcall(function() RunService:UnbindFromRenderStep("VestaPokeFace") end)
    end })
    return true
end

getgenv().VestaSprint = getgenv().VestaSprint or { Infinite = false, Auto = false }

function VestaRS.Functions.MannequinClientModule()
    local cached = VestaRS.MannequinClientRef
    if cached then return cached end
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if not scripts then return nil end
    local ok, mod = pcall(function()
        return require(scripts:WaitForChild("Client"):WaitForChild("Game"):WaitForChild("MannequinClient"))
    end)
    if ok and type(mod) == "table" then
        VestaRS.MannequinClientRef = mod
        return mod
    end
    return nil
end

function VestaRS.Functions.StopAutoSprint()
    local state = VestaRS.AutoSprint
    VestaRS.AutoSprint = nil
    if state and state.Restore then
        state.Restore()
    end
end

function VestaRS.Functions.StartAutoSprint()
    VestaRS.Functions.StopAutoSprint()
    local mod = VestaRS.Functions.MannequinClientModule()
    if not mod then return false end
    local state = { Original = mod.keepSprint, Move = nil, Cached = true, At = 0 }

    local function moving()
        local now = os.clock()
        if now - state.At < 0.05 then return state.Cached end
        state.At = now
        if not (state.Move and state.Move.Parent) then
            local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
            local ctx = scripts and scripts:FindFirstChild("Mannequin")
            state.Move = ctx and ctx:FindFirstChild("Move")
        end
        if not state.Move then
            state.Cached = true
            return true
        end
        local ok, s = pcall(state.Move.GetState, state.Move)
        state.Cached = ok and typeof(s) == "Vector2" and s.Magnitude > 0.1
        return state.Cached
    end

    local function wrapper(...)
        if getgenv().VestaSprint.Auto and moving() then
            return true
        end
        local original = state.Original
        if original then
            return original(...)
        end
        return false
    end

    local function restore()
        if state.Conn then
            pcall(function() state.Conn:Disconnect() end)
            state.Conn = nil
        end
        if mod.keepSprint == wrapper then
            mod.keepSprint = state.Original
        end
    end

    state.Restore = restore
    mod.keepSprint = wrapper
    local acc = 0
    state.Conn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        if acc < 0.5 then return end
        acc = 0
        if mod.keepSprint ~= wrapper then
            state.Original = mod.keepSprint
            mod.keepSprint = wrapper
        end
    end)
    VestaRS.AutoSprint = state
    VestaRS.ConnectionController.Insert(state.Conn)
    VestaRS.ConnectionController.Insert({ Disconnect = restore })
    return true
end

function VestaRS.Functions.StopInfiniteSprint()
    VestaRS.RunSpeedBound = nil
    pcall(function() RunService:UnbindFromRenderStep("VestaRunSpeed") end)
end

function VestaRS.Functions.StartInfiniteSprint()
    local F = VestaRS.Functions
    F.StopInfiniteSprint()
    VestaRS.RunSpeedBound = true
    local speed = F.SprintBase()
    local cfg = getgenv().VestaSprint
    local char, cm
    RunService:BindToRenderStep("VestaRunSpeed", Enum.RenderPriority.Input.Value + 5, function()
        local boost = cfg.Boost or 1
        if not (cfg.Infinite or boost > 1) then return end
        local current = LocalPlayer.Character
        if current ~= char or not (cm and cm.Parent) then
            char = current
            cm = char and char:FindFirstChildOfClass("ControllerManager")
        end
        if not cm then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local dir = cm.MovingDirection
        if dir.X * dir.X + dir.Y * dir.Y + dir.Z * dir.Z < 0.0025 then return end
        local current = cm.BaseMoveSpeed
        local base = current
        if cfg.Infinite and base < speed then
            base = speed
        end
        if boost > 1 and base >= speed * 0.85 then
            local target = speed * boost
            if base < target then base = target end
        end
        if base ~= current then
            cm.BaseMoveSpeed = base
        end
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopInfiniteSprint()
    end })
end

function VestaRS.Functions.RefreshRunSpeed()
    local cfg = getgenv().VestaSprint
    if cfg.Infinite or (cfg.Boost or 1) > 1 then
        if not VestaRS.RunSpeedBound then
            VestaRS.Functions.StartInfiniteSprint()
        end
    else
        VestaRS.Functions.StopInfiniteSprint()
    end
end


getgenv().VestaSpeed = getgenv().VestaSpeed or {
    Enabled = false,
    Jog = 1.0,
    Sprint = 1.0,
    JogBall = 1.0,
    SprintBall = 1.0,
    Back = 1.0,
    Side = 1.0,
    SideBall = 1.0,
    BackBall = 1.0,
    Strafe = 1.0,
}

function VestaRS.Functions.StopSpeedControl()
    pcall(function() RunService:UnbindFromRenderStep("VestaSpeed") end)
    VestaRS.SpeedBound = nil
end

function VestaRS.Functions.StartSpeedControl()
    local F = VestaRS.Functions
    F.StopSpeedControl()
    VestaRS.SpeedBound = true
    local baseSprint = F.SprintBase() or 28
    RunService:BindToRenderStep("VestaSpeed", Enum.RenderPriority.Input.Value + 6, function()
        local cfg = getgenv().VestaSpeed
        if not (cfg and cfg.Enabled) then return end
        local char = LocalPlayer.Character
        if not char then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local root = char:FindFirstChild("Root")
        if not (cm and root) then return end
        local md = cm.MovingDirection
        local mag = Vector3.new(md.X, 0, md.Z).Magnitude
        if mag < 0.05 then return end
        local dir = Vector3.new(md.X, 0, md.Z).Unit
        local look = root.CFrame.LookVector
        local face = Vector3.new(look.X, 0, look.Z)
        if face.Magnitude < 0.01 then face = dir else face = face.Unit end
        local forward = face:Dot(dir)
        local sideAmt = math.abs(face.X * dir.Z - face.Z * dir.X)

        local ball = F.GetBall()
        local id = char:GetAttribute("DribbleId")
        local hasBall = ball and type(id) == "number" and ball:GetAttribute("Possessor") == id

        -- sprint if moving fast relative to base or keepSprint
        local sprinting = false
        pcall(function()
            local mod = F.MannequinClientModule()
            if mod and type(mod.keepSprint) == "function" then
                sprinting = mod.keepSprint() == true
            end
        end)
        if cm.BaseMoveSpeed >= baseSprint * 0.92 then sprinting = true end

        local mul = 1.0
        if hasBall then
            if forward < -0.35 then
                mul = cfg.BackBall or 1
            elseif sideAmt > 0.55 and math.abs(forward) < 0.55 then
                mul = cfg.SideBall or cfg.Strafe or 1
            elseif sprinting then
                mul = cfg.SprintBall or 1
            else
                mul = cfg.JogBall or 1
            end
        else
            if forward < -0.35 then
                mul = cfg.Back or 1
            elseif sideAmt > 0.55 and math.abs(forward) < 0.55 then
                mul = cfg.Side or cfg.Strafe or 1
            elseif sprinting then
                mul = cfg.Sprint or 1
            else
                mul = cfg.Jog or 1
            end
        end
        -- pure strafe key if almost no forward component
        if sideAmt > 0.75 and math.abs(forward) < 0.25 then
            mul = hasBall and (cfg.SideBall or cfg.Strafe or mul) or (cfg.Strafe or cfg.Side or mul)
        end

        mul = math.clamp(tonumber(mul) or 1, 1.0, 10.0)
        if mul <= 1.001 then return end
        local target = baseSprint * mul
        if cm.BaseMoveSpeed < target then
            cm.BaseMoveSpeed = target
        end
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopSpeedControl()
    end })
end

function VestaRS.Functions.RefreshSpeedControl()
    local cfg = getgenv().VestaSpeed
    if cfg and cfg.Enabled then
        VestaRS.Functions.StartSpeedControl()
    else
        VestaRS.Functions.StopSpeedControl()
    end
end


function VestaRS.Functions.SilentAimModules()
    local SA = getgenv().VestaSilentAim
    if SA.BallView and SA.Flight and SA.Families then return true end
    pcall(function()
        local gameFolder = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Game")
        SA.BallView = require(gameFolder:WaitForChild("BallView"))
    end)
    pcall(function()
        local sharedGame = Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game")
        local Kick = require(sharedGame:WaitForChild("Kick"))
        SA.Flight = Kick.Flight
        SA.Families = Kick.Families
        SA.KeeperRules = require(sharedGame:WaitForChild("KeeperRules"))
    end)
    return SA.BallView ~= nil and SA.Flight ~= nil and SA.Families ~= nil
end

function VestaRS.Functions.SilentAimGoalCompute()
    local SA = getgenv().VestaSilentAim
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("Root")
    local goals = {}
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            table.insert(goals, part)
        end
    end
    if #goals < 2 then return nil end
    table.sort(goals, function(a, b) return a.Position.X < b.Position.X end)
    local team = char and char:GetAttribute("Team")
    local hasTeam = team == "Blue" or team == "Red"
    local chosen
    if hasTeam and SA.KeeperRules then
        local ok, side, area = pcall(function()
            return SA.KeeperRules.ownSide(team), SA.KeeperRules.area(team)
        end)
        if ok and side and area then
            for _, part in ipairs(goals) do
                if (part.Position.X - area.centre.X) * -side > 0 then
                    chosen = part
                    break
                end
            end
        end
    end
    if not chosen and hasTeam then
        local blueSide = workspace:GetAttribute("BlueSide") == 1 and 1 or -1
        local out = team == "Blue" and -blueSide or blueSide
        chosen = out == -1 and goals[1] or goals[#goals]
    end
    if not chosen and root then
        local look = root.CFrame.LookVector
        local bestDot = -math.huge
        for _, part in ipairs(goals) do
            local d = (part.Position.X - root.Position.X) * look.X
            if d > bestDot then
                bestDot = d
                chosen = part
            end
        end
    end
    if not chosen then return nil end
    local b = chosen.Position.X < (goals[1].Position.X + goals[#goals].Position.X) / 2 and -1 or 1
    local q = chosen.Size.Y / 9.142857142857142
    local ground = chosen.Position.Y - chosen.Size.Y / 2
    return {
        x = chosen.Position.X - b * chosen.Size.X / 2 + b * 0.21428571428571425 * q,
        z = chosen.Position.Z,
        ground = ground,
        top = ground + 8.714285714285714 * q,
        half = 13.071428571428571 * q,
        out = b,
        team = hasTeam and team or nil,
        char = char,
    }
end

function VestaRS.Functions.DeviceScale()
    local H = VestaRS
    local perf = getgenv().VestaPerf
    if perf and type(perf.Scale) == "number" and perf.Scale > 0 then
        H.DeviceScaleValue = perf.Scale
        return perf.Scale
    end
    if H.DeviceScaleValue then return H.DeviceScaleValue end
    local override = getgenv().VestaBudgetScale
    if type(override) == "number" and override > 0 then
        H.DeviceScaleValue = override
        return override
    end
    local best = math.huge
    for _ = 1, 3 do
        local t0 = os.clock()
        local v = Vector3.new(1, 2, 3)
        local acc = 0
        for i = 1, 20000 do
            v = Vector3.new(v.X * 0.999 + 0.01, v.Y + 0.002, v.Z * 1.001):Lerp(Vector3.new(i, 0, 1), 0.001)
            acc += v.Magnitude
        end
        best = math.min(best, os.clock() - t0)
    end
    local scale = math.clamp(best / 0.004, 1, 6)
    if scale < 1.4 then scale = 1 end
    H.DeviceScaleValue = scale
    return scale
end

function VestaRS.Functions.Budget(seconds)
    return seconds * VestaRS.Functions.DeviceScale()
end

-- Global lag reducer: returns minimum seconds between logic ticks
function VestaRS.Functions.TickGap(base)
    base = base or 0.05
    local P = getgenv().VestaPerf
    if not P then return base end
    local m = P.Mode
    if m == "Ultra Smooth" or m == "Max FPS" then
        return base * (P.TickMul or 3.2)
    elseif m == "Performance" then
        return base * (P.TickMul or 2.0)
    end
    return base * (P.TickMul or 1)
end

function VestaRS.Functions.ShotBudget(seconds)
    local P = getgenv().VestaPerf
    local s = seconds or 0.012
    if P and (P.Mode == "Ultra Smooth" or P.Mode == "Max FPS") then
        return VestaRS.Functions.Budget(math.min(s, 0.004))
    elseif P and P.Mode == "Performance" then
        return VestaRS.Functions.Budget(math.min(s, 0.007))
    end
    return VestaRS.Functions.Budget(s)
end

-- Safer auto systems: shared rate limits so assists don't spam every frame
VestaRS.Rate = VestaRS.Rate or {}
function VestaRS.Functions.SafeFire(key, minGap)
    minGap = minGap or 0.35
    local P = getgenv().VestaPerf
    if P and (P.Mode == "Ultra Smooth" or P.Mode == "Max FPS") then
        minGap = minGap * 1.35
    end
    if getgenv().VestaLegit then
        minGap = minGap * 1.25
    end
    local now = os.clock()
    local last = VestaRS.Rate[key] or 0
    if now - last < minGap then return false end
    VestaRS.Rate[key] = now
    return true
end

-- Adaptive legit pressure 0..1 (higher = more help allowed)
function VestaRS.Functions.LegitPressure(char, root, threats)
    if getgenv().VestaLegit ~= true then return 1 end
    local pressure = 0.18
    if threats and threats[1] then
        local t = threats[1]
        if t.d < 4 then pressure += 0.45
        elseif t.d < 7 then pressure += 0.3
        elseif t.d < 11 then pressure += 0.15
        end
        if t.ttc and t.ttc < 0.55 then pressure += 0.25 end
        if t.ahead and t.ahead > 0.2 then pressure += 0.1 end
        local crowd = 0
        for i = 1, math.min(#threats, 4) do
            if threats[i].d < 12 then crowd += 1 end
        end
        pressure += math.min(crowd, 3) * 0.08
    end
    -- More help when deep in own half or rushed
    local goal = VestaRS.Functions.SilentAimGoal()
    if goal and root then
        local depth = (goal.x - root.Position.X) * (goal.out or 1)
        if depth > 35 then pressure += 0.12 end -- far from their goal = defending / building
        if depth < 18 then pressure -= 0.12 end -- already in dangerous area: less automated help
    end
    local ballTime = VestaRS.BallPossessAt
    if ballTime and os.clock() - ballTime > 4 then
        pressure += 0.1 -- held too long, allow more assist to progress
    end
    return math.clamp(pressure, 0.12, 1)
end

function VestaRS.Functions.PickReceiveAction(char, root, threats, goal)
    -- Decide second action after first touch: cut, pass lane, or hold
    local pressure = 0
    local nearest = threats and threats[1]
    if nearest then
        pressure = nearest.d < 5 and 0.9 or (nearest.d < 9 and 0.55 or 0.25)
    end
    local look = root.CFrame.LookVector
    local face = Vector3.new(look.X, 0, look.Z)
    if face.Magnitude < 0.01 then face = Vector3.new(0, 0, -1) else face = face.Unit end
    local left = Vector3.new(face.Z, 0, -face.X)
    local action = "hold"
    local dir = face
    if pressure > 0.7 and nearest then
        -- cut away from pressure
        local side = (face.X * nearest.dir.Z - face.Z * nearest.dir.X) >= 0 and -1 or 1
        dir = (face * 0.35 + left * side * 0.65)
        if dir.Magnitude > 0.01 then dir = dir.Unit end
        action = "cut"
    elseif goal then
        local toGoal = Vector3.new(goal.x - root.Position.X, 0, goal.z - root.Position.Z)
        local dist = toGoal.Magnitude
        if dist > 1 then
            toGoal = toGoal.Unit
            if pressure < 0.35 and dist < 28 then
                action = "drive"
                dir = (face * 0.3 + toGoal * 0.7).Unit
            elseif pressure >= 0.35 and pressure < 0.7 then
                action = "lane"
                -- slight angle toward goal, not pure face
                dir = (face * 0.5 + toGoal * 0.5).Unit
            else
                dir = (face * 0.4 + toGoal * 0.35 - (nearest and nearest.dir or Vector3.zero) * 0.35)
                if dir.Magnitude > 0.01 then dir = dir.Unit else dir = face end
                action = "escape"
            end
        end
    end
    return action, dir
end

function VestaRS.Functions.HookFunction(tbl, key, build)
    local target = tbl[key]
    if type(target) ~= "function" then return false end
    local holder = { fn = target }
    local wrapper = build(function(...) return holder.fn(...) end)
    if hookfunction then
        local ok, old = pcall(hookfunction, target, wrapper)
        if ok then
            if type(old) == "function" then
                holder.fn = old
                return true
            end
            return false
        end
    end
    local function replace()
        tbl[key] = wrapper
    end
    if pcall(replace) and tbl[key] == wrapper then return true end
    if setreadonly then
        pcall(setreadonly, tbl, false)
        if pcall(replace) and tbl[key] == wrapper then return true end
    end
    return false
end

function VestaRS.Functions.CapabilityReport()
    local env = getgenv()
    local names = { "cloneref", "hookfunction", "hookmetamethod", "getnamecallmethod", "setnamecallmethod", "newcclosure", "setreadonly", "loadstring", "request", "http_request" }
    local missing = {}
    for _, name in ipairs(names) do
        if env[name] == nil then
            missing[#missing + 1] = name
        end
    end
    local scale = VestaRS.Functions.DeviceScale()
    local touch = VestaRS.Functions.IsTouch()
    VestaRS.Capabilities = { missing = missing, scale = scale, touch = touch }
    warn("[Vesta RS] missing: " .. (#missing > 0 and table.concat(missing, ", ") or "none") .. " | device scale: " .. string.format("%.2f", scale) .. " | touch: " .. tostring(touch))
end

function VestaRS.Functions.PlanSyncCopy(plan)
    local state = getgenv().VestaSilentAim
    if not state.Enabled or state.PlanSync == false then return nil end
    if type(plan) ~= "table"
        or plan.hold == true
        or typeof(plan.ball) ~= "Vector3"
        or type(plan.family) ~= "string"
        or plan.power == nil
        or plan.leg == nil
        or typeof(plan.dir) ~= "Vector3" then
        return nil
    end
    local ok, vel, spin = pcall(VestaRS.Functions.SilentAimPlan, plan)
    if not ok or not vel then return nil end
    local copy = table.clone(plan)
    local m = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    if m > 0.001 then
        copy.dir = Vector3.new(vel.X / m, 0, vel.Z / m)
    end
    if typeof(plan.vel) == "Vector3" then
        copy.vel = vel
    end
    if typeof(plan.spin) == "Vector3" and spin then
        copy.spin = spin
    end
    return copy
end

function VestaRS.Functions.MannequinSnapshot()
    local snap = VestaRS.MannequinSnap
    local now = os.clock()
    local life = 0.15
    local P = getgenv().VestaPerf
    if P and (P.Mode == "Ultra Smooth" or P.Mode == "Max FPS") then
        life = 0.45
    elseif P and P.Mode == "Performance" then
        life = 0.28
    end
    if snap and now - snap.At < life then
        return snap.List
    end
    local list = {}
    local n = 0
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        local root = model:FindFirstChild("Root")
        if root and model:IsA("Model") and root:IsA("BasePart") then
            n += 1
            list[n] = {
                model = model,
                team = model:GetAttribute("Team"),
                keeper = model:GetAttribute("AIGoalie") ~= nil or model:GetAttribute("Role") == "Goalkeeper",
                pos = root.Position,
            }
        end
    end
    VestaRS.MannequinSnap = { At = now, List = list }
    return list
end

function VestaRS.Functions.SilentAimGoal()
    local cache = VestaRS.GoalCache
    if not cache then
        cache = { At = 0, Valid = false }
        VestaRS.GoalCache = cache
    end
    local char = LocalPlayer.Character
    local team = char and char:GetAttribute("Team")
    local now = os.clock()
    if cache.Valid and cache.Char == char and cache.Team == team and now - cache.At < 0.5 then
        return cache.Value
    end
    cache.Value = VestaRS.Functions.SilentAimGoalCompute()
    cache.Char = char
    cache.Team = team
    cache.At = now
    cache.Valid = true
    return cache.Value
end

function VestaRS.Functions.SetQuickInteract(state)
    local backup = VestaRS.PromptBackup
    if not backup then
        backup = setmetatable({}, { __mode = "k" })
        VestaRS.PromptBackup = backup
    end
    if VestaRS.QuickInteractConn then
        VestaRS.QuickInteractConn:Disconnect()
        VestaRS.QuickInteractConn = nil
    end
    if state then
        VestaRS.QuickInteractConn = Services.ProximityPromptService.PromptShown:Connect(function(prompt)
            if not backup[prompt] then
                backup[prompt] = { hold = prompt.HoldDuration, line = prompt.RequiresLineOfSight }
            end
            prompt.HoldDuration = 0
            prompt.RequiresLineOfSight = false
        end)
    else
        for prompt, orig in pairs(backup) do
            pcall(function()
                prompt.HoldDuration = orig.hold
                prompt.RequiresLineOfSight = orig.line
            end)
        end
        table.clear(backup)
    end
end

getgenv().VestaAutoShoot  = getgenv().VestaAutoShoot  or { Enabled = false, Range = 60 }
getgenv().VestaAutoPickup = getgenv().VestaAutoPickup or { Enabled = false, Range = 25 }

function VestaRS.Functions.GetBall()
    local ball = VestaRS.BallRef
    if ball and ball.Parent and ball:IsDescendantOf(workspace) then
        return ball
    end
    VestaRS.BallRef = nil
    local cs = Services.CollectionService
    if not cs then return nil end
    local ok, list = pcall(cs.GetTagged, cs, "SoccerBall")
    if not ok or type(list) ~= "table" then return nil end
    for _, inst in ipairs(list) do
        if inst and inst.Parent and inst:IsDescendantOf(workspace) then
            VestaRS.BallRef = inst
            return inst
        end
    end
    return nil
end

function VestaRS.Functions.GetKickAction(name)
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local context = scripts and scripts:FindFirstChild("Kick")
    local action = context and context:FindFirstChild(name or "KickStrike")
    if action and action:IsA("InputAction") then
        return action
    end
    return nil
end

function VestaRS.Functions.StopAutoShoot()
    if not getgenv().VestaAutoTricks.Enabled then
        VestaRS.Functions.AutoEngineStop()
    end
end

function VestaRS.Functions.StartAutoShoot()
    VestaRS.Functions.AutoEngineStart()
end

function VestaRS.Functions.StopAutoPickup()
    local st = VestaRS.AutoPickup
    VestaRS.AutoPickup = nil
    if st and st.Gate then
        pcall(function() st.Gate:Disconnect() end)
    end
    pcall(function() RunService:UnbindFromRenderStep("VestaAutoPickup") end)
end

function VestaRS.Functions.StartAutoPickup()
    VestaRS.Functions.StopAutoPickup()
    local cfg = getgenv().VestaAutoPickup
    local st = { Acc = 0, Active = false }
    VestaRS.AutoPickup = st
    st.Gate = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < VestaRS.Functions.TickGap(0.08) then return end
        st.Acc = 0
        st.Active = false
        if not cfg.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if VestaRS.Functions.MatchPaused(char) then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        local now = workspace:GetServerTimeNow()
        if VestaRS.TrickActive or os.clock() < (VestaRS.ShotNext or 0) then return end
        local ball = VestaRS.Functions.GetBall()
        if not ball then return end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then return end
        local id = char:GetAttribute("DribbleId")
        if ball:GetAttribute("ReleasedBy") == id then
            local releasedAt = ball:GetAttribute("ReleasedAt")
            if type(releasedAt) == "number" and now - releasedAt < 1.2 then return end
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        st.Root, st.Cm, st.Ball = root, cm, ball
        st.Active = true
    end)
    RunService:BindToRenderStep("VestaAutoPickup", Enum.RenderPriority.Input.Value + 8, function()
        if not st.Active then return end
        local root, cm, ball = st.Root, st.Cm, st.Ball
        if not (root.Parent and cm.Parent and ball.Parent) then
            st.Active = false
            return
        end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            st.Active = false
            return
        end
        local ballPos = ball.Position
        local rootPos = root.Position
        if ballPos.Y > rootPos.Y - 2.4 then return end
        local vel = ball.AssemblyLinearVelocity
        if math.abs(vel.Y) > 8 then return end
        local vx, vz = vel.X, vel.Z
        if vx * vx + vz * vz > 900 then return end
        local dx = ballPos.X + vx * 0.12 - rootPos.X
        local dz = ballPos.Z + vz * 0.12 - rootPos.Z
        local distance = math.sqrt(dx * dx + dz * dz)
        if distance > cfg.Range or distance < 1.4 then return end
        local direction = Vector3.new(dx / distance, 0, dz / distance)
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 20)
        cm.FacingDirection = direction
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function() VestaRS.Functions.StopAutoPickup() end })
end

getgenv().VestaGuard = getgenv().VestaGuard or { Enabled = false, Distance = 8, Predict = 0.35 }
getgenv().VestaGuard.IgnoreTeammates = true

function VestaRS.Functions.GuardOwnGoal()
    local G = VestaRS.GuardGoal
    local now = os.clock()
    if G and now - G.At < 1 then
        return G.Value
    end
    local stale = G and now - G.At < 10 and G.Value or nil
    local attacked = VestaRS.Functions.SilentAimGoal()
    if not attacked then return stale end
    local far, farPart = -1, nil
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            local d = math.abs(part.Position.X - attacked.x)
            if d > far then
                far = d
                farPart = part
            end
        end
    end
    if not farPart then return stale end
    local value = Vector3.new(farPart.Position.X, 0, farPart.Position.Z)
    VestaRS.GuardGoal = { At = now, Value = value }
    return value
end

function VestaRS.Functions.StopGuard()
    pcall(function() RunService:UnbindFromRenderStep("VestaGuard") end)
    local st = VestaRS.GuardState
    VestaRS.GuardState = nil
    if st then
        if st.Gate then
            pcall(function() st.Gate:Disconnect() end)
        end
        if st.Controlling and st.Cm and st.Cm.Parent then
            pcall(function() st.Cm.MovingDirection = Vector3.zero end)
        end
    end
end

function VestaRS.Functions.ClientModule(name)
    local H = VestaRS
    local cache = H.ClientModules
    if not cache then
        cache = {}
        H.ClientModules = cache
    end
    local cached = cache[name]
    if cached ~= nil then return cached or nil end
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    local client = scripts and scripts:FindFirstChild("Client")
    local folder = client and client:FindFirstChild("Game")
    local inst = folder and folder:FindFirstChild(name)
    if not (inst and inst:IsA("ModuleScript")) then return nil end
    local ok, mod = pcall(require, inst)
    cache[name] = (ok and type(mod) == "table") and mod or false
    return cache[name] or nil
end

function VestaRS.Functions.StopBallReach()
    pcall(function() RunService:UnbindFromRenderStep("VestaBallReach") end)
    local st = VestaRS.BallReachState
    VestaRS.BallReachState = nil
    if st and st.Gate then
        pcall(function() st.Gate:Disconnect() end)
    end
end

function VestaRS.Functions.StartBallReach()
    local F = VestaRS.Functions
    F.StopBallReach()
    local cfg = getgenv().VestaReach
    local st = { Acc = 0, Active = false }
    VestaRS.BallReachState = st
    st.Gate = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < VestaRS.Functions.TickGap(0.08) then return end
        st.Acc = 0
        st.Active = false
        if not cfg.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        if F.MatchPaused(char) then return end
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return end
        if VestaRS.TrickActive or os.clock() < (VestaRS.ShotNext or 0) then return end
        local ball = F.GetBall()
        if not ball then return end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then return end
        local id = char:GetAttribute("DribbleId")
        if ball:GetAttribute("ReleasedBy") == id then
            local releasedAt = ball:GetAttribute("ReleasedAt")
            if type(releasedAt) == "number" and workspace:GetServerTimeNow() - releasedAt < 1.2 then return end
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim then
                if anim.kick then return end
                local kickS, headS, pokeS = anim.kickS, anim.headS, anim.pokeS
                if kickS and not kickS.done then return end
                if headS and not headS.done then return end
                if pokeS and not pokeS.done then return end
            end
        end
        st.Root, st.Cm, st.Ball = root, cm, ball
        st.Active = true
    end)
    RunService:BindToRenderStep("VestaBallReach", Enum.RenderPriority.Input.Value + 11, function()
        if not st.Active then return end
        local root, cm, ball = st.Root, st.Cm, st.Ball
        if not (root.Parent and cm.Parent and ball.Parent) then
            st.Active = false
            return
        end
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            st.Active = false
            return
        end
        local bp, rp = ball.Position, root.Position
        if bp.Y > rp.Y - 2.4 then return end
        local vel = ball.AssemblyLinearVelocity
        if vel.X * vel.X + vel.Z * vel.Z > 1444 or math.abs(vel.Y) > 8 then return end
        local dx = bp.X + vel.X * 0.1 - rp.X
        local dz = bp.Z + vel.Z * 0.1 - rp.Z
        local d = math.sqrt(dx * dx + dz * dz)
        if d > 6 + cfg.Add or d < 1.6 then return end
        local ux, uz = dx / d, dz / d
        local md = cm.MovingDirection
        if md.X * ux + md.Z * uz < -0.2 then return end
        local direction = Vector3.new(ux, 0, uz)
        cm.FacingDirection = direction
        cm.MovingDirection = direction
        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 24)
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function() VestaRS.Functions.StopBallReach() end })
    return true
end

function VestaRS.Functions.ApplyBallReach()
    local F = VestaRS.Functions
    if getgenv().VestaReach.Enabled then
        return F.StartBallReach()
    end
    F.StopBallReach()
    return true
end

getgenv().VestaAutoDribble = getgenv().VestaAutoDribble or {
    Enabled = false, Range = 16, Evade = true, EvadeStrength = 1.25, Aggro = true,
    Chains = true, DirLock = true, Shield = true, Lane = true, FirstTouch = true,
    God = false, -- max dribble profile
}

function VestaRS.Functions.StopAutoDribble()
    local st = VestaRS.AutoDribble
    VestaRS.AutoDribble = nil
    pcall(function() RunService:UnbindFromRenderStep("VestaDribbleEvade") end)
    if st and st.Conn then
        pcall(function() st.Conn:Disconnect() end)
    end
end

function VestaRS.Functions.AutoDribbleTick(st, now)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaAutoDribble
    st.Threats = nil
    local char = LocalPlayer.Character
    if not char or F.MatchPaused(char) then return end
    local ball = F.GetBall()
    local id = char:GetAttribute("DribbleId")
    if not ball or type(id) ~= "number" or ball:GetAttribute("Possessor") ~= id then return end
    local bodyState = char:GetAttribute("BodyState")
    if bodyState ~= nil and bodyState ~= "Animated" then return end
    if VestaRS.TrickActive or now < (VestaRS.ShotNext or 0) then return end
    if now < (VestaRS.SkillUntil or 0) then return end
    local root = char:FindFirstChild("Root")
    if not root then return end
    local rp = root.Position
    local shoot = getgenv().VestaAutoShoot
    if shoot and shoot.Enabled then
        local goal = F.SilentAimGoal()
        if goal then
            local limit = math.min(shoot.Range or 60, 22)
            local gx, gz = goal.x - rp.X, goal.z - rp.Z
            if gx * gx + gz * gz <= limit * limit then return end
        end
    end
    local v = root.AssemblyLinearVelocity
    local myVel = Vector3.new(v.X, 0, v.Z)
    local speed = myVel.Magnitude
    local facing = speed > 3 and myVel / speed or root.CFrame.LookVector
    local f = Vector3.new(facing.X, 0, facing.Z)
    if f.Magnitude < 0.01 then return end
    f = f.Unit
    local threats = F.DribbleThreats(char, rp, f, myVel, (cfg.Range or 14) + 5)
    st.Threats = threats
    st.ThreatAt = os.clock()
    st.Char = char
    if now - (st.SkillAt or 0) > 1.6 then st.Combo = 0 end
    local p = threats[1]
    if not p then return end
    if now < st.Next then return end
    local legit = getgenv().VestaLegit == true
    local pressure = F.LegitPressure(char, root, threats)
    local aggro = cfg.Aggro ~= false and not legit
    if legit then
        -- Adaptive: low pressure = almost no skills; high pressure = help more
        if pressure < 0.35 then return end
        local ttcNeed = 0.7 - pressure * 0.25
        local dNeed = 7.5 - pressure * 2.2
        local urgent = p.ttc <= ttcNeed or p.d <= dNeed
        if not urgent then return end
        if not p.ready and p.d > (3.2 + pressure * 1.5) then return end
        if p.ahead < -0.2 and p.d > 4.5 then return end
        local minGap = 1.15 - pressure * 0.55
        if now - (st.SkillAt or 0) < minGap then return end
        if not F.SafeFire("skill", minGap) then return end
    else
        local god = cfg.God == true
        local urgent = p.ttc <= (god and 1.35 or (aggro and 1.05 or 0.7))
            or p.d <= (god and 12 or (aggro and 9.5 or 7.5))
        if not urgent then return end
        if not p.ready and p.d > (god and 7 or (aggro and 5.5 or 4.0)) then return end
        if p.ahead < -0.35 and p.d > (god and 8 or 6) then return end
        if not F.SafeFire("skill", god and 0.18 or (aggro and 0.28 or 0.45)) then return end
    end
    local crowd = 0
    for _, t in ipairs(threats) do
        if t.d <= 15 then crowd += 1 end
    end
    -- Fire queued skill chain if ready
    if st.Chain and now >= (st.ChainAt or 0) and now >= (VestaRS.SkillUntil or 0) then
        if legit and pressure < 0.55 then
            st.Chain = nil
        else
            local chained = st.Chain
            st.Chain = nil
            if F.SafeFire("chain", legit and 0.7 or 0.4) then
                local okChain = F.TrySkill(st, chained, speed, now, 0.4)
                if okChain then
                    st.Combo = math.min((st.Combo or 0) + 1, 4)
                    st.SkillAt = now
                    st.Next = now + 0.35
                    return
                end
            end
        end
    end
    local rareMul = aggro and 1.35 or 1
    if cfg.God then rareMul = 2.1 end
    if legit then
        rareMul = 0.2 + pressure * 0.35
        if crowd < 2 and p.d > 6 and pressure < 0.6 then return end
    end
    local gesture = F.DribblePick(speed, p, threats, crowd, st.Last, rareMul)
    if not gesture then return end
    if legit and gesture.kind == "Rainbow" and (pressure < 0.75 or math.random() > 0.1) then
        gesture = F.DribblePick(speed, p, threats, crowd, st.Last, 0.15)
        if not gesture or gesture.kind == "Rainbow" then
            gesture = { kind = "Elastico", dir = (p.side or 0) >= 0 and "Left" or "Right" }
        end
    end
    -- Lane preference: bias skill side toward goal / open half
    if cfg.Lane ~= false then
        local goal = F.SilentAimGoal()
        if goal then
            local toGoal = Vector3.new(goal.x - rp.X, 0, goal.z - rp.Z)
            if toGoal.Magnitude > 1 then
                local side = f.X * toGoal.Z - f.Z * toGoal.X
                if math.abs(side) > 0.08 then
                    gesture.dir = side > 0 and "Left" or "Right"
                end
            end
        end
    end
    local rainbow = gesture.kind == "Rainbow"
    local cd = rainbow and 0.85 or 0.45
    if cfg.God then
        cd = rainbow and 0.55 or 0.28
    end
    local success = F.TrySkill(st, gesture, speed, now, cd)
    if success then
        st.Combo = math.min((st.Combo or 0) + 1, cfg.God and 6 or 4)
        st.SkillAt = now
        local gap = rainbow and 0.85 or (0.38 + 0.06 * st.Combo)
        if cfg.God then
            gap = rainbow and 0.5 or (0.22 + 0.04 * st.Combo)
        end
        st.Next = now + gap
    else
        st.Next = now + (cfg.God and 0.04 or 0.08)
    end
end

function VestaRS.Functions.StartAutoDribble()
    local F = VestaRS.Functions
    F.StopAutoDribble()
    local cfg = getgenv().VestaAutoDribble
    if cfg.Evade == nil then cfg.Evade = true end
    if cfg.EvadeStrength == nil then cfg.EvadeStrength = 1.0 end
    if cfg.Aggro == nil then cfg.Aggro = true end
    if cfg.Chains == nil then cfg.Chains = true end
    if cfg.DirLock == nil then cfg.DirLock = true end
    if cfg.Shield == nil then cfg.Shield = true end
    if cfg.Lane == nil then cfg.Lane = true end
    if cfg.FirstTouch == nil then cfg.FirstTouch = true end
    local st = { Acc = 0, Next = 0, Combo = 0 }
    VestaRS.AutoDribble = st
    st.Conn = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        local tickRate = VestaRS.Functions.TickGap(0.05)
        local perf = getgenv().VestaPerf
        if perf and (perf.Mode == "Ultra Smooth" or perf.Mode == "Max FPS") then
            tickRate = math.max(tickRate, 0.12)
        end
        if st.Acc < tickRate then return end
        st.Acc = 0
        if not getgenv().VestaAutoDribble.Enabled then
            st.Threats = nil
            return
        end
        local now = os.clock()
        local ok = pcall(F.AutoDribbleTick, st, now)
        if not ok then
            st.Threats = nil
            st.Next = now + 0.5
        end
    end)
    RunService:BindToRenderStep("VestaDribbleEvade", Enum.RenderPriority.Input.Value + 7, function()
        local c = getgenv().VestaAutoDribble
        if not c.Enabled then return end
        local now = os.clock()
        local char = LocalPlayer.Character
        if not char then return end
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local root = char:FindFirstChild("Root")
        if not (cm and root) then return end

        -- Direction lock during skills
        local lock = VestaRS.DirLock
        if c.DirLock ~= false and lock and now < (lock.Until or 0) and lock.Dir then
            local md = cm.MovingDirection
            local mag = Vector3.new(md.X, 0, md.Z).Magnitude
            if mag < 0.15 then mag = 0.85 end
            cm.MovingDirection = lock.Dir * mag
            cm.FacingDirection = lock.Dir
            return
        end

        if VestaRS.TrickActive or now < (VestaRS.ShotNext or 0) then return end

        -- First touch + receive→turn pattern (cut / drive / lane / escape)
        if c.FirstTouch ~= false then
            local ball = F.GetBall()
            local id = char:GetAttribute("DribbleId")
            if ball and type(id) == "number" and ball:GetAttribute("Possessor") == id then
                local had = st.HadBall
                if not had then
                    st.HadBall = true
                    VestaRS.BallPossessAt = now
                    local goal = F.SilentAimGoal()
                    local threats = st.Threats
                    local action, dir = F.PickReceiveAction(char, root, threats, goal)
                    st.TouchAction = action
                    st.TouchDir = dir
                    local god = c.God == true
                    -- Phase 1: settle touch; Phase 2: turn into action
                    st.TouchUntil = now + (god and 0.18 or 0.28)
                    st.TurnUntil = now + (god and 0.95 or 0.72)
                    st.TurnDir = dir
                    if action == "cut" or action == "escape" then
                        st.TouchUntil = now + (god and 0.14 or 0.22)
                        st.TurnUntil = now + (god and 1.05 or 0.85)
                    elseif action == "drive" then
                        st.TurnUntil = now + (god and 1.15 or 0.95)
                    end
                end
                if st.TouchUntil and now < st.TouchUntil and st.TouchDir then
                    cm.MovingDirection = st.TouchDir
                    cm.FacingDirection = st.TouchDir
                    pcall(function()
                        cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, 20)
                    end)
                    return
                end
                if st.TurnUntil and now < st.TurnUntil and st.TurnDir then
                    local blend = st.TurnDir
                    -- Refresh cut if pressure changed mid-turn
                    if st.TouchAction == "cut" and st.Threats and st.Threats[1] and st.Threats[1].d < 6 then
                        local _, nd = F.PickReceiveAction(char, root, st.Threats, F.SilentAimGoal())
                        if nd then blend = nd end
                    end
                    cm.MovingDirection = blend
                    cm.FacingDirection = blend
                    return
                end
            else
                st.HadBall = false
                st.TouchUntil = nil
                st.TurnUntil = nil
                st.TouchAction = nil
            end
        end

        local threats = st.Threats
        if not threats or #threats == 0 or now - (st.ThreatAt or 0) > 0.25 then return end
        if char ~= st.Char then return end

        local md = cm.MovingDirection
        local flat = Vector3.new(md.X, 0, md.Z)
        local mag = flat.Magnitude
        if mag < 0.1 then
            local look = root.CFrame.LookVector
            flat = Vector3.new(look.X, 0, look.Z)
            mag = flat.Magnitude
            if mag < 0.01 then return end
        end
        local desired = flat / mag
        local left = Vector3.new(desired.Z, 0, -desired.X)

        -- Shield: when pressure is close/behind, face slightly away and hold lane
        if c.Shield ~= false then
            local closest = threats[1]
            local shieldRange = c.God and 11 or 7.5
            if closest and closest.d <= shieldRange then
                local pressure = closest.dir
                local w = closest.ahead < 0.15 and (c.God and 1.05 or 0.75) or (c.God and 0.55 or 0.35)
                local shield = desired - pressure * w
                if shield.Magnitude > 0.01 then
                    desired = shield.Unit
                end
                cm.FacingDirection = desired
            end
        end

        -- Lane preference toward goal half-space
        if c.Lane ~= false then
            local goal = F.SilentAimGoal()
            if goal then
                local toGoal = Vector3.new(goal.x - root.Position.X, 0, goal.z - root.Position.Z)
                if toGoal.Magnitude > 4 then
                    desired = (desired * 0.72 + toGoal.Unit * 0.28)
                    if desired.Magnitude > 0.01 then desired = desired.Unit end
                end
            end
        end

        if not (c.Evade ~= false) then
            cm.MovingDirection = desired * mag
            return
        end

        local range = (c.Range or 14) + 2
        local vote, strongest = 0, 0
        for i = 1, math.min(#threats, 3) do
            local t = threats[i]
            if t.ahead > 0.05 and t.d < range then
                local w = 1 - t.d / range
                if not t.ready then w *= 0.5 end
                local s = desired.X * t.dir.Z - desired.Z * t.dir.X
                vote += (s >= 0 and 1 or -1) * w
                strongest = math.max(strongest, w * math.max(t.ahead, 0.15))
            end
        end
        if strongest <= 0 then
            cm.MovingDirection = desired * mag
            return
        end
        local want = vote >= 0 and 1 or -1
        local sign = want
        if st.LatSign and want ~= st.LatSign and now - (st.LatAt or 0) < 0.45 then
            sign = st.LatSign
        else
            st.LatSign = want
            st.LatAt = now
        end
        local mul = (c.EvadeStrength or 1.0)
        if c.God then mul = math.max(mul, 1.35) end
        local strength = math.clamp(strongest * (c.God and 2.8 or 2.1) * mul, 0, c.God and 2.1 or 1.55)
        local out = desired + left * sign * strength
        if out.Magnitude < 0.001 then return end
        cm.MovingDirection = out.Unit * mag
        if c.God then
            cm.FacingDirection = out.Unit
        end
    end)
    VestaRS.ConnectionController.Insert(st.Conn)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopAutoDribble()
    end })
    return true
end

function VestaRS.Functions.BallPastLine(ball)
    local H = VestaRS
    local now = os.clock()
    local cache = H.GoalLineCache
    if not cache or now - cache.At > (cache.Lines and 3 or 1) then
        if not H.DribbleContacts then
            local shared = Services.ReplicatedStorage:FindFirstChild("Shared")
            local gameFolder = shared and shared:FindFirstChild("Game")
            local dribble = gameFolder and gameFolder:FindFirstChild("Dribble")
            if dribble then
                local ok, mod = pcall(require, dribble)
                if ok and type(mod) == "table" then
                    H.DribbleContacts = mod.Contacts
                end
            end
        end
        local contacts = H.DribbleContacts
        cache = { At = now, Lines = contacts and contacts.goalLines() or nil }
        H.GoalLineCache = cache
    end
    local lines = cache.Lines
    if not lines then return false end
    local x = ball.Position.X
    return x < lines[1] or x > lines[2]
end

function VestaRS.Functions.MatchPausedRaw(char)
    local F = VestaRS.Functions
    local team = char:GetAttribute("Team")
    if team ~= "Blue" and team ~= "Red" then return true end
    if LocalPlayer:GetAttribute("InTutorial") == true then return true end
    if workspace:GetAttribute("ClubMatch") == true then
        local state = workspace:GetAttribute("ClubMatchState")
        if state == "Waiting" or state == "Over" then return true end
        if state == "Starting" then
            local go = workspace:GetAttribute("ClubMatchGo")
            if type(go) ~= "number" or workspace:GetServerTimeNow() < go then return true end
        end
    end
    local hold = LocalPlayer:GetAttribute("KickoffHold")
    if type(hold) == "number" and hold > workspace:GetServerTimeNow() then return true end
    local ball = F.GetBall()
    if ball and F.BallPastLine(ball) then return true end
    local celebration = F.ClientModule("GoalCelebration")
    if celebration and type(celebration.current) == "function" then
        local ok, current = pcall(celebration.current)
        if ok and current ~= nil then return true end
    end
    local replay = F.ClientModule("InstantReplay")
    if replay and type(replay.playing) == "function" then
        local ok, playing = pcall(replay.playing)
        if ok and playing == true then return true end
    end
    local lobby = F.ClientModule("Lobby")
    if lobby and type(lobby.benched) == "function" then
        local ok, benched = pcall(lobby.benched)
        if ok and benched == true then return true end
    end
    local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
    local ui = gui and gui:FindFirstChild("GameUI")
    local popup = ui and ui:FindFirstChild("GoalPopup")
    if popup and popup:IsA("GuiObject") and popup.Visible then return true end
    return false
end

function VestaRS.Functions.MatchPaused(char)
    local H = VestaRS
    local now = os.clock()
    if H.PausedChar == char and now - (H.PausedAt or 0) < 0.08 then
        return H.PausedValue
    end
    local paused = H.Functions.MatchPausedRaw(char)
    H.PausedChar, H.PausedAt, H.PausedValue = char, now, paused
    return paused
end

function VestaRS.Functions.SprintBase()
    local cached = VestaRS.SprintBase
    if cached then return cached end
    local speed = 36
    pcall(function()
        local tuning = require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("MannequinAnimation"):WaitForChild("Tuning"))
        speed = tuning.Speed.Sprint
    end)
    VestaRS.SprintBase = speed
    return speed
end

function VestaRS.Functions.GuardFocus(subject, goal)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaGuard
    local pos = subject.Position
    local vel = subject.AssemblyLinearVelocity
    local linear = pos + vel * cfg.Predict
    if vel.Magnitude < 8 or not F.SilentAimModules() then return linear, false end
    local SA = getgenv().VestaSilentAim
    local state = SA.BallView.freeSim()
    local p, v, s = pos, vel, Vector3.zero
    if state then p, v, s = state.pos, state.vel, state.spin or Vector3.zero end
    local ok, list, gy = pcall(function()
        local ground = SA.BallView.groundBallY(p)
        return F.ShotPredict(SA.Flight.params(subject), p, v, s, ground, 2.5, 1 / 30), ground
    end)
    if not ok or type(list) ~= "table" or #list == 0 then return linear, false end
    local attacked = F.SilentAimGoal()
    if attacked then
        local sign = (attacked.x - goal.X) > 0 and 1 or -1
        if (p.X - goal.X) * sign > 0 then
            for _, e in ipairs(list) do
                if (e.pos.X - goal.X) * sign <= 0 then
                    if math.abs(e.pos.Z - goal.Z) <= attacked.half + 2 and e.pos.Y - attacked.ground <= (attacked.top - attacked.ground) + 1.5 then
                        return e.pos, true
                    end
                    break
                end
            end
        end
    end
    if p.Y - gy <= 1.6 then
        for _, e in ipairs(list) do
            if e.t >= cfg.Predict then return e.pos, false end
        end
        return list[#list].pos, false
    end
    for _, e in ipairs(list) do
        if e.t > 0.1 and e.pos.Y - gy <= 1.6 then return e.pos, false end
    end
    return list[#list].pos, false
end

function VestaRS.Functions.StartGuard()
    local F = VestaRS.Functions
    F.StopGuard()
    local cfg = getgenv().VestaGuard
    cfg.Engage = cfg.Engage or 22
    local st = { Acc = 0, Active = false, Engaged = false, Controlling = false, ResumeAt = 0 }
    VestaRS.GuardState = st

    local function finite(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 100000 and math.abs(v.Y) < 100000 and math.abs(v.Z) < 100000
    end

    local function downed(char)
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return true end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim and anim.body and anim.body.active then return true end
        end
        return false
    end

    local function release()
        if st.Controlling then
            local cm = st.Cm
            if cm and cm.Parent then
                cm.MovingDirection = Vector3.zero
            end
        end
        st.Controlling = false
        st.Active = false
        st.Face = nil
        st.StuckAt = nil
    end

    local function pause(seconds)
        st.ResumeAt = os.clock() + seconds
        st.Engaged = false
        release()
    end

    local function clearCarrier()
        st.CarrierId, st.CarrierPart, st.CarrierModel = nil, nil, nil
    end

    local function evaluate()
        local char = LocalPlayer.Character
        if not char then return false end
        if downed(char) then
            pause(0.5)
            return false
        end
        if os.clock() < st.ResumeAt then return false end
        if F.MatchPaused(char) then
            st.Engaged = false
            return false
        end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        if not (root and cm) then return false end
        if not finite(root.Position) then return false end
        local ball = F.GetBall()
        if not ball or not finite(ball.Position) then return false end
        local goal = F.GuardOwnGoal()
        if not goal then return false end
        local id = char:GetAttribute("DribbleId")
        local possessor = ball:GetAttribute("Possessor")
        local held = type(possessor) == "number" and possessor ~= 0
        local mate = false
        local carrier
        if held then
            if possessor == id then
                clearCarrier()
                st.Engaged = false
                return false
            end
            if st.CarrierId ~= possessor or not (st.CarrierPart and st.CarrierPart.Parent) then
                clearCarrier()
                st.CarrierId = possessor
                for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
                    if model ~= char and model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
                        local r = model:FindFirstChild("Root")
                        if r and r:IsA("BasePart") then
                            st.CarrierPart = r
                            st.CarrierModel = model
                        end
                        break
                    end
                end
            end
            carrier = st.CarrierPart
            local model = st.CarrierModel
            if model then
                local theirTeam = model:GetAttribute("Team")
                if theirTeam ~= nil and theirTeam == char:GetAttribute("Team") then
                    if cfg.IgnoreTeammates then
                        st.Engaged = false
                        return false
                    end
                    mate = true
                    carrier = nil
                end
            end
        else
            clearCarrier()
            if ball:GetAttribute("ReleasedBy") == id then
                local releasedAt = ball:GetAttribute("ReleasedAt")
                if type(releasedAt) == "number" and workspace:GetServerTimeNow() - releasedAt < 1.2 then
                    st.Engaged = false
                    return false
                end
            end
        end
        local rp = root.Position
        local subject = carrier or ball
        local sp = subject.Position
        if not finite(sp) then return false end
        local dx, dz = sp.X - rp.X, sp.Z - rp.Z
        local d = math.sqrt(dx * dx + dz * dz)
        local engaged = d <= (st.Engaged and cfg.Engage * 1.3 or cfg.Engage)
        if engaged and not carrier and ball.Position.Y > rp.Y - 2.4 then
            engaged = false
        end
        if mate then engaged = false end
        st.Engaged = engaged
        if engaged and carrier then
            local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
            if not (type(readyAt) == "number" and readyAt > workspace:GetServerTimeNow()) then
                local target, distance = F.FindPokeTarget()
                if target and distance <= 6.5 then
                    F.FirePoke()
                end
            end
        end
        st.Focus = nil
        if not carrier then
            st.Focus = F.GuardFocus(ball, goal)
        end
        st.Char = char
        st.MyId = id
        st.Speed = F.SprintBase() * math.max(getgenv().VestaSprint.Boost or 1, 1)
        st.Root, st.Cm, st.Ball, st.Carrier, st.Goal = root, cm, ball, carrier, goal
        st.Active = true
        return true
    end

    st.Gate = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        if st.Acc < VestaRS.Functions.TickGap(0.1) then return end
        st.Acc = 0
        if not cfg.Enabled then
            release()
            return
        end
        local ok, ready = pcall(evaluate)
        if not (ok and ready) then
            release()
        end
    end)

    local function steer(target, dt)
        if not finite(target) or target.Magnitude < 0.001 then
            return st.Face
        end
        target = target.Unit
        local cur = st.Face
        if not cur or not finite(cur) or cur.Magnitude < 0.001 then
            local look = st.Root.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            cur = flat.Magnitude > 0.001 and flat.Unit or target
        else
            cur = cur.Unit
        end
        local angle = math.acos(math.clamp(cur:Dot(target), -1, 1))
        local step = 9 * dt
        if angle ~= angle or angle <= step then
            st.Face = target
            return target
        end
        local rotated = CFrame.Angles(0, cur:Cross(target).Y >= 0 and step or -step, 0) * cur
        rotated = Vector3.new(rotated.X, 0, rotated.Z)
        if rotated.Magnitude < 0.001 or not finite(rotated) then
            st.Face = target
            return target
        end
        st.Face = rotated.Unit
        return st.Face
    end

    local function drive(dt)
        local root, cm, ball, carrier, goal, char = st.Root, st.Cm, st.Ball, st.Carrier, st.Goal, st.Char
        if not (root.Parent and cm.Parent and ball.Parent and char and char.Parent) then
            release()
            return
        end
        if downed(char) then
            pause(0.5)
            return
        end
        if F.MatchPaused(char) then
            release()
            return
        end
        if os.clock() < st.ResumeAt then
            release()
            return
        end
        local active = cm.ActiveController
        if active == nil or active.Name == "BodyIdleController" then
            local gc = cm:FindFirstChild("GroundController")
            if gc then cm.ActiveController = gc end
        end
        local possessor = ball:GetAttribute("Possessor")
        if possessor ~= nil and possessor ~= 0 and possessor == st.MyId then
            release()
            return
        end
        local subject = carrier or ball
        if not subject.Parent then
            release()
            return
        end
        local pos = subject.Position
        local vel = subject.AssemblyLinearVelocity
        local rp = root.Position
        if not (finite(pos) and finite(vel) and finite(rp)) then
            release()
            return
        end
        if vel.Magnitude > 120 then
            vel = vel.Unit * 120
        end
        local move, face
        if st.Engaged then
            local lead = carrier and 0.18 or 0.12
            local mx, mz = pos.X + vel.X * lead - rp.X, pos.Z + vel.Z * lead - rp.Z
            local dist = math.sqrt(mx * mx + mz * mz)
            if dist > 0.8 then
                local dir = Vector3.new(mx / dist, 0, mz / dist)
                move = dir * math.clamp(dist / 5, 0, 1)
                if dist > 2.5 then
                    face = dir
                end
            end
        else
            local focus = (not carrier and st.Focus) or (pos + vel * cfg.Predict)
            local px, pz = focus.X, focus.Z
            local gx, gz = goal.X - px, goal.Z - pz
            local gd = math.sqrt(gx * gx + gz * gz)
            if gd < 1 then
                release()
                return
            end
            local ux, uz = gx / gd, gz / gd
            local stand = math.min(cfg.Distance, gd * 0.5)
            local mx, mz = px + ux * stand - rp.X, pz + uz * stand - rp.Z
            local dist = math.sqrt(mx * mx + mz * mz)
            if dist > 0.8 then
                move = Vector3.new(mx / dist, 0, mz / dist) * math.clamp(dist / 4, 0, 1)
            end
            local fx, fz = pos.X - rp.X, pos.Z - rp.Z
            local fd = math.sqrt(fx * fx + fz * fz)
            if fd > 4 then
                face = Vector3.new(fx / fd, 0, fz / fd)
            end
        end
        if move then
            cm.MovingDirection = move
            cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, st.Speed)
        else
            cm.MovingDirection = Vector3.zero
        end
        if face then
            local facing = steer(face, dt)
            if facing then
                cm.FacingDirection = facing
            end
        end
        st.Controlling = true
        local rv = root.AssemblyLinearVelocity
        if move and move.Magnitude > 0.5 and rv.X * rv.X + rv.Z * rv.Z < 1 then
            st.StuckAt = st.StuckAt or os.clock()
            if os.clock() - st.StuckAt > 1.5 then
                pause(0.6)
            end
        else
            st.StuckAt = nil
        end
    end

    RunService:BindToRenderStep("VestaGuard", Enum.RenderPriority.Input.Value + 10, function(dt)
        if not st.Active then
            if st.Controlling then release() end
            return
        end
        if not pcall(drive, dt) then
            release()
        end
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function() VestaRS.Functions.StopGuard() end })
end

getgenv().VestaKeeper = getgenv().VestaKeeper or {}
for k, v in pairs({ Enabled = false, Depth = 4.5, DiveRange = 22, Poke = true, Dive = true, Gather = true, Rush = true, RushRange = 34, DiveLead = 0.0, DiveBias = 0.0, CommitRange = 45, StandReach = 2 }) do
    if getgenv().VestaKeeper[k] == nil then
        getgenv().VestaKeeper[k] = v
    end
end
getgenv().VestaKeeper.Enabled = false

function VestaRS.Functions.KeeperGoal()
    local F = VestaRS.Functions
    local char = LocalPlayer.Character
    local now = os.clock()
    local cache = VestaRS.KeeperGoalCache
    if cache and cache.Char == char and now - cache.At < 0.5 then
        return cache.Value
    end
    local attacked = F.SilentAimGoal()
    if not attacked then return nil end
    local parts = {}
    local mid = 0
    for _, part in ipairs(Services.CollectionService:GetTagged("SoccerGoalFrame")) do
        if part:IsA("BasePart") and part:IsDescendantOf(workspace) then
            parts[#parts + 1] = part
            mid += part.Position.X
        end
    end
    if #parts < 2 then return nil end
    mid /= #parts
    local own, far = nil, -1
    for _, part in ipairs(parts) do
        local d = math.abs(part.Position.X - attacked.x)
        if d > far then
            far = d
            own = part
        end
    end
    local side = own.Position.X < mid and -1 or 1
    local q = own.Size.Y / 9.142857142857142
    local ground = own.Position.Y - own.Size.Y / 2
    local value = {
        x = own.Position.X - side * own.Size.X / 2 + side * 0.21428571428571425 * q,
        z = own.Position.Z,
        half = 13.071428571428571 * q,
        top = ground + 8.714285714285714 * q,
        ground = ground,
        side = side,
        inward = Vector3.new(-side, 0, 0),
    }
    VestaRS.KeeperGoalCache = { Char = char, At = now, Value = value }
    return value
end

function VestaRS.Functions.KeeperActions()
    local H = VestaRS
    local cached = H.KeeperActionCache
    if cached and os.clock() - cached.At < 5 and (not cached.Dive or cached.Dive.Parent) and (not cached.Slide or cached.Slide.Parent) then
        return cached
    end
    local found = { At = os.clock() }
    local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
    if scripts then
        for _, inst in ipairs(scripts:GetDescendants()) do
            if inst:IsA("InputAction") then
                local name = inst.Name:lower()
                if not found.Dive and (name:find("dive") or name == "block") then
                    local ok, kind = pcall(function() return inst.Type end)
                    if ok and kind == Enum.InputActionType.Bool then
                        found.Dive = inst
                    end
                elseif not found.Slide and inst.Name == "Slide" then
                    found.Slide = inst
                end
            end
        end
    end
    H.KeeperActionCache = found
    return found
end

function VestaRS.Functions.KeeperReady(action)
    if not (action and action.Parent) then return false end
    local ok, enabled = pcall(function()
        local parent = action.Parent
        return action.Enabled and not (parent:IsA("InputContext") and not parent.Enabled)
    end)
    return ok and enabled == true
end

function VestaRS.Functions.KeeperFire(action)
    local H = VestaRS
    local bindings = H.KeeperBindings
    if not bindings then
        bindings = {}
        H.KeeperBindings = bindings
        H.ConnectionController.Insert({ Disconnect = function()
            for _, b in pairs(bindings) do
                pcall(function() b:Destroy() end)
            end
            H.KeeperBindings = nil
        end })
    end
    local binding = bindings[action]
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        binding = Instance.new("InputBinding")
        binding.Name = "VestaKeeper"
        binding.Type = Enum.InputBindingType.Scriptable
        binding.Parent = action
        bindings[action] = binding
    end
    binding:Fire(true)
    task.delay(0.06, function()
        pcall(function() binding:Fire(false) end)
    end)
    return true
end

function VestaRS.Functions.KeeperCarrier(possessor)
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model:IsA("Model") and model:GetAttribute("DribbleId") == possessor then
            local root = model:FindFirstChild("Root")
            if root and root:IsA("BasePart") then
                return model, root
            end
        end
    end
    return nil, nil
end

function VestaRS.Functions.KeeperDiveEnv()
    local H = VestaRS
    if H.KeeperDiveData then return H.KeeperDiveData end
    if H.KeeperDiveFail and os.clock() - H.KeeperDiveFail < 3 then return nil end
    local ok, data = pcall(function()
        local shared = Services.ReplicatedStorage:FindFirstChild("Shared")
        local gameFolder = shared and shared:FindFirstChild("Game")
        local netModule = shared and shared:FindFirstChild("Net")
        local divesModule = gameFolder and gameFolder:FindFirstChild("KeeperDives")
        if not (netModule and divesModule) then return nil end
        local Net = require(netModule)
        return { Dives = require(divesModule), Remote = Net:RemoteEvent("MannequinDev") }
    end)
    if ok and type(data) == "table" and data.Remote then
        H.KeeperDiveData = data
        return data
    end
    H.KeeperDiveFail = os.clock()
    return nil
end

task.spawn(VestaRS.Functions.KeeperDiveEnv)

function VestaRS.Functions.StopKeeper()
    pcall(function() RunService:UnbindFromRenderStep("VestaKeeper") end)
    local st = VestaRS.KeeperState
    VestaRS.KeeperState = nil
    if st and st.Controlling and st.Cm and st.Cm.Parent then
        pcall(function() st.Cm.MovingDirection = Vector3.zero end)
    end
end

for k, v in pairs({ Lead = 0.03, ArmReach = 3.4, MinShotSpeed = 14, Predive = 0.1, LongAggr = 0.5, DiveBoost = 10, DiveStyle = "Auto", VReach = 2.8, ReachHeight = 6.6, MaxCatchDepth = 16, RunAccel = 0.28 }) do
    if getgenv().VestaKeeper[k] == nil then
        getgenv().VestaKeeper[k] = v
    end
end

getgenv().VestaKeeperBody = getgenv().VestaKeeperBody or { Enabled = false, Torso = 1.4, Arm = 1.2, Catch = false }
getgenv().VestaKeeperBody.Enabled = false

VestaRS.BodySlots = {
    Chest = "Torso", Pelvis = "Torso", Head = "Torso", Hair = "Torso",
    LeftUpperArm = "Arm", RightUpperArm = "Arm", LeftForearm = "Arm", RightForearm = "Arm", LeftHand = "Arm", RightHand = "Arm",
}

function VestaRS.Functions.KeeperDiveDirect(char, kind, vec)
    local F = VestaRS.Functions
    if kind == "Jump" then return false end
    local env = F.KeeperDiveEnv()
    local mod = F.MannequinClientModule()
    local goal = F.KeeperGoal()
    if not (env and mod and goal) then return false end
    local okA, anim = pcall(mod.getAnimator, char)
    if not okA or not anim then return false end
    local body = anim.body or (anim.getBody and anim:getBody())
    if not body or body.active then return false end
    local dir = Vector3.new(vec.X, 0, vec.Z)
    if dir.Magnitude < 0.001 then return false end
    dir = dir.Unit
    local face = Vector3.new(dir.Z, 0, -dir.X)
    if face.X * goal.inward.X + face.Z * goal.inward.Z < 0 then
        face = -face
    end
    local ok, started = pcall(body.keyDive, body, kind, dir, face)
    if not (ok and started) then return false end
    local kdive = body.kdive
    local payload = nil
    if kdive then
        local boost = getgenv().VestaKeeper.DiveBoost or 0
        if boost > 0 then
            local add = dir * boost
            if kdive.animated and kdive.move and kdive.move.carry then
                kdive.move.carry = kdive.move.carry + add
            elseif kdive.carry then
                kdive.carry = kdive.carry + add
            end
        end
        if kdive.animated then
            local eok, encoded = pcall(env.Dives.encode, kdive.move)
            if eok then payload = encoded end
        end
    end
    env.Remote:FireServer("Dive" .. kind, dir, payload)
    return true
end

function VestaRS.Functions.KeeperDive(char, kind, vec)
    local F = VestaRS.Functions
    local mod = F.MannequinClientModule()
    if not mod then return false end
    if char:GetAttribute("BodyState") ~= "Animated" then return false end
    if mod.keeperReady and not mod.keeperReady() then return false end
    if kind == "Jump" then
        if not mod.keeperJump then return false end
        return pcall(mod.keeperJump)
    end
    local ok, res = pcall(F.KeeperDiveDirect, char, kind, vec)
    return ok and res == true
end

function VestaRS.Functions.KeeperDiveProfile(kind)
    local H = VestaRS
    local cache = H.KeeperProfiles2
    if not cache then
        cache = {}
        H.KeeperProfiles2 = cache
    end
    if cache[kind] ~= nil then return cache[kind] or nil end
    local mod = H.Functions.KeeperDivesModule()
    if not (mod and type(mod.track) == "function" and type(mod.hips) == "function") then return nil end
    local ok, tr = pcall(mod.track, kind)
    if not ok or type(tr) ~= "table" or not tr.right then
        cache[kind] = false
        return nil
    end
    local limit = math.min(tr.ragAt or tr.touch or tr.duration, tr.duration)
    local step = 0.02
    local n = math.max(math.floor(limit / step), 2)
    local okB, base = pcall(mod.hips, tr.right, 0)
    if not okB then
        cache[kind] = false
        return nil
    end
    local D, Hh = {}, {}
    for i = 0, n do
        local okP, p = pcall(mod.hips, tr.right, i * step)
        if not okP then
            cache[kind] = false
            return nil
        end
        D[i + 1] = math.abs(p.X - base.X)
        Hh[i + 1] = p.Y
    end
    local prof = { step = step, D = D, H = Hh, tmax = n * step, takeoff = tr.takeoff, touch = tr.touch }
    cache[kind] = prof
    return prof
end

function VestaRS.Functions.KeeperPredict(params, pos, vel, spin, gy, horizon)
    local Flight = getgenv().VestaSilentAim.Flight
    local list = {}
    local v, s = vel, spin
    local rolling = false
    local t, n = 0, 0
    while t < horizon do
        local dt = t < 1.2 and 1 / 60 or 1 / 30
        local np, nv, ns
        if rolling then
            np, nv, ns = Flight.rollStep(pos, v, s, dt, params)
        else
            np, nv, ns = Flight.airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                np = Vector3.new(np.X, gy, np.Z)
                local bv, bs = Flight.bounce(nv, ns, params)
                if bv.Y < Flight.BOUNCE_MIN then
                    bv, bs = Flight.toGround(bv, bs)
                    rolling = true
                end
                nv, ns = bv, bs
            end
        end
        pos, v, s = np, nv, ns
        t += dt
        n += 1
        list[n] = { t = t, pos = pos }
    end
    return list
end

function VestaRS.Functions.KeeperCatchPoint(list, pos, goal, kd, cfg)
    local side, lineX = goal.side, goal.x
    local prev, prevT = pos, 0
    local first, cross
    for _, e in ipairs(list) do
        local p = e.pos
        local depth = (lineX - p.X) * side
        local h = p.Y - goal.ground
        if not first and e.t >= 0.03 and depth >= 0 and depth <= kd and depth <= cfg.MaxCatchDepth and h >= -0.3 and h <= cfg.ReachHeight then
            first = { t = e.t, pos = p }
        end
        if (prev.X - lineX) * side < 0 and (p.X - lineX) * side >= 0 then
            local a = (lineX - prev.X) / (p.X - prev.X)
            cross = { t = prevT + (e.t - prevT) * a, pos = prev:Lerp(p, a) }
            break
        end
        prev, prevT = p, e.t
    end
    return first, cross
end

function VestaRS.Functions.KeeperClaimPoint(list, goal, cfg)
    for _, e in ipairs(list) do
        local p = e.pos
        local depth = (goal.x - p.X) * goal.side
        if e.t >= 0.1 then
            if depth < -1 then return nil end
            if depth >= 0.5 and depth <= 20 and math.abs(p.Z - goal.z) <= goal.half * 1.7 then
                local h = p.Y - goal.ground
                if h >= -0.3 and h <= cfg.ReachHeight + 0.6 then
                    return { t = e.t, pos = p }
                end
            end
        end
    end
    return nil
end

function VestaRS.Functions.KeeperRunDist(T, vz0, top, accelT)
    if T <= 0 then return 0 end
    local a = top / accelT
    local tTop = math.max((top - vz0) / a, 0)
    if T <= tTop then
        return vz0 * T + 0.5 * a * T * T
    end
    return vz0 * tTop + 0.5 * a * tTop * tTop + top * (T - tTop)
end

function VestaRS.Functions.KeeperDiveFit(prof, need, hy, carry, rem, runFn, arm, vtol, off)
    local ct = math.max(prof.takeoff or 0.15, 0.15)
    local bestDef = math.huge
    for i = 1, #prof.D do
        local t = (i - 1) * prof.step
        local c = math.min(t, ct)
        local disp = prof.D[i] + carry * (c - c * c / (2 * ct)) + arm + runFn(math.max(rem - t, 0))
        local dl = math.max(need - disp, 0)
        local dv = math.max(math.abs(hy - (prof.H[i] + off)) - vtol, 0)
        if dl <= 0 and dv <= 0 then
            return t, 0
        end
        if dl + dv < bestDef then bestDef = dl + dv end
    end
    return nil, bestDef
end

function VestaRS.Functions.KeeperDiveVector(plan, root, lat, hy)
    local cfg = getgenv().VestaKeeper
    local goal = plan.goal
    local sign = lat >= 0 and 1 or -1
    local style = cfg.DiveStyle
    local bias = 0
    if style == "Back" then
        bias = -0.6
    elseif style == "Outside" then
        bias = 0.5
    elseif style == "Auto" then
        local dxp = (plan.hit.pos.X - root.Position.X) * goal.inward.X
        if dxp < -1 or hy > 5.4 then
            bias = -math.clamp(0.3 + math.max(-dxp, 0) * 0.15, 0.3, 0.65)
        elseif dxp > 1.3 then
            bias = math.clamp(0.2 + dxp * 0.1, 0.2, 0.5)
        end
    end
    return Vector3.new(goal.inward.X * bias, 0, sign).Unit
end

function VestaRS.Functions.ApplyKeeperBody()
    local saved = VestaRS.KeeperBodySaved
    if not saved then return end
    local B = getgenv().VestaKeeperBody
    local KH, c = saved.KH, saved.Consts
    KH.SAVE_PAD = math.max(c.SAVE_PAD, B.Arm * 0.6)
    KH.SMOTHER_REACH = c.SMOTHER_REACH + B.Arm * 0.5
    KH.MEET_SLACK = c.MEET_SLACK + B.Arm * 0.25
    KH.GATHER_REACH = c.GATHER_REACH + B.Torso * 0.8
    KH.GATHER_HIGH = c.GATHER_HIGH + B.Torso
    if B.Catch then
        KH.CATCH_EASY = 400
        KH.CATCH_SPEED = 600
        for _, name in ipairs({ "Pelvis", "Head" }) do
            if KH.CATCH_PARTS[name] == nil then
                KH.CATCH_PARTS[name] = true
                saved.Added[name] = true
            end
        end
    else
        KH.CATCH_EASY = c.CATCH_EASY
        KH.CATCH_SPEED = c.CATCH_SPEED
        for name in pairs(saved.Added) do
            KH.CATCH_PARTS[name] = nil
            saved.Added[name] = nil
        end
    end
end

function VestaRS.Functions.StopKeeperBody()
    local saved = VestaRS.KeeperBodySaved
    VestaRS.KeeperBodySaved = nil
    if not saved then return end
    if saved.Contacts.hitPad == saved.Wrapper then
        saved.Contacts.hitPad = saved.Orig
    end
    local KH = saved.KH
    for k, v in pairs(saved.Consts) do
        KH[k] = v
    end
    for name in pairs(saved.Added) do
        KH.CATCH_PARTS[name] = nil
    end
end

function VestaRS.Functions.StartKeeperBody()
    local F = VestaRS.Functions
    F.StopKeeperBody()
    local ok, mods = pcall(function()
        local g = Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game")
        return { Contacts = require(g:WaitForChild("Dribble")).Contacts, KH = require(g:WaitForChild("KeeperHands")) }
    end)
    if not ok or type(mods) ~= "table" or not mods.Contacts or not mods.KH then return false end
    local Contacts, KH = mods.Contacts, mods.KH
    local orig = Contacts.hitPad
    local function wrapper(part)
        local base = orig and orig(part) or 0
        local cfg = getgenv().VestaKeeperBody
        if not cfg.Enabled then return base end
        local model = part.Parent
        if not model or model ~= LocalPlayer.Character then return base end
        local slot = VestaRS.BodySlots[part.Name]
        if not slot or model:GetAttribute("Role") ~= "Goalkeeper" then return base end
        local state = model:GetAttribute("BodyState")
        if state ~= nil and state ~= "Animated" and state ~= "Diving" then return base end
        return math.max(base, slot == "Torso" and cfg.Torso or cfg.Arm)
    end
    local saved = { Contacts = Contacts, Orig = orig, Wrapper = wrapper, KH = KH, Consts = {}, Added = {} }
    for _, k in ipairs({ "CATCH_EASY", "CATCH_SPEED", "SAVE_PAD", "GATHER_REACH", "GATHER_HIGH", "SMOTHER_REACH", "MEET_SLACK" }) do
        saved.Consts[k] = KH[k]
    end
    Contacts.hitPad = wrapper
    VestaRS.KeeperBodySaved = saved
    F.ApplyKeeperBody()
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopKeeperBody()
    end })
    return true
end

function VestaRS.Functions.KeeperDecide(plan, root, cm, now)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaKeeper
    local B = getgenv().VestaKeeperBody
    local hit = plan.hit
    if not hit then return nil end
    local goal = plan.goal
    local rp = root.Position
    local rem = plan.at + hit.t - now
    if rem < -0.08 or rem > 1.6 or plan.speed < cfg.MinShotSpeed then return nil end
    local lat = hit.pos.Z - rp.Z
    local alat = math.abs(lat)
    local hy = hit.pos.Y - goal.ground
    local long = math.clamp(((plan.dist or 0) - 30) / 60, 0, 1) * cfg.LongAggr
    local torso = B.Enabled and B.Torso or 0
    local armPad = B.Enabled and B.Arm or 0
    local standReach = cfg.StandReach + 1.2 + torso + armPad * 0.5
    local standH = 5.2 + torso
    local gc = cm and cm:FindFirstChild("GroundController")
    local accelT = math.clamp(gc and gc.AccelerationTime or cfg.RunAccel, 0.12, 0.5)
    local top = F.SprintBase() * math.max(getgenv().VestaSprint.Boost or 1, 1)
    local sign = lat >= 0 and 1 or -1
    local vz = root.AssemblyLinearVelocity.Z * sign
    local function runFn(T)
        return F.KeeperRunDist(T, vz, top, accelT)
    end
    local canRun = runFn(math.max(rem - 0.1, 0))
    if alat <= standReach + canRun * 0.85 and hy <= standH then return nil end
    if hy > standH and hy <= standH + 3 and alat <= standReach + 0.6 + canRun * 0.5 then
        return "Jump", rem, 0.3 + cfg.Lead + cfg.Predive * 0.5, lat, Vector3.new(0, 0, sign)
    end
    if alat > cfg.DiveRange * (1 + long * 0.6) * 1.1 + torso then return nil end
    local vec = F.KeeperDiveVector(plan, root, lat, hy)
    local need = alat / math.max(math.abs(vec.Z), 0.5)
    local arm = cfg.ArmReach + armPad + long * 1.2
    local vtol = cfg.VReach + torso * 0.6
    local offs = { Low = 0.7, Mid = 1.2, High = 1.9 }
    local carry = math.clamp(vz, -24, 24) + cfg.DiveBoost
    local best
    for _, kind in ipairs({ "Low", "Mid", "High" }) do
        local prof = F.KeeperDiveProfile(kind)
        if prof then
            local t, deficit = F.KeeperDiveFit(prof, need, hy, carry, rem, runFn, arm, vtol, offs[kind])
            local score = t and math.max(t - rem, 0) * 4 or 10 + deficit
            if t then
                local idx = math.min(math.floor(t / prof.step) + 1, #prof.H)
                score += math.abs(hy - (prof.H[idx] + offs[kind])) * 0.2
            end
            if not best or score < best.score then
                best = { kind = kind, t = t or prof.tmax, score = score }
            end
        end
    end
    if not best then return nil end
    local lag = math.clamp(plan.lag or 0, 0, 0.25)
    local pre = cfg.Predive * (0.4 + math.clamp((plan.speed - 30) / 70, 0, 1)) * (1 + long)
    return best.kind, rem, best.t + cfg.Lead + lag * 0.4 + pre, lat, vec
end

function VestaRS.Functions.KeeperPlan(char, root, ball, goal)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaKeeper
    local st = VestaRS.KeeperState
    local id = char:GetAttribute("DribbleId")
    local myTeam = char:GetAttribute("Team")
    local possessor = ball:GetAttribute("Possessor")
    local rp = root.Position
    local bp = ball.Position
    local gz = goal.z
    local inward = goal.inward
    local near = cfg.Depth
    local limit = goal.half - 2.5
    local now = os.clock()

    local function spotFor(point)
        local dx, dz = point.X - goal.x, point.Z - gz
        local dist = math.sqrt(dx * dx + dz * dz)
        local ux, uz = inward.X, 0
        if dist > 1 then
            ux, uz = dx / dist, dz / dist
        end
        local along = ux * inward.X
        if along < 0.35 then
            uz = (uz >= 0 and 1 or -1) * 0.9367496997597597
            along = 0.35
        end
        local t = math.clamp((dist - 14) / 90, 0, 1)
        local depth = near + near * 1.2 * t
        local z = math.clamp(uz * depth / along, -limit, limit)
        return Vector3.new(goal.x + inward.X * depth, rp.Y, gz + z)
    end

    if type(possessor) == "number" and possessor ~= 0 then
        if possessor == id then return nil end
        local model, croot = F.KeeperCarrier(possessor)
        if not croot then
            return { kind = "hold", target = spotFor(bp), look = bp }
        end
        local cp = croot.Position
        local cv = croot.AssemblyLinearVelocity
        local ahead = Vector3.new(cp.X + cv.X * 0.25, cp.Y, cp.Z + cv.Z * 0.25)
        local plan = { kind = "hold", target = spotFor(ahead), look = cp }
        if model:GetAttribute("Team") == myTeam then
            return plan
        end
        local gx, gdz = cp.X - goal.x, cp.Z - gz
        local toGoal = math.sqrt(gx * gx + gdz * gdz)
        local mx, mz = cp.X - rp.X, cp.Z - rp.Z
        local toMe = math.sqrt(mx * mx + mz * mz)
        plan.carrier = croot
        plan.alert = toGoal <= 60
        local inFront = inward.X * gx > 0
        local central = math.abs(gdz) <= goal.half * 1.25
        local towards = -(cv.X * inward.X)
        local holding = st and st.RushUntil and now < st.RushUntil
        local want = cfg.Rush and inFront and central and toGoal <= cfg.RushRange and toGoal >= 9 and toMe <= 26 and towards > -2
        if want or (holding and inFront and toGoal >= 7 and toMe <= 30) then
            if want and st then st.RushUntil = now + 0.5 end
            local lead = math.min(toMe / math.max(F.SprintBase(), 1), 0.4)
            plan.kind = "rush"
            plan.target = Vector3.new(cp.X + cv.X * lead, rp.Y, cp.Z + cv.Z * lead)
        end
        return plan
    end

    if not F.SilentAimModules() then return nil end
    local SA = getgenv().VestaSilentAim
    local BV = SA.BallView
    local rel = ball:GetAttribute("ReleasedBy")
    local relAt = ball:GetAttribute("ReleasedAt")
    local selfRecent = rel == id and type(relAt) == "number" and workspace:GetServerTimeNow() - relAt < 1.2
    local state = BV.freeSim()
    local pos, vel, spin
    if state then
        pos, vel, spin = state.pos, state.vel, state.spin
    else
        pos = BV.getPosition() or bp
        vel = ball.AssemblyLinearVelocity
        spin = Vector3.zero
    end
    local speed = vel.Magnitude

    if speed > 12 then
        local params = SA.Flight.params(ball)
        local gy = BV.groundBallY(pos)
        local list = F.KeeperPredict(params, pos, vel, spin or Vector3.zero, gy, 3.2)
        local depthNow = (goal.x - pos.X) * goal.side
        local kd = math.max(cfg.Depth * 1.3, 2)
        local first, cross = F.KeeperCatchPoint(list, pos, goal, kd, cfg)
        local lag = 0
        pcall(function() lag = LocalPlayer:GetNetworkPing() end)
        lag = math.clamp(lag, 0, 0.25)
        if cross then
            local lat = math.abs(cross.pos.Z - gz)
            local hy = cross.pos.Y - goal.ground
            if lat <= goal.half + 1.5 and hy <= (goal.top - goal.ground) + 1.0 and hy >= -0.5 then
                local hit = first or cross
                local hd = (goal.x - hit.pos.X) * goal.side
                local tx = goal.x + inward.X * math.clamp(hd, 1.2, 14)
                local tz = math.clamp(hit.pos.Z, gz - (goal.half - 1), gz + (goal.half - 1))
                return {
                    kind = "save",
                    look = pos,
                    path = list,
                    from = pos,
                    at = now,
                    side = goal.side,
                    lag = lag,
                    cross = cross,
                    hit = hit,
                    goal = goal,
                    speed = speed,
                    dist = depthNow,
                    alert = true,
                    target = Vector3.new(tx, rp.Y, tz),
                }
            end
        end
        local claim = cfg.Gather and not selfRecent and F.KeeperClaimPoint(list, goal, cfg)
        if claim then
            local sprint = F.SprintBase()
            local cx, cz = claim.pos.X - rp.X, claim.pos.Z - rp.Z
            local mine = math.max(math.sqrt(cx * cx + cz * cz) - 2.4, 0) / sprint
            local rival = math.huge
            for _, e in ipairs(F.MannequinSnapshot()) do
                if e.model ~= char and type(e.team) == "string" and e.team ~= myTeam then
                    local rx, rz = claim.pos.X - e.pos.X, claim.pos.Z - e.pos.Z
                    local t = math.max(math.sqrt(rx * rx + rz * rz) - 3, 0) / 31
                    if t < rival then rival = t end
                end
            end
            if mine <= claim.t + 0.3 and mine + 0.1 < rival then
                return {
                    kind = "claim",
                    look = pos,
                    path = list,
                    from = pos,
                    at = now,
                    side = goal.side,
                    lag = lag,
                    hit = claim,
                    goal = goal,
                    speed = speed,
                    dist = depthNow,
                    alert = true,
                    target = Vector3.new(claim.pos.X, rp.Y, claim.pos.Z),
                }
            end
        end
        local sample = list[math.min(#list, 33)]
        local focus = sample and sample.pos or pos
        return { kind = "hold", target = spotFor(focus), look = pos }
    end

    local depthIn = (goal.x - pos.X) * goal.side
    local inArea = depthIn >= 0 and depthIn <= 23 and math.abs(pos.Z - gz) <= 34
    if cfg.Gather and not selfRecent and inArea and pos.Y - BV.groundBallY(pos) <= 4 then
        local sprint = F.SprintBase()
        local mdx, mdz = pos.X - rp.X, pos.Z - rp.Z
        local mine = math.max(math.sqrt(mdx * mdx + mdz * mdz) - 2.6, 0) / sprint
        local rival = math.huge
        for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
            if model ~= char and model:IsA("Model") then
                local team = model:GetAttribute("Team")
                local r = model:FindFirstChild("Root")
                if type(team) == "string" and team ~= myTeam and r and r:IsA("BasePart") then
                    local rdx, rdz = pos.X - r.Position.X, pos.Z - r.Position.Z
                    local t = math.max(math.sqrt(rdx * rdx + rdz * rdz) - 3, 0) / 31
                    if t < rival then rival = t end
                end
            end
        end
        if mine + 0.15 < rival then
            return {
                kind = "gather",
                target = Vector3.new(pos.X + vel.X * 0.12, rp.Y, pos.Z + vel.Z * 0.12),
                look = pos,
            }
        end
    end
    return { kind = "hold", target = spotFor(pos), look = pos }
end

function VestaRS.Functions.StartKeeper()
    local F = VestaRS.Functions
    F.StopKeeper()
    if not F.SilentAimModules() then return false end
    F.KeeperDiveEnv()
    F.KeeperDivesModule()
    local cfg = getgenv().VestaKeeper
    local st = {
        Acc = 1,
        Plan = nil,
        Controlling = false,
        DiveNext = 0,
        PokeNext = 0,
        SlideNext = 0,
        Moving = false,
        Dir = Vector3.zero,
        RushUntil = 0,
        Fast = false,
    }
    VestaRS.KeeperState = st

    local function downed(char)
        local bodyState = char:GetAttribute("BodyState")
        if bodyState ~= nil and bodyState ~= "Animated" then return true end
        local mod = F.MannequinClientModule()
        if mod then
            local ok, anim = pcall(mod.getAnimator, char)
            if ok and anim and anim.body and anim.body.active then return true end
        end
        return false
    end

    local function release()
        if st.Controlling and st.Cm and st.Cm.Parent then
            st.Cm.MovingDirection = Vector3.zero
        end
        st.Controlling = false
        st.Plan = nil
        st.Tgt = nil
        st.Moving = false
        st.Dir = Vector3.zero
        st.Face = nil
    end

    local function refresh()
        local char = LocalPlayer.Character
        if not char then return false end
        local team = char:GetAttribute("Team")
        if team ~= "Blue" and team ~= "Red" then return false end
        if downed(char) or F.MatchPaused(char) then return false end
        local root = char:FindFirstChild("Root")
        local cm = char:FindFirstChildOfClass("ControllerManager")
        local ball = F.GetBall()
        local goal = F.KeeperGoal()
        if not (root and cm and ball and goal) then return false end
        local plan = F.KeeperPlan(char, root, ball, goal)
        if not plan then return false end
        st.Char, st.Root, st.Cm, st.Ball, st.Plan = char, root, cm, ball, plan
        st.Fast = plan.kind == "save" or plan.kind == "rush" or plan.kind == "claim" or plan.alert == true
        return true
    end

    local function steer(target, dt)
        local cur = st.Face
        if not cur or cur.Magnitude < 0.001 then
            local look = st.Root.CFrame.LookVector
            cur = Vector3.new(look.X, 0, look.Z)
            if cur.Magnitude < 0.001 then
                st.Face = target
                return target
            end
        end
        cur = cur.Unit
        local angle = math.acos(math.clamp(cur:Dot(target), -1, 1))
        local step = 12 * dt
        if angle ~= angle or angle <= step then
            st.Face = target
            return target
        end
        local rotated = CFrame.Angles(0, cur:Cross(target).Y >= 0 and step or -step, 0) * cur
        rotated = Vector3.new(rotated.X, 0, rotated.Z)
        if rotated.Magnitude < 0.001 then
            st.Face = target
            return target
        end
        st.Face = rotated.Unit
        return st.Face
    end

    local function drive(dt)
        local plan, root, cm, char = st.Plan, st.Root, st.Cm, st.Char
        if not (root.Parent and cm.Parent and char.Parent and LocalPlayer.Character == char) or downed(char) then
            release()
            return
        end
        local now = os.clock()
        local rp = root.Position
        local kind = plan.kind
        local speed = F.SprintBase() * math.max(getgenv().VestaSprint.Boost or 1, 1)
        local active = cm.ActiveController
        if active == nil or active.Name == "BodyIdleController" then
            local gc = cm:FindFirstChild("GroundController")
            if gc then cm.ActiveController = gc end
        end
        local goalT = plan.target
        local tau = kind == "save" and 0.02 or (kind == "claim" and 0.03 or (kind == "rush" and 0.07 or 0.12))
        if not st.Tgt or (st.Tgt - goalT).Magnitude > 25 then
            st.Tgt = goalT
        else
            st.Tgt = st.Tgt:Lerp(goalT, 1 - math.exp(-dt / tau))
        end
        local tgt = st.Tgt
        local dx, dz = tgt.X - rp.X, tgt.Z - rp.Z
        local dist = math.sqrt(dx * dx + dz * dz)
        if st.Moving then
            if dist < 0.25 then st.Moving = false end
        elseif dist > 0.6 then
            st.Moving = true
        end
        if st.Moving and dist > 0.001 then
            local mag = kind == "hold" and math.clamp(dist / (speed * 0.2), 0.15, 1) or 1
            local want = Vector3.new(dx / dist, 0, dz / dist) * mag
            st.Dir = st.Dir:Lerp(want, 1 - math.exp(-dt / 0.03))
            cm.MovingDirection = st.Dir
            cm.BaseMoveSpeed = math.max(cm.BaseMoveSpeed, speed)
        else
            st.Dir = Vector3.zero
            cm.MovingDirection = Vector3.zero
        end
        local look = plan.look
        if look then
            local fx, fz = look.X - rp.X, look.Z - rp.Z
            local fm = math.sqrt(fx * fx + fz * fz)
            if fm > 1 then
                cm.FacingDirection = steer(Vector3.new(fx / fm, 0, fz / fm), dt)
            end
        end
        st.Controlling = true

        local serverNow = workspace:GetServerTimeNow()

        if cfg.Poke and now >= st.PokeNext then
            local readyAt = LocalPlayer:GetAttribute("PokeReadyAt")
            if not (type(readyAt) == "number" and readyAt > serverNow) then
                local model, distance = F.FindPokeTarget()
                if model and distance <= 6.2 then
                    F.FirePoke()
                    st.PokeNext = now + 0.25
                end
            end
        end

        if cfg.Dive and (kind == "save" or kind == "claim") and now >= st.DiveNext and char:GetAttribute("Role") == "Goalkeeper" then
            local ballFlat = Vector3.new(plan.from.X - rp.X, 0, plan.from.Z - rp.Z).Magnitude
            if ballFlat <= (cfg.CommitRange or 45) * (1 + (cfg.LongAggr or 0) * 0.3) then
                local diveKind, rem, fireAt, lat, vec = F.KeeperDecide(plan, root, cm, now)
                if diveKind and rem <= fireAt and rem >= -0.1 then
                    if F.KeeperDive(char, diveKind, vec) then
                        st.DiveNext = now + (diveKind == "Jump" and 0.7 or 1.4)
                    else
                        st.DiveNext = now + 0.04
                    end
                end
            end
        end

        if cfg.Dive and kind == "rush" and plan.carrier and plan.carrier.Parent and now >= st.SlideNext then
            local cp = plan.carrier.Position
            local sx, sz = cp.X - rp.X, cp.Z - rp.Z
            local acts = F.KeeperActions()
            if math.sqrt(sx * sx + sz * sz) <= 7.5 and F.KeeperReady(acts.Slide) then
                local readyAt = LocalPlayer:GetAttribute("SlideReadyAt")
                if not (type(readyAt) == "number" and readyAt > serverNow) then
                    F.KeeperFire(acts.Slide)
                    st.SlideNext = now + 2.2
                end
            end
        end
    end

    RunService:BindToRenderStep("VestaKeeper", Enum.RenderPriority.Input.Value + 12, function(dt)
        if not cfg.Enabled then
            release()
            return
        end
        st.Acc += dt
        local interval = (st.Plan and st.Plan.kind == "save") and F.Budget(0.016) or (st.Fast and F.Budget(0.03) or F.Budget(0.08))
        if st.Acc >= interval then
            st.Acc = 0
            local ok, ready = pcall(refresh)
            if not ok or not ready then
                release()
                return
            end
        end
        if st.Plan then
            if not pcall(drive, dt) then
                release()
            end
        end
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function() VestaRS.Functions.StopKeeper() end })
    return true
end

getgenv().VestaAutoTricks = getgenv().VestaAutoTricks or { Enabled = false, Range = 70 }
getgenv().VestaAutoTricks.Auto = true
getgenv().VestaAutoTricks.AirFamilies = {}
getgenv().VestaAutoTricks.Skills = {}
getgenv().VestaAutoTricks.Lob = false
getgenv().VestaTrickFilter = getgenv().VestaTrickFilter or { Hooked = false }

VestaRS.TrickOptions = {
    "Auto",
    "Bicycle Kick",
    "Volley",
    "Side Volley",
    "Header",
    "Jump Header",
    "Running Header",
    "Diving Header",
    "Lob",
    "Ronaldo Chop",
    "Cruyff Turn",
    "Knock-On",
    "Elastico",
    "Rainbow Flick",
    "Roulette",
    "Step Over",
    "Croqueta",
}

VestaRS.TrickCatalog = {
    ["Bicycle Kick"] = { air = "Bicycle" },
    ["Volley"] = { air = "Volley" },
    ["Side Volley"] = { air = "SideVolley" },
    ["Header"] = { air = "Header" },
    ["Jump Header"] = { air = "JumpHeader" },
    ["Running Header"] = { air = "RunningHeader" },
    ["Diving Header"] = { air = "DivingHeader" },
    ["Lob"] = { lob = true },
    ["Ronaldo Chop"] = { skill = { kind = "Flick", dir = "Away" } },
    ["Cruyff Turn"] = { skill = { kind = "Flick", dir = "Down" } },
    ["Knock-On"] = { skill = { kind = "Flick", dir = "Up" } },
    ["Elastico"] = { skill = { kind = "Elastico", dir = "Away" } },
    ["Rainbow Flick"] = { skill = { kind = "Rainbow", dir = "Up" } },
    ["Roulette"] = { skill = { kind = "Roll", dir = "Away", half = "Bottom" } },
    ["Step Over"] = { skill = { kind = "Roll", dir = "Away", half = "Top" } },
    ["Croqueta"] = { skill = { kind = "Hold", dir = "Away" } },
}

function VestaRS.Functions.ForceFor(seconds)
    local F = VestaRS.Force
    if not F then
        F = { Active = false, Until = 0 }
        VestaRS.Force = F
    end
    F.Until = math.max(F.Until, os.clock() + seconds)
    if F.Active then return end
    local SA = getgenv().VestaSilentAim
    local MP = getgenv().VestaMaxPower
    F.Active = true
    SA.Enabled = true
    MP.Enabled = true
    task.spawn(function()
        while os.clock() < F.Until do
            task.wait(0.1)
        end
        SA.Enabled = SA.User == true
        MP.Enabled = MP.User == true
        F.Active = false
    end)
end

VestaRS.ShotSpots = {
    ["Top Right Corner"] = { 0.97, 0.95 },
    ["Bottom Right Corner"] = { 0.97, 0.04 },
    ["Top Left Corner"] = { -0.97, 0.95 },
    ["Bottom Left Corner"] = { -0.97, 0.04 },
    ["Top Center"] = { 0, 0.95 },
    ["Bottom Center"] = { 0, 0.04 },
    ["Upper Right"] = { 0.62, 0.82 },
    ["Upper Left"] = { -0.62, 0.82 },
    ["Lower Right"] = { 0.62, 0.16 },
    ["Lower Left"] = { -0.62, 0.16 },
    ["Right Post"] = { 0.97, 0.5 },
    ["Left Post"] = { -0.97, 0.5 },
    ["Middle"] = { 0, 0.4 },
}

function VestaRS.Functions.SegGap(p, a, b)
    local d = b - a
    local dd = d:Dot(d)
    local t = dd > 1e-9 and math.clamp((p - a):Dot(d) / dd, 0, 1) or 0
    return (p - (a + d * t)).Magnitude
end

function VestaRS.Functions.KeeperKit()
    local H = VestaRS
    if H.KeeperKitData then return H.KeeperKitData end
    if H.KeeperKitFail and os.clock() - H.KeeperKitFail < 5 then return nil end
    local ok, kit = pcall(function()
        local folder = Services.ReplicatedStorage:FindFirstChild("BotMatchKeeper")
        local reachModule = folder and folder:FindFirstChild("Reach")
        local configModule = folder and folder:FindFirstChild("Config")
        if not (reachModule and configModule) then return nil end
        local Reach = require(reachModule)
        local Config = require(configModule)
        local jumpLift = math.huge
        pcall(function()
            local sharedGame = Services.ReplicatedStorage.Shared.Game
            local animation = sharedGame:FindFirstChild("MannequinAnimation")
            local tuning = animation and animation:FindFirstChild("Tuning")
            if tuning then
                jumpLift = require(tuning).Dive.Jumping.Lift
            end
        end)
        local dives, reachX = {}, {}
        for _, dive in ipairs(Reach.dives) do
            if dive.block or not (dive.lift > jumpLift + 0.001) then
                local rows = {}
                for key, v in ipairs(dive.at) do
                    local body = Vector3.new(v[7], v[8], 0)
                    local legs
                    if dive.block then
                        legs = Vector3.new(body.X, math.max(body.Y - 4, 0.3), 0)
                    else
                        legs = Vector3.new(body.X - math.min(math.max(body.X, 0) * 0.6, 4.2), math.max(body.Y - 3.8, 0.3), 0)
                    end
                    rows[key] = { Vector3.new(v[1], v[2], 0), Vector3.new(v[3], v[4], 0), Vector3.new(v[5], v[6], 0), body, legs }
                    reachX[key] = math.max(reachX[key] or 0, v[1], v[3], v[5])
                end
                dives[#dives + 1] = { rows = rows, power = dive.power, lift = dive.lift, block = dive.block }
            end
        end
        if #dives == 0 then return nil end
        for i = 2, #reachX do
            reachX[i] = math.max(reachX[i], reachX[i - 1])
        end
        return {
            dives = dives,
            reachX = reachX,
            step = Reach.STEP,
            hand = Config.HandReach,
            arm = Config.ArmReach,
            body = Config.BodyReach,
            leg = Config.LegReach,
            shSpeed = Config.ShuffleSpeed,
            shAccel = Config.ShuffleAccel,
            react = Config.Reaction[1],
            cfg = Config,
        }
    end)
    if ok and type(kit) == "table" then
        H.KeeperKitData = kit
        return kit
    end
    H.KeeperKitFail = os.clock()
    return nil
end

task.spawn(VestaRS.Functions.KeeperKit)

function VestaRS.Functions.KeeperSave(lat, y, T, dist)
    local F = VestaRS.Functions
    local kit = F.KeeperKit()
    T = math.max(T, 0)
    lat = math.abs(lat)
    if not kit then
        local gap = lat - (4.8 + 15 * T) - math.max(y - 6.5, 0) * 0.5
        return gap, gap <= 0 and 0.6 or 0
    end
    local cfg = kit.cfg
    local accel, speed = kit.shAccel, kit.shSpeed
    local q = speed / accel
    local segGap = F.SegGap
    local best = math.huge
    local bestCost = 1
    local need = math.huge
    local p1 = 0
    while p1 <= T + 1e-6 do
        local moved = p1 <= q and 0.5 * accel * p1 * p1 or 0.5 * accel * q * q + speed * (p1 - q)
        local pt = Vector3.new(math.max(lat - moved, 0), y, 0)
        local tm = T - p1
        for _, dive in ipairs(kit.dives) do
            local rows = dive.rows
            local n = #rows
            local t = math.clamp(tm / kit.step, 0, n - 1)
            local i = math.floor(t)
            local a = t - i
            local r1, r2 = rows[i + 1], rows[math.min(i + 2, n)]
            local h1, h2 = r1[1]:Lerp(r2[1], a), r1[2]:Lerp(r2[2], a)
            local e = r1[3]:Lerp(r2[3], a)
            local b1, b2 = r1[4]:Lerp(r2[4], a), r1[5]:Lerp(r2[5], a)
            local g = math.min((pt - h1).Magnitude, (pt - h2).Magnitude) - kit.hand
            g = math.min(g, segGap(pt, h1, e) - kit.arm, segGap(pt, h2, e) - kit.arm, segGap(pt, e, b1) - kit.body, segGap(pt, b1, b2) - kit.leg)
            local cost = dive.power + cfg.HighCost * dive.lift
            if g < best then
                best = g
                bestCost = cost
            end
            if p1 == 0 and g <= 0 and not dive.block and cost < need then
                need = cost
            end
        end
        p1 += 0.08
    end
    local save = 0
    if best <= 0 then
        if need == math.huge then need = bestCost end
        local t = math.clamp((dist - cfg.NearShot) / (cfg.FarShot - cfg.NearShot), 0, 1)
        save = cfg.SaveEasy - (cfg.SaveEasy - cfg.SaveHard) * math.clamp(need, 0, 1) ^ cfg.HardCurve + cfg.DistantBonus * t
        save = math.clamp(save, 0, 1)
        if dist >= cfg.SureFrom then save = 1 end
    end
    return best, save
end

function VestaRS.Functions.KeeperAt(goal, from, keeper, kit)
    local cfg = kit and kit.cfg
    if not cfg then return keeper end
    local oX = -goal.out
    local dx, dz = from.X - goal.x, from.Z - goal.z
    local dist = math.sqrt(dx * dx + dz * dz)
    local ux, uz = oX, 0
    if dist > 1 then ux, uz = dx / dist, dz / dist end
    if ux * oX < 0.35 then
        local sign = uz >= 0 and 1 or -1
        if math.abs(uz) < 0.001 then sign = 0 end
        ux, uz = oX * 0.35, sign * 0.9367496997597597
    end
    local along = ux * oX
    local t = math.clamp((dist - cfg.NearBall) / (cfg.FarBall - cfg.NearBall), 0, 1)
    local depth = cfg.DepthNear + (cfg.DepthFar - cfg.DepthNear) * t
    local zMax = goal.half - cfg.PostInset
    local zOff = math.clamp(uz * depth / along, -zMax, zMax)
    local ballDepth = (goal.x - from.X) * goal.out
    local absZ = math.abs(from.Z - goal.z)
    if ballDepth <= 0.5 then
        depth = cfg.DepthTight
    elseif absZ > 0.001 then
        depth = math.clamp(math.abs(zOff) * ballDepth / absZ, cfg.DepthTight, depth)
    end
    local sx, sz = goal.x - goal.out * depth, goal.z + zOff
    local mx, mz = sx - keeper.X, sz - keeper.Z
    local md = math.sqrt(mx * mx + mz * mz)
    local travel = cfg.MoveSpeed * (cfg.Reaction[1] + cfg.Reaction[2]) * 0.5
    if md > travel then
        local f = travel / md
        mx, mz = mx * f, mz * f
    end
    return Vector3.new(keeper.X + mx, keeper.Y, keeper.Z + mz)
end

function VestaRS.Functions.ShotTargets(goal, lob, radius)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local targets = SA.Targets
    if targets and #targets > 0 then
        local list = {}
        if SA.RandomTargets or SA.TargetKey == "Random Goal" then
            -- pick 1–3 random spots each shot so it varies
            local pool = {}
            for _, name in ipairs(targets) do
                local p = F.ShotPoint(goal, name, radius)
                if p then pool[#pool + 1] = p end
            end
            if #pool > 0 then
                local n = math.min(#pool, math.random(1, 3))
                for _ = 1, n do
                    local i = math.random(1, #pool)
                    list[#list + 1] = pool[i]
                    table.remove(pool, i)
                    if #pool == 0 then break end
                end
                return list, true
            end
        else
            for _, name in ipairs(targets) do
                local p = F.ShotPoint(goal, name, radius)
                if p then list[#list + 1] = p end
            end
            if #list > 0 then return list, true end
        end
    end
    return F.ShotAutoList(goal, lob, radius), false
end

function VestaRS.Functions.PitchSolve(env, gy, from, point, speed, minA, maxA, lob, dt, bx, bz, bn, deadline, center)
    local F = VestaRS.Functions
    local dx, dz = point.X - from.X, point.Z - from.Z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 1 then return nil end
    local ux, uz = dx / d, dz / d
    local spin = Vector3.new(0, 0, 0)
    local limitT = math.clamp(d / math.max(speed * 0.45, 6) + 0.8, 1, lob and 8 or 4.5)
    local lo, hi, iters = minA, maxA, 11
    if center then
        lo, hi, iters = math.max(minA, center - 0.05), math.min(maxA, center + 0.05), 8
    end
    local best
    for _ = 1, iters do
        if deadline and best and os.clock() > deadline then break end
        local th = (lo + hi) / 2
        local ct = math.cos(th)
        local vel = Vector3.new(ux * ct * speed, math.sin(th) * speed, uz * ct * speed)
        local c, ft, blocked = F.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, dt)
        if not c then
            if th > 0.6 then hi = th else lo = th end
        else
            local err = c.Y - point.Y
            local miss = math.abs(err)
            if not best or miss < best.miss then
                best = { vel = vel, miss = miss, ft = ft, blocked = blocked, c = c, th = th }
            end
            if miss < 0.04 then break end
            if err > 0 then hi = th else lo = th end
        end
    end
    if not best then return nil end
    return best.vel, spin, best.miss, best.ft, best.blocked, best.c, best.th
end

function VestaRS.Functions.ShotBounds(env)
    local goal = env.Goal
    local clear = env.Radius + 0.1
    return goal.half - clear - 1.0, goal.ground + 0.3, goal.top - clear - 0.9
end

function VestaRS.Functions.SilentAimKeeper(goal)
    local keeper
    local best = math.huge
    for _, entry in ipairs(VestaRS.Functions.MannequinSnapshot()) do
        if entry.keeper and entry.model ~= goal.char and type(entry.team) == "string" and entry.team ~= goal.team then
            local d = math.abs(entry.pos.X - goal.x)
            if d < best then
                best = d
                keeper = entry.pos
            end
        end
    end
    return keeper
end

function VestaRS.Functions.TrickBinding(key)
    local bindings = VestaRS.Bindings
    if not bindings then
        bindings = {}
        VestaRS.Bindings = bindings
        VestaRS.ConnectionController.Insert({ Disconnect = function()
            for _, b in pairs(bindings) do
                pcall(function() b:Destroy() end)
            end
        end })
    end
    local action = VestaRS.Functions.GetKickAction(key)
    if not action then return nil end
    local binding = bindings[key]
    if not (binding and binding.Parent == action) then
        if binding then
            pcall(function() binding:Destroy() end)
        end
        binding = Instance.new("InputBinding")
        binding.Name = "VestaRS/Trick" .. key
        binding.Type = Enum.InputBindingType.Scriptable
        binding.Parent = action
        bindings[key] = binding
    end
    return binding
end

function VestaRS.Functions.TrickViewApply()
    local V = VestaRS.TrickView
    local cam = workspace.CurrentCamera
    if not (V and V.Active and cam) then return end
    local cf = cam.CFrame
    if not V.Saved then V.Saved = cf end
    local pos = cf.Position
    local target
    if V.Mode == "away" then
        target = pos + (V.Dir or Vector3.new(0, 0, -1)) * 20 + Vector3.new(0, 2, 0)
    else
        target = V.Point
    end
    if not target or (target - pos).Magnitude < 0.5 then return end
    cam.CFrame = CFrame.lookAt(pos, target)
end

function VestaRS.Functions.InstallTrickView()
    if VestaRS.TrickView then return end
    local V = { Active = false, Mode = "goal", Until = 0 }
    VestaRS.TrickView = V
    local names = { "VestaRS/ViewEarly", "VestaRS/ViewBegin", "VestaRS/ViewEnd" }

    local function restore()
        local cam = workspace.CurrentCamera
        if V.Saved and cam then
            cam.CFrame = V.Saved
        end
        V.Saved = nil
    end

    for _, name in ipairs(names) do
        pcall(function() RunService:UnbindFromRenderStep(name) end)
    end
    RunService:BindToRenderStep("VestaRS/ViewEarly", Enum.RenderPriority.First.Value, restore)
    RunService:BindToRenderStep("VestaRS/ViewBegin", Enum.RenderPriority.Input.Value + 2, function()
        if V.Active and os.clock() > V.Until then
            V.Active = false
        end
        if V.Active then
            VestaRS.Functions.TrickViewApply()
        end
    end)
    RunService:BindToRenderStep("VestaRS/ViewEnd", Enum.RenderPriority.Input.Value + 9, restore)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        for _, name in ipairs(names) do
            pcall(function() RunService:UnbindFromRenderStep(name) end)
        end
        restore()
        V.Active = false
        VestaRS.TrickView = nil
    end })
end

function VestaRS.Functions.TrickViewSet(mode, value, seconds)
    local F = VestaRS.Functions
    F.InstallTrickView()
    local V = VestaRS.TrickView
    V.Mode = mode
    if mode == "away" then
        V.Dir = value
    else
        V.Point = value
    end
    V.Active = true
    V.Until = os.clock() + seconds
    F.TrickViewApply()
end

function VestaRS.Functions.TrickViewPush(st)
    local F = VestaRS.Functions
    if st.Mode == "away" and st.Goal then
        F.TrickViewSet("away", Vector3.new(-st.Goal.out, 0, 0), 0.3)
    elseif st.Point then
        F.TrickViewSet("goal", st.Point, 0.3)
    end
end

function VestaRS.Functions.TrickFire(key, point, hold)
    local F = VestaRS.Functions
    local binding = F.TrickBinding(key)
    if not binding then
        F.Debug("kick action not found")
        return false
    end
    F.ForceFor(2.5)
    VestaRS.TrickActive = true
    VestaRS.TrickKey = key
    F.TrickViewSet("goal", point, hold + 0.8)
    binding:Fire(true)
    task.delay(hold, function()
        F.TrickViewSet("goal", point, 0.8)
        pcall(function() binding:Fire(false) end)
        task.delay(0.9, function()
            VestaRS.TrickActive = false
            VestaRS.TrickKey = nil
        end)
    end)
    F.Debug("fired " .. key)
    return true
end

function VestaRS.Functions.TrickReady()
    local char = LocalPlayer.Character
    if not char then return nil end
    local team = char:GetAttribute("Team")
    if team ~= "Blue" and team ~= "Red" then return nil end
    if char:GetAttribute("Role") == "Goalkeeper" then return nil end
    local bodyState = char:GetAttribute("BodyState")
    if bodyState ~= nil and bodyState ~= "Animated" then return nil end
    local hold = LocalPlayer:GetAttribute("KickoffHold")
    if type(hold) == "number" and hold > workspace:GetServerTimeNow() then return nil end
    local root = char:FindFirstChild("Root")
    local ball = VestaRS.Functions.GetBall()
    if not (root and ball) then return nil end
    local goal = VestaRS.Functions.SilentAimGoal()
    if not goal then return nil end
    return char, root, ball, goal
end

function VestaRS.Functions.AutoPossessed(st, S, T, goal, goalDist, now)
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    local forced = T.Enabled and T.Auto == false
    local lobForced = forced and T.Lob == true
    if not (S.Enabled or lobForced) or goalDist > S.Range or goalDist < 3 then
        st.Next = now + 0.3
        return
    end
    local from = SA.BallView.getPosition()
    if not from then return end
    local budget = F.Budget(0.003)
    local shot
    if not lobForced then
        shot = F.ShotBest(from, "Laced", false, budget)
        if shot and shot.fallback then shot = nil end
    end
    local lob
    local gap = 0
    if lobForced then
        lob = F.ShotBest(from, "Lofted", true, budget)
        if lob and lob.fallback then lob = nil end
    elseif T.Enabled and not forced and goalDist > 14 then
        local keeper = F.SilentAimKeeper(goal)
        gap = keeper and math.abs(keeper.X - goal.x) or 0
        if gap > 8 or not shot then
            lob = F.ShotBest(from, "Lofted", true, budget)
            if lob and lob.fallback then lob = nil end
        end
    end
    local useLob = lob ~= nil and (lobForced or shot == nil or gap > 8)
    local result = useLob and lob or shot
    if not result then
        F.Debug("no clear shot from here")
        st.Next = now + 0.35
        return
    end
    VestaRS.ShotLast = result
    st.Next = now + 1.6
    VestaRS.ShotNext = now + 1.6
    F.TrickFire(useLob and "KickLob" or "KickStrike", result.point, getgenv().VestaMaxPower.Hooked and 0.06 or 0.46)
end

function VestaRS.Functions.AutoAir(st, T, char, root, ball, goal, goalDist, now)
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    if goalDist > T.Range then return end
    local bp, rp = ball.Position, root.Position
    local delta = Vector3.new(bp.X - rp.X, 0, bp.Z - rp.Z)
    if delta.Magnitude > 90 then return end
    local id = char:GetAttribute("DribbleId")
    if ball:GetAttribute("ReleasedBy") == id then
        local at = ball:GetAttribute("ReleasedAt")
        if type(at) == "number" and workspace:GetServerTimeNow() - at < 0.8 then return end
    end
    local pos, vel = SA.BallView.freeState()
    if typeof(pos) ~= "Vector3" or typeof(vel) ~= "Vector3" then return end
    local gy = SA.BallView.groundBallY(pos)
    if pos.Y - gy < 0.9 and math.abs(vel.Y) < 3 then return end
    local best, bike, groundY, sampleNow, cands = F.TrickScanAir(st, root, goal)
    if not best then return end
    local cand, mode, family = F.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
    if not cand or not family then return end
    local result = F.ShotBest(cand.pos, family, false, F.ShotBudget(0.006), -0.95)
    if not result or result.fallback then
        st.Fail = st.Fail or {}
        st.Fail[family] = now + 0.6
        st.Next = now + 0.08
        return
    end
    local binding = F.TrickBinding("KickStrike")
    if not binding then
        st.Next = now + 0.5
        return
    end
    st.Point = result.point
    st.Phase = "air"
    st.Start = now
    st.Mode = mode
    st.LockFamily = family
    st.Binding = binding
    st.Goal = goal
    st.Cand = { t = cand.t, at = now }
    st.ScanAt = now + 0.08
    st.Lost = 0
    st.Seen = false
    st.LastAir = family
    VestaRS.TrickActive = true
    VestaRS.ShotNext = now + 0.9
    VestaRS.TrickLock = { Name = family, Until = now + 1.6 }
    F.ForceFor(2.2)
    F.TrickViewPush(st)
    binding:Fire(true)
    F.Debug("holding for " .. family)
end

function VestaRS.Functions.AutoStep(st, now)
    local F = VestaRS.Functions
    if st.Phase == "tail" then
        F.TrickViewPush(st)
        local started = F.TrickStarted()
        if started then
            st.Seen = true
            VestaRS.TrickLock = nil
        end
        local over
        if st.Seen then
            over = (not started and now - st.ReleaseAt > 0.3) or now >= st.ReleaseAt + 2.2
        else
            over = now >= st.TailUntil
        end
        if over then
            if not st.Seen then
                st.Fail = st.Fail or {}
                if st.LockFamily then st.Fail[st.LockFamily] = now + 0.9 end
                VestaRS.ShotNext = now
            end
            st.Phase = nil
            st.LockFamily = nil
            VestaRS.TrickLock = nil
            VestaRS.TrickActive = false
            st.Next = now + (st.Seen and 0.5 or 0.12)
        end
        return
    end
    local leads = {
        Bicycle = 1.0,
        DivingHeader = 0.95,
        JumpHeader = 0.95,
        RunningHeader = 0.85,
        Header = 0.65,
        Volley = 0.6,
        SideVolley = 0.65,
    }
    local family = st.LockFamily
    local release = false
    local char, root, ball, goal = F.TrickReady()
    if char then
        st.Goal = goal
        local possessor = ball:GetAttribute("Possessor")
        if type(possessor) == "number" and possessor ~= 0 then
            release = true
        elseif now >= st.ScanAt then
            st.ScanAt = now + 0.08
            local best, bike, groundY, sampleNow, cands = F.TrickScanAir(st, root, goal)
            local cand
            if best then
                cand = F.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
            end
            if cand then
                st.Lost = 0
                st.Cand = { t = cand.t, at = now }
            else
                st.Lost += 1
                if st.Lost >= 5 then release = true end
            end
        end
        local elapsed = now - st.Start
        local remaining = st.Cand.t - (now - st.Cand.at)
        local minHold = getgenv().VestaMaxPower.Hooked and 0.08 or 0.3
        if elapsed >= minHold and remaining <= (leads[family] or 0.7) then release = true end
        if elapsed >= 1.3 then release = true end
    else
        release = true
    end
    F.TrickViewPush(st)
    if release then
        pcall(function() st.Binding:Fire(false) end)
        st.Phase = "tail"
        st.ReleaseAt = now
        st.TailUntil = now + 1.25
        st.Seen = false
        VestaRS.ShotNext = now + 0.8
        if VestaRS.TrickLock then
            VestaRS.TrickLock.Until = now + 1.2
        end
    end
end

function VestaRS.Functions.AutoTick(st)
    local F = VestaRS.Functions
    local now = os.clock()
    if st.Phase then
        F.AutoStep(st, now)
        return
    end
    local S = getgenv().VestaAutoShoot
    local T = getgenv().VestaAutoTricks
    if not (S.Enabled or T.Enabled) then return end
    if now < st.Next or now < (VestaRS.ShotNext or 0) then return end
    local char, root, ball, goal = F.TrickReady()
    if not char then
        F.Debug("not ready: no match body, ball or goal")
        return
    end
    if not F.SilentAimModules() then
        F.Debug("kick modules missing")
        return
    end
    local goalDist = Vector3.new(goal.x - root.Position.X, 0, goal.z - root.Position.Z).Magnitude
    local id = char:GetAttribute("DribbleId")
    local possessor = ball:GetAttribute("Possessor")
    if type(possessor) == "number" and possessor ~= 0 then
        if possessor ~= id then return end
        if T.Enabled and F.AutoSkill(st, char, root, goalDist, now) then return end
        F.AutoPossessed(st, S, T, goal, goalDist, now)
    elseif T.Enabled then
        if now < st.ScanAt then return end
        st.ScanAt = now + 0.1
        F.AutoAir(st, T, char, root, ball, goal, goalDist, now)
    end
end

function VestaRS.Functions.SkillModule()
    local cached = VestaRS.SkillRef
    if cached then return cached end
    local ok, mod = pcall(function()
        local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
        local client = scripts and scripts:FindFirstChild("Client")
        local gameFolder = client and client:FindFirstChild("Game")
        if not gameFolder then return nil end
        local skill = gameFolder:FindFirstChild("SkillMoves") or gameFolder:FindFirstChild("Skills")
        if not skill then
            -- deeper search once
            for _, d in ipairs(gameFolder:GetDescendants()) do
                if d.Name == "Playback" and d:IsA("ModuleScript") then
                    local parent = d.Parent
                    if parent and (parent.Name == "SkillMoves" or parent.Name == "Skills") then
                        return require(d)
                    end
                end
            end
            return nil
        end
        local playback = skill:FindFirstChild("Playback")
        return playback and require(playback)
    end)
    if ok and type(mod) == "table" and type(mod.request) == "function" then
        VestaRS.SkillRef = mod
        return mod
    end
    return nil
end

function VestaRS.Functions.SkillThreat(char, root, range)
    local team = char:GetAttribute("Team")
    if type(team) ~= "string" then return nil end
    local rp = root.Position
    local vel = root.AssemblyLinearVelocity
    local fx, fz = vel.X, vel.Z
    local sp = math.sqrt(fx * fx + fz * fz)
    if sp < 3 then
        local look = root.CFrame.LookVector
        fx, fz = look.X, look.Z
        sp = math.sqrt(fx * fx + fz * fz)
        if sp < 0.001 then return nil end
    end
    local ux, uz = fx / sp, fz / sp
    local best
    for _, e in ipairs(VestaRS.Functions.MannequinSnapshot()) do
        if e.model ~= char and type(e.team) == "string" and e.team ~= team then
            local dx, dz = e.pos.X - rp.X, e.pos.Z - rp.Z
            local d = math.sqrt(dx * dx + dz * dz)
            if d > 0.5 and d <= range then
                local ahead = (dx * ux + dz * uz) / d
                if ahead > -0.15 and (not best or d < best.d) then
                    best = { d = d, ahead = ahead, side = ux * dz - uz * dx }
                end
            end
        end
    end
    return best
end

function VestaRS.Functions.SkillPick(speed, d, ahead, side, last)
    local away = side > 0 and "Left" or "Right"
    local list = {}
    local function add(kind, dir, half, weight)
        local key = kind .. (dir or "") .. (half or "")
        if key == last then weight *= 0.22 end
        if weight > 0 then
            list[#list + 1] = { kind = kind, dir = dir, half = half, weight = weight }
        end
    end
    if speed < 8 then
        add("Flick", away, nil, 6)
        add("Elastico", away, nil, 4)
        if ahead > 0.35 then add("Hold", away, nil, 4) end
        if d < 6 then add("Flick", "Down", nil, 3) end
    else
        add("Elastico", away, nil, ahead > 0.4 and 7 or 5)
        add("Roll", away, "Bottom", 6)
        add("Roll", away, "Top", 5)
        add("Flick", away, nil, ahead < 0.55 and 7 or 4)
        if d < 8.5 and d > 2.8 and ahead > 0.5 and speed >= 12 and speed <= 38 then
            add("Rainbow", "Up", nil, 8)
        end
        if speed < 24 and d < 7 then add("Flick", "Down", nil, 3) end
        if d < 5.5 then add("Hold", away, nil, 3) end
    end
    local sum = 0
    for _, entry in ipairs(list) do sum += entry.weight end
    if sum <= 0 then return nil end
    local roll = math.random() * sum
    for _, entry in ipairs(list) do
        roll -= entry.weight
        if roll <= 0 then return { kind = entry.kind, dir = entry.dir, half = entry.half } end
    end
    local e = list[#list]
    return { kind = e.kind, dir = e.dir, half = e.half }
end

VestaRS.SkillChains = {
    Elastico = { { kind = "Flick", prefer = "same" }, { kind = "Roll", half = "Bottom", prefer = "same" } },
    Flick = { { kind = "Elastico", prefer = "same" }, { kind = "Roll", half = "Top", prefer = "same" } },
    Roll = { { kind = "Flick", prefer = "same" }, { kind = "Elastico", prefer = "opp" } },
    Hold = { { kind = "Flick", prefer = "same" }, { kind = "Elastico", prefer = "same" } },
    Rainbow = { { kind = "Flick", prefer = "same" } },
}

function VestaRS.Functions.ChainFollowUp(gesture)
    local list = VestaRS.SkillChains[gesture.kind]
    if not list or #list == 0 then return nil end
    local pick = list[math.random(#list)]
    local dir = gesture.dir or "Left"
    if pick.prefer == "opp" then
        dir = (dir == "Left") and "Right" or "Left"
    elseif pick.dir then
        dir = pick.dir
    end
    if gesture.dir == "Up" or gesture.dir == "Down" then
        dir = pick.dir or "Left"
    end
    return { kind = pick.kind, dir = dir, half = pick.half }
end

function VestaRS.Functions.TrySkill(st, gesture, speed, now, cooldown)
    if not gesture or now < (VestaRS.SkillUntil or 0) then return false end
    local play = VestaRS.Functions.SkillModule()
    if not play then return false end
    if type(play.busy) == "function" then
        local ok, busy = pcall(play.busy)
        if ok and busy then return false end
    end
    local useSpeed = math.max(speed or 0, 6)
    local ok, label = pcall(play.request, gesture, useSpeed)
    if not ok or not label then
        ok, label = pcall(play.request, gesture, math.clamp(useSpeed, 8, 28))
        if not ok or not label then return false end
    end
    local cd = cooldown or 0.5
    VestaRS.SkillUntil = now + cd
    -- Direction lock while skill plays
    local cfg = getgenv().VestaAutoDribble
    if cfg and cfg.DirLock ~= false then
        local char = LocalPlayer.Character
        local root = char and char:FindFirstChild("Root")
        if root then
            local look = root.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.01 then
                VestaRS.DirLock = { Until = now + math.min(cd + 0.12, 0.85), Dir = flat.Unit }
            end
        end
    end
    if st then
        st.Last = gesture.kind .. (gesture.dir or "") .. (gesture.half or "")
        -- Queue a follow-up skill chain when crowded / enabled
        if cfg and cfg.Chains ~= false and (st.Combo or 0) < 3 then
            local follow = VestaRS.Functions.ChainFollowUp(gesture)
            if follow then
                st.Chain = follow
                st.ChainAt = now + (gesture.kind == "Rainbow" and 0.55 or 0.32)
            end
        end
    end
    pcall(function()
        if VestaRS.Functions.Debug then
            VestaRS.Functions.Debug("skill " .. tostring(label))
        end
    end)
    return true
end

function VestaRS.Functions.AutoSkill(st, char, root, goalDist, now)
    local F = VestaRS.Functions
    local T = getgenv().VestaAutoTricks
    local forced = T.Auto == false
    if forced and #(T.Skills or {}) == 0 then return false end
    if now < (st.SkillNext or 0) or goalDist < 14 then return false end
    -- Allow skills even if AutoDribble is on; just respect SkillUntil
    if now < (VestaRS.SkillUntil or 0) then return false end
    local vel = root.AssemblyLinearVelocity
    local myVel = Vector3.new(vel.X, 0, vel.Z)
    local speed = myVel.Magnitude
    local look = root.CFrame.LookVector
    local facing = speed > 3 and myVel / speed or Vector3.new(look.X, 0, look.Z)
    if facing.Magnitude < 0.01 then return false end
    local f = facing.Unit
    local threats = F.DribbleThreats(char, root.Position, f, myVel, (T.Defender or 16) + 3)
    local p = threats[1]
    if not p then return false end
    if p.ahead < -0.25 and p.d > 6 then return false end
    if not (p.ttc <= 1.0 or p.d <= 10) then return false end
    local gesture
    if forced then
        gesture = F.SkillForced(p.side)
    else
        local crowd = 0
        for _, t in ipairs(threats) do
            if t.d <= 15 then crowd += 1 end
        end
        gesture = F.DribblePick(speed, p, threats, crowd, st.Last, 2.2)
    end
    if not gesture then return false end
    local rainbow = gesture.kind == "Rainbow"
    local success = F.TrySkill(st, gesture, speed, now, rainbow and 0.9 or 0.5)
    st.SkillNext = now + (success and (rainbow and 1.0 or 0.65) or 0.18)
    if success then
        st.Next = now + 0.35
        return true
    end
    return false
end

function VestaRS.Functions.AutoEngineStart()
    local F = VestaRS.Functions
    if VestaRS.Auto then return true end
    if not VestaRS.TrickMods then
        pcall(function()
            local sharedGame = Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game")
            local Kick = require(sharedGame:WaitForChild("Kick"))
            local Dribble = require(sharedGame:WaitForChild("Dribble"))
            local gameFolder = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Game")
            VestaRS.TrickMods = {
                Bicycle = Kick.Bicycle,
                Families = Kick.Families,
                Rules = Dribble.Rules,
                Radius = Dribble.Rules.BALL_RADIUS,
                GameCamera = require(gameFolder:WaitForChild("GameCamera")),
                BallView = require(gameFolder:WaitForChild("BallView")),
            }
        end)
    end
    local st = { Acc = 0, Next = 0, ScanAt = 0, Mods = VestaRS.TrickMods }
    VestaRS.Auto = st
    F.InstallTrickView()
    st.Conn = RunService.Heartbeat:Connect(function(dt)
        st.Acc += dt
        local slow = F.Budget(1) < 1 and 1.5 or 1
        if st.Acc < (st.Phase and 0.04 or 0.12) * slow then return end
        st.Acc = 0
        local S, T = getgenv().VestaAutoShoot, getgenv().VestaAutoTricks
        if not st.Phase and not (S.Enabled or T.Enabled) then return end
        local ok, err = pcall(F.AutoTick, st)
        if not ok then
            F.Debug("error: " .. tostring(err))
            if st.Phase == "air" then
                pcall(function() st.Binding:Fire(false) end)
                st.Phase = nil
                VestaRS.TrickActive = false
                st.Next = os.clock() + 1
            end
        end
    end)
    VestaRS.ConnectionController.Insert(st.Conn)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.AutoEngineStop()
    end })
    return true
end

function VestaRS.Functions.AutoEngineStop()
    local st = VestaRS.Auto
    VestaRS.Auto = nil
    if st then
        if st.Conn then
            pcall(function() st.Conn:Disconnect() end)
        end
        if st.Binding and st.Phase == "air" then
            pcall(function() st.Binding:Fire(false) end)
        end
    end
    VestaRS.Functions.ReleaseAllBindings()
end

function VestaRS.Functions.TrickScanAir(st, root, goal)
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    local BV = SA.BallView
    local state, shift = BV.freeSim()
    if not state then return nil end
    local ball = BV.getBall()
    if not ball then return nil end
    local params = SA.Flight.params(ball)
    local groundY = BV.groundBallY(state.pos)
    local list = F.ShotPredict(params, state.pos, state.vel, state.spin, groundY, 1.5, 1 / 30)
    local rp = root.Position
    local rvel = root.AssemblyLinearVelocity
    local rv = Vector3.new(rvel.X, 0, rvel.Z)
    local mouth = { x = goal.x, z = goal.z, halfWidth = goal.half, top = goal.top, ground = goal.ground, out = goal.out }
    local best, bike
    local cands = {}
    for _, e in ipairs(list) do
        local p = e.pos
        if (goal.x - p.X) * goal.out < 0 then break end
        local h = p.Y - groundY
        if e.t >= 0.2 and h >= 0.9 and h <= 14.2 then
            local reach = rp + rv * math.min(e.t, 0.6)
            local dx, dz = p.X - reach.X, p.Z - reach.Z
            local r = math.min(5 + 14 * e.t, 13)
            if dx * dx + dz * dz <= r * r then
                local cand = { t = e.t, pos = p, h = h }
                cands[#cands + 1] = cand
                best = best or cand
                if not bike and h >= 8.2 and h <= 11.3 and st.Mods and st.Mods.Bicycle.inZone(Vector3.new(p.X, 0, p.Z), { mouth }, 1.5) then
                    bike = cand
                end
            end
        end
    end
    if not best then return nil end
    return best, bike, groundY, workspace:GetServerTimeNow() - shift, cands
end

function VestaRS.Functions.TrickBicycleOk(st, char, root, goal, sampleNow, groundY)
    local M = st.Mods
    if not M then return true end
    local ok, result = pcall(function()
        local cm = char:FindFirstChild("ControllerManager")
        local gc = cm and cm:FindFirstChild("GroundController")
        if not (cm and gc) then return true end
        local look = root.CFrame.LookVector
        local pos = root.Position
        local vel = root.AssemblyLinearVelocity
        local mouth = { x = goal.x, z = goal.z, halfWidth = goal.half, top = goal.top, ground = goal.ground, out = goal.out }
        local aim = M.Bicycle.aimFor(pos, Vector3.new(-goal.out, 0, 0), mouth)
        local locked = M.GameCamera.isLocked()
        local data = {
            now = sampleNow,
            pos = Vector3.new(pos.X, 0, pos.Z),
            vel = Vector3.new(vel.X, 0, vel.Z),
            facing = Vector3.new(look.X, 0, look.Z),
            leg = 2,
            maxLead = 1.45,
            canTurn = not locked,
            target = cm.MovingDirection * cm.BaseMoveSpeed,
            topSpeed = cm.BaseMoveSpeed,
            accelTime = gc.AccelerationTime,
            decelTime = gc.DecelerationTime,
            turn = (not locked) and M.Rules.Turn or nil,
            ballAt = function(t)
                local p, v = M.BallView.freeSample(t)
                return p, v
            end,
            pitchY = groundY - M.Radius,
            aimDir = aim.dir,
            aimPoint = aim.point,
            family = M.Families.Bicycle,
            zone = function(a)
                return M.Bicycle.inZone(a, { mouth })
            end,
        }
        return M.Bicycle.find(data) ~= nil
    end)
    return ok and result == true
end

function VestaRS.Functions.StartAutoTricks()
    pcall(VestaRS.Functions.InstallTrickFilter)
    return VestaRS.Functions.AutoEngineStart()
end

function VestaRS.Functions.StopAutoTricks()
    VestaRS.TrickLock = nil
    if not getgenv().VestaAutoShoot.Enabled then
        VestaRS.Functions.AutoEngineStop()
    end
end

getgenv().VestaSilentAim.Targets = {}
getgenv().VestaSilentAim.TargetKey = "Auto"
getgenv().VestaSilentAim.Range = 300
VestaRS.ShotIgnore = { SideFoot = true, PushPass = true, VolleyPass = true, VolleyPush = true }
VestaRS.ShotLobs = { Lofted = true, Chip = true }
VestaRS.ShotSeeds = {}
VestaRS.ShotCache = {}
VestaRS.ShotCursor = {}
VestaRS.ShotFamily = nil
VestaRS.ShotFamilyAt = 0
VestaRS.PreviewCache = nil
VestaRS.ShotHint = nil
VestaRS.DebugOn = false

function VestaRS.Functions.SetSilentTargets(value)
    local SA = getgenv().VestaSilentAim
    local list = {}
    local auto = false
    local mode = nil
    local function add(name)
        if not name or type(name) ~= "string" then return end
        if name == "Auto" or name == "Balanced" then
            auto = true
            mode = name
        elseif name == "Random Goal" or name == "Random" then
            mode = "Random Goal"
            list = {
                "Top Right Corner", "Top Left Corner", "Bottom Right Corner", "Bottom Left Corner",
                "Top Center", "Bottom Center", "Upper Right", "Upper Left", "Lower Right", "Lower Left",
                "Right Post", "Left Post", "Middle",
            }
        elseif name == "Only Top Corners" or name == "Top Corners" then
            mode = "Only Top Corners"
            list = { "Top Left Corner", "Top Right Corner" }
        else
            list[#list + 1] = name
        end
    end
    if type(value) == "table" then
        for k, v in pairs(value) do
            local name = type(v) == "string" and v or (type(k) == "string" and v == true and k) or nil
            add(name)
        end
    elseif type(value) == "string" then
        add(value)
    end
    SA.TargetMode = mode or SA.TargetMode
    if mode == "Random Goal" then
        SA.Targets = list
        SA.TargetKey = "Random Goal"
        SA.RandomTargets = true
    elseif mode == "Only Top Corners" then
        SA.Targets = list
        SA.TargetKey = "Only Top Corners"
        SA.RandomTargets = false
    elseif auto or #list == 0 then
        SA.Targets = {}
        SA.TargetKey = mode == "Balanced" and "Balanced" or "Auto"
        SA.RandomTargets = false
        if mode == "Balanced" then
            -- balanced mix: corners + center + posts
            SA.Targets = {
                "Top Right Corner", "Top Left Corner", "Bottom Right Corner", "Bottom Left Corner",
                "Top Center", "Bottom Center", "Middle", "Right Post", "Left Post",
            }
            SA.TargetKey = "Balanced"
        end
    else
        table.sort(list)
        SA.Targets = list
        SA.TargetKey = table.concat(list, ",")
        SA.RandomTargets = false
    end
    table.clear(VestaRS.ShotCache)
end

function VestaRS.Functions.Debug(message)
    if not VestaRS.DebugOn then return end
    local now = os.clock()
    if now - (VestaRS.DebugAt or 0) < 1.2 then return end
    VestaRS.DebugAt = now
    warn("[Vesta RS] " .. tostring(message))
end

function VestaRS.Functions.ShotEnv()
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    if not F.SilentAimModules() then return nil end
    local ball = SA.BallView.getBall()
    if not ball then return nil end
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    if not SA.Radius then
        local ok, r = pcall(function()
            return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Dribble")).Rules.BALL_RADIUS
        end)
        SA.Radius = (ok and type(r) == "number") and math.clamp(r, 0.5, 2) or 1.1
    end
    local env = VestaRS.ShotEnvCache
    local now = os.clock()
    if not env or env.Ball ~= ball or now - env.At > 0.5 then
        env = { Ball = ball, Params = SA.Flight.params(ball), At = now }
        VestaRS.ShotEnvCache = env
    end
    env.Goal = goal
    env.Radius = SA.Radius
    return env
end

function VestaRS.Functions.ShotBodies(goal, lob)
    local bx, bz, n = {}, {}, 0
    if lob then return bx, bz, 0 end
    for _, entry in ipairs(VestaRS.Functions.MannequinSnapshot()) do
        if entry.model ~= goal.char and not entry.keeper then
            n += 1
            bx[n] = entry.pos.X
            bz[n] = entry.pos.Z
        end
    end
    return bx, bz, n
end

function VestaRS.Functions.ShotSolve(env, gy, from, point, speed, curve, minA, maxA, key, bx, bz, bn, lob, stepDt, iters, deadline)
    local F = VestaRS.Functions
    local fx, fz = point.X - from.X, point.Z - from.Z
    local d = math.sqrt(fx * fx + fz * fz)
    if d < 2 then return nil end
    local dx, dz = fx / d, fz / d
    local side = Vector3.new(-dz, 0, dx)
    local spin = Vector3.new(0, curve, 0)
    local limitT = math.clamp(d / math.max(speed * 0.45, 6) + 0.8, 1, lob and 8 or 4.5)
    local dt = stepDt or (lob and 1 / 45 or 1 / 60)
    local gravity = env.Params.gravity
    local pY = point.Y
    local pL = point.X * side.X + point.Z * side.Z
    local seeds = VestaRS.ShotSeeds
    local seed = seeds[key]
    if seed and ((seed[3] - from).Magnitude > 8 or math.abs(seed[4] - speed) > 2 or math.abs(seed[5] - curve) > 2) then
        seed = nil
    end
    if not seed then
        local hint = VestaRS.ShotHint
        if hint
            and hint[12] == lob
            and (hint[3] - from).Magnitude < 8
            and math.abs(hint[4] - speed) < 2
            and math.abs(hint[5] - curve) < 2
            and hint[10] * dx + hint[11] * dz > 0.7 then
            seed = hint
        end
    end
    local th, ps, a11, a12, a21, a22
    if seed then
        th, ps, a11, a12, a21, a22 = seed[1], seed[2], seed[6], seed[7], seed[8], seed[9]
    else
        local q = d / speed * 1.12
        th = math.atan2(pY - from.Y + gravity * 0.5 * q * q, math.max(d, 1))
        ps = 0
        if curve ~= 0 then
            local mag = math.min(0.5164 * math.abs(curve) / speed, 0.3) * 0.0541 * 0.213 * speed * speed * (env.Params.curve or 1)
            local tf = d / (speed * 0.8)
            ps = -(curve > 0 and 1 or -1) * math.clamp(0.5 * mag * tf * tf / d, 0, 0.45)
        end
        a11, a12, a21, a22 = d * 1.05, 0, 0, -d
    end
    local maxIter = iters or 8
    local bestMiss = math.huge
    local bestVel, bestT, bestB, bestC, bestTh, bestPs
    local pu1, pu2, pg1, pg2
    local nils = 0
    for i = 1, maxIter do
        if deadline and i > 1 and os.clock() > deadline then break end
        th = math.clamp(th, minA, maxA)
        local cs, sn = math.cos(ps), math.sin(ps)
        local fdx, fdz = dx * cs + dz * sn, -dx * sn + dz * cs
        local ct = math.cos(th)
        local vel = Vector3.new(fdx * ct * speed, math.sin(th) * speed, fdz * ct * speed)
        local c, ft, blocked = F.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, dt)
        if not c then
            nils += 1
            pu1 = nil
            th += (nils % 2 == 1) and 0.12 or -0.26
        else
            local g1 = c.Y
            local g2 = c.X * side.X + c.Z * side.Z
            local r1, r2 = g1 - pY, g2 - pL
            local miss = math.sqrt(r1 * r1 + r2 * r2)
            if miss < bestMiss then
                bestMiss, bestVel, bestT, bestB, bestC, bestTh, bestPs = miss, vel, ft, blocked, c, th, ps
            end
            if miss < 0.08 then break end
            if pu1 then
                local du1, du2 = th - pu1, ps - pu2
                local dd = du1 * du1 + du2 * du2
                if dd > 1e-8 then
                    local e1 = (g1 - pg1) - (a11 * du1 + a12 * du2)
                    local e2 = (g2 - pg2) - (a21 * du1 + a22 * du2)
                    a11 += e1 * du1 / dd
                    a12 += e1 * du2 / dd
                    a21 += e2 * du1 / dd
                    a22 += e2 * du2 / dd
                end
            end
            pu1, pu2, pg1, pg2 = th, ps, g1, g2
            local det = a11 * a22 - a12 * a21
            if det > -d * d * 0.05 then
                a11, a12, a21, a22 = d * 1.05, 0, 0, -d
                det = a11 * a22
            end
            local s1 = -(a22 * r1 - a12 * r2) / det
            local s2 = -(-a21 * r1 + a11 * r2) / det
            local m = math.max(math.abs(s1), math.abs(s2))
            if m > 0.25 then
                s1, s2 = s1 * 0.25 / m, s2 * 0.25 / m
            end
            th += s1
            ps = math.clamp(ps + s2, -0.7, 0.7)
        end
    end
    if not bestVel then return nil end
    seeds[key] = { bestTh, bestPs, from, speed, curve, a11, a12, a21, a22 }
    VestaRS.ShotHint = { bestTh, bestPs, from, speed, curve, a11, a12, a21, a22, dx, dz, lob }
    return bestVel, spin, bestMiss, bestT, bestB, bestC
end

function VestaRS.Functions.DribbleThreats(char, rp, f, myVel, range)
    local team = char:GetAttribute("Team")
    local serverNow = workspace:GetServerTimeNow()
    local list = {}
    for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
        if model ~= char and model:IsA("Model") and model:GetAttribute("Team") ~= team and model:GetAttribute("AIGoalie") == nil then
            local state = model:GetAttribute("BodyState")
            local r = model:FindFirstChild("Root")
            if r and r:IsA("BasePart") and (state == nil or state == "Animated") then
                local rel = r.Position - rp
                local flat = Vector3.new(rel.X, 0, rel.Z)
                local d = flat.Magnitude
                if d > 1 and d <= range then
                    local dir = flat / d
                    local ahead = f:Dot(dir)
                    if ahead > -0.15 or d <= 6.5 then
                        local ov = r.AssemblyLinearVelocity
                        local vel = Vector3.new(ov.X, 0, ov.Z)
                        local closing = (myVel - vel):Dot(dir)
                        local ttc = closing > 1 and math.max(d - 2.8, 0) / closing or math.huge
                        local ready = true
                        local plr = Players:GetPlayerFromCharacter(model)
                        if plr then
                            local ra = plr:GetAttribute("PokeReadyAt")
                            if type(ra) == "number" and ra > serverNow + 0.2 then ready = false end
                        end
                        list[#list + 1] = {
                            model = model,
                            d = d,
                            dir = dir,
                            ahead = ahead,
                            side = f.X * dir.Z - f.Z * dir.X,
                            closing = closing,
                            ttc = ttc,
                            ready = ready,
                            eff = d - math.max(closing, 0) * 0.25,
                        }
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.eff < b.eff end)
    return list
end

function VestaRS.Functions.TrickStarted()
    local F = VestaRS.Functions
    local mod = F.MannequinClientModule()
    local char = LocalPlayer.Character
    if not (mod and char) then return false end
    local ok, anim = pcall(mod.getAnimator, char)
    if not (ok and anim) then return false end
    for _, key in ipairs({ "kickS", "headS", "bikeS", "diveS" }) do
        local s = anim[key]
        if s and not s.done then return true end
    end
    return false
end

function VestaRS.Functions.DribblePick(speed, p, threats, crowd, last, rare)
    rare = rare or 1
    local sideSum = 0
    for _, t in ipairs(threats) do
        if t.d <= 15 and t.ahead > -0.35 then
            sideSum += (t.side >= 0 and 1 or -1) / math.max(t.d, 1)
        end
    end
    if sideSum == 0 then sideSum = p.side or 0 end
    local away = sideSum > 0 and "Left" or "Right"
    local d, ahead = p.d, p.ahead
    local list = {}
    local function add(kind, dir, half, weight)
        local key = kind .. (dir or "") .. (half or "")
        if key == last then weight *= 0.22 end
        if weight > 0 then
            list[#list + 1] = { kind = kind, dir = dir, half = half, weight = weight }
        end
    end
    if ahead < -0.2 then
        add("Hold", away, nil, 7)
        add("Roll", away, "Bottom", 6)
        add("Flick", away, nil, 4)
        add("Elastico", away, nil, 3)
    elseif speed < 7 then
        add("Flick", away, nil, 6)
        add("Elastico", away, nil, 4)
        if ahead > 0.35 then add("Hold", away, nil, 5) end
        if d < 6 then add("Flick", "Down", nil, 3) end
        add("Roll", away, "Bottom", 3)
    else
        if d <= 5.0 then
            add("Roll", away, "Bottom", 7)
            add("Elastico", away, nil, 6)
            add("Flick", away, nil, 5)
            if speed < 24 then add("Flick", "Down", nil, 4) end
            add("Hold", away, nil, 3)
        else
            add("Elastico", away, nil, ahead > 0.4 and 7 or 5)
            add("Roll", away, "Bottom", 6)
            add("Roll", away, "Top", 5)
            add("Flick", away, nil, ahead < 0.55 and 7 or 4)
            add("Hold", away, nil, 2)
        end
        local wide = rare > 1
        if d < (wide and 10 or 8.5) and d > (wide and 2.5 or 2.8) and ahead > (wide and 0.4 or 0.5) and speed >= (wide and 10 or 12) and speed <= (wide and 42 or 38) then
            add("Rainbow", "Up", nil, (crowd >= 2 and 10 or 8) * rare)
        end
        if crowd >= 2 and d < 9 then
            add("Hold", away, nil, 4)
            add("Roll", away, "Bottom", 3)
        end
        if math.abs(p.side or 0) > 0.55 then
            add("Roll", away, "Top", 5)
        end
    end
    local sum = 0
    for _, e in ipairs(list) do sum += e.weight end
    if sum <= 0 then return nil end
    local roll = math.random() * sum
    for _, e in ipairs(list) do
        roll -= e.weight
        if roll <= 0 then return { kind = e.kind, dir = e.dir, half = e.half } end
    end
    local e = list[#list]
    return { kind = e.kind, dir = e.dir, half = e.half }
end

function VestaRS.Functions.ShotGate(from)
    local F = VestaRS.Functions
    local intent = VestaRS.KickIntent and os.clock() - (VestaRS.KickIntentAt or 0) < 0.2 and VestaRS.KickIntent or nil
    -- If this kick should be a pass, do not treat it as a goal shot for silent aim
    if F.CallPassFor(from.X, from.Z, intent) then return nil end
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    if (from.X - goal.x) * goal.out >= 0 then return nil end
    local dx, dz = goal.x - from.X, goal.z - from.Z
    local dist = math.sqrt(dx * dx + dz * dz)
    if dist < 1.5 then return nil end
    local range = SilentAimState.Range or 300
    if range < 300 and dist > range then return nil end
    return goal
end

getgenv().VestaCallPass = getgenv().VestaCallPass or {
    Enabled = false,
    Offside = true,
    GoalRange = 28,
    Mode = "Auto", -- "Call" | "Best" | "Auto"
    MaxRange = 55,
    Lead = 0.45,
    PreferForward = true,
}

function VestaRS.Functions.PassOffsideLine(char, team, goal, ballPos)
    if not goal then return nil end
    local top1, top2 = -math.huge, -math.huge
    for _, e in ipairs(VestaRS.Functions.MannequinSnapshot()) do
        if e.model ~= char and type(e.team) == "string" and e.team ~= team then
            local p = e.pos.X * goal.out
            if p > top1 then
                top2 = top1
                top1 = p
            elseif p > top2 then
                top2 = p
            end
        end
    end
    return math.max(top2, (ballPos and ballPos.X or 0) * goal.out) + 0.5
end

function VestaRS.Functions.CallPassTarget(forcedMode)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaCallPass
    local now = os.clock()
    local char = LocalPlayer.Character
    local mode = forcedMode or cfg.Mode or "Auto"
    local cache = VestaRS.CallPassCache
    if cache and cache.Char == char and cache.Mode == mode and now - cache.At < 0.07 then
        return cache.Root, cache.Kind
    end
    local root = char and char:FindFirstChild("Root")
    local team = char and char:GetAttribute("Team")
    local bestRoot, bestKind, bestScore = nil, nil, math.huge
    if root and type(team) == "string" then
        local goal = F.SilentAimGoal()
        local ball = F.GetBall()
        local ballPos = ball and ball.Position or root.Position
        local line = (cfg.Offside ~= false) and F.PassOffsideLine(char, team, goal, ballPos) or nil
        local look = root.CFrame.LookVector
        local face = Vector3.new(look.X, 0, look.Z)
        face = face.Magnitude > 0.01 and face.Unit or Vector3.new(0, 0, -1)
        local maxRange = cfg.MaxRange or 55
        local preferFwd = cfg.PreferForward ~= false
        local allowCall = mode == "Call" or mode == "Auto"
        local allowBest = mode == "Best" or mode == "Auto"

        for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
            if model ~= char and model:IsA("Model") and model:GetAttribute("Team") == team then
                local r = model:FindFirstChild("Root")
                local state = model:GetAttribute("BodyState")
                if r and r:IsA("BasePart") and (state == nil or state == "Animated") then
                    local call = model:GetAttribute("Call")
                    local isCall = type(call) == "number" and call ~= 0
                    if (isCall and allowCall) or (not isCall and allowBest) then
                        local offside = line and goal and (r.Position.X * goal.out > line)
                        if not offside then
                            local diff = r.Position - root.Position
                            local flat = Vector3.new(diff.X, 0, diff.Z)
                            local d = flat.Magnitude
                            if d >= 2.8 and d <= maxRange then
                                local unit = flat.Unit
                                local angle = math.acos(math.clamp(face:Dot(unit), -1, 1))
                                local forward = 0
                                if preferFwd and goal then
                                    forward = unit.X * goal.out
                                end
                                -- Lower score = better. Prefer callers, forward runs, closer angle.
                                local score = angle * 10 + d * 0.07 - (isCall and 8 or 0) - math.max(forward, 0) * 4
                                if score < bestScore then
                                    bestScore = score
                                    bestRoot = r
                                    bestKind = isCall and "call" or "best"
                                end
                            end
                        end
                    end
                end
            end
        end
        -- Auto: if no caller found, already searched best via allowBest
    end
    VestaRS.CallPassCache = { At = now, Char = char, Root = bestRoot, Kind = bestKind, Mode = mode }
    return bestRoot, bestKind
end

-- Returns teammate root only when a pass should override shot aim
function VestaRS.Functions.CallPassFor(x, z, intent)
    local F = VestaRS.Functions
    local cfg = getgenv().VestaCallPass
    if not cfg.Enabled then return nil end
    if getgenv().VestaLegit and not F.SafeFire("pass_check", 0.08) then
        -- allow cached target only
        local cache = VestaRS.CallPassCache
        if not (cache and cache.Root and cache.Root.Parent) then return nil end
    end

    intent = intent or (VestaRS.KickIntent and os.clock() - (VestaRS.KickIntentAt or 0) < 0.2 and VestaRS.KickIntent) or nil
    local isShot = intent == "Shoot" or intent == "Lob"
    local isPass = intent == "Pass" or intent == "Push" or intent == "Through"

    local goal = F.SilentAimGoal()
    local goalRange = cfg.GoalRange or 28
    if goal then
        local gx, gz = goal.x - x, goal.z - z
        local gdist2 = gx * gx + gz * gz
        -- Near the box: never steal shooting / lobbing for a pass
        if gdist2 <= goalRange * goalRange then
            return nil
        end
        -- Explicit shoot/lob outside box: still leave alone unless mode is aggressive pass-only and user wants call
        if isShot then
            return nil
        end
    elseif isShot then
        return nil
    end

    -- Prefer pass on Pass intent; also allow when intent unknown (ground kick aimed sideways)
    if isShot then return nil end
    local r = F.CallPassTarget()
    if not (r and r.Parent) then return nil end
    return r
end

function VestaRS.Functions.CallPassDir(x, z, intent)
    local r = VestaRS.Functions.CallPassFor(x, z, intent)
    if not r then return nil end
    local cfg = getgenv().VestaCallPass
    local lead = cfg.Lead or 0.45
    local v = r.AssemblyLinearVelocity
    -- Lead teammate movement; clamp extreme speeds
    local vx, vz = v.X, v.Z
    local sp = math.sqrt(vx * vx + vz * vz)
    if sp > 36 then
        local s = 36 / sp
        vx, vz = vx * s, vz * s
    end
    local dx = r.Position.X + vx * lead - x
    local dz = r.Position.Z + vz * lead - z
    local m = math.sqrt(dx * dx + dz * dz)
    if m < 1.5 then return nil end
    return Vector3.new(dx / m, 0, dz / m)
end

function VestaRS.Functions.KickAimDir(x, z, intent)
    local F = VestaRS.Functions
    -- Pass first only when safe (CallPassFor already blocks goal shots/lobs)
    local dir = F.CallPassDir(x, z, intent)
    if dir then return dir end
    local state = getgenv().VestaSilentAim
    if state.Enabled and state.OnlyGoalShots ~= true and (intent == "Shoot" or intent == "Lob") then
        return F.KickGoalDir(x, z)
    end
    return nil
end

function VestaRS.Functions.ApplyTackleHitbox()
    local HB = getgenv().VestaHitbox
    local pickup = HB.Pickup
    if not pickup then return end
    local add = HB.Enabled and HB.Size * 0.4 or 0
    pickup.Table.FootReach = pickup.FootReach + add
    pickup.Table.BodyReach = pickup.BodyReach + add
end

function VestaRS.Functions.InstallTackleHitbox()
    local HB = getgenv().VestaHitbox
    if HB.Hooked then return true end
    local ok, Dribble = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Dribble"))
    end)
    if not ok or type(Dribble) ~= "table" or type(Dribble.Contacts) ~= "table" then return false end
    local Contacts = Dribble.Contacts
    local pickupTable = Dribble.Rules and Dribble.Rules.Pickup
    if type(pickupTable) == "table" and (not HB.Pickup or HB.Pickup.Table ~= pickupTable) then
        HB.Pickup = { Table = pickupTable, FootReach = pickupTable.FootReach, BodyReach = pickupTable.BodyReach }
    end
    local orig = Contacts.hitPad
    local function wrapper(part)
        local base = orig and orig(part) or 0
        local cfg = getgenv().VestaHitbox
        local H = getgenv().VestaRS
        if not (cfg.Enabled and H) then return base end
        local char = LocalPlayer.Character
        if not char or part.Parent ~= char or not H.HitboxParts[part.Name] then return base end
        local ball = H.Functions.GetBall()
        local possessor = ball and ball:GetAttribute("Possessor")
        if type(possessor) ~= "number" or possessor == 0 or possessor == char:GetAttribute("DribbleId") then return base end
        return math.max(base, cfg.Size)
    end
    Contacts.hitPad = wrapper
    HB.Hooked = true
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        if Contacts.hitPad == wrapper then
            Contacts.hitPad = orig
        end
        local p = getgenv().VestaHitbox.Pickup
        if p then
            p.Table.FootReach = p.FootReach
            p.Table.BodyReach = p.BodyReach
        end
    end })
    return true
end

function VestaRS.Functions.ShotPoint(goal, mode, radius)
    local spot = VestaRS.ShotSpots[mode]
    if not spot then return nil end
    radius = radius or 0.84
    local zl = goal.half - radius - 1.5
    local y0 = goal.ground + radius + 0.15
    local y1 = goal.top - radius - 1.3
    return Vector3.new(goal.x, y0 + (y1 - y0) * spot[2], goal.z + goal.out * zl * spot[1])
end

function VestaRS.Functions.ShotAutoList(goal, lob, radius)
    radius = radius or 0.84
    local cache = goal.Lists
    if not cache then
        cache = {}
        goal.Lists = cache
    end
    local slot = lob and 1 or 2
    local hit = cache[slot]
    if hit and hit.radius == radius then return hit.list end
    local zl = goal.half - radius - 1.5
    local y0 = goal.ground + radius + 0.15
    local y1 = goal.top - radius - 1.3
    local zs = { -0.97, -0.88, -0.76, -0.62, -0.46, -0.3, -0.12, 0.12, 0.3, 0.46, 0.62, 0.76, 0.88, 0.97 }
    local ys = lob and { 0.55, 0.7, 0.84, 0.95 } or { 0.04, 0.16, 0.3, 0.48, 0.66, 0.82, 0.95 }
    local list = {}
    for _, zf in ipairs(zs) do
        for _, yf in ipairs(ys) do
            list[#list + 1] = Vector3.new(goal.x, y0 + (y1 - y0) * yf, goal.z + zl * zf)
        end
    end
    cache[slot] = { radius = radius, list = list }
    return list
end

function VestaRS.Functions.ShotFly(env, gy, from, vel, spin, limitT, bx, bz, bn, stepDt, kp)
    local Flight = SilentAimState.Flight
    local params = env.Params
    local goal = env.Goal
    local gx, gz, out = goal.x, goal.z, goal.out
    local radius = env.Radius
    local q = (goal.top - goal.ground) / 8.714285714285714
    local pr = 0.2143 * q
    local postZ = goal.half + pr
    local barY = goal.top + pr
    local reachR = radius + pr + 0.05
    local airStep, rollStep = Flight.airStep, Flight.rollStep
    local bounce, toGround, bounceMin = Flight.bounce, Flight.toGround, Flight.BOUNCE_MIN
    local pos, v, s = from, vel, spin
    local rolling = false
    if pos.Y <= gy + 0.05 and v.Y <= bounceMin then
        rolling = true
        pos = Vector3.new(pos.X, gy, pos.Z)
        v, s = toGround(v, s)
    end
    local dt = stepDt or 1 / 60
    local t = 0
    local blocked = false
    local framed = false
    local fx, fz = from.X, from.Z
    local step = 0
    while t < limitT do
        local np, nv, ns
        if rolling then
            np, nv, ns = rollStep(pos, v, s, dt, params)
            if nv.X * nv.X + nv.Z * nv.Z < 0.04 then
                return nil, t, blocked, framed
            end
        else
            np, nv, ns = airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                local k = math.clamp((pos.Y - gy) / math.max(pos.Y - np.Y, 1e-6), 0, 1)
                local hp, hv, hs = airStep(pos, v, s, dt * k, params)
                hp = Vector3.new(hp.X, gy, hp.Z)
                local bv, bs = bounce(hv, hs, params)
                if bv.Y < bounceMin then
                    bv, bs = toGround(bv, bs)
                    rolling = true
                    np, nv, ns = rollStep(hp, bv, bs, dt * (1 - k), params)
                else
                    np, nv, ns = airStep(hp, bv, bs, dt * (1 - k), params)
                end
            end
        end
        if kp and not kp.t then
            local d1 = (pos.X - kp.x) * kp.fx + (pos.Z - kp.z) * kp.fz - kp.ahead
            local d2 = (np.X - kp.x) * kp.fx + (np.Z - kp.z) * kp.fz - kp.ahead
            if d1 > 0 and d2 <= 0 then
                local a = d1 / (d1 - d2)
                kp.t = t + dt * a
                kp.pos = pos:Lerp(np, a)
            end
        end
        if (np.X - gx) * out >= 0 then
            local dxs = np.X - pos.X
            local a = dxs ~= 0 and math.clamp((gx - pos.X) / dxs, 0, 1) or 1
            local cp = pos:Lerp(np, a)
            local hx, hy, hz = np.X - pos.X, np.Y - pos.Y, np.Z - pos.Z
            local hm = math.sqrt(hx * hx + hz * hz)
            local ez = cp.Z - gz
            if hm > 1e-6 and cp.Y <= barY + radius + 0.5 then
                local uz = hz / hm
                local ax = math.abs(hx / hm)
                local d1 = postZ - ez
                local d2 = -postZ - ez
                local e1 = (d1 * uz < 0) and math.abs(d1) * ax or math.abs(d1)
                local e2 = (d2 * uz < 0) and math.abs(d2) * ax or math.abs(d2)
                if e1 < reachR or e2 < reachR then framed = true end
            end
            local hn = math.sqrt(hx * hx + hy * hy)
            if hn > 1e-6 and math.abs(ez) <= postZ then
                local dy = barY - cp.Y
                local uyn = hy / hn
                local uxn = math.abs(hx) / hn
                local eb = (dy * uyn < 0) and math.abs(dy) * uxn or math.abs(dy)
                if eb < reachR then framed = true end
            end
            return cp, t + dt * a, blocked, framed
        end
        if bn > 0 and not blocked and np.Y - gy < 7 then
            step += 1
            if step % 2 == 0 then
                local ox, oz = np.X - fx, np.Z - fz
                if ox * ox + oz * oz > 16 then
                    for i = 1, bn do
                        local ex, ez = bx[i] - np.X, bz[i] - np.Z
                        if ex * ex + ez * ez < 5.8 then
                            blocked = true
                            break
                        end
                    end
                end
            end
        end
        pos, v, s = np, nv, ns
        t += dt
    end
    return nil, t, blocked, framed
end

function VestaRS.Functions.ShotBest(from, family, lob, budget, minAngle, mode)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local env = F.ShotEnv()
    if not env then return nil end
    mode = mode or "warm"
    local goal = env.Goal
    local params = env.Params
    local radius = env.Radius
    local gy = SA.BallView.groundBallY(from)
    local pitchY = gy - radius
    local fam = SA.Families[family]
    local cap = 125
    if fam and fam.speed then
        local top = math.max(fam.speed[2], fam.shotSpeed and fam.shotSpeed[2] or 0)
        cap = top * (fam.header and 1 or 1.05) * 0.97
    end
    local dxg, dzg = goal.x - from.X, goal.z - from.Z
    local flatD = math.sqrt(dxg * dxg + dzg * dzg)
    local speed = cap
    if lob then
        local factor = 1.2 + 0.35 * math.clamp(flatD / 90, 0, 1)
        speed = math.clamp(math.sqrt(params.gravity * math.max(flatD, 12)) * factor, 22, cap)
    end
    local minA = minAngle or (lob and 0.35 or -0.9)
    local maxA = lob and 1.3 or 0.8
    local kit = F.KeeperKit()
    local keeperNow = F.SilentAimKeeper(goal)
    local kpos = keeperNow and F.KeeperAt(goal, from, keeperNow, kit) or nil
    local kx = kpos and kpos.X or goal.x - goal.out * 6
    local kz = kpos and kpos.Z or goal.z
    local oX = -goal.out
    local bx, bz, bn = F.ShotBodies(goal, lob)
    local slow = F.DeviceScale() > 3
    local curveOn = SA.AutoCurve == true and not lob and flatD >= 8 and not (fam and fam.header) and (mode == "strike" or not slow)
    local k = math.min(math.clamp(30 + flatD * 0.5, 40, 70) * (SA.CurveAmount or 1), 72)
    local zLim, yMin, yMax = F.ShotBounds(env)
    local react = kit and math.max(kit.cfg.Reaction[1] - 0.03, 0.1) or 0.2
    local now = os.clock()
    local deadline = budget and (now + budget) or nil
    local points, targeted = F.ShotTargets(goal, lob, radius)
    local cache = VestaRS.ShotCache
    local light = mode ~= "strike"
    local simDt = lob and 1 / 45 or 1 / 60
    if light then
        simDt = lob and 1 / 30 or 1 / 40
    end
    local candIters = light and 6 or 10
    local tol = 0.45
    local best, fallback, loose

    local function faceFor(vel)
        local m = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
        local fx, fz = oX, 0
        if m > 5 and (vel.X / m) * oX < -0.2 then
            fx, fz = -vel.X / m, -vel.Z / m
        end
        local d = fx * oX
        if d < 0.3 then
            fx = fx + oX * (0.3 - d)
            local l = math.sqrt(fx * fx + fz * fz)
            fx, fz = fx / l, fz / l
        end
        return fx, fz
    end

    local function evaluate(p, curve, dl)
        local vel, spin, miss, ft, blocked, c, extra
        local key
        if curve == 0 then
            vel, spin, miss, ft, blocked, c, extra = F.PitchSolve(env, gy, from, p, speed, minA, maxA, lob, simDt, bx, bz, bn, dl)
        else
            local sign = curve > 0 and 1 or -1
            key = ((((math.floor(p.Z * 2) + 2000) * 4096 + (math.floor(p.Y * 2) + 2000)) * 8 + (sign + 1) * 2 + (lob and 1 or 0)) * 2 + (goal.out > 0 and 1 or 0))
            local cdl = dl
if dl and mode == "strike" then
    cdl = math.max(dl, os.clock() + math.max(budget or 0.012, 0.012) * 0.5)
end
vel, spin, miss, ft, blocked, c = F.ShotSolve(env, gy, from, p, speed, curve, minA, maxA, key, bx, bz, bn, lob, simDt, candIters, cdl)
        end
        if not vel then return nil end
        local dz = math.abs(c.Z - goal.z)
        if dz > goal.half - 0.8 or c.Y < yMin or c.Y > goal.top - 0.4 then return nil end
        local fx, fz = faceFor(vel)
        local kp = { x = kx, z = kz, fx = fx, fz = fz, ahead = 0.8 }
        local _, _, _, framed = F.ShotFly(env, gy, from, vel, spin, ft + 0.5, bx, bz, 0, simDt, kp)
        local mp, mt = kp.pos or c, kp.t or ft
        local lat = (mp.X - kx) * -fz + (mp.Z - kz) * fx
        local gap, save = F.KeeperSave(lat, mp.Y - pitchY, mt - react, flatD)
        local pg
        if gap >= 1.2 then
            pg = 1
        elseif gap <= 0 then
            pg = 1 - save
        else
            pg = (1 - save) + save * gap / 1.2
        end
        local edge = math.min(zLim - dz, yMax - c.Y)
        local penalty = 1
        if blocked then penalty *= 0.1 end
        if framed then penalty *= 0.05 end
        local score = pg * penalty * 100 + math.min(gap, 3) * 1.5 + math.min(edge, 1.5) * 2 - ft - miss * 8
        return {
            vel = vel,
            spin = spin,
            point = p,
            curve = curve,
            miss = miss,
            time = ft,
            blocked = blocked,
            framed = framed,
            cross = c,
            key = key,
            th = extra,
            gap = gap,
            pg = pg,
            edge = edge,
            score = score,
            strict = edge >= 0 and miss <= tol and not framed,
        }
    end

    local function take(e)
        if not e then return end
        if e.strict and not e.blocked then
            if not best or e.score > best.score then best = e end
        elseif e.strict or e.framed then
            e.fallback = true
            if not fallback or e.score > fallback.score then fallback = e end
        elseif targeted or e.miss <= 2.5 then
            e.fallback = true
            e.score = -e.miss
            if not loose or e.score > loose.score then loose = e end
        end
    end

    local function inward(p)
        return Vector3.new(p.X, goal.ground + (p.Y - goal.ground) * 0.82, goal.z + (p.Z - goal.z) * 0.6)
    end

    local function coarse(p)
        local dx = p.X - from.X
        local f = math.abs(dx) > 1 and math.clamp((kx - goal.out * 0.8 - from.X) / dx, 0, 1) or 1
        local mz = from.Z + (p.Z - from.Z) * f
        local my = from.Y + (p.Y - from.Y) * f
        local ddz = p.Z - from.Z
        local d = math.sqrt(dx * dx + ddz * ddz)
        local tf = d / (speed * (lob and 0.6 or 0.85)) * f
        local avail = math.max(tf - react, 0)
        local reach
        if kit then
            local q = kit.shSpeed / kit.shAccel
            local moved = avail <= q and 0.5 * kit.shAccel * avail * avail or 0.5 * kit.shAccel * q * q + kit.shSpeed * (avail - q)
            local idx = math.clamp(math.floor(avail / kit.step) + 2, 1, #kit.reachX)
            reach = moved + kit.reachX[idx] + kit.hand
        else
            reach = 4.8 + 15 * avail
        end
        return math.abs(mz - kz) - reach + math.max(math.abs(my - pitchY - 3.2) - 1.8, 0) * 0.6
    end

    local key = string.format("%s|%s|%d|%s|%s|%d", tostring(family), tostring(lob), math.floor(goal.x), tostring(curveOn), SA.TargetKey or "Auto", math.floor(minA * 100))
    local plan = cache[key]
    if plan and (now - plan.at > 2 or (plan.from - from).Magnitude > 30) then
        plan = nil
        cache[key] = nil
    end
    local settled = false
    if plan then
        local entry = evaluate(plan.point, plan.curve, nil)
        if entry and entry.strict and not entry.blocked then
            entry.score += 1
            take(entry)
            settled = entry.pg >= 0.95 and entry.edge >= 0.4
        else
            cache[key] = nil
        end
    end

    if not settled then
        local ranked = {}
        for i, p in ipairs(points) do
            ranked[i] = { point = p, score = coarse(p), i = i }
        end
        table.sort(ranked, function(a, b)
            if a.score ~= b.score then return a.score > b.score end
            return a.i < b.i
        end)
        local M = math.min(#ranked, targeted and #ranked or 14)
        if M > 0 then
            local cursors = VestaRS.ShotCursor
            local count = mode == "strike" and M or (mode == "preview" and 1 or math.min(M, 3))
            local first = mode == "strike" and 1 or (cursors[key] or 1)
            local tried = 0
            for j = 0, count - 1 do
                local item = ranked[(first - 1 + j) % M + 1]
                local dl = (mode ~= "strike" or best or fallback or loose) and deadline or nil
                local e = evaluate(item.point, 0, dl)
                take(e)
                if e and e.framed then
                    take(evaluate(inward(item.point), 0, dl))
                end
                if curveOn then
                    local weak = (not e) or (not e.strict) or e.gap < 1.5 or e.blocked
                    if j < 3 or (weak and j < 8) then
                        take(evaluate(item.point, k, dl))
                        take(evaluate(item.point, -k, dl))
                        if weak then
                            take(evaluate(item.point, k * 0.5, dl))
                            take(evaluate(item.point, -k * 0.5, dl))
                        end
                    end
                end
                tried += 1
                if not targeted and best and best.pg >= 0.97 and best.edge >= 0.8 then break end
                if deadline and os.clock() > deadline and (best or fallback or loose or mode ~= "strike") then break end
            end
            if mode ~= "strike" then
                cursors[key] = (first - 1 + tried) % M + 1
            end
        end
    end

    local result = best or fallback or loose
    if not result then
        cache[key] = nil
        return nil
    end
    if result.strict and not result.blocked then
        cache[key] = { point = result.point, curve = result.curve, from = from, at = now }
    end

    if mode == "strike" then
        local vel, spin, miss, ft, blocked, c
        if result.curve == 0 then
            vel, spin, miss, ft, blocked, c = F.PitchSolve(env, gy, from, result.point, speed, minA, maxA, lob, (slow and 1 / 60 or 1 / 120), bx, bz, bn, nil, result.th)
        elseif result.key then
            vel, spin, miss, ft, blocked, c = F.ShotSolve(env, gy, from, result.point, speed, result.curve, minA, maxA, result.key, bx, bz, bn, lob, slow and 1 / 60 or (lob and 1 / 90 or 1 / 120), 8, nil)
        end
        if vel and c then
            local dz = math.abs(c.Z - goal.z)
            if dz <= goal.half - 0.8 and c.Y >= yMin and c.Y <= goal.top - 0.4 and miss <= math.max(result.miss + 0.3, 0.6) then
                result.vel = vel
                result.spin = spin
                result.miss = miss
                result.time = ft
                result.blocked = blocked
                result.cross = c
            end
        end
    end

    result.from = from
    result.lob = lob
    result.goalX = goal.x
    result.at = now
    result.born = now
    VestaRS.ShotLast = result
    return result
end

function VestaRS.Functions.ShotFallback(from, family, lob)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    local env = F.ShotEnv()
    local fam = SA.Families and SA.Families[family]
    local cap = 125
    if fam and fam.speed then
        local top = math.max(fam.speed[2], fam.shotSpeed and fam.shotSpeed[2] or 0)
        cap = top * (fam.header and 1 or 1.05) * 0.97
    end
    local dx, dz = goal.x - from.X, goal.z - from.Z
    local flatD = math.sqrt(dx * dx + dz * dz)
    if flatD < 1 then return nil end
    local gravity = env and env.Params.gravity or 46
    local speed = cap
    if lob then
        local factor = 1.2 + 0.35 * math.clamp(flatD / 90, 0, 1)
        speed = math.clamp(math.sqrt(gravity * math.max(flatD, 12)) * factor, 22, cap)
    end
    local minA = lob and 0.35 or -0.9
    local maxA = lob and 1.3 or 0.8
    local radius = env and env.Radius or 0.84
    local points, targeted = F.ShotTargets(goal, lob, radius)
    local keeper = F.SilentAimKeeper(goal)
    local kz = keeper and keeper.Z or goal.z
    local ordered = {}
    for i, p in ipairs(points) do
        ordered[i] = { p = p, d = targeted and 0 or math.abs(p.Z - kz), i = i }
    end
    table.sort(ordered, function(a, b)
        if a.d ~= b.d then return a.d > b.d end
        return a.i < b.i
    end)
    if env and SA.BallView then
        local gy = SA.BallView.groundBallY(from)
        local deadline = os.clock() + F.ShotBudget(0.012)
        local bestVel, bestSpin, bestMiss
        bestMiss = math.huge
        for _, item in ipairs(ordered) do
            local vel, spin, miss = F.PitchSolve(env, gy, from, item.p, speed, minA, maxA, lob, 1 / 45, {}, {}, 0, nil)
            if vel and miss < bestMiss then
                bestVel, bestSpin, bestMiss = vel, spin, miss
            end
            if bestMiss < 0.5 or (bestVel and os.clock() > deadline) then break end
        end
        if bestVel then
            return { vel = bestVel, spin = bestSpin }
        end
    end
    local p = ordered[1].p
    local px, pz = p.X - from.X, p.Z - from.Z
    local pd = math.sqrt(px * px + pz * pz)
    if pd < 1 then return nil end
    local t = pd / (speed * 0.7)
    local ang = math.clamp(math.atan2(p.Y - from.Y + gravity * 0.5 * t * t, math.max(pd, 1)), minA, maxA)
    local vel = Vector3.new(px / pd * math.cos(ang) * speed, math.sin(ang) * speed, pz / pd * math.cos(ang) * speed)
    return { vel = vel, spin = Vector3.new(0, 0, 0) }
end

function VestaRS.Functions.IsOriginalGoalShot(from, vel, spin)
    local F = VestaRS.Functions
    if typeof(from) ~= "Vector3" or typeof(vel) ~= "Vector3" then return false end
    if typeof(spin) ~= "Vector3" then spin = Vector3.zero end
    local goal = F.ShotGate(from)
    if not goal then return false end
    local tol = math.clamp(SilentAimState.GoalTolerance or 50, 0, 100) / 100
    local gx, gz = goal.x - from.X, goal.z - from.Z
    local gm = math.sqrt(gx * gx + gz * gz)
    local vm = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
    if gm < 0.001 or vm < 0.001 then return false end
    local cosAngle = (vel.X * gx + vel.Z * gz) / (vm * gm)
    if cosAngle < math.cos(math.rad(12 + tol * 78)) then return false end
    local lateral
    local topLimit = goal.top + 12 + tol * 20
    local okEnv, env = pcall(F.ShotEnv)
    if okEnv and env and env.Params and SilentAimState.BallView then
        local okGy, gy = pcall(SilentAimState.BallView.groundBallY, from)
        if not okGy or type(gy) ~= "number" then
            gy = goal.ground + (env.Radius or 1)
        end
        local seconds = math.clamp(math.abs(goal.x - from.X) / math.max(math.abs(vel.X) * 0.55, 8) + 0.8, 0.8, 6)
        local okFly, hit = pcall(F.ShotFly, env, gy, from, vel, spin, seconds, {}, {}, 0, 1 / 60)
        if okFly and hit then
            if hit.Y > topLimit then return false end
            lateral = math.abs(hit.Z - goal.z)
        end
    end
    if not lateral then
        local t = (goal.x - from.X) / vel.X
        if t <= 0 then
            return tol >= 0.5
        end
        lateral = math.abs(from.Z + vel.Z * t - goal.z)
    end
    return lateral <= goal.half + 8 + tol * 40
end

function VestaRS.Functions.SilentAimRedirect(from, vel, spin, family)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local stats = SA.Stats
    if not stats then
        stats = { calls = 0, redirected = 0, last = "" }
        SA.Stats = stats
    end
    stats.calls += 1
    if type(family) ~= "string" or VestaRS.ShotIgnore[family] then
        stats.last = "ignored family " .. tostring(family)
        return nil
    end
    if not F.ShotGate(from) then
        stats.last = "gate"
        return nil
    end
    if SA.OnlyGoalShots == true then
        local ok, valid = pcall(F.IsOriginalGoalShot, from, vel, spin)
        if not ok or valid ~= true then
            stats.last = "not goal-bound"
            stats.skipped = (stats.skipped or 0) + 1
            SA.Pending = nil
            return nil
        end
    end
    local now = os.clock()
    if getgenv().VestaLegit then
        -- Don't redirect every micro-adjustment; feel more human
        local lastR = SA.LastRedirectAt or 0
        if now - lastR < 0.12 then
            if SA.LastVel then return SA.LastVel, SA.LastSpin end
        end
        SA.LastRedirectAt = now
    end
    local last = SA.StrikeCache
    if last and last.family == family and now - last.at < 0.35 and (last.from - from).Magnitude < 0.5 then
        stats.redirected += 1
        stats.last = "cached"
        return last.vel, last.spin
    end
    local pend = SA.Pending
    if pend and pend.family == family and now - pend.at < 1.2 and (pend.from - from).Magnitude < 0.8 then
        SA.Pending = nil
        SA.StrikeCache = { from = from, family = family, vel = pend.vel, spin = pend.spin, at = now }
        stats.redirected += 1
        stats.last = "plan"
        return pend.vel, pend.spin
    end
    local nv, ns = F.SilentAimSolve(from, family)
    if nv then
        SA.StrikeCache = { from = from, family = family, vel = nv, spin = ns, at = now }
        stats.redirected += 1
        stats.last = "ok"
        return nv, ns
    end
    stats.last = "no solution"
    return nil
end

function VestaRS.Functions.SilentAimSolve(from, family)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local lob = VestaRS.ShotLobs[family] == true
    -- Auto chip / lob when keeper has rushed far off their line
    if SA.AutoChip ~= false and not lob and typeof(from) == "Vector3" then
        local goal = F.SilentAimGoal()
        if goal then
            local keeper = F.SilentAimKeeper(goal)
            if keeper then
                local depth = (goal.x - keeper.X) * (goal.out or 1)
                local lateral = math.abs(keeper.Z - goal.z)
                local shotDist = math.sqrt((goal.x - from.X) ^ 2 + (goal.z - from.Z) ^ 2)
                -- Keeper significantly off line and shot is not point-blank
                if depth > 7 and lateral < (goal.half or 12) * 1.35 and shotDist > 12 and shotDist < 55 then
                    family = "Lofted"
                    lob = true
                    SA.LastChip = os.clock()
                end
            end
        end
    end
    local ok, result = pcall(F.ShotBest, from, family, lob, F.ShotBudget(0.012), nil, "strike")
    if not ok then
        SA.LastError = tostring(result)
        result = nil
    end
    if not (result and result.vel) then
        local ok2, fb = pcall(F.ShotFallback, from, family, lob)
        if ok2 then
            result = fb
        else
            SA.LastError = tostring(fb)
            result = nil
        end
    end
    if result and result.vel then
        return result.vel, result.spin
    end
    return nil
end

function VestaRS.Functions.SilentAimPlan(plan)
    local F = VestaRS.Functions
    local SA = SilentAimState
    local family = plan.family
    if type(family) ~= "string" or VestaRS.ShotIgnore[family] then return nil end
    local from = plan.ball
    if typeof(from) ~= "Vector3" or not F.ShotGate(from) then return nil end
    if SA.OnlyGoalShots == true then
        local checkVel = plan.vel
        if typeof(checkVel) ~= "Vector3" then
            if typeof(plan.dir) ~= "Vector3" then return nil end
            checkVel = Vector3.new(plan.dir.X, plan.dir.Y, plan.dir.Z) * 60
        end
        local ok, valid = pcall(F.IsOriginalGoalShot, from, checkVel, plan.spin)
        if not ok or valid ~= true then return nil end
    end
    local vel, spin = F.SilentAimSolve(from, family)
    if not vel then return nil end
    SA.Pending = { from = from, family = family, vel = vel, spin = spin, at = os.clock() }
    return vel, spin
end

function VestaRS.Functions.InstallPlanSync()
    local SA = getgenv().VestaSilentAim
    if SA.PlanHooked then return true end
    local getMethod, setMethod = getnamecallmethod, setnamecallmethod
    if hookmetamethod and getMethod and setMethod then
        local ok = pcall(function()
            local old
            old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
                local method = getMethod()
                if method ~= "FireServer" then
                    setMethod(method)
                    return old(self, ...)
                end
                local H = getgenv().VestaRS
                local FF = H and H.Functions
                local on = getgenv().VestaSilentAim.Enabled
                if not (FF and on) then
                    setMethod(method)
                    return old(self, ...)
                end
                local okc, copy = pcall(FF.PlanSyncCopy, (...))
                setMethod(method)
                if okc and copy then
                    return old(self, copy, select(2, ...))
                end
                return old(self, ...)
            end))
            if type(old) ~= "function" then error("no original") end
        end)
        if ok then
            SA.PlanHooked = true
            return true
        end
    end
    if hookfunction then
        local ok = pcall(function()
            local fire = Instance.new("RemoteEvent").FireServer
            local old
            old = hookfunction(fire, newcclosure(function(self, ...)
                local H = getgenv().VestaRS
                local FF = H and H.Functions
                if FF and getgenv().VestaSilentAim.Enabled then
                    local okc, copy = pcall(FF.PlanSyncCopy, (...))
                    if okc and copy then
                        return old(self, copy, select(2, ...))
                    end
                end
                return old(self, ...)
            end))
            if type(old) ~= "function" then error("no original") end
        end)
        if ok then
            SA.PlanHooked = true
            return true
        end
    end
    return false
end

function VestaRS.Functions.CurrentFamily()
    local name = VestaRS.ShotFamily
    if name and os.clock() - (VestaRS.ShotFamilyAt or 0) < 0.6 then
        return name
    end
    return nil
end

function VestaRS.Functions.PreviewAim(from, vel, spin)
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    if not F.SilentAimModules() then return nil end
    if SA.OnlyGoalShots == true and not F.IsOriginalGoalShot(from, vel, spin) then return nil end
    local goal = F.ShotGate(from, vel)
    if not goal then return nil end
    local flat = Vector3.new(vel.X, 0, vel.Z)
    local fm = flat.Magnitude
    local family, lob, minAngle
    lob = false
    local auto = VestaRS.Auto
    if auto and auto.Phase == "air" then
        local gy = SA.BallView.groundBallY(from)
        family = auto.Mode == "away" and "Bicycle" or (from.Y - gy <= 2.4 and "Volley" or "RunningHeader")
        minAngle = -0.95
    elseif VestaRS.TrickActive then
        family = VestaRS.TrickKey == "KickLob" and "Lofted" or "Laced"
        lob = family == "Lofted"
    else
        family = F.CurrentFamily()
        if family then
            if VestaRS.ShotIgnore[family] then return nil end
            lob = VestaRS.ShotLobs[family] == true
        elseif fm > 1 and vel.Y / fm > 0.62 then
            family, lob = "Lofted", true
        else
            family = "Laced"
        end
    end
    local now = os.clock()
    VestaRS.PreviewWant = { family = family, lob = lob, minAngle = minAngle, at = now }
    local cache = VestaRS.PreviewCache
    local c = cache and cache[family .. (minAngle and "|a" or "")]
    if c and c.goalX == goal.x and now - c.at < 0.6 and (c.from - from).Magnitude < 8 then
        return c.vel, c.spin
    end
    return nil
end

function VestaRS.Functions.StartShotTick()
    local F = VestaRS.Functions
    F.InstallPreviewSpoof()
    if VestaRS.ShotTickConn then return end
    local acc = 0
    local pause = 0.1
    VestaRS.ShotTickConn = RunService.Heartbeat:Connect(function(dt)
        acc += dt
        local P = getgenv().VestaPerf
        local minPause = 0.1
        if P and (P.Mode == "Ultra Smooth" or P.Mode == "Max FPS") then
            minPause = 0.35
            if P.NoPreview then return end
        elseif P and P.Mode == "Performance" then
            minPause = 0.22
        end
        if acc < math.max(pause, minPause) then return end
        acc = 0
        pause = minPause
        local SA = SilentAimState
        if not SA.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        local id = char:GetAttribute("DribbleId")
        local ball = F.GetBall()
        if not ball or type(id) ~= "number" or ball:GetAttribute("Possessor") ~= id then return end
        if not F.SilentAimModules() then return end
        local pos = SA.BallView.getPosition()
        if not pos or not F.ShotGate(pos) then return end
        local want = VestaRS.PreviewWant
        local family, lob, minAngle
        if want and os.clock() - want.at < 0.5 then
            family, lob, minAngle = want.family, want.lob, want.minAngle
        else
            family = F.CurrentFamily() or "Laced"
            if VestaRS.ShotIgnore[family] then family = "Laced" end
            lob = VestaRS.ShotLobs[family] == true
        end
        local t0 = os.clock()
        local ok, result = pcall(F.ShotBest, pos, family, lob, F.ShotBudget(0.004), minAngle, "preview")
        local cache = VestaRS.PreviewCache
        if not cache then
            cache = {}
            VestaRS.PreviewCache = cache
        end
        local pkey = family .. (minAngle and "|a" or "")
        if ok and result then
            cache[pkey] = {
                at = os.clock(),
                from = pos,
                goalX = result.goalX,
                vel = result.vel,
                spin = result.spin,
            }
        else
            cache[pkey] = nil
        end
        pause = math.clamp((os.clock() - t0) * 6, 0.1, 0.5)
    end)
    VestaRS.ConnectionController.Insert(VestaRS.ShotTickConn)
end

function VestaRS.Functions.InstallPickTrack()
    local SA = getgenv().VestaSilentAim
    if SA.PickHooked then return end
    local ok, Select = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Kick")).Select
    end)
    if not ok or type(Select) ~= "table" or type(Select.pick) ~= "function" then return end
    local installed = VestaRS.Functions.HookFunction(Select, "pick", function(callOrig)
        return function(self, forced)
            local H = getgenv().VestaRS
            local input = self
            if H and type(self) == "table" then
                H.KickIntent = self.intent
                H.KickIntentAt = os.clock()
                pcall(function()
                    local char = LocalPlayer.Character
                    local root = char and char:FindFirstChild("Root")
                    if not root then return end
                    local p = root.Position
                    local dir = H.Functions.KickAimDir(p.X, p.Z, self.intent)
                    if dir then
                        local copy = table.clone(self)
                        copy.aimDir = dir
                        copy.travel = dir
                        copy.facing = dir
                        copy.sideStepping = false
                        input = copy
                    end
                end)
            end
            local result, second = callOrig(input, forced)
            if type(result) == "table" and type(result.family) == "table" and type(result.family.name) == "string" and H then
                H.ShotFamily = result.family.name
                H.ShotFamilyAt = os.clock()
            end
            return result, second
        end
    end)
    if installed then
        SA.PickHooked = true
    end
end

function VestaRS.Functions.InstallSilentAim()
    local F = VestaRS.Functions
    local SA = getgenv().VestaSilentAim
    SA.Redirect = F.SilentAimRedirect
    local ok, DribbleClient = pcall(function()
        return require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Game"):WaitForChild("DribbleClient"))
    end)
    if not (ok and type(DribbleClient) == "table") then
        return false
    end
    if SA.HookedModule ~= DribbleClient then
        SA.Hooked = false
        SA.HookedModule = nil
        SA.PickHooked = nil
        SA.PlanAimHooked = nil
        SA.PreviewShowHooked = nil
        SA.PreviewShowHooking = nil
        SA.BallView = nil
        SA.Flight = nil
        SA.Families = nil
        SA.KeeperRules = nil
        SA.Radius = nil
        VestaRS.ShotEnvCache = nil
        VestaRS.GoalCache = nil
    end
    F.SilentAimModules()
    F.InstallPickTrack()
    pcall(F.InstallPlanAim)
    if not SA.Hooked then
        local installed = 0
        for _, name in ipairs({ "strike", "strikeFree" }) do
            if type(DribbleClient[name]) == "function" then
                local hooked = F.HookFunction(DribbleClient, name, function(callOrig)
                    return function(from, vel, spin, family, t)
                        if SA.Enabled and SA.Redirect and type(family) == "string" and typeof(from) == "Vector3" and typeof(vel) == "Vector3" then
                            local rok, newVel, newSpin = pcall(SA.Redirect, from, vel, spin, family)
                            if rok then
                                if newVel then
                                    SA.LastVel = newVel
                                    SA.LastAt = os.clock()
                                    vel = newVel
                                    spin = newSpin or spin
                                    local H = getgenv().VestaRS
                                    if H then H.ShotLast = nil end
                                end
                            else
                                SA.LastError = tostring(newVel)
                            end
                        end
                        return callOrig(from, vel, spin, family, t)
                    end
                end)
                if hooked then
                    installed += 1
                end
            end
        end
        SA.Hooked = installed > 0
        SA.HookedModule = SA.Hooked and DribbleClient or nil
    end
    pcall(F.InstallPlanSync)
    F.StartShotTick()
    return SA.Hooked == true
end

function VestaRS.Functions.KickGoalDir(x, z)
    local F = VestaRS.Functions
    local goal = F.SilentAimGoal()
    if not goal then return nil end
    if (x - goal.x) * goal.out >= 0 then return nil end
    local dx, dz = goal.x - x, goal.z - z
    local m = math.sqrt(dx * dx + dz * dz)
    if m < 1.5 then return nil end
    local range = SilentAimState.Range or 300
    if range < 300 and m > range then return nil end
    return Vector3.new(dx / m, 0, dz / m)
end

function VestaRS.Functions.InstallPlanAim()
    local SA = getgenv().VestaSilentAim
    if SA.PlanAimHooked then return end
    local ok, Plan = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Kick")).Plan
    end)
    if not ok or type(Plan) ~= "table" or type(Plan.find) ~= "function" then return end
    local installed = VestaRS.Functions.HookFunction(Plan, "find", function(callOrig)
        return function(self, ...)
            local H = getgenv().VestaRS
            if H and type(self) == "table" and typeof(self.pos) == "Vector3" and H.KickIntent and os.clock() - (H.KickIntentAt or 0) < 0.15 then
                local ball = self.pos
                if type(self.ballAt) == "function" and self.now then
                    local bok, bp = pcall(self.ballAt, self.now)
                    if bok and typeof(bp) == "Vector3" then ball = bp end
                end
                local dir = H.Functions.KickAimDir(ball.X, ball.Z, H.KickIntent)
                if dir then
                    self.aimDir = dir
                end
            end
            return callOrig(self, ...)
        end
    end)
    if installed then
        SA.PlanAimHooked = true
    end
end

function VestaRS.Functions.InstallPreviewSpoof()
    local SA = getgenv().VestaSilentAim
    if SA.PreviewShowHooked or SA.PreviewShowHooking then return end
    SA.PreviewShowHooking = true
    task.spawn(function()
        local ok, KP = pcall(function()
            local game_ = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Game")
            return require(game_:WaitForChild("KickPreview", 10))
        end)
        if not (ok and type(KP) == "table" and type(KP.show) == "function") then
            SA.PreviewShowHooking = false
            return
        end
        local orig = KP.show
        local function wrapper(strike, ...)
            local state = getgenv().VestaSilentAim
            if state.Enabled and state.Spoof ~= false and type(strike) == "table" and typeof(strike.from) == "Vector3" and typeof(strike.vel) == "Vector3" then
                local view = VestaRS.TrickView
                local locked = view ~= nil and view.Active == true
                local rok, nv, ns = pcall(VestaRS.Functions.PreviewAim, strike.from, strike.vel, strike.spin)
                if rok and nv then
                    local copy = table.clone(strike)
                    copy.vel = nv
                    copy.spin = ns or strike.spin
                    if locked then copy.turn = false end
                    state.PreviewLastVel = nv
                    return orig(copy, ...)
                end
                if locked then
                    local copy = table.clone(strike)
                    copy.turn = false
                    return orig(copy, ...)
                end
            end
            return orig(strike, ...)
        end
        KP.show = wrapper
        SA.PreviewShowHooked = true
        SA.PreviewShowHooking = false
        VestaRS.ConnectionController.Insert({ Disconnect = function()
            if KP.show == wrapper then
                KP.show = orig
            end
            SA.PreviewShowHooked = false
        end })
    end)
end

function VestaRS.Functions.ShotPredict(params, pos, vel, spin, gy, horizon, dt)
    local Flight = getgenv().VestaSilentAim.Flight
    local list = {}
    local v, s = vel, spin
    local rolling = false
    local t = 0
    local n = 0
    while t < horizon do
        local np, nv, ns
        if rolling then
            np, nv, ns = Flight.rollStep(pos, v, s, dt, params)
        else
            np, nv, ns = Flight.airStep(pos, v, s, dt, params)
            if np.Y < gy and nv.Y < 0 then
                np = Vector3.new(np.X, gy, np.Z)
                local bv, bs = Flight.bounce(nv, ns, params)
                if bv.Y < Flight.BOUNCE_MIN then
                    bv, bs = Flight.toGround(bv, bs)
                    rolling = true
                end
                nv, ns = bv, bs
            end
        end
        pos, v, s = np, nv, ns
        t += dt
        n += 1
        list[n] = { t = t, pos = pos }
    end
    return list
end

getgenv().VestaTracker = getgenv().VestaTracker or { Enabled = false, Rate = 0.25, Color = Color3.fromRGB(43, 255, 172) }

function VestaRS.Functions.TrackerModules()
    local T = getgenv().VestaTracker
    if T.BallSim and T.World then return true end
    pcall(function()
        local g = Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game")
        local bs = g:WaitForChild("BallSim")
        T.BallSim = require(bs)
        T.World = require(bs:WaitForChild("World"))
    end)
    return T.BallSim ~= nil and T.World ~= nil
end

function VestaRS.Functions.TrackerTrace(ev)
    local F = VestaRS.Functions
    local T = getgenv().VestaTracker
    local BallSim, World = T.BallSim, T.World
    local data = World.get()
    if T.FrameSrc ~= data.frames then
        local copy = {}
        for key, frame in pairs(data.frames) do
            copy[key] = frame.touched and setmetatable({ touched = false }, { __index = frame }) or frame
        end
        T.FrameSrc = data.frames
        T.FrameCopy = copy
    end
    local world = { groundY = data.groundY, frames = T.FrameCopy, bodies = {} }
    local params = World.params()
    local flight = World.FLIGHT
    local step = BallSim.STEP * 2
    local gy = data.groundY
    local goal = F.SilentAimGoal()
    local event = BallSim.fromEvent(flight, ev, gy)
    local pts = { { p = event.pos, t = event.t } }
    local last = event.pos
    local airborne = event.pos.Y - gy > 1.2
    local landing
    for _ = 1, 260 do
        if BallSim.resting(event, flight) then break end
        event = BallSim.step(flight, event, step, params, world, false, 0, nil)
        local p = event.pos
        if p.Y - gy > 1.2 then airborne = true end
        local crossed = goal ~= nil and (p.X - goal.x) * goal.out >= 0
        local touched = airborne and (p.Y - gy <= 0.06 or event.rolling)
        if (crossed or touched or (p - last).Magnitude >= 1.8) and (p - last).Magnitude > 0.05 then
            pts[#pts + 1] = { p = p, t = event.t }
            last = p
        end
        if touched then
            landing = Vector3.new(p.X, gy - params.radius + 0.1, p.Z)
            break
        end
        if crossed or #pts > 56 then break end
    end
    return pts, landing
end

function VestaRS.Functions.StopBallTracker()
    pcall(function() RunService:UnbindFromRenderStep("VestaBallTracker") end)
    local T = getgenv().VestaTracker
    if T.Base then
        pcall(function() T.Base:Destroy() end)
        T.Base = nil
    end
end

function VestaRS.Functions.StartBallTracker()
    local F = VestaRS.Functions
    F.StopBallTracker()
    local perf = getgenv().VestaPerf
    if perf and perf.LowFX then return false end
    if not F.SilentAimModules() or not F.TrackerModules() then return false end
    local T = getgenv().VestaTracker
    local SA = getgenv().VestaSilentAim
    local BV = SA.BallView
    local COUNT = 56
    local base = Instance.new("Part")
    base.Name = "VestaTracker"
    base.Anchored = true
    base.CanCollide = false
    base.CanQuery = false
    base.CanTouch = false
    base.CastShadow = false
    base.Transparency = 1
    base.Size = Vector3.new(0.1, 0.1, 0.1)
    base.CFrame = CFrame.identity
    base.Parent = workspace
    T.Base = base

    local function adorn(className)
        local a = Instance.new(className)
        a.Adornee = base
        a.AlwaysOnTop = true
        a.Color3 = T.Color
        a.Visible = false
        pcall(function() a.AdornCullingMode = Enum.AdornCullingMode.Never end)
        a.Parent = base
        return a
    end

    local segs = {}
    for i = 1, COUNT do
        local s = adorn("LineHandleAdornment")
        s.ZIndex = 2
        s.Thickness = 4
        s.Transparency = 0.05
        segs[i] = s
    end
    local marker = adorn("CylinderHandleAdornment")
    marker.ZIndex = 2
    marker.Height = 0.08
    marker.Radius = 1.1
    marker.InnerRadius = 0
    marker.Transparency = 0.15
    local ring = adorn("CylinderHandleAdornment")
    ring.ZIndex = 1
    ring.Height = 0.06
    ring.Radius = 2.2
    ring.InnerRadius = 1.6
    ring.Transparency = 0.35

    local flat = CFrame.Angles(math.pi / 2, 0, 0)
    local applied = T.Color
    local lastSolve = 0
    local path, hidden, baseMoved = nil, true, false
    local shownFrom = 1

    local function hideAll()
        path = nil
        if hidden then return end
        hidden = true
        for i = 1, COUNT do
            segs[i].Visible = false
        end
        marker.Visible = false
        ring.Visible = false
    end

    local function draw(p)
        local pts = p.pts
        local n = math.min(#pts - 1, COUNT)
        p.n = n
        for i = 1, n do
            local a, b = pts[i].p, pts[i + 1].p
            local s = segs[i]
            s.Length = (b - a).Magnitude
            s.CFrame = CFrame.lookAt(a, b)
            s.Visible = true
        end
        for i = n + 1, COUNT do
            segs[i].Visible = false
        end
        shownFrom = 1
        if p.landing then
            local cf = CFrame.new(p.landing) * flat
            marker.CFrame = cf
            ring.CFrame = cf
            marker.Visible = true
            ring.Visible = true
        else
            marker.Visible = false
            ring.Visible = false
        end
        hidden = false
    end

    local function trim(p, now)
        local pts = p.pts
        local first = 1
        while first < p.n and pts[first + 1].t <= now do
            first += 1
        end
        if first ~= shownFrom then
            local lo, hi = math.min(first, shownFrom), math.min(math.max(first, shownFrom), p.n)
            for i = lo, hi do
                segs[i].Visible = i >= first
            end
            shownFrom = first
        end
    end

    RunService:BindToRenderStep("VestaBallTracker", Enum.RenderPriority.Camera.Value + 40, function()
        if not T.Enabled then
            hideAll()
            return
        end
        if T.Color ~= applied then
            applied = T.Color
            for i = 1, COUNT do
                segs[i].Color3 = applied
            end
            marker.Color3 = applied
            ring.Color3 = applied
        end
        local ball = BV.getBall()
        local pos = BV.getPosition()
        if not (ball and pos) then
            hideAll()
            return
        end
        local now = os.clock()
        local state, _, ev, cp = BV.freeSim()
        if state and ev and cp and state.vel.Magnitude > 3 then
            local key = tostring(ev.seq) .. ":" .. tostring(ev.t)
            if not path or path.mode ~= "free" or path.key ~= key or now - path.at > 1 then
                local ok, pts, landing = pcall(F.TrackerTrace, cp)
                if ok and pts then
                    path = { mode = "free", key = key, at = now, pts = pts, landing = landing }
                    draw(path)
                end
            end
            if path and path.mode == "free" then
                if baseMoved then
                    base.CFrame = CFrame.identity
                    baseMoved = false
                end
                trim(path, state.t)
            else
                hideAll()
            end
            return
        end
        if path and path.mode ~= "solve" then
            hideAll()
        end
        if now - lastSolve >= math.max(T.Rate, 0.15) or not path then
            lastSolve = now
            local ok, result = pcall(F.ShotBest, pos, "Laced", false, F.ShotBudget(0.004), nil, "warm")
            if ok and result and result.vel
                and (not path or (path.vel - result.vel).Magnitude > 0.5 or (path.from - pos).Magnitude > 6) then
                local evt = {
                    seq = 0,
                    t = 0,
                    pos = pos,
                    vel = result.vel,
                    spin = result.spin,
                    kind = "kick",
                    by = 0,
                    pid = 0,
                    n = 0
                }
                local ok2, pts, landing = pcall(F.TrackerTrace, evt)
                if ok2 and pts then
                    path = { mode = "solve", pts = pts, landing = landing, from = pos, vel = result.vel }
                    draw(path)
                end
            end
        end
        if path and path.mode == "solve" then
            if (pos - path.from).Magnitude > 40 then
                hideAll()
            else
                base.CFrame = CFrame.new(pos - path.from)
                baseMoved = true
            end
        else
            hideAll()
        end
    end)
    VestaRS.ConnectionController.Insert({ Disconnect = function()
        VestaRS.Functions.StopBallTracker()
    end })
    return true
end

function VestaRS.Functions.KeeperDivesModule()
    local H = VestaRS
    if H.KeeperDivesRef then return H.KeeperDivesRef end
    local ok, mod = pcall(function()
        local shared = Services.ReplicatedStorage:WaitForChild("Shared", 5)
        local gameFolder = shared and shared:WaitForChild("Game", 5)
        local inst = gameFolder and gameFolder:WaitForChild("KeeperDives", 5)
        return inst and require(inst)
    end)
    if ok and type(mod) == "table" then
        H.KeeperDivesRef = mod
        return mod
    end
    return nil
end

function VestaRS.Functions.KeeperDiveTouch(kind)
    local H = VestaRS
    local cache = H.KeeperTouchCache
    if not cache then
        cache = {}
        H.KeeperTouchCache = cache
    end
    if cache[kind] then return cache[kind] end
    local mod = H.Functions.KeeperDivesModule()
    local touch
    if mod and type(mod.track) == "function" then
        local ok, track = pcall(mod.track, kind)
        if ok and type(track) == "table" and type(track.touch) == "number" then
            touch = track.touch
            cache[kind] = touch
        end
    end
    return touch or 0.35
end

function VestaRS.Functions.InstallTrickFilter()
    local TF = getgenv().VestaTrickFilter
    if TF.V2 then return true end
    local ok, Kick = pcall(function()
        return require(Services.ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Game"):WaitForChild("Kick"))
    end)
    if not ok or type(Kick) ~= "table" then return false end
    local installed = 0
    for _, modName in ipairs({ "Plan", "Header", "Bicycle", "Dive" }) do
        local module = Kick[modName]
        if type(module) == "table" and type(module.find) == "function" then
            local hooked = VestaRS.Functions.HookFunction(module, "find", function(callOrig)
                return function(self, ...)
                    local H = getgenv().VestaRS
                    if H and type(self) == "table" and type(self.family) == "table" then
                        local fname = self.family.name
                        local lock = H.TrickLock
                        if lock and os.clock() < lock.Until and fname ~= lock.Name then
                            return nil
                        end
                        local T = getgenv().VestaAutoTricks
                        local auto = H.Auto
                        if T
                            and T.Enabled
                            and T.Auto == false
                            and auto
                            and auto.Phase == "air"
                            and not (T.AirFamilies and T.AirFamilies[fname]) then
                            return nil
                        end
                    end
                    return callOrig(self, ...)
                end
            end)
            if hooked then
                installed += 1
            end
        end
    end
    TF.V2 = installed > 0
    return TF.V2 == true
end

function VestaRS.Functions.SetTrickSelection(value)
    local T = getgenv().VestaAutoTricks
    local catalog = VestaRS.TrickCatalog
    local picked = {}

    local function take(name)
        if catalog[name] then
            picked[name] = true
        end
    end

    if type(value) == "table" then
        for k, v in pairs(value) do
            if type(v) == "string" then
                take(v)
            elseif v == true and type(k) == "string" then
                take(k)
            end
        end
    elseif type(value) == "string" then
        take(value)
    end

    if next(picked) == nil then
        T.Auto = true
        T.AirFamilies = {}
        T.Skills = {}
        T.Lob = false
        return true
    end

    local air, skills = {}, {}
    local lob = false
    for name in pairs(picked) do
        local entry = catalog[name]
        if entry.air then air[entry.air] = true end
        if entry.lob then lob = true end
        if entry.skill then skills[#skills + 1] = entry.skill end
    end
    T.Auto = false
    T.AirFamilies = air
    T.Skills = skills
    T.Lob = lob

    local hooked = VestaRS.Functions.InstallTrickFilter()
    if next(air) ~= nil and not hooked then
        warn("[Vesta RS] trick filter could not be installed, air tricks are not forced")
    end
    return hooked
end

function VestaRS.Functions.TrickChoose(st, char, root, goal, best, bike, cands, groundY, sampleNow)
    local F = VestaRS.Functions
    local T = getgenv().VestaAutoTricks
    local families = getgenv().VestaSilentAim.Families
    if not families then return nil end
    local weights = {
        Bicycle = 70,
        SideVolley = 26,
        Volley = 22,
        DivingHeader = 12,
        JumpHeader = 6,
        RunningHeader = 4,
        Header = 2,
    }
    local minT = {
        DivingHeader = 0.5,
        JumpHeader = 0.55,
        RunningHeader = 0.45,
        Header = 0.3,
        Volley = 0.25,
        SideVolley = 0.3,
    }
    local clock = os.clock()
    local fail = st.Fail or {}
    local locked = st.Phase == "air" and st.LockFamily or nil
    local allowed = T.Auto == false and T.AirFamilies or nil
    local options = {}
    local bikeChecked, bikeValid = false, false
    local function viableBicycle()
        if not bikeChecked then
            bikeChecked = true
            bikeValid = bike ~= nil and st.Mods ~= nil and F.TrickBicycleOk(st, char, root, goal, sampleNow, groundY)
        end
        return bikeValid
    end
    for family, weight in pairs(weights) do
        local usable = (not allowed or allowed[family])
            and (not locked or family == locked)
            and (locked ~= nil or (fail[family] or 0) <= clock)
        if usable then
            local candidate
            if family == "Bicycle" then
                if bike and bike.h >= 8.2 and bike.h <= 11.3 and viableBicycle() then
                    candidate = bike
                end
            else
                local def = families[family]
                local h = def and def.ballHeight
                if h then
                    local preferred = (h[1] + h[2]) * 0.5
                    local floorT = locked and 0.12 or (minT[family] or 0.3)
                    local bestScore = math.huge
                    for _, c in ipairs(cands or {}) do
                        if c.t >= floorT and c.h >= h[1] + 0.08 and c.h <= h[2] - 0.08 then
                            local score = c.t * 0.75 + math.abs(c.h - preferred) * 0.08
                            if score < bestScore then
                                candidate, bestScore = c, score
                            end
                        end
                    end
                end
            end
            if candidate then
                if family == st.LastAir then weight *= 0.3 end
                options[#options + 1] = { family = family, cand = candidate, weight = weight }
            end
        end
    end
    if #options == 0 then return nil end
    local total = 0
    for _, item in ipairs(options) do total += item.weight end
    local roll = math.random() * total
    for _, item in ipairs(options) do
        roll -= item.weight
        if roll <= 0 then
            return item.cand, item.family == "Bicycle" and "away" or "goal", item.family
        end
    end
    local item = options[#options]
    return item.cand, item.family == "Bicycle" and "away" or "goal", item.family
end

function VestaRS.Functions.SkillForced(side)
    local skills = getgenv().VestaAutoTricks.Skills
    if not skills or #skills == 0 then return nil end
    local spec = skills[math.random(#skills)]
    local away = side > 0 and "Left" or "Right"
    return { kind = spec.kind, dir = spec.dir == "Away" and away or spec.dir, half = spec.half }
end

SilentAimState.GoalTolerance = SilentAimState.GoalTolerance or 50

getgenv().VestaHitbox = getgenv().VestaHitbox or { Enabled = false, Size = 1.2, Hooked = false }
getgenv().VestaHitbox.Enabled = false
getgenv().VestaHitbox.Hooked = false



VestaRS.HitboxParts = {
    LeftFoot = true, RightFoot = true, LeftShin = true, RightShin = true,
    LeftThigh = true, RightThigh = true, Pelvis = true, Chest = true,
}



-- Presets + performance (Vesta)
getgenv().VestaPerf = getgenv().VestaPerf or { Mode = "Balanced", Scale = nil, TickMul = 1.25, LowFX = false, NoPreview = false }
getgenv().VestaLegit = getgenv().VestaLegit or false

function VestaRS.Functions.ApplyGraphics(on)
    pcall(function()
        local ugs = UserSettings():GetService("UserGameSettings")
        if on then
            pcall(function() ugs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1 end)
        end
    end)
end

function VestaRS.Functions.ApplyPerf(mode)
    local P = getgenv().VestaPerf
    P.Mode = mode or "Balanced"
    if P.Mode == "Ultra Smooth" then
        P.Scale, P.TickMul, P.LowFX, P.NoPreview = 5.0, 3.5, true, true
        VestaRS.DeviceScaleValue = 5.0
        getgenv().VestaBudgetScale = 5.0
        VestaRS.Functions.ApplyGraphics(true)
    elseif P.Mode == "Max FPS" then
        P.Scale, P.TickMul, P.LowFX, P.NoPreview = 3.5, 2.8, true, true
        VestaRS.DeviceScaleValue = 3.5
        getgenv().VestaBudgetScale = 3.5
        VestaRS.Functions.ApplyGraphics(true)
    elseif P.Mode == "Performance" then
        P.Scale, P.TickMul, P.LowFX, P.NoPreview = 2.2, 2.0, true, false
        VestaRS.DeviceScaleValue = 2.2
    else
        P.Scale, P.TickMul, P.LowFX, P.NoPreview = nil, 1.25, false, false
        VestaRS.DeviceScaleValue = nil
    end
    pcall(function()
        if Window and Window.Notify then
            Window:Notify({ Title = "Performance", Content = tostring(P.Mode), Duration = 2 })
        end
    end)
end

function VestaRS.Functions.ApplyLegitPreset()
    getgenv().VestaLegit = true
    local SA = getgenv().VestaSilentAim
    SA.OnlyGoalShots, SA.Range, SA.AutoCurve, SA.AutoChip = true, 55, true, false
    pcall(VestaRS.Functions.InstallSilentAim)
    SA.User, SA.Enabled = true, true
    local AD = getgenv().VestaAutoDribble
    AD.Enabled, AD.God, AD.Range, AD.Aggro, AD.Chains = true, false, 11, false, false
    AD.Evade, AD.EvadeStrength, AD.DirLock, AD.Shield, AD.Lane, AD.FirstTouch = true, 0.75, true, true, true, true
    pcall(VestaRS.Functions.StartAutoDribble)
    local AS = getgenv().VestaAutoShoot
    if AS then AS.Enabled = false end
    pcall(VestaRS.Functions.StopAutoShoot)
    local CP = getgenv().VestaCallPass
    if CP then CP.Enabled, CP.Mode = true, "Call" end
    pcall(function()
        if Window and Window.Notify then
            Window:Notify({ Title = "Legit", Content = "Natural settings applied", Duration = 3 })
        end
    end)
end

function VestaRS.Functions.ApplyBestDribble()
    getgenv().VestaLegit = false
    local AD = getgenv().VestaAutoDribble
    AD.Enabled, AD.God, AD.Range, AD.Aggro, AD.Chains = true, true, 16, true, true
    AD.EvadeStrength, AD.FirstTouch, AD.Shield, AD.Lane, AD.DirLock = 1.35, true, true, true, true
    pcall(VestaRS.Functions.StartAutoDribble)
    local SA = getgenv().VestaSilentAim
    SA.User, SA.Enabled, SA.OnlyGoalShots, SA.Range = true, true, true, 80
    pcall(VestaRS.Functions.InstallSilentAim)
    pcall(function()
        if Window and Window.Notify then
            Window:Notify({ Title = "Best Dribble", Content = "God dribble on", Duration = 3 })
        end
    end)
end



-- ===================== ESP + Config =====================
getgenv().VestaESP = getgenv().VestaESP or {
    Enabled = false,
    Ball = true,
    Players = true,
    Names = true,
    BallColor = Color3.fromRGB(255, 230, 0),
    EnemyColor = Color3.fromRGB(255, 60, 60),
    TeamColor = Color3.fromRGB(60, 140, 255),
    MaxDist = 500,
}

getgenv().VestaConfig = getgenv().VestaConfig or {
    Folder = "VestaRS/RagdollSoccer/configs",
    AutoLoad = true,
    Last = "default",
}

local function colorToTable(c)
    if typeof(c) ~= "Color3" then return {1,1,1} end
    return { c.R, c.G, c.B }
end
local function tableToColor(t)
    if type(t) ~= "table" then return Color3.new(1,1,1) end
    return Color3.new(t[1] or 1, t[2] or 1, t[3] or 1)
end

function VestaRS.Functions.ConfigPath(name)
    local folder = getgenv().VestaConfig.Folder or "VestaRS/RagdollSoccer/configs"
    name = tostring(name or "default"):gsub("[^%w%-%_]", "")
    if name == "" then name = "default" end
    return folder .. "/" .. name .. ".json"
end

function VestaRS.Functions.ConfigSnapshot()
    local function grab(t)
        if type(t) ~= "table" then return nil end
        local out = {}
        for k, v in pairs(t) do
            local tk = type(v)
            if tk == "number" or tk == "string" or tk == "boolean" then
                out[k] = v
            elseif typeof(v) == "Color3" then
                out[k] = { __color = true, r = v.R, g = v.G, b = v.B }
            end
        end
        return out
    end
    return {
        SilentAim = grab(getgenv().VestaSilentAim),
        AutoDribble = grab(getgenv().VestaAutoDribble),
        CallPass = grab(getgenv().VestaCallPass),
        AutoShoot = grab(getgenv().VestaAutoShoot),
        Reach = grab(getgenv().VestaReach),
        Sprint = grab(getgenv().VestaSprint),
        AutoPickup = grab(getgenv().VestaAutoPickup),
        Guard = grab(getgenv().VestaGuard),
        ESP = grab(getgenv().VestaESP),
        Perf = grab(getgenv().VestaPerf),
        Legit = getgenv().VestaLegit == true,
        MaxPower = grab(getgenv().VestaMaxPower),
        Tracker = grab(getgenv().VestaTracker),
    }
end

function VestaRS.Functions.ConfigApply(data)
    if type(data) ~= "table" then return false end
    local function merge(dstName, src)
        if type(src) ~= "table" then return end
        local dst = getgenv()[dstName]
        if type(dst) ~= "table" then return end
        for k, v in pairs(src) do
            if type(v) == "table" and v.__color then
                dst[k] = Color3.new(v.r or 1, v.g or 1, v.b or 1)
            elseif type(v) ~= "table" then
                dst[k] = v
            end
        end
    end
    merge("VestaSilentAim", data.SilentAim)
    merge("VestaAutoDribble", data.AutoDribble)
    merge("VestaCallPass", data.CallPass)
    merge("VestaAutoShoot", data.AutoShoot)
    merge("VestaReach", data.Reach)
    merge("VestaSprint", data.Sprint)
    merge("VestaAutoPickup", data.AutoPickup)
    merge("VestaGuard", data.Guard)
    merge("VestaESP", data.ESP)
    merge("VestaPerf", data.Perf)
    merge("VestaMaxPower", data.MaxPower)
    merge("VestaTracker", data.Tracker)
    if data.Legit ~= nil then getgenv().VestaLegit = data.Legit == true end
    -- re-apply live systems
    local F = VestaRS.Functions
    pcall(function()
        if getgenv().VestaSilentAim.Enabled then F.InstallSilentAim() end
        if getgenv().VestaAutoDribble.Enabled then F.StartAutoDribble() else F.StopAutoDribble() end
        if getgenv().VestaESP.Enabled then F.StartESP() else F.StopESP() end
        if getgenv().VestaReach.Enabled then F.ApplyBallReach() end
        if getgenv().VestaAutoPickup.Enabled then F.StartAutoPickup() end
        if getgenv().VestaSprint and getgenv().VestaSprint.Auto then F.StartAutoSprint() end
        if data.Perf and data.Perf.Mode then F.ApplyPerf(data.Perf.Mode) end
    end)
    return true
end

function VestaRS.Functions.ConfigSave(name)
    name = name or getgenv().VestaConfig.Last or "default"
    local path = VestaRS.Functions.ConfigPath(name)
    local folder = getgenv().VestaConfig.Folder
    if isfolder and not isfolder(folder) then
        pcall(makefolder, "VestaRS")
        pcall(makefolder, "VestaRS/RagdollSoccer")
        pcall(makefolder, folder)
    end
    local ok, payload = pcall(function()
        return game:GetService("HttpService"):JSONEncode(VestaRS.Functions.ConfigSnapshot())
    end)
    if not ok then return false, payload end
    if writefile then
        local wok, err = pcall(writefile, path, payload)
        if not wok then return false, err end
    else
        getgenv().VestaConfigStore = getgenv().VestaConfigStore or {}
        getgenv().VestaConfigStore[name] = payload
    end
    getgenv().VestaConfig.Last = name
    -- remember last name
    if writefile then
        pcall(writefile, folder .. "/_autoload.txt", name)
    end
    return true
end

function VestaRS.Functions.ConfigLoad(name)
    name = name or getgenv().VestaConfig.Last or "default"
    local path = VestaRS.Functions.ConfigPath(name)
    local raw
    if isfile and isfile(path) and readfile then
        local ok, body = pcall(readfile, path)
        if ok then raw = body end
    elseif getgenv().VestaConfigStore and getgenv().VestaConfigStore[name] then
        raw = getgenv().VestaConfigStore[name]
    end
    if type(raw) ~= "string" or #raw < 2 then return false, "missing" end
    local ok, data = pcall(function()
        return game:GetService("HttpService"):JSONDecode(raw)
    end)
    if not ok or type(data) ~= "table" then return false, data end
    getgenv().VestaConfig.Last = name
    return VestaRS.Functions.ConfigApply(data)
end

function VestaRS.Functions.ConfigDelete(name)
    name = name or getgenv().VestaConfig.Last or "default"
    local path = VestaRS.Functions.ConfigPath(name)
    if isfile and isfile(path) and delfile then
        pcall(delfile, path)
    end
    if getgenv().VestaConfigStore then
        getgenv().VestaConfigStore[name] = nil
    end
    return true
end

function VestaRS.Functions.ConfigList()
    local list = {}
    local folder = getgenv().VestaConfig.Folder
    if listfiles and isfolder and isfolder(folder) then
        local ok, files = pcall(listfiles, folder)
        if ok and type(files) == "table" then
            for _, f in ipairs(files) do
                local n = tostring(f):match("([^/\\]+)%.json$")
                if n then list[#list + 1] = n end
            end
        end
    elseif getgenv().VestaConfigStore then
        for n in pairs(getgenv().VestaConfigStore) do
            list[#list + 1] = n
        end
    end
    if #list == 0 then list[1] = "default" end
    table.sort(list)
    return list
end

function VestaRS.Functions.StopESP()
    local st = VestaRS.ESPState
    VestaRS.ESPState = nil
    if st then
        if st.Conn then pcall(function() st.Conn:Disconnect() end) end
        for _, obj in pairs(st.Objects or {}) do
            pcall(function() obj:Destroy() end)
        end
    end
end

function VestaRS.Functions.StartESP()
    local F = VestaRS.Functions
    F.StopESP()
    local cfg = getgenv().VestaESP
    if not cfg.Enabled then return false end
    local st = { Objects = {}, Acc = 0 }
    VestaRS.ESPState = st

    local function ensureHighlight(model, key, color)
        local h = st.Objects[key]
        if h and h.Parent then
            h.FillColor = color
            h.OutlineColor = color
            h.Enabled = true
            return h
        end
        h = Instance.new("Highlight")
        h.Name = "VestaESP"
        h.Adornee = model
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.FillTransparency = 0.65
        h.OutlineTransparency = 0
        h.FillColor = color
        h.OutlineColor = color
        h.Parent = model
        st.Objects[key] = h
        return h
    end

    local function ensureName(model, key, text, color)
        local bb = st.Objects[key]
        if not (bb and bb.Parent) then
            bb = Instance.new("BillboardGui")
            bb.Name = "VestaESPName"
            bb.AlwaysOnTop = true
            bb.Size = UDim2.fromOffset(160, 20)
            bb.StudsOffset = Vector3.new(0, 3.2, 0)
            bb.MaxDistance = cfg.MaxDist or 500
            local tl = Instance.new("TextLabel")
            tl.Name = "T"
            tl.BackgroundTransparency = 1
            tl.Size = UDim2.fromScale(1, 1)
            tl.Font = Enum.Font.GothamBold
            tl.TextSize = 14
            tl.TextStrokeTransparency = 0.4
            tl.Parent = bb
            bb.Parent = model
            st.Objects[key] = bb
        end
        local root = model:FindFirstChild("Root") or model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
        if root then bb.Adornee = root end
        local tl = bb:FindFirstChild("T")
        if tl then
            tl.Text = text
            tl.TextColor3 = color
        end
        bb.Enabled = true
        return bb
    end

    local function clearUnused(active)
        for key, obj in pairs(st.Objects) do
            if not active[key] then
                pcall(function() obj:Destroy() end)
                st.Objects[key] = nil
            end
        end
    end

    st.Conn = RunService.RenderStepped:Connect(function(dt)
        st.Acc += dt
        if st.Acc < 0.12 then return end
        st.Acc = 0
        if not getgenv().VestaESP.Enabled then return end
        local c = getgenv().VestaESP
        local active = {}
        local myChar = LocalPlayer.Character
        local myTeam = myChar and myChar:GetAttribute("Team")

        -- Ball ESP (bright yellow outline)
        if c.Ball ~= false then
            local ball = F.GetBall()
            if ball then
                local key = "ball"
                active[key] = true
                local col = c.BallColor or Color3.fromRGB(255, 230, 0)
                local h = ensureHighlight(ball, key, col)
                h.FillTransparency = 0.35
                h.OutlineTransparency = 0
            end
        end

        -- Players ESP
        if c.Players ~= false then
            for _, model in ipairs(Services.CollectionService:GetTagged("MannequinCharacter")) do
                if model ~= myChar and model:IsA("Model") then
                    local team = model:GetAttribute("Team")
                    local isEnemy = type(team) == "string" and type(myTeam) == "string" and team ~= myTeam
                    local col
                    if isEnemy then
                        col = c.EnemyColor or Color3.fromRGB(255, 60, 60)
                    else
                        col = c.TeamColor or Color3.fromRGB(60, 140, 255)
                    end
                    -- fallback by attribute color if team unknown
                    if type(team) ~= "string" then
                        col = c.EnemyColor or Color3.fromRGB(255, 60, 60)
                    end
                    local key = "p_" .. model:GetDebugId()
                    active[key] = true
                    ensureHighlight(model, key, col)
                    if c.Names ~= false then
                        local nkey = "n_" .. model:GetDebugId()
                        active[nkey] = true
                        local name = model:GetAttribute("Username") or model:GetAttribute("DisplayName") or model.Name
                        -- try player name from UserId
                        local uid = model:GetAttribute("UserId") or model:GetAttribute("PlayerId")
                        if type(uid) == "number" then
                            local plr = Players:GetPlayerByUserId(uid)
                            if plr then name = plr.DisplayName or plr.Name end
                        end
                        ensureName(model, nkey, tostring(name), col)
                    end
                end
            end
        end
        clearUnused(active)
    end)
    VestaRS.ConnectionController.Insert(st.Conn)
    VestaRS.ConnectionController.Insert({ Disconnect = function() F.StopESP() end })
    return true
end


-- ===================== Streamer Mode =====================
getgenv().VestaStreamer = getgenv().VestaStreamer or {
    Enabled = false,
    Hidden = false,
    ShakeSens = 1.35,
}

function VestaRS.Functions.HideLibraryFloat()
    pcall(function()
        local win = VestaRS.UIController and VestaRS.UIController.Window
        if not win then return end
        if win.FloatButton then
            win.FloatButton.Visible = false
        end
        -- common lib patterns
        for _, d in ipairs(game:GetService("CoreGui"):GetDescendants()) do
            if d:IsA("TextButton") or d:IsA("ImageButton") then
                local n = string.lower(d.Name)
                if n:find("float") or n:find("minimize") or n:find("toggle") then
                    if d.Text == "" or #tostring(d.Text) < 3 then
                        -- leave alone
                    end
                end
            end
        end
    end)
end

function VestaRS.Functions.DestroyStreamerPill()
    local p = VestaRS.StreamerPill
    VestaRS.StreamerPill = nil
    if p then pcall(function() p:Destroy() end) end
end

function VestaRS.Functions.ShowStreamerPill()
    local F = VestaRS.Functions
    F.DestroyStreamerPill()
    local guiParent
    pcall(function()
        if gethui then guiParent = gethui() end
    end)
    if not guiParent then
        pcall(function() guiParent = game:GetService("CoreGui") end)
    end
    if not guiParent then
        guiParent = LocalPlayer:WaitForChild("PlayerGui")
    end
    local sg = Instance.new("ScreenGui")
    sg.Name = "VestaStreamerPill"
    sg.ResetOnSpawn = false
    sg.DisplayOrder = 1000
    sg.IgnoreGuiInset = true
    sg.Parent = guiParent

    local pill = Instance.new("TextButton")
    pill.Name = "Pill"
    pill.AnchorPoint = Vector2.new(0.5, 1)
    pill.Position = UDim2.new(0.5, 0, 1, -28)
    pill.Size = UDim2.fromOffset(118, 34)
    pill.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
    pill.BackgroundTransparency = 0.15
    pill.Text = "vesta"
    pill.Font = Enum.Font.GothamMedium
    pill.TextSize = 15
    pill.TextColor3 = Color3.fromRGB(235, 235, 235)
    pill.AutoButtonColor = true
    pill.Parent = sg
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
    local stroke = Instance.new("UIStroke", pill)
    stroke.Color = Color3.fromRGB(200, 200, 200)
    stroke.Thickness = 1
    stroke.Transparency = 0.55

    -- invisible in streamer mode until shake reveals
    local S = getgenv().VestaStreamer
    if S.Enabled and S.Hidden then
        pill.Visible = false
        sg.Enabled = true
    else
        pill.Visible = true
    end

    pill.MouseButton1Click:Connect(function()
        F.StreamerReveal()
    end)

    VestaRS.StreamerPill = sg
    VestaRS.StreamerPillBtn = pill
    return pill
end

function VestaRS.Functions.StreamerSetPillVisible(on)
    local pill = VestaRS.StreamerPillBtn
    local sg = VestaRS.StreamerPill
    if pill then pill.Visible = on and true or false end
    if sg then sg.Enabled = true end
end

function VestaRS.Functions.StreamerHideUI()
    local S = getgenv().VestaStreamer
    S.Hidden = true
    pcall(function()
        local win = VestaRS.UIController and VestaRS.UIController.Window
        if win then
            if type(win.SetVisible) == "function" then
                win:SetVisible(false)
            elseif win.Visible ~= nil then
                win.Visible = false
            elseif win.Frame then
                win.Frame.Visible = false
            end
            if win.FloatButton then win.FloatButton.Visible = false end
        end
    end)
    -- Hide any Blossom/Vesta main frames from lib
    pcall(function()
        local parents = {}
        pcall(function() table.insert(parents, game:GetService("CoreGui")) end)
        pcall(function() if gethui then table.insert(parents, gethui()) end end)
        pcall(function() table.insert(parents, LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
        for _, parent in ipairs(parents) do
            if parent then
                for _, ch in ipairs(parent:GetChildren()) do
                    if ch:IsA("ScreenGui") and ch.Name ~= "VestaStreamerPill" then
                        local n = string.lower(ch.Name)
                        if n:find("blossom") or n:find("vesta") or n:find("window") then
                            if ch.Name ~= "VestaStreamerPill" then
                                ch.Enabled = false
                            end
                        end
                    end
                end
            end
        end
    end)
    VestaRS.Functions.HideLibraryFloat()
    VestaRS.Functions.ShowStreamerPill()
    VestaRS.Functions.StreamerSetPillVisible(false) -- invisible while streaming
end

function VestaRS.Functions.StreamerReveal()
    local S = getgenv().VestaStreamer
    S.Hidden = false
    pcall(function()
        local parents = {}
        pcall(function() table.insert(parents, game:GetService("CoreGui")) end)
        pcall(function() if gethui then table.insert(parents, gethui()) end end)
        pcall(function() table.insert(parents, LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
        for _, parent in ipairs(parents) do
            if parent then
                for _, ch in ipairs(parent:GetChildren()) do
                    if ch:IsA("ScreenGui") and ch.Name ~= "VestaStreamerPill" then
                        local n = string.lower(ch.Name)
                        if n:find("blossom") or n:find("vesta") or n:find("window") then
                            ch.Enabled = true
                        end
                    end
                end
            end
        end
    end)
    pcall(function()
        local win = VestaRS.UIController and VestaRS.UIController.Window
        if win then
            if type(win.SetVisible) == "function" then
                win:SetVisible(true)
            elseif win.Visible ~= nil then
                win.Visible = true
            elseif win.Frame then
                win.Frame.Visible = true
            end
        end
    end)
    VestaRS.Functions.ShowStreamerPill()
    VestaRS.Functions.StreamerSetPillVisible(true)
    -- brief visible pill then optional re-hide only if streamer still wants manual hide via toggle
end

function VestaRS.Functions.SetStreamerMode(on)
    local S = getgenv().VestaStreamer
    local F = VestaRS.Functions
    S.Enabled = on == true
    if on then
        -- disable ESP for stream safety
        local E = getgenv().VestaESP
        if E then
            E.Enabled = false
            pcall(F.StopESP)
        end
        local T = getgenv().VestaTracker
        if T then
            T.Enabled = false
            pcall(F.StopBallTracker)
        end
        F.StreamerHideUI()
        F.StartShakeListen()
        pcall(function()
            local win = VestaRS.UIController and VestaRS.UIController.Window
            if win and win.Notify then
                win:Notify({ Title = "Streamer Mode", Content = "ESP off · UI hidden · shake device to show", Duration = 4 })
            end
        end)
    else
        F.StopShakeListen()
        F.StreamerReveal()
        F.DestroyStreamerPill()
    end
end

function VestaRS.Functions.StopShakeListen()
    local st = VestaRS.ShakeState
    VestaRS.ShakeState = nil
    if st then
        if st.Conn then pcall(function() st.Conn:Disconnect() end) end
        if st.Input then pcall(function() st.Input:Disconnect() end) end
    end
end

function VestaRS.Functions.StartShakeListen()
    local F = VestaRS.Functions
    F.StopShakeListen()
    local UIS = Services.UserInputService
    local st = { Last = 0, Smooth = Vector3.zero }
    VestaRS.ShakeState = st

    -- Mobile accelerometer shake
    pcall(function()
        if UIS.AccelerometerEnabled then
            st.Conn = RunService.Heartbeat:Connect(function()
                local S = getgenv().VestaStreamer
                if not (S and S.Enabled and S.Hidden) then return end
                local ok, acc = pcall(function() return UIS:GetDeviceAcceleration() end)
                if not ok or typeof(acc) ~= "Vector3" then return end
                local delta = (acc - st.Smooth).Magnitude
                st.Smooth = st.Smooth:Lerp(acc, 0.2)
                local sens = S.ShakeSens or 1.35
                if delta > sens then
                    local now = os.clock()
                    if now - st.Last > 1.2 then
                        st.Last = now
                        F.StreamerReveal()
                        -- auto-hide again after a few seconds so stream stays clean
                        task.delay(8, function()
                            if getgenv().VestaStreamer and getgenv().VestaStreamer.Enabled then
                                F.StreamerHideUI()
                            end
                        end)
                    end
                end
            end)
        end
    end)

    -- Fallback: triple-tap screen corner / keyboard RightShift
    st.Input = UIS.InputBegan:Connect(function(input, gp)
        if gp then return end
        local S = getgenv().VestaStreamer
        if not (S and S.Enabled) then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            if S.Hidden then F.StreamerReveal() else F.StreamerHideUI() end
            return
        end
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            -- triple tap top-right to reveal
            local pos = input.Position
            local cam = workspace.CurrentCamera
            if not cam then return end
            local vp = cam.ViewportSize
            if pos.X > vp.X * 0.75 and pos.Y < vp.Y * 0.2 then
                local now = os.clock()
                st.Taps = (st.Taps or 0)
                if now - (st.TapAt or 0) > 0.9 then st.Taps = 0 end
                st.TapAt = now
                st.Taps += 1
                if st.Taps >= 3 then
                    st.Taps = 0
                    if S.Hidden then F.StreamerReveal() else F.StreamerHideUI() end
                end
            end
        end
    end)
end

local function fetchSource(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and #body > 0 then return body end
    local req = (syn and syn.request) or request or http_request or (http and http.request)
    if req then
        local ok2, res = pcall(req, { Url = url, Method = "GET" })
        if ok2 and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
            return res.Body
        end
    end
    return nil
end

local libSource = fetchSource("https://raw.githubusercontent.com/wadhiaubsjdh8yhwda/a/refs/heads/main/lib")
local libLoader = libSource and loadstring(libSource)
local lib = libLoader and libLoader()
if not lib then
    warn("[Vesta Hub] could not load the UI library")
    return
end

local CurrentGameName = game.Name
pcall(function()
    local GameInfo = Services.MarketplaceService:GetProductInfo(game.PlaceId)
    if GameInfo and type(GameInfo.Name) == "string" and GameInfo.Name ~= "" then
        CurrentGameName = GameInfo.Name
    end
end)
local gameName = "RagdollSoccer"
local Window = lib.new({
    Title = "Vesta RS",
    Script = CURRENT_VERSION,
    Build = CurrentGameName,
    Theme = "Monochrome",
    NotifyPosition = "Bottom Right",
    ConfigFolder = "VestaRS/" .. gameName .. "/configs",
})

VestaRS.UIController.Window = Window

Window:Category("Main")

local CombatTab = Window:Tab({
    Name = "Combat",
    Icon = "lucide:crosshair",
})

local BallTab = Window:Tab({
    Name = "Ball",
    Icon = "lucide:target",
})

local PlayerTab = Window:Tab({
    Name = "Player",
    Icon = "lucide:user-round",
})

local KeeperTab = Window:Tab({
    Name = "Keeper",
    Icon = "lucide:shield-half",
})

local DefenceTab = Window:Tab({
    Name = "Defence",
    Icon = "lucide:shield",
})

VestaRS.UIController.Tabs.Combat = CombatTab
VestaRS.UIController.Tabs.Player = PlayerTab
VestaRS.UIController.Tabs.Ball = BallTab
VestaRS.UIController.Tabs.Keeper = KeeperTab
VestaRS.UIController.Tabs.Defence = DefenceTab

local DefenceSection = DefenceTab:Section({
    Name = "Defence",
    Icon = "lucide:shield",
    Side = 1,
})

DefenceSection:Button({
    Name = "Defend (No Slide)",
    Description = "Standing poke + reach + guard to win the ball without sliding.",
    Callback = function()
        VestaRS.Functions.ApplyDefendPreset()
    end,
})

DefenceSection:Toggle({
    Name = "Auto Poke",
    Description = "Standing steals when close to the ball carrier.",
    Default = false,
    Callback = function(state)
        local AP = getgenv().VestaAutoPoke
        AP.Enabled = state
        if state then
            AP.Face = true
            AP.Chase = true
            AP.Aggressive = true
            AP.Range = math.max(AP.Range or 8.5, 9)
            VestaRS.Functions.StartAutoPoke()
        else
            VestaRS.Functions.StopAutoPoke()
        end
    end,
})

DefenceSection:Toggle({
    Name = "Auto Guard",
    Description = "Hold defensive position in front of the attacker.",
    Default = false,
    Callback = function(state)
        local G = getgenv().VestaGuard
        G.Enabled = state
        if state then
            VestaRS.Functions.StartGuard()
        else
            VestaRS.Functions.StopGuard()
        end
    end,
})

DefenceSection:Toggle({
    Name = "Ball Reach",
    Description = "Slightly longer standing reach on the ball.",
    Default = false,
    Callback = function(state)
        getgenv().VestaReach.Enabled = state
        if state then
            getgenv().VestaReach.Add = math.max(getgenv().VestaReach.Add or 3, 3.5)
        end
        VestaRS.Functions.ApplyBallReach()
    end,
})

local SilentAimSection = CombatTab:Section({
    Name = "Silent Aim",
    Icon = "lucide:crosshair",
    Side = 1,
})

SilentAimSection:Dropdown({
    Name = "Silent Aim Target",
    Description = "Where in the goal shots are aimed.",
    Options = {
        "Auto", "Balanced", "Random Goal", "Only Top Corners",
        "Top Right Corner", "Bottom Right Corner", "Top Left Corner", "Bottom Left Corner",
        "Top Center", "Bottom Center", "Upper Right", "Upper Left", "Lower Right", "Lower Left",
        "Right Post", "Left Post", "Middle",
    },
    Default = { "Auto" },
    Multi = true,
    Callback = function(value)
        VestaRS.Functions.SetSilentTargets(value)
    end,
})

SilentAimSection:Slider({
    Name = "Silent Aim Range",
    Description = "Max distance from goal to redirect shots.",
    Min = 20,
    Max = 300,
    Suffix = "st",
    Default = 300,
    Callback = function(value)
        getgenv().VestaSilentAim.Range = value
    end,
})

SilentAimSection:Toggle({
    Name = "Silent Aim",
    Description = "Redirects your shots toward the goal.",
    Keybind = Enum.KeyCode.H,
    Default = false,
    Callback = function(state)
        local SA = getgenv().VestaSilentAim
        local forced = VestaRS.Force ~= nil and VestaRS.Force.Active == true
        if state then
            local ok = VestaRS.Functions.InstallSilentAim()
            if not ok then
                SA.User = false
                SA.Enabled = forced
                return
            end
            SA.User = true
            SA.Enabled = true
        else
            SA.User = false
            SA.Enabled = forced
        end
    end,
})

SilentAimSection:Toggle({
    Name = "Only Goal Shots",
    Description = "Only redirects shots aimed near the goal.",
    Default = SilentAimState.OnlyGoalShots,
    Callback = function(state)
        local SA = getgenv().VestaSilentAim
        SA.OnlyGoalShots = state == true
        SA.Pending = nil
        SA.StrikeCache = nil
    end,
})

SilentAimSection:Slider({
    Name = "Goal Shot Tolerance",
    Description = "How loosely a shot counts as goal-bound.",
    Min = 0,
    Max = 100,
    Suffix = "%",
    Default = 50,
    Callback = function(value)
        getgenv().VestaSilentAim.GoalTolerance = value
        getgenv().VestaSilentAim.Pending = nil
        getgenv().VestaSilentAim.StrikeCache = nil
    end,
})

SilentAimSection:Toggle({
    Name = "Auto Curve",
    Description = "Adds curve to shots to beat the keeper.",
    Default = false,
    Callback = function(state)
        getgenv().VestaSilentAim.AutoCurve = state
    end,
})

SilentAimSection:Slider({
    Name = "Curve Strength",
    Description = "How much curve is applied.",
    Min = 50,
    Max = 100,
    Suffix = "%",
    Default = 100,
    Callback = function(value)
        getgenv().VestaSilentAim.CurveAmount = value / 100
    end,
})

local PowerSection = CombatTab:Section({
    Name = "Power",
    Icon = "lucide:gauge",
    Side = 2,
})

PowerSection:Toggle({
    Name = "Auto Max",
    Description = "Every kick uses full power.",
    Keybind = Enum.KeyCode.B,
    Default = false,
    Callback = function(state)
        local MP = getgenv().VestaMaxPower
        local forced = VestaRS.Force ~= nil and VestaRS.Force.Active == true
        if state then
            if not VestaRS.Functions.InstallMaxPower() then
                MP.User = false
                MP.Enabled = forced
                return
            end
            MP.User = true
            MP.Enabled = true
        else
            MP.User = false
            MP.Enabled = forced
        end
    end,
})

local ShootingSection = CombatTab:Section({
    Name = "Shooting",
    Icon = "lucide:goal",
    Side = 2,
})

ShootingSection:Toggle({
    Name = "Auto Shoot",
    Description = "Shoots automatically when in range.",
    Keybind = Enum.KeyCode.K,
    Default = false,
    Callback = function(state)
        local AS = getgenv().VestaAutoShoot
        if state then
            if not VestaRS.Functions.InstallSilentAim() then
                AS.Enabled = false
                return
            end
            pcall(VestaRS.Functions.InstallMaxPower)
            AS.Enabled = true
            VestaRS.Functions.StartAutoShoot()
        else
            AS.Enabled = false
            VestaRS.Functions.StopAutoShoot()
        end
    end,
})

ShootingSection:Slider({
    Name = "Shoot Distance",
    Description = "Max distance from goal to auto shoot.",
    Min = 10,
    Max = 150,
    Default = 60,
    Suffix = "st",
    Callback = function(value)
        getgenv().VestaAutoShoot.Range = value
    end,
})

local DefenseSection = CombatTab:Section({
    Name = "Defense",
    Icon = "lucide:shield-check",
    Side = 2,
})

DefenseSection:Toggle({
    Name = "Auto Guard",
    Description = "Auto positions you between ball and goal.",
    Keybind = Enum.KeyCode.M,
    Default = false,
    Callback = function(state)
        local GD = getgenv().VestaGuard
        GD.Enabled = state
        if state then
            VestaRS.Functions.StartGuard()
        else
            VestaRS.Functions.StopGuard()
        end
    end,
})

DefenseSection:Slider({
    Name = "Guard Distance",
    Description = "How far you stand from the ball.",
    Min = 2,
    Max = 20,
    Suffix = "st",
    Default = 8,
    Callback = function(value)
        getgenv().VestaGuard.Distance = value
    end,
})

DefenseSection:Slider({
    Name = "Guard Prediction",
    Description = "How far ahead the ball is predicted.",
    Min = 0.1,
    Max = 1,
    Default = 0.35,
    Suffix = "s",
    Decimals = 2,
    Callback = function(value)
        getgenv().VestaGuard.Predict = value
    end,
})

DefenseSection:Slider({
    Name = "Guard Engage Range",
    Description = "Distance at which you chase the ball.",
    Min = 8,
    Max = 45,
    Suffix = "st",
    Default = 22,
    Callback = function(value)
        getgenv().VestaGuard.Engage = value
    end,
})

DefenseSection:Toggle({
    Name = "Ignore Teammates",
    Description = "Doesn't chase teammates with the ball.",
    Default = true,
    Callback = function(state)
        getgenv().VestaGuard.IgnoreTeammates = state
    end,
})

local SkillsSection = CombatTab:Section({
    Name = "Tricks",
    Icon = "lucide:wand-sparkles",
    Side = 1,
})

SkillsSection:Dropdown({
    Name = "Trick Select",
    Description = "Which tricks Auto Tricks will use.",
    Options = VestaRS.TrickOptions,
    Default = { "Auto" },
    Multi = true,
    Callback = function(value)
        VestaRS.Functions.SetTrickSelection(value)
    end,
})

SkillsSection:Toggle({
    Name = "Auto Tricks",
    Description = "Performs tricks automatically.",
    Default = false,
    Callback = function(state)
        local AT = getgenv().VestaAutoTricks
        if state then
            if not VestaRS.Functions.InstallSilentAim() then
                AT.Enabled = false
                return
            end
            pcall(VestaRS.Functions.InstallMaxPower)
            if not VestaRS.Functions.StartAutoTricks() then
                AT.Enabled = false
                return
            end
            AT.Enabled = true
        else
            AT.Enabled = false
            VestaRS.Functions.StopAutoTricks()
        end
    end,
})

SkillsSection:Slider({
    Name = "Tricks Range",
    Description = "Max distance from goal for tricks.",
    Min = 20,
    Max = 120,
    Default = 70,
    Suffix = "st",
    Callback = function(value)
        getgenv().VestaAutoTricks.Range = value
    end,
})

SkillsSection:Slider({
    Name = "Defender Distance",
    Description = "Defender distance that triggers a skill.",
    Min = 6,
    Max = 30,
    Default = 14,
    Suffix = "st",
    Callback = function(value)
        getgenv().VestaAutoTricks.Defender = value
    end,
})

local DribbleSection = CombatTab:Section({
    Name = "Dribble",
    Icon = "lucide:footprints",
    Side = 1,
})

DribbleSection:Toggle({
    Name = "Auto Dribble",
    Description = "Uses skill moves against nearby defenders.",
    Default = false,
    Callback = function(state)
        local AD = getgenv().VestaAutoDribble
        if state then
            if not VestaRS.Functions.SkillModule() then
                AD.Enabled = false
                return
            end
            AD.Enabled = true
            VestaRS.Functions.StartAutoDribble()
        else
            AD.Enabled = false
            VestaRS.Functions.StopAutoDribble()
        end
    end,
})

DribbleSection:Slider({
    Name = "Dribble Range",
    Description = "Defender distance that triggers dribbling.",
    Min = 6,
    Max = 20,
    Suffix = "st",
    Default = 12,
    Callback = function(value)
        getgenv().VestaAutoDribble.Range = value
    end,
})

DribbleSection:Toggle({
    Name = "Dribble Evade",
    Description = "Steers you away from defenders.",
    Default = true,
    Callback = function(state)
        getgenv().VestaAutoDribble.Evade = state
    end,
})

DribbleSection:Slider({
    Name = "Evade Strength",
    Description = "How hard you steer away.",
    Min = 30,
    Max = 100,
    Suffix = "%",
    Default = 80,
    Callback = function(value)
        getgenv().VestaAutoDribble.EvadeStrength = value / 100
    end,
})

local CallPassSection = CombatTab:Section({
    Name = "Call Pass",
    Icon = "lucide:locate-fixed",
    Side = 2,
})

CallPassSection:Toggle({
    Name = "Call Pass",
    Description = "Kicks go to the teammate calling for the ball.",
    Default = false,
    Callback = function(state)
        local CP = getgenv().VestaCallPass
        if state and not VestaRS.Functions.InstallSilentAim() then
            CP.Enabled = false
            return
        end
        CP.Enabled = state
        VestaRS.CallPassCache = nil
    end,
})

CallPassSection:Toggle({
    Name = "Offside Check",
    Description = "Skips teammates who would be offside.",
    Default = true,
    Callback = function(state)
        getgenv().VestaCallPass.Offside = state
        VestaRS.CallPassCache = nil
    end,
})

CallPassSection:Slider({
    Name = "Goal Priority Range",
    Description = "Inside this range you shoot normally.",
    Min = 0,
    Max = 100,
    Suffix = "st",
    Default = 25,
    Callback = function(value)
        getgenv().VestaCallPass.GoalRange = value
    end,
})

local KeeperSection = KeeperTab:Section({
    Name = "Goalkeeper",
    Icon = "lucide:shield-half",
    Side = 1,
})

KeeperSection:Toggle({
    Name = "Auto Goalkeeper",
    Description = "Controls your keeper automatically.",
    Default = false,
    Callback = function(state)
        local GK = getgenv().VestaKeeper
        GK.Enabled = state
        if state then
            if not VestaRS.Functions.StartKeeper() then
                GK.Enabled = false
            end
        else
            VestaRS.Functions.StopKeeper()
        end
    end,
})

KeeperSection:Dropdown({
    Name = "Dive Style",
    Description = "Direction keeper dives lean toward.",
    Options = { "Auto", "Lateral", "Back", "Outside" },
    Default = "Auto",
    Multi = false,
    Callback = function(value)
        local v = type(value) == "table" and (value[1] or next(value)) or value
        if type(v) == "string" then
            getgenv().VestaKeeper.DiveStyle = v
        end
    end,
})

KeeperSection:Toggle({
    Name = "Keeper Dive / Slide",
    Description = "Allows dives, jumps and slides.",
    Default = true,
    Callback = function(state)
        getgenv().VestaKeeper.Dive = state
    end,
})

KeeperSection:Toggle({
    Name = "Keeper Rush Out",
    Description = "Charges out at attackers near goal.",
    Default = true,
    Callback = function(state)
        getgenv().VestaKeeper.Rush = state
    end,
})

KeeperSection:Toggle({
    Name = "Keeper Gather Loose Balls",
    Description = "Collects loose balls in the box.",
    Default = true,
    Callback = function(state)
        getgenv().VestaKeeper.Gather = state
    end,
})

KeeperSection:Toggle({
    Name = "Keeper Poke",
    Description = "Pokes the ball off nearby carriers.",
    Default = true,
    Callback = function(state)
        getgenv().VestaKeeper.Poke = state
    end,
})

KeeperSection:Slider({
    Name = "Keeper Depth",
    Description = "How far off the goal line you stand.",
    Min = 2,
    Max = 12,
    Suffix = "st",
    Default = 4.5,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeper.Depth = value
    end,
})

KeeperSection:Slider({
    Name = "Keeper Dive Range",
    Description = "Max sideways distance for a dive.",
    Min = 6,
    Max = 22,
    Suffix = "st",
    Default = 22,
    Callback = function(value)
        getgenv().VestaKeeper.DiveRange = value
    end,
})

KeeperSection:Slider({
    Name = "Dive Commit Range",
    Description = "Max ball distance to start diving.",
    Min = 15,
    Max = 90,
    Suffix = "st",
    Default = 45,
    Callback = function(value)
        getgenv().VestaKeeper.CommitRange = value
    end,
})

KeeperSection:Slider({
    Name = "Keeper Rush Range",
    Description = "Max distance to rush out.",
    Min = 15,
    Max = 60,
    Suffix = "st",
    Default = 34,
    Callback = function(value)
        getgenv().VestaKeeper.RushRange = value
    end,
})

KeeperSection:Slider({
    Name = "Dive Timing Offset",
    Description = "Shifts when the dive fires.",
    Min = 0,
    Max = 25,
    Suffix = "cs",
    Default = 3,
    Callback = function(value)
        getgenv().VestaKeeper.Lead = value / 100
    end,
})

KeeperSection:Slider({
    Name = "Dive Arm Reach",
    Description = "Assumed arm reach during dives.",
    Min = 2,
    Max = 12,
    Suffix = "st",
    Default = 3.4,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeper.ArmReach = value
    end,
})

KeeperSection:Slider({
    Name = "Keeper Stand Reach",
    Description = "Reach before a dive is needed.",
    Min = 0.5,
    Max = 8,
    Suffix = "st",
    Default = 2,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeper.StandReach = value
    end,
})

KeeperSection:Slider({
    Name = "Predive Aggression",
    Description = "Dives earlier on fast shots.",
    Min = 0,
    Max = 30,
    Suffix = "cs",
    Default = 10,
    Callback = function(value)
        getgenv().VestaKeeper.Predive = value / 100
    end,
})

KeeperSection:Slider({
    Name = "Long Shot Aggression",
    Description = "Extra reach on long-range shots.",
    Min = 0,
    Max = 100,
    Suffix = "%",
    Default = 50,
    Callback = function(value)
        getgenv().VestaKeeper.LongAggr = value / 100
    end,
})

KeeperSection:Slider({
    Name = "Dive Start Boost",
    Description = "Extra push at the start of a dive.",
    Min = 0,
    Max = 30,
    Suffix = "st",
    Default = 10,
    Callback = function(value)
        getgenv().VestaKeeper.DiveBoost = value
    end,
})

KeeperSection:Slider({
    Name = "Dive Vertical Reach",
    Description = "Height tolerance for dive saves.",
    Min = 1,
    Max = 8,
    Suffix = "st",
    Default = 2.8,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeper.VReach = value
    end,
})

KeeperSection:Slider({
    Name = "Catch Height",
    Description = "Max ball height the keeper goes for.",
    Min = 4,
    Max = 10,
    Suffix = "st",
    Default = 6.6,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeper.ReachHeight = value
    end,
})

local KeeperBodySection = KeeperTab:Section({
    Name = "Keeper Body",
    Icon = "lucide:shield-plus",
    Side = 2,
})

KeeperBodySection:Toggle({
    Name = "Body Expander",
    Description = "Enlarges keeper hitboxes.",
    Default = false,
    Callback = function(state)
        local B = getgenv().VestaKeeperBody
        B.Enabled = state
        if state then
            if not VestaRS.Functions.StartKeeperBody() then
                B.Enabled = false
            end
        else
            VestaRS.Functions.StopKeeperBody()
        end
    end,
})

KeeperBodySection:Toggle({
    Name = "Auto Catch Boost",
    Description = "Makes catching easier.",
    Default = false,
    Callback = function(state)
        getgenv().VestaKeeperBody.Catch = state
        VestaRS.Functions.ApplyKeeperBody()
    end,
})

KeeperBodySection:Slider({
    Name = "Torso Hitbox",
    Description = "Extra torso hitbox size.",
    Min = 0,
    Max = 6,
    Suffix = "st",
    Default = 1.4,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeperBody.Torso = value
        VestaRS.Functions.ApplyKeeperBody()
    end,
})

KeeperBodySection:Slider({
    Name = "Arm Hitbox",
    Description = "Extra arm hitbox size.",
    Min = 0,
    Max = 6,
    Suffix = "st",
    Default = 1.2,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaKeeperBody.Arm = value
        VestaRS.Functions.ApplyKeeperBody()
    end,
})

local ReachSection = BallTab:Section({
    Name = "Ball Reach",
    Icon = "lucide:move-horizontal",
    Side = 1,
})

ReachSection:Toggle({
    Name = "Extended Ball Reach",
    Description = "Moves you to low balls out of reach.",
    Default = false,
    Callback = function(state)
        local R = getgenv().VestaReach
        R.Enabled = state
        if not VestaRS.Functions.ApplyBallReach() then
            R.Enabled = false
        end
    end,
})

ReachSection:Slider({
    Name = "Reach Added",
    Description = "Extra distance added to ball reach.",
    Min = 1,
    Max = 8,
    Suffix = "st",
    Default = 3,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaReach.Add = value
    end,
})

local PickupSection = BallTab:Section({
    Name = "Ball Pickup",
    Icon = "lucide:magnet",
    Side = 1,
})

PickupSection:Toggle({
    Name = "Auto Pickup",
    Description = "Runs to loose balls nearby.",
    Default = false,
    Callback = function(state)
        local AP = getgenv().VestaAutoPickup
        AP.Enabled = state
        if state then
            VestaRS.Functions.StartAutoPickup()
        else
            VestaRS.Functions.StopAutoPickup()
        end
    end,
})

PickupSection:Slider({
    Name = "Pickup Range",
    Description = "Max distance to chase loose balls.",
    Min = 5,
    Max = 60,
    Suffix = "st",
    Default = 25,
    Callback = function(value)
        getgenv().VestaAutoPickup.Range = value
    end,
})

local TrackerSection = BallTab:Section({
    Name = "Ball Tracker",
    Icon = "lucide:radar",
    Side = 2,
})

local TrackerToggle = TrackerSection:Toggle({
    Name = "Ball Tracker",
    Description = "Shows the ball's predicted path.",
    Keybind = Enum.KeyCode.J,
    Default = false,
    Callback = function(state)
        local T = getgenv().VestaTracker
        T.Enabled = state
        if state then
            if not VestaRS.Functions.StartBallTracker() then
                T.Enabled = false
            end
        else
            VestaRS.Functions.StopBallTracker()
        end
    end,
})

local trackerColorCallback = function(value)
    if typeof(value) == "Color3" then
        getgenv().VestaTracker.Color = value
    end
end

local pickerMade = false
for _, name in ipairs({ "Colorpicker", "ColorPicker" }) do
    if not pickerMade and TrackerToggle and type(TrackerToggle) == "table" and TrackerToggle[name] then
        pickerMade = pcall(function()
            TrackerToggle[name](TrackerToggle, {
                Name = "Tracker Color",
                Description = "Color of the tracker line.",
                Default = getgenv().VestaTracker.Color,
                Callback = trackerColorCallback,
            })
        end)
    end
end
for _, name in ipairs({ "Colorpicker", "ColorPicker" }) do
    if not pickerMade and TrackerSection[name] then
        pickerMade = pcall(function()
            TrackerSection[name](TrackerSection, {
                Name = "Tracker Color",
                Description = "Color of the tracker line.",
                Default = getgenv().VestaTracker.Color,
                Callback = trackerColorCallback,
            })
        end)
    end
end

TrackerSection:Slider({
    Name = "Tracker Refresh",
    Description = "How often the path updates.",
    Min = 0.15,
    Max = 0.6,
    Default = 0.25,
    Suffix = "s",
    Decimals = 2,
    Callback = function(value)
        getgenv().VestaTracker.Rate = value
    end,
})

local HitboxSection = BallTab:Section({
    Name = "Tackle Hitbox",
    Icon = "lucide:scan",
    Side = 2,
})

HitboxSection:Toggle({
    Name = "Hitbox Expander",
    Description = "Enlarges tackle contact range.",
    Default = false,
    Callback = function(state)
        local HB = getgenv().VestaHitbox
        HB.Enabled = state
        if state and not VestaRS.Functions.InstallTackleHitbox() then
            HB.Enabled = false
            return
        end
        VestaRS.Functions.ApplyTackleHitbox()
    end,
})

HitboxSection:Slider({
    Name = "Hitbox Size",
    Description = "Size of the tackle hitbox bonus.",
    Min = 0.2,
    Max = 3,
    Suffix = "st",
    Default = 1.2,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaHitbox.Size = value
        VestaRS.Functions.ApplyTackleHitbox()
    end,
})

local SprintSection = PlayerTab:Section({
    Name = "Sprint",
    Icon = "lucide:footprints",
    Side = 1,
})

SprintSection:Toggle({
    Name = "Infinite Sprint",
    Description = "Keeps you at full sprint speed.",
    Keybind = Enum.KeyCode.N,
    Default = false,
    Callback = function(state)
        getgenv().VestaSprint.Infinite = state
        VestaRS.Functions.RefreshRunSpeed()
    end,
})

SprintSection:Toggle({
    Name = "Auto Sprint",
    Description = "Sprints whenever you move.",
    Default = false,
    Callback = function(state)
        getgenv().VestaSprint.Auto = state
        if state then
            VestaRS.Functions.StartAutoSprint()
        else
            VestaRS.Functions.StopAutoSprint()
        end
    end,
})

SprintSection:Slider({
    Name = "Sprint Speed",
    Description = "Sprint speed multiplier.",
    Min = 100,
    Max = 160,
    Default = 100,
    Suffix = "%",
    Callback = function(value)
        getgenv().VestaSprint.Boost = value / 100
        VestaRS.Functions.RefreshRunSpeed()
    end,
})

local PokeSection = PlayerTab:Section({
    Name = "Poke",
    Icon = "lucide:hand",
    Side = 1,
})

PokeSection:Toggle({
    Name = "Auto Poke",
    Description = "Pokes the ball off nearby carriers.",
    Default = false,
    Callback = function(state)
        local AP = getgenv().VestaAutoPoke
        AP.Enabled = state
        if state then
            VestaRS.Functions.StartAutoPoke()
        else
            VestaRS.Functions.StopAutoPoke()
        end
    end,
})

PokeSection:Slider({
    Name = "Poke Range",
    Description = "Max distance to poke.",
    Min = 3,
    Max = 12,
    Suffix = "st",
    Default = 6,
    Decimals = 1,
    Callback = function(value)
        getgenv().VestaAutoPoke.Range = value
    end,
})

local RagdollSection = PlayerTab:Section({
    Name = "Ragdoll",
    Icon = "lucide:shield",
    Side = 2,
})

RagdollSection:Toggle({
    Name = "Anti-Tackle",
    Description = "Recovers instantly when tackled.",
    Default = false,
    Callback = function(state)
        if state and not VestaRS.Functions.InstallAntiRagdoll() then
            VestaRS.Functions.SetAntiTackle(false)
            return
        end
        VestaRS.Functions.SetAntiTackle(state)
    end,
})

RagdollSection:Toggle({
    Name = "Instant Get Up",
    Description = "Skips the get-up delay after sliding.",
    Default = false,
    Callback = function(state)
        if state and not VestaRS.Functions.InstallAntiRagdoll() then
            VestaRS.Functions.SetInstantGetUp(false)
            return
        end
        VestaRS.Functions.SetInstantGetUp(state)
    end,
})

local CooldownSection = PlayerTab:Section({
    Name = "Cooldown",
    Icon = "lucide:timer",
    Side = 2,
})

CooldownSection:Toggle({
    Name = "No Tackle / Poke Cooldown",
    Description = "Removes slide and poke cooldowns.",
    Default = false,
    Callback = function(state)
        local NC = getgenv().VestaNoCooldown
        NC.Enabled = state
        if state then
            VestaRS.Functions.StartNoCooldown()
        else
            VestaRS.Functions.StopNoCooldown()
        end
    end,
})


Window:Category("Main")
local SpeedTab = Window:Tab({
    Name = "Speed",
    Icon = "lucide:gauge",
})
VestaRS.UIController.Tabs.Speed = SpeedTab

local SpeedSection = SpeedTab:Section({
    Name = "Movement Speed",
    Icon = "lucide:gauge",
    Side = 1,
})

SpeedSection:Toggle({
    Name = "Speed Control",
    Description = "Enable custom movement speed multipliers.",
    Default = false,
    Callback = function(state)
        getgenv().VestaSpeed.Enabled = state
        VestaRS.Functions.RefreshSpeedControl()
    end,
})

local function speedSlider(name, key, desc)
    SpeedSection:Slider({
        Name = name,
        Description = desc,
        Min = 10,
        Max = 100,
        Suffix = "x",
        Default = 10,
        Decimals = 0,
        Callback = function(value)
            -- UI libs often use ints; map 10–100 -> 1.0–10.0
            getgenv().VestaSpeed[key] = math.clamp(value / 10, 1.0, 10.0)
            if getgenv().VestaSpeed.Enabled then
                VestaRS.Functions.RefreshSpeedControl()
            end
        end,
    })
end

-- Prefer decimal if library supports; also provide 1–10 style via /10
-- Re-define with Min 1 Max 10 if possible
local function speedSlider10(name, key, desc)
    local ok = pcall(function()
        SpeedSection:Slider({
            Name = name,
            Description = desc,
            Min = 1.0,
            Max = 10.0,
            Default = 1.0,
            Suffix = "x",
            Decimals = 1,
            Callback = function(value)
                getgenv().VestaSpeed[key] = math.clamp(tonumber(value) or 1, 1.0, 10.0)
                if getgenv().VestaSpeed.Enabled then
                    VestaRS.Functions.RefreshSpeedControl()
                end
            end,
        })
    end)
    if not ok then
        speedSlider(name, key, desc)
    end
end

speedSlider10("Jog Speed", "Jog", "Walking / jog without the ball.")
speedSlider10("Sprint Speed", "Sprint", "Sprinting without the ball.")
speedSlider10("Jog With Ball", "JogBall", "Jog while dribbling.")
speedSlider10("Sprint With Ball", "SprintBall", "Sprint while dribbling.")
speedSlider10("Back Speed", "Back", "Moving backwards without the ball.")
speedSlider10("Side Speed", "Side", "Sideways movement without the ball.")
speedSlider10("Side With Ball", "SideBall", "Sideways while dribbling.")
speedSlider10("Back With Ball", "BackBall", "Backwards while dribbling.")
speedSlider10("Strafe Speed", "Strafe", "Pure strafe movement speed.")

Window:Category("Settings")


local SettingsTab = Window:Tab({
    Name = "Settings",
    Icon = "lucide:settings",
})

VestaRS.UIController.Tabs.Settings = SettingsTab


local PresetSection = SettingsTab:Section({
    Name = "Presets",
    Icon = "lucide:sparkles",
    Side = 1,
})

PresetSection:Button({
    Name = "Legit (Recommended)",
    Description = "Strong but looks human.",
    Callback = function()
        VestaRS.Functions.ApplyLegitPreset()
    end,
})

PresetSection:Button({
    Name = "Best Dribble (God)",
    Description = "Max dribbling power.",
    Callback = function()
        VestaRS.Functions.ApplyBestDribble()
    end,
})

function VestaRS.Functions.ApplyDefendPreset()
    local F = VestaRS.Functions
    -- Standing steals that beat most dribbles (no slide)
    local AP = getgenv().VestaAutoPoke
    AP.Enabled = true
    AP.Range = 9
    AP.Face = true
    AP.Chase = true
    AP.Aggressive = true
    pcall(F.StartAutoPoke)

    local R = getgenv().VestaReach
    R.Enabled = true
    R.Add = 3.5
    pcall(F.ApplyBallReach)

    local G = getgenv().VestaGuard
    G.Enabled = true
    G.Distance = 7
    G.Predict = 0.4
    G.Engage = 26
    pcall(F.StartGuard)

    pcall(function()
        F.SetAntiTackle(false)
        F.SetInstantGetUp(true)
    end)

    local SP = getgenv().VestaSprint
    SP.Auto = true
    SP.Boost = 1.05
    pcall(F.StartAutoSprint)
    pcall(F.RefreshRunSpeed)

    local NC = getgenv().VestaNoCooldown
    NC.Enabled = true
    pcall(F.StartNoCooldown)

    local E = getgenv().VestaESP
    if E then
        E.Enabled = true
        E.Ball = true
        E.Players = true
        E.Names = true
        pcall(F.StartESP)
    end

    -- Don't force god dribble while defending
    local AD = getgenv().VestaAutoDribble
    if AD then AD.God = false end

    pcall(function()
        if Window and Window.Notify then
            Window:Notify({ Title = "Defend", Content = "Standing steals + guard — no slide needed", Duration = 4 })
        end
    end)
    warn("[Vesta RS] Defend preset on")
end


local PerfSection = SettingsTab:Section({
    Name = "Performance",
    Icon = "lucide:gauge",
    Side = 2,
})

PerfSection:Dropdown({
    Name = "Lag Mode",
    Options = { "Ultra Smooth", "Max FPS", "Performance", "Balanced" },
    Default = "Balanced",
    Multi = false,
    Callback = function(value)
        local v = type(value) == "table" and (value[1] or next(value)) or value
        if type(v) == "string" then VestaRS.Functions.ApplyPerf(v) end
    end,
})



-- Visuals / ESP
Window:Category("Visuals")
local VisualsTab = Window:Tab({
    Name = "ESP",
    Icon = "lucide:eye",
})
VestaRS.UIController.Tabs.ESP = VisualsTab

local EspSection = VisualsTab:Section({
    Name = "ESP",
    Icon = "lucide:scan",
    Side = 1,
})

EspSection:Toggle({
    Name = "Master ESP",
    Description = "Outlines players and the ball.",
    Default = false,
    Callback = function(state)
        getgenv().VestaESP.Enabled = state
        if state then
            VestaRS.Functions.StartESP()
        else
            VestaRS.Functions.StopESP()
        end
    end,
})

EspSection:Toggle({
    Name = "Ball ESP",
    Description = "Bright yellow outline on the ball.",
    Default = true,
    Callback = function(state)
        getgenv().VestaESP.Ball = state
    end,
})

EspSection:Toggle({
    Name = "Player ESP",
    Description = "Outline everyone except you.",
    Default = true,
    Callback = function(state)
        getgenv().VestaESP.Players = state
    end,
})

EspSection:Toggle({
    Name = "Names",
    Description = "Show player names above heads.",
    Default = true,
    Callback = function(state)
        getgenv().VestaESP.Names = state
    end,
})

local ColorSection = VisualsTab:Section({
    Name = "ESP Colors",
    Icon = "lucide:palette",
    Side = 2,
})

pcall(function()
    ColorSection:Colorpicker({
        Name = "Ball Color",
        Default = getgenv().VestaESP.BallColor,
        Callback = function(v)
            if typeof(v) == "Color3" then getgenv().VestaESP.BallColor = v end
        end,
    })
end)
pcall(function()
    ColorSection:Colorpicker({
        Name = "Enemy Color",
        Default = getgenv().VestaESP.EnemyColor,
        Callback = function(v)
            if typeof(v) == "Color3" then getgenv().VestaESP.EnemyColor = v end
        end,
    })
end)
pcall(function()
    ColorSection:Colorpicker({
        Name = "Teammate Color",
        Default = getgenv().VestaESP.TeamColor,
        Callback = function(v)
            if typeof(v) == "Color3" then getgenv().VestaESP.TeamColor = v end
        end,
    })
end)

-- Config management
local ConfigSection = SettingsTab:Section({
    Name = "Configs",
    Icon = "lucide:save",
    Side = 1,
})

local configName = getgenv().VestaConfig.Last or "default"

ConfigSection:Input({
    Name = "Config Name",
    Default = configName,
    Placeholder = "default",
    Callback = function(value)
        if type(value) == "string" and #value > 0 then
            configName = value
            getgenv().VestaConfig.Last = value
        end
    end,
})

ConfigSection:Button({
    Name = "Save Config",
    Description = "Save current settings to file.",
    Callback = function()
        local ok, err = VestaRS.Functions.ConfigSave(configName)
        pcall(function()
            Window:Notify({
                Title = "Config",
                Content = ok and ("Saved: " .. tostring(configName)) or ("Save failed: " .. tostring(err)),
                Duration = 3,
            })
        end)
    end,
})

ConfigSection:Button({
    Name = "Load Config",
    Description = "Load settings from file.",
    Callback = function()
        local ok, err = VestaRS.Functions.ConfigLoad(configName)
        pcall(function()
            Window:Notify({
                Title = "Config",
                Content = ok and ("Loaded: " .. tostring(configName)) or ("Load failed: " .. tostring(err)),
                Duration = 3,
            })
        end)
    end,
})

ConfigSection:Button({
    Name = "Delete Config",
    Description = "Delete the named config file.",
    Callback = function()
        VestaRS.Functions.ConfigDelete(configName)
        pcall(function()
            Window:Notify({ Title = "Config", Content = "Deleted: " .. tostring(configName), Duration = 2 })
        end)
    end,
})

ConfigSection:Toggle({
    Name = "Auto Load Last",
    Description = "Load last config when script starts.",
    Default = true,
    Callback = function(state)
        getgenv().VestaConfig.AutoLoad = state
    end,
})

ConfigSection:Button({
    Name = "Refresh / List Configs",
    Description = "Print saved config names to console.",
    Callback = function()
        local list = VestaRS.Functions.ConfigList()
        warn("[Vesta RS] configs: " .. table.concat(list, ", "))
        pcall(function()
            Window:Notify({ Title = "Configs", Content = table.concat(list, ", "), Duration = 4 })
        end)
    end,
})


local StreamerSection = SettingsTab:Section({
    Name = "Streamer Mode",
    Icon = "lucide:video",
    Side = 2,
})

StreamerSection:Toggle({
    Name = "Streamer Mode",
    Description = "Hides ESP + UI. Shake device (or RightShift) to show hub. Pill says vesta.",
    Default = false,
    Callback = function(state)
        VestaRS.Functions.SetStreamerMode(state)
    end,
})

StreamerSection:Slider({
    Name = "Shake Sensitivity",
    Description = "Lower = easier shake reveal.",
    Min = 50,
    Max = 250,
    Suffix = "%",
    Default = 135,
    Callback = function(value)
        getgenv().VestaStreamer.ShakeSens = value / 100
    end,
})

StreamerSection:Button({
    Name = "Hide Hub Now",
    Description = "Hide UI + show invisible vesta pill until shake.",
    Callback = function()
        getgenv().VestaStreamer.Enabled = true
        VestaRS.Functions.SetStreamerMode(true)
    end,
})

StreamerSection:Button({
    Name = "Show Hub Now",
    Description = "Force reveal hub and vesta pill.",
    Callback = function()
        VestaRS.Functions.StreamerReveal()
    end,
})

-- Always create the medium pill (visible only when not fully hidden)
task.defer(function()
    VestaRS.Functions.ShowStreamerPill()
    local S = getgenv().VestaStreamer
    if S and S.Enabled and S.Hidden then
        VestaRS.Functions.StreamerSetPillVisible(false)
    else
        VestaRS.Functions.StreamerSetPillVisible(true)
    end
end)

Window:BuildSettings(SettingsTab)

task.defer(function()
    if getgenv().VestaConfig.AutoLoad ~= false then
        local folder = getgenv().VestaConfig.Folder
        local last = getgenv().VestaConfig.Last or "default"
        if isfile and readfile and isfile(folder .. "/_autoload.txt") then
            local ok, body = pcall(readfile, folder .. "/_autoload.txt")
            if ok and type(body) == "string" and #body > 0 then
                last = body:gsub("%s+", "")
            end
        end
        pcall(VestaRS.Functions.ConfigLoad, last)
    end
end)

task.spawn(VestaRS.Functions.CapabilityReport)
return Window
