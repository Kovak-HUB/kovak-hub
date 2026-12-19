-- Kovak HUB V3 - v3 (ajudante de tech, respawn na morte, atalhos de mapa e extras de combate)
-- Tudo roda no seu cliente. Não testado no Roblox.

local K = shared.Kovak
local S = {}
K.mods.v3 = S

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local function L2(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end

local DEFAULTS = {
    V3_THDelay = 0.3, V3_THHold = 0.15, V3_THPercent = 50, V3_THUp = true,
    V3_UBR = 170, V3_UBG = 90, V3_UBB = 255, V3_UBText = "", V3_TDSAnim = "10469630950", V3_EDDelay = 0.05, V3_EDType = "Straight",
    V3_RadarRange = 120, V3_RadarSize = 150, V3_Waypoints = "", V3_ShieldGap = 35,
    V3_FakeDist = 32, V3_FakeSpeed = 100, V3_SideStop = 0.2,
}
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end
pcall(K.loadConfig)

local conns = {}
local function unbind(n) if conns[n] then conns[n]:Disconnect() conns[n] = nil end end
local function hum() return K.getHum() end
local function root() return K.getRoot() end

-- liga um callback a cada personagem (o atual e os próximos)
local function perCharacter(name, fn)
    unbind(name)
    local function run(char)
        if not char then return end
        task.spawn(function()
            local h = char:WaitForChild("Humanoid", 10)
            if h then pcall(fn, char, h) end
        end)
    end
    run(LP.Character)
    conns[name] = LP.CharacterAdded:Connect(run)
end

-- ===================== Ajudante de tech =====================
-- Quando você usa o golpe de dash/lethal, depois de um tempinho o corpo inclina para cima (ou para baixo)
-- por alguns instantes mantendo a velocidade. Ajuda a subir na curva do lethal.
local TH_ANIM = "10479335397"
local function thApply(char, h)
    local r = char:FindFirstChild("HumanoidRootPart")
    if not r or r:FindFirstChild("KV_TH") then return end
    local mark = Instance.new("BoolValue")
    mark.Name = "KV_TH"
    mark.Parent = r
    local oldRot = h.AutoRotate
    h.AutoRotate = false
    local vel = r.AssemblyLinearVelocity
    local factor = math.clamp((CFG.V3_THPercent or 50), 0, 100) / 100
    local ang = math.rad(90 * factor)
    if CFG.V3_THUp == false then ang = -ang end
    local gyro = Instance.new("BodyGyro")
    gyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    gyro.P = 20000
    gyro.D = 100
    gyro.CFrame = r.CFrame * CFrame.Angles(ang, 0, 0)
    gyro.Parent = r
    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bv.Velocity = vel
    bv.Parent = r
    task.delay(math.max(CFG.V3_THHold or 0.15, 0.03), function()
        pcall(function() gyro:Destroy() end)
        pcall(function() bv:Destroy() end)
        pcall(function() h.AutoRotate = oldRot end)
        pcall(function() mark:Destroy() end)
    end)
end

function S.setTechHelper(on)
    CFG.V3_TechHelper = on and true or false
    unbind("th")
    unbind("thAnim")
    if not on then return end
    perCharacter("th", function(char, h)
        unbind("thAnim")
        conns.thAnim = h.AnimationPlayed:Connect(function(track)
            if not CFG.V3_TechHelper then return end
            if K.animIdOf(track) ~= TH_ANIM then return end
            task.wait(math.max(CFG.V3_THDelay or 0.3, 0))
            if char.Parent then thApply(char, h) end
        end)
    end)
end

-- ===================== Respawn onde morreu =====================
local deathPos
function S.setRespawnAtDeath(on)
    CFG.V3_RespawnDeath = on and true or false
    unbind("rd")
    unbind("rdDied")
    deathPos = nil
    if not on then return end
    local function watch(char, h)
        unbind("rdDied")
        local r = char:FindFirstChild("HumanoidRootPart")
        conns.rdDied = h.Died:Connect(function()
            if r and r.Parent then deathPos = r.Position end
        end)
        if deathPos then
            local rr = char:WaitForChild("HumanoidRootPart", 5)
            if rr then rr.CFrame = CFrame.new(deathPos + Vector3.new(0, 3, 0)) end
            deathPos = nil
        end
    end
    perCharacter("rd", watch)
end

-- ===================== Sem lentidão ao bloquear =====================
function S.setNoBlockSlow(on)
    CFG.V3_NoBlockSlow = on and true or false
    unbind("nbs")
    if not on then return end
    conns.nbs = RS.Heartbeat:Connect(function()
        local c = LP.Character
        if c and c:GetAttribute("Blocking") == true then c:SetAttribute("Blocking", false) end
    end)
end

-- ===================== Side dash curto (corta a animação) =====================
local SIDE_ANIMS = {["10480793962"] = true, ["10480796021"] = true}
function S.setInstantSide(on)
    CFG.V3_InstantSide = on and true or false
    unbind("is")
    unbind("isAnim")
    if not on then return end
    perCharacter("is", function(char, h)
        unbind("isAnim")
        conns.isAnim = h.AnimationPlayed:Connect(function(track)
            if not CFG.V3_InstantSide then return end
            local id = K.animIdOf(track)
            if id and SIDE_ANIMS[id] then
                task.wait(math.max(CFG.V3_SideStop or 0.2, 0))
                pcall(function() track:Stop() end)
            end
        end)
    end)
end

-- ===================== M1 sem animação (só na sua tela) =====================
local M1_IDS = {["10469493270"] = true, ["10469630950"] = true, ["10469639222"] = true, ["10469643643"] = true}
function S.setInvisM1(on)
    CFG.V3_InvisM1 = on and true or false
    unbind("im")
    unbind("imAttr")
    if not on then return end
    perCharacter("im", function(char, h)
        unbind("imAttr")
        conns.imAttr = char:GetAttributeChangedSignal("LastM1Fire"):Connect(function()
            if not CFG.V3_InvisM1 then return end
            for _, tr in ipairs(h:GetPlayingAnimationTracks()) do
                local id = K.animIdOf(tr)
                if id and (M1_IDS[id] or (K.ATTACK_ANIMS and K.ATTACK_ANIMS[id])) then pcall(function() tr:Stop(0) end) end
            end
        end)
    end)
end

-- ===================== Sem braços do Barrage (Careca) =====================
function S.setNoBarrage(on)
    CFG.V3_NoBarrage = on and true or false
    unbind("nb")
    unbind("nbChild")
    if not on then return end
    local function kill(o)
        if o.Name ~= "BarrageBind" then return end
        pcall(function() o:SetAttribute("Times", nil) end)
        task.defer(function() pcall(function() o:Destroy() end) end)
    end
    perCharacter("nb", function(char)
        unbind("nbChild")
        conns.nbChild = char.ChildAdded:Connect(function(o) if CFG.V3_NoBarrage then kill(o) end end)
        for _, o in ipairs(char:GetChildren()) do kill(o) end
    end)
end

-- ===================== Dash falso (sem comando, sem recarga) =====================
-- toca a animação de dash e empurra você para frente; não manda nada ao servidor
local fakeBusy = false
function S.fakeDash()
    if fakeBusy then return end
    local r, h = root(), hum()
    if not r or not h then return end
    fakeBusy = true
    pcall(function()
        local an = h:FindFirstChildOfClass("Animator") or Instance.new("Animator", h)
        local a = Instance.new("Animation")
        a.AnimationId = "rbxassetid://" .. TH_ANIM
        an:LoadAnimation(a):Play()
    end)
    local dist, speed = CFG.V3_FakeDist or 32, math.max(CFG.V3_FakeSpeed or 100, 10)
    local walked = 0
    local c
    c = RS.Heartbeat:Connect(function(dt)
        local rr = root()
        if not rr or not rr.Parent then c:Disconnect() fakeBusy = false return end
        local step = speed * dt
        rr.CFrame = rr.CFrame + rr.CFrame.LookVector * step
        walked = walked + step
        if walked >= dist then c:Disconnect() fakeBusy = false end
    end)
end

-- ===================== De cabeça para baixo (outros veem) =====================
-- vira o corpo no passo de física (o servidor replica) e desvira antes de desenhar a sua tela
local flipSaved
function S.setUpsideDown(on)
    CFG.V3_Upside = on and true or false
    unbind("udH")
    unbind("udR")
    if not on then
        local h = hum()
        if h then h.CameraOffset = Vector3.zero end
        return
    end
    conns.udH = RS.Heartbeat:Connect(function()
        local r = root()
        if r and not flipSaved then
            flipSaved = r.CFrame
            r.CFrame = r.CFrame * CFrame.Angles(0, 0, math.pi)
        end
        local h = hum()
        if h then h.CameraOffset = Vector3.new(0, -3.3, 0) end
    end)
    conns.udR = RS.RenderStepped:Connect(function()
        local r = root()
        if r and flipSaved then r.CFrame = flipSaved end
        flipSaved = nil
    end)
end

-- ===================== Sem cabeça (só na sua tela) =====================
local function headParts(c)
    local out = {}
    local hd = c and c:FindFirstChild("Head")
    if hd then
        out[#out + 1] = hd
        for _, d in ipairs(hd:GetChildren()) do
            if d:IsA("Decal") then out[#out + 1] = d end
        end
    end
    return out
end
function S.setHeadless(on)
    CFG.V3_Headless = on and true or false
    unbind("hl")
    if not on then
        for _, o in ipairs(headParts(LP.Character)) do pcall(function() o.Transparency = o:IsA("Decal") and 0 or 0 end) end
        return
    end
    conns.hl = RS.RenderStepped:Connect(function()
        for _, o in ipairs(headParts(LP.Character)) do o.Transparency = 1 end
    end)
end

-- ===================== Atalhos do mapa =====================
local LOCS = {
    {"Arena", CFrame.new(-130, 440, -373)},
    {"Meio (Middle)", CFrame.new(150, 441, 32)},
    {"Prisão (Jail)", CFrame.new(440, 440, -395)},
    {"Prisão menor", CFrame.new(20, 439, -460)},
    {"Prisão grande", CFrame.new(290, 440, 465)},
    {"Prisão maior ainda", CFrame.new(378, 439, 457)},
    {"Montanha 1", CFrame.new(9, 653, -363)},
    {"Montanha 2", CFrame.new(-1, 653, -354)},
    {"Beira da montanha", CFrame.new(-297, 594, -336)},
    {"Atomic Slash", CFrame.new(-52, 1580, 25250)},
    {"Baseplate", CFrame.new(-42, 1855, 25227)},
    {"Abaixo do baseplate", CFrame.new(-42, 1469, 25227)},
    {"Dark Domain", CFrame.new(-80, 84, 20395)},
    {"Death Counter", CFrame.new(-66, 29, 20383)},
}
function S.locationNames()
    local t = {}
    for _, l in ipairs(LOCS) do t[#t + 1] = l[1] end
    return t
end
function S.gotoLocation(name)
    local r = root()
    if not r then return false end
    for _, l in ipairs(LOCS) do
        if l[1] == name then
            r.CFrame = l[2] + Vector3.new(0, 3, 0)
            r.AssemblyLinearVelocity = Vector3.zero
            return true
        end
    end
    return false
end

-- ===================== Korblox (perna direita, só na sua tela) =====================
local KORB_MESH, KORB_TEX = "rbxassetid://101851696", "rbxassetid://101851254"
local function korbloxOff(char)
    local leg = char and char:FindFirstChild("Right Leg")
    local m = leg and leg:FindFirstChild("KvLegMesh")
    if m then pcall(function() m:Destroy() end) end
end
function S.setKorblox(on)
    CFG.V3_Korblox = on and true or false
    if not on then
        unbind("korblox") unbind("korblox_t")
        korbloxOff(LP.Character)
        return
    end
    perCharacter("korblox", function(char)
        task.wait(0.6)
        if not CFG.V3_Korblox then return end
        local leg = char:FindFirstChild("Right Leg")
        if not leg then return end
        local m = leg:FindFirstChild("KvLegMesh") or Instance.new("SpecialMesh")
        m.Name = "KvLegMesh"
        m.MeshType = Enum.MeshType.FileMesh
        m.MeshId = KORB_MESH
        m.TextureId = KORB_TEX
        m.Scale = Vector3.new(1, 1, 1)
        m.Parent = leg
        leg.Transparency = 0
    end)
end

-- ===================== Barra de ult personalizada (cor e texto) =====================
local function ubColor()
    return Color3.fromRGB(CFG.V3_UBR or 170, CFG.V3_UBG or 90, CFG.V3_UBB or 255)
end
local UB_DEFAULT = Color3.fromRGB(255, 87, 87)
local function ubApply(on)
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    if not pg then return end
    local col = on and ubColor() or UB_DEFAULT
    local bar = pg:FindFirstChild("Bar")
    local mh = bar and bar:FindFirstChild("MagicHealth")
    if mh then
        local img = mh:FindFirstChild("Health") and mh.Health:FindFirstChild("Bar") and mh.Health.Bar:FindFirstChild("Bar")
        if img then pcall(function() img.ImageColor3 = col end) end
        local lbl = mh:FindFirstChild("TextLabel")
        if lbl then
            local txt = tostring(CFG.V3_UBText or "")
            pcall(function()
                if on and txt ~= "" then lbl.Text = txt
                else lbl.Text = (LP.Character and LP.Character:GetAttribute("UltimateName")) or "Other" end
            end)
        end
        local cdh = mh:FindFirstChild("cdholder")
        if cdh then
            for _, c in ipairs(cdh:GetChildren()) do
                local f = c:FindFirstChild("template") and c.template:FindFirstChild("Fill")
                if f then pcall(function() f.BackgroundColor3 = col end) end
            end
        end
    end
    local hb = pg:FindFirstChild("Hotbar")
    hb = hb and hb:FindFirstChild("Backpack") and hb.Backpack:FindFirstChild("Hotbar")
    if hb then
        for i = 1, 4 do
            local slot = hb:FindFirstChild(tostring(i))
            local base = slot and slot:FindFirstChild("Base")
            local cd = base and base:FindFirstChild("Cooldown")
            if cd then pcall(function() cd.BackgroundColor3 = col end) end
        end
    end
end
function S.refreshUltBar() if CFG.V3_UltBar then pcall(ubApply, true) end end
function S.setUltBar(on)
    CFG.V3_UltBar = on and true or false
    unbind("ub_loop") unbind("ub_char")
    if not on then pcall(ubApply, false) return end
    pcall(ubApply, true)
    -- barras e cooldowns são recriados a todo momento: reaplica em ritmo leve
    local acc = 0
    conns.ub_loop = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.4 then return end
        acc = 0
        pcall(ubApply, true)
    end)
    conns.ub_char = LP.CharacterAdded:Connect(function() task.wait(1) pcall(ubApply, true) end)
end

-- ===================== True Down Slam =====================
-- pula (tirando o NoJump), sobe a 35 de velocidade e segura/solta o M1 em seguida
function S.trueDownSlam()
    local c, h, r = LP.Character, hum(), root()
    if not c or not h or not r then return false end
    local nj = c:FindFirstChild("NoJump")
    if nj then pcall(function() nj:Destroy() end) end
    h:ChangeState(Enum.HumanoidStateType.Jumping)
    task.wait(0.01)
    local v = r.AssemblyLinearVelocity
    r.AssemblyLinearVelocity = Vector3.new(v.X, 35, v.Z)
    local rem = c:FindFirstChild("Communicate")
    if rem and rem:IsA("RemoteEvent") then
        task.wait()
        pcall(function() rem:FireServer({Goal = "LeftClick"}) end)
        task.wait()
        pcall(function() rem:FireServer({Goal = "LeftClickRelease"}) end)
    else
        K.m1()
    end
    return true
end
-- automático: ao tocar a animação do M1 escolhida (padrão: a do 2º M1; confira no jogo)
local tdsLast = 0
function S.setTDSAuto(on)
    CFG.V3_TDSAuto = on and true or false
    if not on then unbind("tds") unbind("tds_a") return end
    perCharacter("tds", function(char, h)
        if conns.tds_a then conns.tds_a:Disconnect() end
        conns.tds_a = h.AnimationPlayed:Connect(function(track)
            local id = K.animIdOf(track)
            if id and id == tostring(CFG.V3_TDSAnim or "10469630950") and tick() - tdsLast > 0.8 then
                tdsLast = tick()
                task.spawn(S.trueDownSlam)
            end
        end)
    end)
end

-- ===================== Sem fadiga =====================
-- o jogo lê o atributo NoFatigue do Workspace
function S.setNoFatigue(on)
    CFG.V3_NoFatigue = on and true or false
    unbind("nofat")
    pcall(function() WS:SetAttribute("NoFatigue", on and true or nil) end)
    if not on then return end
    local acc = 0
    conns.nofat = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.5 then return end
        acc = 0
        pcall(function() WS:SetAttribute("NoFatigue", true) end)
    end)
end

-- ===================== Emote Dash =====================
-- tipo: "Straight" (reto), "Right", "Left". Segura a direção, pula, dá o dash e corta o impulso depois do atraso.
local EDASH_ANIMS = {"10479335397", "10480793962", "10480796021"}
local function tap(kc) K.keyDown(kc) task.wait(0.01) K.keyUp(kc) end
function S.emoteDash()
    local h, r = hum(), root()
    if not h or not r then return false end
    local kind = CFG.V3_EDType or "Straight"
    tap(Enum.KeyCode.W) tap(Enum.KeyCode.S)
    if kind == "Straight" then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(-90), 0) end
    local held = (kind == "Left") and Enum.KeyCode.A or Enum.KeyCode.D
    K.keyDown(held)
    h:ChangeState(Enum.HumanoidStateType.Jumping)
    task.wait(0.005)
    K.keyDown(K.KEYS.Dash) task.wait(0.02) K.keyUp(K.KEYS.Dash)
    task.wait(tonumber(CFG.V3_EDDelay) or 0.05)
    r = root()
    local dv = r and r:FindFirstChild("dodgevelocity")
    if dv then
        pcall(function() dv:Destroy() end)
        for _, t in ipairs(h:GetPlayingAnimationTracks()) do
            local id = K.animIdOf(t)
            for _, a in ipairs(EDASH_ANIMS) do if id == a then pcall(function() t:Stop() end) end end
        end
    end
    tap(Enum.KeyCode.D) tap(Enum.KeyCode.A)
    K.keyUp(held)
    r = root()
    if r and kind == "Straight" then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(90), 0) end
    return true
