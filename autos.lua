-- Kovak HUB V3 - autos
-- Automatismos de golpe que reagem à SUA animação: DashClip, Hunter Surf, Lethal Dunk, M1 Catch, Upper Grasp.
-- Todos usam o Humanoid do seu personagem; nada foi testado dentro do Roblox.

local K = shared.Kovak
local S = {}
K.mods.autos = S

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local DEFAULTS = {
    AU_DashClip = false, AU_ClipTime = 0.55,
    AU_Surf = false, AU_SurfDist = 50,
    AU_Dunk = false, AU_DunkUp = 70, AU_DunkDelay = 1,
    AU_M1Catch = false, AU_CatchRange = 8,
    AU_Grasp = false, AU_GraspRange = 28, AU_GraspUp = 5, AU_GraspTool = "Hunterzzzzz's Grasp",
    AU_SurfIDs = "", AU_DunkIDs = "", AU_GraspIDs = "", AU_ClipIDs = "", AU_CatchGap = 0.4,
}
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end
pcall(K.loadConfig)

local conns = {}
local function bind(name, signal, fn)
    if conns[name] then conns[name]:Disconnect() end
    conns[name] = signal:Connect(fn)
end
local function unbind(name)
    if conns[name] then conns[name]:Disconnect() conns[name] = nil end
end

-- escuta animações do próprio personagem (reata ao respawn)
local function ownAnim(name, ids, fn)
    unbind(name) unbind(name .. "_c")
    local function hook(c)
        local h = c:WaitForChild("Humanoid", 5)
        if not h then return end
        bind(name, h.AnimationPlayed, function(track)
            local id = K.animIdOf(track)
            if id and ids[id] then fn(id, track) end
        end)
    end
    if LP.Character then task.spawn(hook, LP.Character) end
    bind(name .. "_c", LP.CharacterAdded, function(c) task.wait(0.5) hook(c) end)
end

local function nearest(range)
    local me = K.getRoot()
    if not me then return nil end
    local best, bd
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            local r = p.Character:FindFirstChild("HumanoidRootPart")
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if r and h and h.Health > 0 then
                local d = (r.Position - me.Position).Magnitude
                if d <= range and (not bd or d < bd) then best, bd = r, d end
            end
        end
    end
    return best, bd
end

