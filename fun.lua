-- Kovak HUB V3 - fun (fling, touch fling, contador de mortes e funções de show)
-- Tudo roda no seu cliente. Fling e movimentos usam a física do SEU personagem (você é o dono dela),
-- por isso os outros jogadores veem. Não testado no Roblox.

local K = shared.Kovak
local S = {}
K.mods.fun = S

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local LP = Players.LocalPlayer

local function L2(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end

local DEFAULTS = {
    F_FlingPower = 500000, F_FlingTime = 2.5,
    F_Touch = false, F_TouchPower = 10000,
    F_Heli = false, F_HeliSpeed = 18, F_HeliHeight = 8, F_GhostY = 0,
    F_Dead = false, F_Hover = false, F_HoverHeight = 6,
    F_Disco = false, F_Rings = false, F_Shadows = false,
    F_DeathESP = true,
}
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end
pcall(K.loadConfig)

local conns = {}
local function unbind(n) if conns[n] then conns[n]:Disconnect() conns[n] = nil end end
local function root() return K.getRoot() end

-- ===================== contador de mortes =====================
-- conta as mortes que você VÊ enquanto está no servidor (o jogo não guarda isso para outros jogadores)
K.Deaths = K.Deaths or {}
local watched = {}
local function watchChar(plr, char)
    local hum = char:WaitForChild("Humanoid", 8)
    if not hum or watched[hum] then return end
    watched[hum] = true
    local counted = false
    hum.Died:Connect(function()
        if counted then return end
        counted = true
        K.Deaths[plr.Name] = (K.Deaths[plr.Name] or 0) + 1
    end)
end
local function watchPlayer(plr)
    if plr.Character then task.spawn(watchChar, plr, plr.Character) end
    plr.CharacterAdded:Connect(function(c) task.spawn(watchChar, plr, c) end)
end
for _, p in ipairs(Players:GetPlayers()) do watchPlayer(p) end
Players.PlayerAdded:Connect(watchPlayer)
function S.deaths(plr) return K.Deaths[typeof(plr) == "Instance" and plr.Name or tostring(plr)] or 0 end

-- ===================== fling em jogador escolhido =====================
local flinging = false
local function setPhys(r, on)
    if on then
        r.CustomPhysicalProperties = PhysicalProperties.new(100, 0.3, 0.5, 1, 1)
    else
        r.CustomPhysicalProperties = nil
    end
end

function S.fling(plr, dur)
    if flinging then return false end
    local r = root()
    local tr = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
    local hum = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
    if not r or not tr or not hum or hum.Health <= 0 then
        K.notify("Fling", L2("Alvo inválido ou morto.", "Invalid or dead target."), 3)
        return false
    end
    flinging = true
    local home = r.CFrame
    local power = CFG.F_FlingPower or 500000
    local limit = dur or CFG.F_FlingTime or 2.5
    local myHum = K.getHum()
    local savedState
    if myHum then savedState = myHum.PlatformStand end
    setPhys(r, true)
    local t0 = tick()
    local c
    local done = false
    local function finish()
        if done then return end
        done = true
        if c then c:Disconnect() end
        task.spawn(function()
            for _ = 1, 8 do
                local rr = root()
                if rr then
                    rr.AssemblyLinearVelocity = Vector3.zero
                    rr.AssemblyAngularVelocity = Vector3.zero
                    rr.CFrame = home
                end
                RS.Heartbeat:Wait()
            end
            local rr = root()
            if rr then setPhys(rr, false) end
            if myHum and myHum.Parent then myHum.PlatformStand = savedState or false end
            flinging = false
        end)
    end
    c = RS.Heartbeat:Connect(function()
        local rr = root()
        local t = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        local th = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
        if not rr or not t or not th or th.Health <= 0 or tick() - t0 > limit then finish() return end
        -- já voou longe: missão cumprida
        if t.AssemblyLinearVelocity.Magnitude > 600 or (t.Position - home.Position).Magnitude > 1500 then finish() return end
        local lead = t.AssemblyLinearVelocity * 0.08
        rr.CFrame = CFrame.new(t.Position + lead + Vector3.new(0, math.sin(tick() * 40) * 0.8, 0)) * CFrame.Angles(math.rad(math.random(0, 360)), 0, math.rad(math.random(0, 360)))
        rr.AssemblyLinearVelocity = Vector3.new(power, power, power) * (math.random() > 0.5 and 1 or -1)
        rr.AssemblyAngularVelocity = Vector3.new(power, power, power)
    end)
    return true
end

function S.flingByName(name)
    local lower = tostring(name or ""):lower()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and (p.Name:lower() == lower or p.DisplayName:lower() == lower) then return S.fling(p) end
    end
    K.notify("Fling", L2("Jogador não encontrado.", "Player not found."), 3)
    return false
end

function S.flingNearest()
    local e = K.closestEnemy(300)
    if not e then K.notify("Fling", L2("Ninguém por perto.", "Nobody nearby."), 3) return false end
    return S.fling(e.player)
end

function S.flingAll()
    if flinging then return end
    task.spawn(function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LP and not K.isWhitelisted(p) and p.Character then
                S.fling(p, 1.6)
                local t0 = tick()
                while flinging and tick() - t0 < 6 do task.wait(0.1) end
                task.wait(0.15)
            end
        end
    end)
end

function S.playerNames()
    local t = {}
    for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then t[#t + 1] = p.Name end end
    table.sort(t)
    if #t == 0 then t[1] = "(ninguém)" end
    return t
end

-- ===================== touch fling =====================
-- Encosta em alguém andando: o seu corpo vira um projétil por 1 frame de física e volta ao normal
-- antes de você mesmo sentir (a velocidade é restaurada no frame seguinte).
local touchToken = 0
function S.setTouch(on)
    CFG.F_Touch = on and true or false
    touchToken = touchToken + 1
    if not on then return end
    local my = touchToken
    task.spawn(function()
        while CFG.F_Touch and touchToken == my do
            RS.Heartbeat:Wait()
            local r = root()
            if r and not flinging then
                local vel = r.AssemblyLinearVelocity
                local p = CFG.F_TouchPower or 10000
                r.AssemblyLinearVelocity = vel * p + Vector3.new(0, p, 0)
                RS.RenderStepped:Wait()
                r = root()
                if r then r.AssemblyLinearVelocity = vel end
                RS.Stepped:Wait()
                r = root()
                if r then r.AssemblyLinearVelocity = vel + Vector3.new(0, 0.1, 0) end
            end
        end
    end)
end

-- ===================== helicóptero =====================
function S.setHeli(on)
    CFG.F_Heli = on and true or false
    unbind("heli")
    local hum = K.getHum()
    if not on then
        if hum then hum.AutoRotate = true end
        return
    end
    local r = root()
    if not r then return end
    if hum then hum.AutoRotate = false end
    local base = r.Position.Y
    local ang = 0
    conns.heli = RS.Heartbeat:Connect(function(dt)
        local rr = root()
        if not rr then return end
        ang = ang + dt * (CFG.F_HeliSpeed or 18)
        local p = rr.Position
        local want = base + (CFG.F_HeliHeight or 8) + math.sin(tick() * 2) * 0.8
        rr.CFrame = CFrame.new(p.X, p.Y + (want - p.Y) * math.min(1, dt * 6), p.Z) * CFrame.Angles(0, ang, 0)
        local v = rr.AssemblyLinearVelocity
        rr.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
    end)
end

-- ===================== fingir de morto =====================
function S.setDead(on)
    CFG.F_Dead = on and true or false
    unbind("dead")
    local hum = K.getHum()
    if not on then
        if hum then hum.PlatformStand = false hum.AutoRotate = true end
        local r = root()
        if r then
            local _, ry = r.CFrame:ToEulerAnglesYXZ()
            r.CFrame = CFrame.new(r.Position + Vector3.new(0, 3, 0)) * CFrame.Angles(0, ry, 0)
        end
        return
    end
    if hum then hum.PlatformStand = true hum.AutoRotate = false end
    local r = root()
    if not r then return end
    local _, ry0 = r.CFrame:ToEulerAnglesYXZ()
    conns.dead = RS.Heartbeat:Connect(function()
        local rr = root()
        if not rr then return end
        local p = rr.Position
        rr.CFrame = CFrame.new(p) * CFrame.Angles(0, ry0, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
        rr.AssemblyAngularVelocity = Vector3.zero
    end)
end

-- ===================== levitar =====================
function S.setHover(on)
    CFG.F_Hover = on and true or false
    unbind("hover")
    if not on then return end
    local r = root()
    if not r then return end
    local base = r.Position.Y
    conns.hover = RS.Heartbeat:Connect(function(dt)
        local rr = root()
        if not rr then return end
        local p = rr.Position
        local want = base + (CFG.F_HoverHeight or 6) + math.sin(tick() * 1.6) * 0.7
        rr.CFrame = CFrame.new(p.X, p.Y + (want - p.Y) * math.min(1, dt * 5), p.Z) * (rr.CFrame - p)
        local v = rr.AssemblyLinearVelocity
        rr.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
    end)
end

-- ===================== disco =====================
local discoSaved
function S.setDisco(on)
    CFG.F_Disco = on and true or false
    unbind("disco")
    if not on then
        if discoSaved then
            pcall(function()
                Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ColorShift_Top = discoSaved.a, discoSaved.o, discoSaved.t
            end)
            local cam = WS.CurrentCamera
            if cam and discoSaved.fov then cam.FieldOfView = discoSaved.fov end
            discoSaved = nil
        end
        return
    end
    local cam = WS.CurrentCamera
    discoSaved = {a = Lighting.Ambient, o = Lighting.OutdoorAmbient, t = Lighting.ColorShift_Top, fov = cam and cam.FieldOfView}
    local t0 = tick()
    conns.disco = RS.RenderStepped:Connect(function()
        local t = tick() - t0
        local col = Color3.fromHSV((t * 0.35) % 1, 0.85, 1)
        Lighting.Ambient = col
        Lighting.OutdoorAmbient = col
        Lighting.ColorShift_Top = col
        local c = WS.CurrentCamera
        if c and discoSaved and discoSaved.fov and CFG.FOVOn ~= true then
            c.FieldOfView = discoSaved.fov + math.abs(math.sin(t * 4)) * 8
        end
    end)
end

-- ===================== anéis de energia (local) =====================
local ringParts = {}
local function clearRings() for _, p in ipairs(ringParts) do pcall(function() p:Destroy() end) end ringParts = {} end
function S.setRings(on)
    CFG.F_Rings = on and true or false
    unbind("rings")
    clearRings()
    if not on then return end
    local folder = Instance.new("Folder")
    folder.Name = "KovakRings"
    folder.Parent = WS
    ringParts[1] = folder
    local balls = {}
    for ring = 1, 3 do
        for i = 1, 12 do
            local p = Instance.new("Part")
            p.Shape = Enum.PartType.Ball
            p.Size = Vector3.new(0.7, 0.7, 0.7)
            p.Material = Enum.Material.Neon
            p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
            p.Parent = folder
            balls[#balls + 1] = {p = p, ring = ring, i = i}
        end
    end
    conns.rings = RS.RenderStepped:Connect(function()
        local r = root()
        if not r then return end
        local t = tick()
        for _, b in ipairs(balls) do
            local a = b.i / 12 * math.pi * 2 + t * (1.2 + b.ring * 0.5) * (b.ring % 2 == 0 and -1 or 1)
            local rad = 3 + b.ring * 1.1
            local tilt = CFrame.Angles(math.rad(b.ring * 35), t * 0.6, 0)
            b.p.CFrame = CFrame.new(r.Position) * tilt * CFrame.new(math.cos(a) * rad, 0, math.sin(a) * rad)
            b.p.Color = Color3.fromHSV((b.i / 12 + t * 0.2 + b.ring * 0.15) % 1, 0.8, 1)
        end
    end)
end

-- ===================== sombras (rastro de imagens, local) =====================
function S.setShadows(on)
    CFG.F_Shadows = on and true or false
    unbind("shadows")
    if not on then return end
    local acc = 0
    conns.shadows = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.07 then return end
        acc = 0
        local char = LP.Character
        local r = root()
        if not char or not r or r.AssemblyLinearVelocity.Magnitude < 6 then return end
        for _, part in ipairs(char:GetChildren()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 0.9 then
                local g = Instance.new("Part")
                g.Size = part.Size
                g.CFrame = part.CFrame
                g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch = true, false, false, false
                g.Material = Enum.Material.Neon
                g.Color = Color3.fromHSV((tick() * 0.4) % 1, 0.7, 1)
                g.Transparency = 0.4
                g.Parent = WS
                game:GetService("TweenService"):Create(g, TweenInfo.new(0.45), {Transparency = 1}):Play()
                game:GetService("Debris"):AddItem(g, 0.5)
            end
        end
    end)
end

-- ===================== confete (botão) =====================
function S.confetti()
    local r = root()
    if not r then return end
    local att = Instance.new("Attachment")
    att.Parent = r
    local pe = Instance.new("ParticleEmitter")
    pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    pe.Rate = 0
    pe.Lifetime = NumberRange.new(1.5, 2.6)
    pe.Speed = NumberRange.new(25, 45)
    pe.SpreadAngle = Vector2.new(180, 180)
    pe.Acceleration = Vector3.new(0, -35, 0)
    pe.Size = NumberSequence.new(0.7)
    pe.RotSpeed = NumberRange.new(-300, 300)
    pe.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 120)),
        ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 220, 70)),
        ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 220, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 100, 255)),
    })
    pe.LightEmission = 0.7
    pe.Parent = att
    pe:Emit(120)
    game:GetService("Debris"):AddItem(att, 3)