end

-- ===================== Matar todos (rodízio rápido) =====================
-- Vai atrás de cada jogador vivo, bate em rajada e troca de alvo quando ele morre ou resiste demais.
-- O dano em si é decidido pelo servidor: o que o hub controla é a velocidade da troca e a rajada por frame.
local ka = {target = nil, since = 0, skip = {}}
local function kaValid(p)
    if not p or not p.Parent or not p.Character then return false end
    local h = p.Character:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0 and p.Character:FindFirstChild("HumanoidRootPart") ~= nil
end
local function kaPick()
    local me = root()
    local best, bd
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and kaValid(p) and (ka.skip[p] or 0) < tick() and not p.Character:FindFirstChildOfClass("ForceField") then
            local d = me and (p.Character.HumanoidRootPart.Position - me.Position).Magnitude or 0
            if not bd or d < bd then best, bd = p, d end
        end
    end
    return best
end
function S.setKillAll(on)
    CFG.V3_KillAll = on and true or false
    unbind("killall")
    ka.target = nil
    if not on then return end
    conns.killall = RS.Heartbeat:Connect(function()
        local r, h = root(), hum()
        if not r or not h or h.Health <= 0 then return end
        local t = ka.target
        if not kaValid(t) or t.Character:FindFirstChildOfClass("ForceField") then
            ka.target, ka.since = kaPick(), tick()
            t = ka.target
        elseif tick() - ka.since > (CFG.V3_KAMax or 2.5) then
            ka.skip[t] = tick() + 6 -- resistiu demais: deixa para depois
            ka.target, ka.since = kaPick(), tick()
            t = ka.target
        end
        if not t then return end
        local tr = t.Character.HumanoidRootPart
        local pos = (tr.CFrame * CFrame.new(0, 0, CFG.V3_KABehind or 3)).Position
        r.CFrame = CFrame.lookAt(pos, Vector3.new(tr.Position.X, pos.Y, tr.Position.Z))
        r.AssemblyLinearVelocity = Vector3.zero
        for _ = 1, math.max(1, math.floor(CFG.V3_KABurst or 3)) do K.m1() end
        if K.rotateSkill then pcall(K.rotateSkill) end
    end)