local function L2(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end

-- IDs de gatilho: os de fábrica + os que você aprendeu (texto separado por vírgula na config)
local DEFAULT_IDS = {
    surf = {"12309835105"},
    dunk = {"12296113986", "10503381238"},
    grasp = {"10480796021", "10480793962", "10491993682"},
    clip = {"10479335397"},
}
local KEY_OF = {surf = "AU_SurfIDs", dunk = "AU_DunkIDs", grasp = "AU_GraspIDs", clip = "AU_ClipIDs"}
local function idSet(kind)
    local set = {}
    for _, id in ipairs(DEFAULT_IDS[kind] or {}) do set[id] = true end
    for id in tostring(CFG[KEY_OF[kind]] or ""):gmatch("%d+") do set[id] = true end
    return set
end
function S.learned(kind)
    local t = {}
    for id in tostring(CFG[KEY_OF[kind]] or ""):gmatch("%d+") do t[#t + 1] = id end
    return t
end
function S.clearLearned(kind)
    CFG[KEY_OF[kind]] = ""
    pcall(K.saveConfig)
end

-- aprende o gatilho: o próximo golpe que o seu personagem fizer vira o gatilho
local learnRefresh = {surf = "setSurf", dunk = "setDunk", grasp = "setGrasp", clip = "setDashClip"}
function S.learn(kind)
    if not KEY_OF[kind] then return false end
    return K.captureAnim(8, function(id)
        if not id then
            K.notify("Auto", L2("Nenhuma animação detectada.", "No animation detected."), 3)
            return
        end
        local cur = CFG[KEY_OF[kind]] or ""
        if not cur:find(id, 1, true) then CFG[KEY_OF[kind]] = (cur ~= "" and (cur .. ",") or "") .. id end
        pcall(K.saveConfig)
        K.notify("Auto", L2("Gatilho aprendido: ", "Trigger learned: ") .. id, 4)
        local fn = S[learnRefresh[kind]]
        local cfgKey = ({surf = "AU_Surf", dunk = "AU_Dunk", grasp = "AU_Grasp", clip = "AU_DashClip"})[kind]
        if fn and CFG[cfgKey] then fn(true) end
    end)
end

-- dash detectado (qualquer origem): chama fn uma vez a cada dash
local function onDash(name, fn)
    unbind(name)
    local last = K.dashLastOK or 0
    bind(name, RS.Heartbeat, function()
        local cur = K.dashLastOK or 0
        if cur ~= last then
            last = cur
            fn()
        end
    end)
end

-- ===== DashClip: depois do dash, atravessa os personagens por alguns instantes =====
local clipOrig = setmetatable({}, {__mode = "k"})
local clipToken = 0
local function clipOn()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            for _, d in ipairs(p.Character:GetDescendants()) do
                if d:IsA("BasePart") then
                    if clipOrig[d] == nil then clipOrig[d] = d.CanCollide end
                    d.CanCollide = false
                end
            end
        end
    end
end
local function clipOff()
    for part, was in pairs(clipOrig) do
        if part and part.Parent then pcall(function() part.CanCollide = was end) end
        clipOrig[part] = nil
    end
end
local function startClip()
    clipToken = clipToken + 1
    local t = clipToken
    bind("clip_hb", RS.Stepped, clipOn)
    task.delay(CFG.AU_ClipTime, function()
        if t ~= clipToken then return end
        unbind("clip_hb")
        clipOff()
    end)
end
function S.setDashClip(on)
    CFG.AU_DashClip = on
    unbind("clip") unbind("clip_c") unbind("clip_hb") unbind("clip_dash")
    clipToken = clipToken + 1
    clipOff()
    if K.closePanel and not on then K.closePanel("au_clip") end
    if not on then return end
    onDash("clip_dash", startClip)
    ownAnim("clip", idSet("clip"), startClip)
    if K.panel then K.panel("au_clip", "DashClip", S.panelFields("clip"), {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "AU_DashClip"}, false) end S.setDashClip(false) end}) end
end

-- ===== Hunter Surf: na animação do surf, espera um pouco e desliza para frente =====
local surfBusy = false
function S.setSurf(on)
    CFG.AU_Surf = on
    unbind("surf") unbind("surf_c")
    if K.closePanel and not on then K.closePanel("au_surf") end
    if not on then return end
    ownAnim("surf", idSet("surf"), function()
        if surfBusy then return end
        surfBusy = true
        task.delay(0.6, function()
            local r = K.getRoot()
            if r then
                local tw = game:GetService("TweenService"):Create(r, TweenInfo.new(0.78), {CFrame = r.CFrame + r.CFrame.LookVector * CFG.AU_SurfDist})
                tw:Play()
                tw.Completed:Wait()
            end
            task.wait(1.5)
            surfBusy = false
        end)
    end)
    if K.panel then K.panel("au_surf", "Hunter Surf", S.panelFields("surf"), {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "AU_Surf"}, false) end S.setSurf(false) end}) end
end

-- ===== Lethal Dunk: no golpe de queda do Lethal Whirlwind, sobe antes de cair =====
function S.setDunk(on)
    CFG.AU_Dunk = on
    unbind("dunk") unbind("dunk_c")
    if K.closePanel and not on then K.closePanel("au_dunk") end
    if not on then return end
    ownAnim("dunk", idSet("dunk"), function()
        task.delay(CFG.AU_DunkDelay, function()
            local r = K.getRoot()
            if r then
                r.CFrame = r.CFrame + Vector3.new(0, CFG.AU_DunkUp, 0)
                r.AssemblyLinearVelocity = Vector3.zero
            end
        end)
    end)
    if K.panel then K.panel("au_dunk", "Lethal Dunk", S.panelFields("dunk"), {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "AU_Dunk"}, false) end S.setDunk(false) end}) end