end


-- ===================== Fantasma (invisível para os outros) =====================
-- Seu corpo real vai para uma plataforma longe, embaixo do mapa (os outros não veem você no mapa).
-- A câmera segue um boneco local que anda por cima do mapa conforme você se move na plataforma.
-- Ao desligar, você reaparece onde o boneco estava. Não testado no Roblox.
local ghost = {on = false}
local GHOST_ANIM = "rbxassetid://71181015443030"
local GHOST_BASE = Vector3.new(0, -460, 0)
-- o servidor mata quem cai abaixo da altura do vazio (padrão -500): fica logo acima dela.
-- CFG.F_GhostY (0 = automático) permite ajustar se o jogo usar outro valor.
local function ghostBaseY(fh)
    local y = tonumber(CFG.F_GhostY) or 0
    if y ~= 0 then return y end
    if fh and fh > -1000 and fh < 400 then return fh + 40 end
    return -460
end

function S.setGhost(on)
    on = on and true or false
    if on == ghost.on then return end
    local cam = WS.CurrentCamera
    if on then
        local r, hum = K.getRoot(), K.getHum()
        if not r or not hum or hum.Health <= 0 or not cam then
            K.notify("Fantasma", L2("Sem personagem vivo.", "No living character."), 3)
            return
        end
        ghost.on = true
        ghost.home = r.CFrame
        ghost.hum = hum
        ghost.fh = WS.FallenPartsDestroyHeight
        GHOST_BASE = Vector3.new(0, ghostBaseY(ghost.fh), 0)

        local plat = Instance.new("Part")
        plat.Name = "KV_" .. tostring(math.random(1e6))
        plat.Anchored = true
        plat.CanCollide = true
        plat.Transparency = 1
        plat.Size = Vector3.new(2048, 10, 2048)
        plat.CanQuery = false
        plat.CFrame = CFrame.new(GHOST_BASE - Vector3.new(0, 5, 0))
        plat.Parent = WS
        ghost.plat = plat

        local dummy = Instance.new("Model")
        dummy.Name = "KV_" .. tostring(math.random(1e6))
        local dh = Instance.new("Humanoid")
        dh.Parent = dummy
        local dp = Instance.new("Part")
        dp.Name = "HumanoidRootPart"
        dp.Size = Vector3.new(2, 2, 1)
        dp.Transparency = 1
        dp.CanCollide = false
        dp.Anchored = true
        dp.CFrame = ghost.home
        dp.Parent = dummy
        dummy.PrimaryPart = dp
        dummy.Parent = WS
        ghost.dummy, ghost.dp, ghost.dh = dummy, dp, dh

        r.CFrame = CFrame.new(GHOST_BASE + Vector3.new(0, 4, 0))
        r.AssemblyLinearVelocity = Vector3.zero
        ghost.prevSubject = cam.CameraSubject
        cam.CameraSubject = dh

        pcall(function()
            local an = hum:FindFirstChildOfClass("Animator")
            local a = Instance.new("Animation")
            a.AnimationId = GHOST_ANIM
            ghost.track = an and an:LoadAnimation(a)
            if ghost.track then ghost.track.Looped = true ghost.track:Play() end
        end)

        ghost.conn = RS.Heartbeat:Connect(function()
            local rr, hh = K.getRoot(), K.getHum()
            if not rr or not hh or hh.Health <= 0 or hh ~= ghost.hum then
                S.setGhost(false)
                return
            end
            local off = rr.Position - GHOST_BASE
            if math.abs(off.X) > 900 or math.abs(off.Z) > 900 or off.Y < -30 then
                rr.CFrame = CFrame.new(GHOST_BASE + Vector3.new(0, 4, 0))
                rr.AssemblyLinearVelocity = Vector3.zero
                off = Vector3.new(0, 4, 0)
            end
            local cf = ghost.home.Position + Vector3.new(off.X, 0, off.Z)
            ghost.dp.CFrame = CFrame.new(cf) * (rr.CFrame - rr.CFrame.Position)
            if cam.CameraSubject ~= ghost.dh then cam.CameraSubject = ghost.dh end
        end)
        K.notify("Fantasma", L2("Ligado: os outros não veem você. Desligue para reaparecer onde a câmera está.", "On: others can't see you. Turn off to reappear where the camera is."), 5)
    else
        ghost.on = false
        if ghost.conn then ghost.conn:Disconnect() ghost.conn = nil end
        pcall(function() if ghost.track then ghost.track:Stop() end end)
        local r, hum = K.getRoot(), K.getHum()
        local back = ghost.dp and ghost.dp.Parent and (ghost.dp.CFrame + Vector3.new(0, 3, 0)) or ghost.home
        if r then
            r.AssemblyLinearVelocity = Vector3.zero
            if back then r.CFrame = back end
        end
        if cam then cam.CameraSubject = hum or ghost.prevSubject end
        task.delay(0.3, function()
            pcall(function() if ghost.plat then ghost.plat:Destroy() end end)
            pcall(function() if ghost.dummy then ghost.dummy:Destroy() end end)
            ghost.plat, ghost.dummy, ghost.dp, ghost.dh = nil, nil, nil, nil
            if not ghost.on and ghost.fh then pcall(function() WS.FallenPartsDestroyHeight = ghost.fh end) end
        end)
    end
end

function S.stopAll()
    S.setGhost(false)
    S.setTouch(false) S.setHeli(false) S.setDead(false) S.setHover(false)
    S.setDisco(false) S.setRings(false) S.setShadows(false)
    flinging = false
end