end

-- ===================== Tela preta (FPS máximo) =====================
-- desliga a renderização 3D: o jogo continua rodando, só a imagem some. Ideal para aparelho fraco.
function S.setBlackScreen(on)
    CFG.V3_BlackScreen = on and true or false
    pcall(function() RS:Set3dRenderingEnabled(not on) end)
end

-- ===================== Desbloquear tudo (só no seu cliente) =====================
-- Passes/itens/emotes/cosméticos reais são do servidor: aqui o cliente passa a ver tudo como seu
-- (consultas de gamepass/asset respondem "sim", valores/atributos de posse viram verdadeiros,
-- cadeados da interface somem). Não entrega nada que o servidor não libere.
local OWN_WORDS = {"own", "unlock", "has", "purchas", "bought", "equipped_ok", "gamepass", "vip", "premium"}
local ITEM_WORDS = {"emote", "cosmetic", "skin", "aura", "outfit", "accessor", "pass", "trail", "title", "inventory"}
local function hasWord(name, list)
    name = string.lower(name)
    for _, w in ipairs(list) do if string.find(name, w, 1, true) then return true end end
    return false
end
local unlockHooked = false
local function hookOwnership()
    if unlockHooked or typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then return end
    unlockHooked = true
    local MPS = game:GetService("MarketplaceService")
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        if CFG.V3_UnlockAll and self == MPS then
            local m = getnamecallmethod()
            if m == "UserOwnsGamePassAsync" or m == "PlayerOwnsAsset" or m == "PlayerOwnsBundle" then return true end
        end
        return old(self, ...)
    end)