end

-- ===== M1 Catch: quando alguém entra na sua frente, bate sozinho =====
function S.setM1Catch(on)
    CFG.AU_M1Catch = on
    unbind("catch")
    if K.closePanel and not on then K.closePanel("au_catch") end
    if not on then return end
    local acc, lastHit, armed = 0, 0, true
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    bind("catch", RS.Heartbeat, function(dt)
        if not CFG.AU_M1Catch then return end
        acc = acc + dt
        if acc < 0.05 then return end
        acc = 0
        local me = K.getRoot()
        local char = LP.Character
        local hum = K.getHum()
        if not me or not char or not hum or hum.Health <= 0 then return end
        -- não bate se estiver defendendo, travado ou atordoado
        if char:GetAttribute("Blocking") or char:FindFirstChild("Freeze") or char:FindFirstChild("Stunned") then return end
        local er = nearest(CFG.AU_CatchRange or 8)
        local front = false
        if er then
            local dir = er.Position - me.Position
            if dir.Magnitude > 0.1 and me.CFrame.LookVector:Dot(dir.Unit) > 0.35 then
                -- sem parede no meio
                rp.FilterDescendantsInstances = {char, er.Parent}
                front = WS:Raycast(me.Position, dir, rp) == nil
            end
        end
        if not front then armed = true return end
        local gap = CFG.AU_CatchGap or 0.4
        -- bate de novo enquanto o inimigo continuar na frente (antes só batia uma vez por entrada)
        if tick() - lastHit >= gap and (armed or CFG.AU_CatchRepeat ~= false) then
            armed = false
            lastHit = tick()
            K.m1()
        end
    end)
    if K.panel then K.panel("au_catch", "M1 Catch", S.panelFields("catch"), {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "AU_M1Catch"}, false) end S.setM1Catch(false) end}) end
end

-- ===== Upper Grasp: ao dar o dash, vai para cima do alvo e usa a ferramenta de agarrar =====
local graspLast = 0
local function findGraspTool()
    local want = tostring(CFG.AU_GraspTool or "")
    for _, holder in ipairs({LP:FindFirstChildOfClass("Backpack"), LP.Character}) do
        if holder then
            for _, t in ipairs(holder:GetChildren()) do
                if t:IsA("Tool") and (t.Name == want or t.Name:lower():find("grasp", 1, true)) then return t.Name end
            end
        end
    end
    return want
end
local function doGrasp()
    if tick() - graspLast < 1.2 then return end
    local er = nearest(CFG.AU_GraspRange)
    if not er then return end
    graspLast = tick()
    task.delay(0.08, function()
        local me = K.getRoot()
        if not me or not er.Parent then return end
        me.CFrame = CFrame.new(er.Position + Vector3.new(0, CFG.AU_GraspUp, 0))
        me.AssemblyLinearVelocity = Vector3.zero
        local name = findGraspTool()
        if not K.useTool(name) then K.notify("Upper Grasp", L2("Ferramenta não encontrada: ", "Tool not found: ") .. name, 3) end
    end)
end
function S.setGrasp(on)
    CFG.AU_Grasp = on
    unbind("grasp") unbind("grasp_c") unbind("grasp_dash")
    if K.closePanel and not on then K.closePanel("au_grasp") end
    if not on then return end
    onDash("grasp_dash", doGrasp)
    ownAnim("grasp", idSet("grasp"), doGrasp)
    if K.panel then K.panel("au_grasp", "Upper Grasp", S.panelFields("grasp"), {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "AU_Grasp"}, false) end S.setGrasp(false) end}) end
end