end
function S.unlockScan()
    local n = 0
    local function fixValue(v)
        if v:IsA("BoolValue") and v.Value == false and (hasWord(v.Name, OWN_WORDS) or hasWord(v.Parent and v.Parent.Name or "", ITEM_WORDS)) then
            pcall(function() v.Value = true end) n = n + 1
        end
    end
    for _, holder in ipairs({LP, LP.Character}) do
        if holder then
            for name, val in pairs(holder:GetAttributes()) do
                if val == false and hasWord(name, OWN_WORDS) then
                    pcall(function() holder:SetAttribute(name, true) end) n = n + 1
                end
            end
            for _, d in ipairs(holder:GetDescendants()) do pcall(fixValue, d) end
        end
    end
    local pg = LP:FindFirstChildOfClass("PlayerGui")
    if pg then
        for _, d in ipairs(pg:GetDescendants()) do
            local nm = string.lower(d.Name)
            if (nm == "lock" or nm == "locked" or nm == "lockicon" or nm == "locker" or nm == "padlock") and d:IsA("GuiObject") and d.Visible then
                pcall(function() d.Visible = false end) n = n + 1
            end
        end
    end
    return n
end
function S.setUnlockAll(on)
    CFG.V3_UnlockAll = on and true or false
    unbind("unlock")
    if not on then return end
    hookOwnership()
    local n = S.unlockScan()
    K.notify(L2("Desbloquear tudo", "Unlock all"), L2("Cliente liberado (" .. n .. " itens/cadeados). O servidor decide o que realmente funciona.", "Client unlocked (" .. n .. " items/locks). The server decides what really works."), 5)
    local acc = 0
    conns.unlock = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 2 then return end
        acc = 0
        pcall(S.unlockScan)
    end)
end

-- ===================== Escudo do vazio (imunidade, sem teleportar) =====================
-- Em vez de te levar de volta ao chão, coloca um piso invisível grosso logo acima da altura em que o servidor
-- apaga as peças, seguindo você na horizontal. Se você cair no vazio, para em cima dele e continua vivo, no lugar.
function S.setVoidShield(on)
    CFG.V3_VoidShield = on and true or false
    unbind("vshield")
    pcall(function() if conns.vshield_p then conns.vshield_p:Destroy() end end)
    conns.vshield_p = nil
    if not on then return end
    local p = Instance.new("Part")
    p.Name = "KV_" .. tostring(math.random(1e6))
    p.Anchored = true p.CanCollide = true p.CanQuery = false p.CanTouch = false
    p.Transparency = 1
    p.Size = Vector3.new(120, 24, 120)
    p.Parent = WS
    conns.vshield_p = p
    conns.vshield = RS.Heartbeat:Connect(function()
        local r = root()
        if not r or not p.Parent then return end
        local topY = K.realVoidHeight() + (tonumber(CFG.V3_ShieldGap) or 35)
        p.CanCollide = not K.voidTrapActive
        p.CFrame = CFrame.new(r.Position.X, topY - 12, r.Position.Z)
        -- caiu mais fundo do que o piso (queda muito rápida): devolve ao topo dele sem mexer na horizontal
        if r.Position.Y < topY - 20 and r.Position.Y > topY - 400 and not K.voidTrapActive then
            r.AssemblyLinearVelocity = Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z)
            r.CFrame = CFrame.new(r.Position.X, topY + 3, r.Position.Z) * (r.CFrame - r.CFrame.Position)
        end
    end)