-- ===== mini painéis =====
function S.panelFields(kind)
    local function sl(key, pt, en, mn, mx, st)
        return {label = L2(pt, en), min = mn, max = mx, step = st, get = function() return CFG[key] end, set = function(v) CFG[key] = v end}
    end
    local f = {}
    if kind == "clip" then
        f[#f + 1] = sl("AU_ClipTime", "Duração (s)", "Duration (s)", 0.2, 1.5, 0.05)
    elseif kind == "surf" then
        f[#f + 1] = sl("AU_SurfDist", "Distância", "Distance", 20, 100, 1)
    elseif kind == "dunk" then
        f[#f + 1] = sl("AU_DunkUp", "Altura", "Height", 20, 150, 1)
        f[#f + 1] = sl("AU_DunkDelay", "Espera (s)", "Delay (s)", 0.2, 2.5, 0.05)
    elseif kind == "catch" then
        f[#f + 1] = sl("AU_CatchRange", "Alcance", "Range", 4, 20, 1)
        f[#f + 1] = sl("AU_CatchGap", "Intervalo (s)", "Gap (s)", 0.1, 1.5, 0.05)
    elseif kind == "grasp" then
        f[#f + 1] = sl("AU_GraspRange", "Alcance", "Range", 10, 60, 1)
        f[#f + 1] = sl("AU_GraspUp", "Altura sobre o alvo", "Height over target", 2, 12, 0.5)
    end
    if KEY_OF[kind] then
        f[#f + 1] = {label = L2("Aprender gatilho (faça o golpe)", "Learn trigger (do the move)"), button = true, fn = function() S.learn(kind) end}
        f[#f + 1] = {label = L2("Apagar gatilhos aprendidos", "Clear learned triggers"), button = true, color = Color3.fromRGB(239, 68, 68), fn = function()
            S.clearLearned(kind)
            K.notify("Auto", L2("Gatilhos aprendidos apagados.", "Learned triggers cleared."), 3)
        end}
    end
    return f
end

S.FEATURES = {
    {"AU_DashClip", "DashClip (atravessar após o dash)", "DashClip (pass through after dash)", S.setDashClip, "Depois de qualquer dash seu, ignora a colisão com personagens por alguns instantes."},
    {"AU_Surf", "Hunter Surf automático", "Auto Hunter Surf", S.setSurf, "Na animação do surf, espera 0,6 s e desliza para frente. Use 'Aprender gatilho' no mini painel se não disparar."},
    {"AU_Dunk", "Lethal Dunk automático", "Auto Lethal Dunk", S.setDunk, "Na animação do Lethal Whirlwind, sobe antes de cair. Aprenda o gatilho se o seu golpe for outro."},
    {"AU_M1Catch", "M1 Catch", "M1 Catch", S.setM1Catch, "Quando alguém entra na sua frente (sem parede no meio), dá M1 sozinho; repete enquanto ele ficar lá. Não bate se você estiver defendendo ou atordoado."},
    {"AU_Grasp", "Upper Grasp", "Upper Grasp", S.setGrasp, "Ao dar o dash, vai para cima do alvo mais próximo e usa a ferramenta de agarrar (acha sozinha a que tiver 'grasp' no nome)."},
}
S.SLIDERS = {
    {"AU_ClipTime", "DashClip: duração (s)", "DashClip: time (s)", 0.2, 1.5, 0.05},
    {"AU_SurfDist", "Surf: distância", "Surf: distance", 20, 100, 1},
    {"AU_DunkUp", "Dunk: altura", "Dunk: height", 20, 150, 1},
    {"AU_DunkDelay", "Dunk: espera (s)", "Dunk: delay (s)", 0.2, 2.5, 0.05},
    {"AU_CatchRange", "M1 Catch: alcance", "M1 Catch: range", 4, 20, 1},
    {"AU_GraspRange", "Grasp: alcance", "Grasp: range", 10, 60, 1},
    {"AU_GraspUp", "Grasp: altura sobre o alvo", "Grasp: height over target", 2, 12, 0.5},
}

function S.reapply()
    for _, f in ipairs(S.FEATURES) do if CFG[f[1]] then pcall(f[4], true) end end
end
function S.stopAll()
    for _, f in ipairs(S.FEATURES) do pcall(f[4], false) end
    for n in pairs(conns) do unbind(n) end
    clipOff()
end