end

-- ===================== PREMIUM: radar de inimigos + painel do mais próximo =====================
local radarGui
local function radarDestroy()
    if radarGui then pcall(function() radarGui:Destroy() end) radarGui = nil end
end
function S.setRadar(on)
    if on and not K.canUse("PREMIUM") then return end
    CFG.V3_Radar = on and true or false
    unbind("radar")
    radarDestroy()
    if not on then return end
    local sg = Instance.new("ScreenGui")
    sg.Name = "KovakRadar" sg.ResetOnSpawn = false sg.DisplayOrder = 20
    sg.Parent = K.getGuiParent()
    radarGui = sg
    local size = math.clamp(tonumber(CFG.V3_RadarSize) or 150, 100, 260)
    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(size, size) f.Position = UDim2.new(0, 16, 0.5, -size / 2)
    f.BackgroundColor3 = Color3.fromRGB(14, 9, 28) f.BackgroundTransparency = 0.3 f.Parent = sg
    Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
    local st = Instance.new("UIStroke", f) st.Thickness = 2 st.Color = Color3.fromRGB(139, 92, 246)
    for _, d in ipairs({{UDim2.new(0.5, 0, 0, 0), UDim2.new(0, 1, 1, 0)}, {UDim2.new(0, 0, 0.5, 0), UDim2.new(1, 0, 0, 1)}}) do
        local l = Instance.new("Frame") l.Position = d[1] l.Size = d[2] l.BorderSizePixel = 0
        l.BackgroundColor3 = Color3.fromRGB(139, 92, 246) l.BackgroundTransparency = 0.7 l.Parent = f
    end
    local ring = Instance.new("Frame")
    ring.AnchorPoint = Vector2.new(0.5, 0.5) ring.Position = UDim2.fromScale(0.5, 0.5) ring.Size = UDim2.fromScale(0.5, 0.5)
    ring.BackgroundTransparency = 1 ring.Parent = f
    Instance.new("UICorner", ring).CornerRadius = UDim.new(1, 0)
    local rs = Instance.new("UIStroke", ring) rs.Thickness = 1 rs.Color = Color3.fromRGB(139, 92, 246) rs.Transparency = 0.6
    local me = Instance.new("Frame")
    me.AnchorPoint = Vector2.new(0.5, 0.5) me.Position = UDim2.fromScale(0.5, 0.5) me.Size = UDim2.fromOffset(8, 8)
    me.BackgroundColor3 = Color3.fromRGB(34, 211, 166) me.BorderSizePixel = 0 me.Rotation = 45 me.Parent = f

    local panel = Instance.new("TextLabel")
    panel.Position = UDim2.new(0, 0, 1, 8) panel.Size = UDim2.new(1, 0, 0, 40)
    panel.BackgroundColor3 = Color3.fromRGB(14, 9, 28) panel.BackgroundTransparency = 0.3
    panel.TextColor3 = Color3.new(1, 1, 1) panel.Font = Enum.Font.GothamBold panel.TextSize = 12 panel.TextWrapped = true
    panel.Text = "-" panel.Parent = f
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)
    local bar = Instance.new("Frame")
    bar.Position = UDim2.new(0, 8, 1, -8) bar.Size = UDim2.new(1, -16, 0, 4) bar.BorderSizePixel = 0
    bar.BackgroundColor3 = Color3.fromRGB(34, 211, 166) bar.Parent = panel

    local dots, acc = {}, 0
    conns.radar = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.05 then return end
        acc = 0
        local r, cam = root(), WS.CurrentCamera
        if not r or not cam then return end
        local range = math.max(30, tonumber(CFG.V3_RadarRange) or 120)
        local look = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
        if look.Magnitude < 0.01 then return end
        look = look.Unit
        local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
        if right.Magnitude < 0.01 then return end
        right = right.Unit
        local seen, nearest, nd = {}, nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            local c = p ~= LP and p.Character
            local pr = c and c:FindFirstChild("HumanoidRootPart")
            local ph = c and c:FindFirstChildOfClass("Humanoid")
            if pr and ph and ph.Health > 0 then
                local rel = pr.Position - r.Position
                local dist = rel.Magnitude
                if dist < nd then nearest, nd = p, dist end
                local x, y = rel:Dot(right) / range, -rel:Dot(look) / range
                local m = math.sqrt(x * x + y * y)
                local edge = m > 1
                if edge then x, y = x / m, y / m end
                local d = dots[p]
                if not d then
                    d = Instance.new("Frame")
                    d.AnchorPoint = Vector2.new(0.5, 0.5) d.Size = UDim2.fromOffset(8, 8) d.BorderSizePixel = 0
                    Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
                    d.Parent = f
                    dots[p] = d
                end
                d.Position = UDim2.new(0.5 + x * 0.47, 0, 0.5 + y * 0.47, 0)
                d.BackgroundColor3 = dist < 25 and Color3.fromRGB(255, 70, 90) or Color3.fromRGB(255, 190, 60)
                d.BackgroundTransparency = edge and 0.55 or 0
                seen[p] = true
            end
        end
        for p, d in pairs(dots) do
            if not seen[p] then d:Destroy() dots[p] = nil end
        end
        if nearest then
            local h = nearest.Character:FindFirstChildOfClass("Humanoid")
            local pct = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
            panel.Text = string.format("%s  |  %d studs\n", nearest.Name, nd)
            bar.Size = UDim2.new(pct * 1, -16 * pct, 0, 4)
            bar.BackgroundColor3 = Color3.fromRGB(255 * (1 - pct), 211 * pct + 40, 90)
        else
            panel.Text = "-"
            bar.Size = UDim2.new(0, 0, 0, 4)
        end
    end)
end

-- ===================== PREMIUM: pontos salvos =====================
-- salva posições com nome (ficam na config) e volta a elas com um toque. Formato: nome|x,y,z;nome|x,y,z
local function wpRead()
    local out = {}
    for entry in string.gmatch(tostring(CFG.V3_Waypoints or ""), "[^;]+") do
        local n, x, y, z = string.match(entry, "^(.-)|(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)$")
        if n then table.insert(out, {name = n, pos = Vector3.new(tonumber(x), tonumber(y), tonumber(z))}) end
    end
    return out
end
local function wpWrite(list)
    local parts = {}
    for _, w in ipairs(list) do
        table.insert(parts, string.format("%s|%.1f,%.1f,%.1f", w.name, w.pos.X, w.pos.Y, w.pos.Z))
    end
    CFG.V3_Waypoints = table.concat(parts, ";")
    if K.saveConfig then pcall(K.saveConfig) end
end
function S.wpNames()
    local out = {}
    for _, w in ipairs(wpRead()) do table.insert(out, w.name) end
    return out
end
function S.wpSave(name)
    name = tostring(name or ""):gsub("[;|]", ""):sub(1, 24)
    local r = root()
    if name == "" or not r then return false end
    local list, found = wpRead(), false
    for _, w in ipairs(list) do if w.name == name then w.pos = r.Position found = true end end
    if not found then table.insert(list, {name = name, pos = r.Position}) end
    wpWrite(list)
    return true
end
function S.wpGo(name)
    for _, w in ipairs(wpRead()) do
        if w.name == name then
            K.safeTeleport(CFrame.new(w.pos + Vector3.new(0, 3, 0)))
            return true
        end
    end
    return false
end
function S.wpDelete(name)
    local list, out = wpRead(), {}
    for _, w in ipairs(list) do if w.name ~= name then table.insert(out, w) end end
    wpWrite(out)
end

function S.stopAll()
    S.setTechHelper(false) S.setNoBlockSlow(false) S.setInstantSide(false)
    S.setInvisM1(false) S.setNoBarrage(false) S.setUpsideDown(false) S.setHeadless(false)
    S.setKorblox(false) S.setUltBar(false) S.setTDSAuto(false) S.setNoFatigue(false) S.setKillAll(false) S.setBlackScreen(false) S.setUnlockAll(false) S.setVoidShield(false) S.setRadar(false)
end
