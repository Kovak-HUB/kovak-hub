-- Kovak HUB V3 - utech (techs de uppercut / lethal / twisted, motor parametrizado)
-- Todas seguem a mesma ideia: sua animação de gatilho toca -> espera -> dash -> pulo (velocidade Y) -> câmera
-- gira/segue o alvo -> opcionalmente cola no inimigo. Cada tech é uma combinação desses passos com tempos editáveis.
-- Nada foi testado dentro do Roblox; os tempos iniciais vêm de testes de outros jogadores e podem precisar de ajuste.

local K = shared.Kovak
local S = {}
K.mods.utech = S

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local function L2(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end

local LETHAL_ANIMS = {["12296113986"] = true, ["10503381238"] = true}
local M4_ANIM = "13294471966"

S.PRESETS = {
    meow = {label = "Meow (grudar no alvo)", en = "Meow (stick to target)", trig = "upper", start = 0.3, dash = true, attach = 1, attachDur = 0.3},
    meow2 = {label = "Meow v2 (grudar por cima)", en = "Meow v2 (stick above)", trig = "upper", start = 0.3, dash = true, attach = 3, attachDur = 0.3},
    king = {home = 0.35, label = "King (pula e vira a câmera)", en = "King (jump and flip cam)", trig = "upper", start = 0.3, dash = true, jump = 50, flip = 0.2},
    oreo = {home = 0.35, label = "Oreo (pulo + câmera segue)", en = "Oreo (jump + cam follow)", trig = "upper", start = 0.3, dash = true, jump = 54, camAfter = 0.5, camSpeed = 1, camDur = 0.2},
    kakyo = {home = 0.35, label = "Kakyo (pulo + câmera rápida)", en = "Kakyo (jump + fast cam)", trig = "upper", start = 0.3, dash = false, jump = 40, camAfter = 0, camSpeed = 4, camDur = 0.3},
    kitty = {home = 0.35, label = "Kitty (pulo cedo + flip)", en = "Kitty (early jump + flip)", trig = "upper", start = 0.3, jumpAt = 0.1, dash = true, jump = 60, flip = 0, camAfter = 0.1, camSpeed = 1, camDur = 0.2},
    boomy = {home = 0.35, label = "Boomy (lethal: dash, flip e pulo)", en = "Boomy (lethal: dash, flip, jump)", trig = "lethal", start = 1.7, dash = true, jump = 65, flip = 0, camAfter = 0.1, camSpeed = 3, camDur = 0.3},
    autolethal = {label = "Auto Lethal (pulo, dash e trava no alvo)", en = "Auto Lethal (jump, dash, lock on target)", trig = "lethal", start = 0.1, dash = true, jump = 50, lockWait = 0.09, lockDur = 0.4, lockPrec = 0.35},
    techking = {label = "Tech King (lethal: pulo, dash e vira)", en = "Tech King (lethal: jump, dash, turn)", trig = "lethal", start = 0.35, dash = true, jump = 60, flipPing = 1},
    twisted = {label = "Twisted 4 giros (recua, dash e gira)", en = "Twisted 4-spin (step back, dash, spin)", trig = "m4", start = 0.22, dash = true, back = 6, backTime = 0.22, tw1 = 0, tw2 = 85, tw3 = 179, tw4 = 70, twGap = 0.08, twHold = 0.6},
    solitude = {label = "Solitude (curva em volta do alvo)", en = "Solitude (curve around target)", trig = "lethal", start = 0.285, dash = true, path = 1, pathScale = 0.45, pathTime = 0.45, maxSpeed = 90, cancel = 0.4, lock = 0.1},
    frog = {label = "Frog Jump (teleporta embaixo e sobe)", en = "Frog Jump (drop under, pop up)", trig = "manual", stud1 = -5, smooth1 = 0, delay1 = 0, stud2 = 3.7, smooth2 = 0.34, delay2 = 0, noclipTail = 0.16},
    lee = {label = "Lee (twisted: câmera gira)", en = "Lee (twisted: cam turns)", trig = "m4", start = 0.2, dash = true, turn = -90, turnWait = 0.2, turn2 = 115, turn2Wait = 0.05},
}
S.ORDER = {"meow", "meow2", "king", "oreo", "kakyo", "kitty", "boomy", "autolethal", "techking", "twisted", "solitude", "frog", "lee"}
S.FIELDS = {"start", "jumpAt", "jump", "flip", "camAfter", "camSpeed", "camDur", "attach", "attachDur", "turn", "turnWait", "turn2", "turn2Wait", "home", "back", "backTime", "tw1", "tw2", "tw3", "tw4", "twGap", "twHold", "pathScale", "pathTime", "maxSpeed", "cancel", "lock", "stud1", "smooth1", "delay1", "stud2", "smooth2", "delay2", "noclipTail", "lockWait", "lockDur", "lockPrec"}

local DEFAULTS = {UT_Data = "", UT_Range = 10, UT_CharTurn = true}
for _, k in ipairs(S.ORDER) do DEFAULTS["UT_" .. k] = false DEFAULTS["UT_Ids_" .. k] = "" end
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end
pcall(K.loadConfig)

-- valores editados pelo usuário (sobrepõem os modelos)
local over = {}
do
    local ok, t = pcall(function() return HttpService:JSONDecode(CFG.UT_Data) end)
    if ok and type(t) == "table" then over = t end
end
local function P(key, field)
    local o = over[key]
    if o and o[field] ~= nil then return o[field] end
    return S.PRESETS[key][field]
end
function S.get(key, field) return P(key, field) end
function S.set(key, field, v)
    if not S.PRESETS[key] then return false end
    over[key] = over[key] or {}
    over[key][field] = tonumber(v)
    local ok, js = pcall(function() return HttpService:JSONEncode(over) end)
    if ok then CFG.UT_Data = js pcall(K.saveConfig) end
    return true
end
function S.describe(key)
    local t = {}
    for _, f in ipairs(S.FIELDS) do
        local v = P(key, f)
        if v ~= nil and type(v) ~= "boolean" then t[#t + 1] = f .. "=" .. tostring(v) end
    end
    return table.concat(t, ", ")
end

-- ===================== passos =====================
local function root() return K.getRoot() end

local function jump(h)
    local r = root()
    local hum = K.getHum()
    if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end) end
    if r then
        local v = r.AssemblyLinearVelocity
        r.AssemblyLinearVelocity = Vector3.new(v.X, h, v.Z)
        -- o jogo reaplica velocidade por alguns frames: reforça o impulso curto
        task.spawn(function()
            for _ = 1, 3 do
                RS.Heartbeat:Wait()
                local rr = root()
                if rr and rr.AssemblyLinearVelocity.Y < h * 0.6 then
                    local vv = rr.AssemblyLinearVelocity
                    rr.AssemblyLinearVelocity = Vector3.new(vv.X, h, vv.Z)
                end
            end
        end)
    end
end

-- vira o personagem para o alvo (o dash do jogo vai para onde você está olhando)
local function faceTarget(er)
    local r = root()
    if not r or not er or not er.Parent then return end
    local p = er.Position + er.AssemblyLinearVelocity * 0.08
    local flat = Vector3.new(p.X, r.Position.Y, p.Z)
    if (flat - r.Position).Magnitude > 0.5 then r.CFrame = CFrame.lookAt(r.Position, flat) end
end

-- puxa o personagem para o alvo por alguns instantes (cola nele mesmo no ar)
local function homeTo(er, dur, speed)
    local t0 = tick()
    local c
    c = RS.Heartbeat:Connect(function()
        local r = root()
        if not r or not er or not er.Parent or tick() - t0 >= dur then c:Disconnect() return end
        local d = er.Position - r.Position
        if d.Magnitude > 3 then r.AssemblyLinearVelocity = d.Unit * speed end
    end)
end

-- giro só do personagem (sem câmera e sem Shift Lock): usado no lugar do giro de tela
local function rotChar(deg)
    local r = root()
    if r then r.CFrame = r.CFrame * CFrame.Angles(0, math.rad(-deg), 0) end
end

local function faceFollow(targetRoot, speed, dur)
    local t0 = tick()
    local c
    c = RS.Heartbeat:Connect(function()
        local r = root()
        if not r or not targetRoot or not targetRoot.Parent or tick() - t0 >= dur then c:Disconnect() return end
        local goal = Vector3.new(targetRoot.Position.X, r.Position.Y, targetRoot.Position.Z)
        if (goal - r.Position).Magnitude < 0.5 then return end
        local want = CFrame.lookAt(r.Position, goal)
        r.CFrame = r.CFrame:Lerp(want, math.clamp(speed * 0.5, 0.1, 1))
    end)
end

-- câmera depois do script de câmera do Roblox (RenderStepped solto é sobrescrito)
local camBindId = 0
local function camStepFor(fn)
    camBindId = camBindId + 1
    local name = "KovakUT" .. camBindId
    RS:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 2, function()
        local ok, done = pcall(fn)
        if not ok or done then pcall(function() RS:UnbindFromRenderStep(name) end) end
    end)
end

local function flipCam()
    if CFG.UT_CharTurn ~= false then rotChar(180) return end
    local cam = WS.CurrentCamera
    if not cam then return end
    local n = 0
    camStepFor(function()
        n = n + 1
        local cf = cam.CFrame
        if n == 1 then
            local l = cf.LookVector
            cam.CFrame = CFrame.new(cf.Position, cf.Position + Vector3.new(-l.X, l.Y, -l.Z))
        end
        return n >= 1
    end)
end

local function camFollow(targetRoot, speed, dur)
    if CFG.UT_CharTurn ~= false then faceFollow(targetRoot, speed, dur) return end
    local cam = WS.CurrentCamera
    if not cam or not targetRoot then return end
    local part = targetRoot.Parent and targetRoot.Parent:FindFirstChild("Right Arm") or targetRoot
    local t0 = tick()
    camStepFor(function()
        if not part or not part.Parent or tick() - t0 >= dur then return true end
        local cf = cam.CFrame
        local d = Vector3.new(part.Position.X - cf.Position.X, 0, part.Position.Z - cf.Position.Z)
        if d.Magnitude < 0.01 then return end
        d = d.Unit
        local ty = math.atan2(d.Z, d.X)
        local cy = math.atan2(cf.LookVector.Z, cf.LookVector.X)
        local diff = math.atan2(math.sin(ty - cy), math.cos(ty - cy)) -- menor caminho
        local ny = cy + diff * math.min(1, speed)
        local pitch = math.asin(math.clamp(cf.LookVector.Y, -1, 1))
        cam.CFrame = CFrame.new(cf.Position, cf.Position + Vector3.new(math.cos(ny) * math.cos(pitch), math.sin(pitch), math.sin(ny) * math.cos(pitch)))
    end)
end

local function attach(targetRoot, up, dur)
    local t0 = tick()
    local c
    c = RS.Heartbeat:Connect(function()
        local r = root()
        if not r or not targetRoot or not targetRoot.Parent or tick() - t0 >= dur then c:Disconnect() return end
        r.CFrame = CFrame.new(targetRoot.Position + Vector3.new(0, up, 0)) * CFrame.Angles(math.rad(90), 0, 0)
        r.AssemblyLinearVelocity = Vector3.zero
    end)
end


-- recuo curto para trás (antes do dash do Twisted)
local function backStep(dist, dur)
    local t0 = tick()
    local c
    c = RS.Heartbeat:Connect(function(dt)
        local r = root()
        local el = tick() - t0
        if not r or el >= dur then c:Disconnect() return end
        local back = -r.CFrame.LookVector
        r.CFrame = r.CFrame + back * (dist * dt / math.max(dur, 0.05))
    end)
end

-- giro em 4 etapas só no personagem (AlignOrientation)
local function twistSeq(a1, a2, a3, a4, gap, hold)
    local r, hum = root(), K.getHum()
    if not r then return end
    local att = Instance.new("Attachment")
    att.Parent = r
    local al = Instance.new("AlignOrientation")
    al.Mode = Enum.OrientationAlignmentMode.OneAttachment
    al.Attachment0 = att
    al.RigidityEnabled = false
    al.MaxTorque = 1000000
    al.Responsiveness = 60
    al.Parent = r
    local keep = RS.Heartbeat:Connect(function() if hum then hum.AutoRotate = false end end)
    local function aim(a) if al.Parent and r.Parent then al.CFrame = r.CFrame * CFrame.Angles(0, math.rad(a), 0) end end
    task.spawn(function()
        aim(-a1) task.wait(gap)
        aim(a2) task.wait(gap)
        aim(-a3) task.wait(gap)
        aim(a4) task.wait(math.max(0.05, hold - gap * 3))
        keep:Disconnect()
        al:Destroy() att:Destroy()
        if hum then hum.AutoRotate = true end
    end)
end

-- sem colisão com os outros personagens perto de você por alguns instantes
local function ghostBodies(dur, radius)
    local changed = {}
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local t0 = tick()
    local c
    c = RS.Stepped:Connect(function()
        local r = root()
        if not r or tick() - t0 >= dur then
            c:Disconnect()
            for part in pairs(changed) do if part.Parent then part.CanCollide = true end end
            return
        end
        params.FilterDescendantsInstances = {LP.Character}
        for _, part in ipairs(WS:GetPartBoundsInRadius(r.Position, radius or 20, params)) do
            if part.CanCollide then
                local m = part:FindFirstAncestorOfClass("Model")
                if m and m:FindFirstChildOfClass("Humanoid") then part.CanCollide = false changed[part] = true end
            end
        end
    end)
end

-- caminho curvo em volta do alvo (forma do arco calibrada em pontos, suavizada por Catmull-Rom)
local ARC = {{-3, 20.5}, {-2.5, 22.1}, {1.5, 22.2}, {4.3, 22.1}, {7.7, 21.8}, {9.8, 20.7}, {10.8, 18.6}, {10.8, 17.1}, {10, 15.7}, {8.4, 14.3}, {6.1, 13.5}, {3.9, 12.6}, {2.5, 11.9}, {1.1, 10.2}, {0.4, 8.6}, {0.2, 6.8}, {0.1, 3.4}, {0, 0}}
local function catmull(a, b, c2, d, t)
    local t2, t3 = t * t, t * t * t
    return 0.5 * ((2 * b) + (c2 - a) * t + (2 * a - 5 * b + 4 * c2 - d) * t2 + (3 * b - a - 3 * c2 + d) * t3)
end
local function arcCurve()
    local pts = {}
    for i, p in ipairs(ARC) do pts[i] = Vector2.new(p[1], p[2]) end
    local out, n = {}, #pts
    for i = 1, n - 1 do
        local a, b, c2, d = pts[math.max(i - 1, 1)], pts[i], pts[i + 1], pts[math.min(i + 2, n)]
        for s = 0, 5 do out[#out + 1] = catmull(a, b, c2, d, s / 6) end
    end
    out[#out + 1] = pts[n]
    local apex = 1
    for i, p in ipairs(out) do if p.X > out[apex].X then apex = i end end
    return out, apex
end
local ARC_CURVE, ARC_APEX = arcCurve()

local function flatV(v) return Vector3.new(v.X, 0, v.Z) end

local function pathRun(key, er)
    local r, hum = root(), K.getHum()
    if not r or not hum or not er or not er.Parent then return end
    local model = er.Parent
    local arm = model:FindFirstChild("Right Arm") or model:FindFirstChild("RightUpperArm") or er
    local scale = math.max(P(key, "pathScale") or 0.45, 0.1)
    local toT = flatV(er.Position - r.Position)
    if toT.Magnitude < 0.05 then toT = flatV(r.CFrame.LookVector) end
    if toT.Magnitude < 0.05 then toT = Vector3.new(0, 0, -1) end
    local fwd = toT.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local offs, lens = {}, {}
    for i, p in ipairs(ARC_CURVE) do offs[i] = (right * p.X + fwd * p.Y) * scale end
    local total = flatV(er.Position + offs[1] - r.Position).Magnitude
    for i = 1, #offs - 1 do lens[i] = (offs[i + 1] - offs[i]).Magnitude total = total + lens[i] end
    local speed = math.min(total / math.max(P(key, "pathTime") or 0.45, 0.1), P(key, "maxSpeed") or 90)

    local bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bv.P = 1e5
    bv.Velocity = Vector3.zero
    bv.Parent = r
    hum.AutoRotate = false
    r.CFrame = CFrame.lookAt(r.Position, r.Position + fwd)
    if P(key, "dash") then K.dash("fwd") end
    ghostBodies(2.5, 20)

    local count, idx, returning, locked, lockT = #offs, 1, false, false, 0
    local t0 = tick()
    local limit = math.max(1.5, total / math.max(speed, 1) * 1.5)
    local conn
    local function finish()
        if conn then conn:Disconnect() conn = nil end
        if bv then bv:Destroy() end
        hum.AutoRotate = true
        local rr = root()
        if rr then local v = rr.AssemblyLinearVelocity rr.AssemblyLinearVelocity = Vector3.new(0, math.min(v.Y, 0), 0) end
    end
    conn = RS.Heartbeat:Connect(function(dt)
        local rr = root()
        if not rr or not er.Parent or hum.Health <= 0 or tick() - t0 > limit then finish() return end
        local th = model:FindFirstChildOfClass("Humanoid")
        if th and th.Health <= 0 then finish() return end
        for _, o in ipairs(rr:GetChildren()) do
            if o ~= bv and (o:IsA("BodyVelocity") or o:IsA("LinearVelocity") or o:IsA("BodyAngularVelocity")) then o:Destroy() end
        end
        local anchor = (arm.Parent and arm.Position) or er.Position
        local pos = rr.Position
        while idx < count do
            local cur = flatV(pos - (anchor + offs[idx])).Magnitude
            local nxt = flatV(pos - (anchor + offs[idx + 1])).Magnitude
            if nxt <= cur then idx = idx + 1 else break end
        end
        if idx >= ARC_APEX then returning = true end
        local last, walked = idx, 0
        while last < count and walked < 2 do walked = walked + lens[last] last = last + 1 end
        local toAim = flatV(anchor - pos)
        local vel
        if returning and (locked or toAim.Magnitude <= 1.1) then
            if not locked then locked = true lockT = tick() end
            local drift = flatV(er.AssemblyLinearVelocity)
            local close = toAim.Magnitude > 0.1 and toAim.Unit * math.clamp((toAim.Magnitude - 0.1) * 18, 0, speed) or Vector3.zero
            vel = Vector3.new(drift.X + close.X, 0, drift.Z + close.Z)
            if toAim.Magnitude > 0.75 then rr.CFrame = CFrame.lookAt(pos, pos + toAim.Unit) end
        else
            local want = flatV(anchor + offs[last] - pos)
            vel = want.Magnitude > 0.05 and want.Unit * speed or Vector3.zero
            if want.Magnitude > 0.05 then rr.CFrame = rr.CFrame:Lerp(CFrame.lookAt(pos, pos + want.Unit), math.clamp(dt * 20, 0, 1)) end
        end
        local climb = math.clamp((anchor.Y + 1 - pos.Y) * 18, -70, 70)
        bv.Velocity = Vector3.new(vel.X, climb, vel.Z)
        if locked and tick() - t0 > (P(key, "cancel") or 0.4) and tick() - lockT >= (P(key, "lock") or 0.1) then finish() end
    end)
end

-- Frog Jump: passos de teletransporte relativos ao alvo (altura, espera, suavização)
local frogBusy = false
local function frogRun(key)
    if frogBusy then return end
    local e = K.closestEnemy(100)
    if not e or not e.root then K.notify("Tech", L2("Sem alvo por perto.", "No target nearby."), 2) return end
    frogBusy = true
    local er = e.root
    ghostBodies((P(key, "smooth1") or 0) + (P(key, "smooth2") or 0) + (P(key, "delay1") or 0) + (P(key, "delay2") or 0) + (P(key, "noclipTail") or 0.16) + 0.2, 8)
    local function setPos(r, pos)
        r.CFrame = CFrame.new(pos) * (r.CFrame - r.CFrame.Position)
        r.AssemblyLinearVelocity = Vector3.zero
        r.AssemblyAngularVelocity = Vector3.zero
    end
    local function step(n)
        local stud, sm, dl = P(key, "stud" .. n) or 0, P(key, "smooth" .. n) or 0, P(key, "delay" .. n) or 0
        local r = root()
        if not r or not er.Parent then return false end
        if sm > 0 then
            local from, t0 = r.Position, tick()
            while true do
                r = root()
                if not r or not er.Parent then return false end
                local a = math.clamp((tick() - t0) / sm, 0, 1)
                local ease = a * a * (3 - 2 * a)
                setPos(r, from:Lerp(er.Position + Vector3.new(0, stud, 0), ease))
                if a >= 1 then break end
                RS.Heartbeat:Wait()
            end
        else
            setPos(r, er.Position + Vector3.new(0, stud, 0))
        end
        local t0 = tick()
        while tick() - t0 < dl do
            r = root()
            if not r or not er.Parent then return false end
            setPos(r, er.Position + Vector3.new(0, stud, 0))
            RS.Heartbeat:Wait()
        end
        return true
    end
    task.spawn(function()
        local ok = step(1) and step(2)
        frogBusy = false
        if not ok then K.notify("Tech", L2("Perdeu o alvo.", "Lost the target."), 2) end
    end)
end

-- gatilhos aprendidos por tech (ids separados por vírgula em CFG["UT_Ids_"..key])
local function customIds(key)
    local set, any = {}, false
    for id in tostring(CFG["UT_Ids_" .. key] or ""):gmatch("%d+") do set[id] = true any = true end
    return set, any
end
function S.learnTrigger(key)
    return K.captureAnim and K.captureAnim(8, function(id)
        if not id then K.notify("Tech", L2("Nenhuma animação nova detectada.", "No new animation detected."), 3) return end
        local cur = tostring(CFG["UT_Ids_" .. key] or "")
        if not cur:find(id, 1, true) then CFG["UT_Ids_" .. key] = (cur ~= "" and (cur .. ",") or "") .. id end
        pcall(K.saveConfig)
        K.notify("Tech", L2("Gatilho aprendido: ", "Trigger learned: ") .. id, 4)
    end)
end
function S.clearTrigger(key) CFG["UT_Ids_" .. key] = "" pcall(K.saveConfig) end

-- trava a mira do personagem no alvo por alguns instantes (prec = quanto do erro de ângulo corrige por quadro)
local function lockOn(er, dur, prec)
    local h0 = K.getHum()
    if h0 then h0.AutoRotate = false end
    local t0 = tick()
    local c
    c = RS.Heartbeat:Connect(function()
        local r, h = root(), K.getHum()
        if not r or not er.Parent or tick() - t0 > dur or (h and h.Health <= 0) then
            c:Disconnect()
            if h then h.AutoRotate = true end
            return
        end
        local d = er.Position - r.Position
        if Vector3.new(d.X, 0, d.Z).Magnitude < 0.1 then return end
        local look = r.CFrame.LookVector
        local cur = math.atan2(-look.X, -look.Z)
        local want = math.atan2(-d.X, -d.Z)
        local diff = math.atan2(math.sin(want - cur), math.cos(want - cur))
        r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cur + diff * prec, 0)
    end)
end

local lastRun = 0
local function run(key, force)
    if tick() - lastRun < 1.2 then return end
    if key == "frog" then lastRun = tick() frogRun(key) return end
    local e = K.closestEnemy(math.max(CFG.UT_Range or 10, force and 40 or 18))
    if not e or not e.root then return end
    lastRun = tick()
    local er = e.root
    if CFG.UT_CharTurn ~= false and K.noShiftlock then
        K.noShiftlock(true)
        task.delay(math.max(1.2, (P(key, "start") or 0) + 1.2), function() K.noShiftlock(false) end)
    end
    local function after(t, fn) task.delay(math.max(0, t), fn) end
    local start = P(key, "start") or 0
    if P(key, "back") then faceTarget(er) backStep(P(key, "back"), P(key, "backTime") or start) end
    if P(key, "jumpAt") then after(P(key, "jumpAt"), function() jump(P(key, "jump") or 50) end) end
    after(start, function()
        -- o alvo pode ter sido lançado durante a espera: escolhe de novo quem está mais perto agora
        local e2 = K.closestEnemy(40)
        if e2 and e2.root then er = e2.root end
        if P(key, "path") then pathRun(key, er) return end
        if not P(key, "back") then faceTarget(er) end
        if P(key, "dash") then K.dash("fwd") end
        if P(key, "tw2") then
            ghostBodies(1, 10)
            twistSeq(P(key, "tw1") or 0, P(key, "tw2"), P(key, "tw3") or 0, P(key, "tw4") or 0, P(key, "twGap") or 0.08, P(key, "twHold") or 0.6)
        end
        if P(key, "home") then homeTo(er, P(key, "home"), 70) end
        if P(key, "jump") and not P(key, "jumpAt") then jump(P(key, "jump")) end
        if P(key, "lockDur") then
            local ping = 0
            pcall(function() ping = LP:GetNetworkPing() end)
            after((P(key, "lockWait") or 0.09) + ping, function() lockOn(er, P(key, "lockDur"), P(key, "lockPrec") or 0.35) end)
        end
        if P(key, "flip") ~= nil then
            after(P(key, "flip"), flipCam)
        end
        if P(key, "flipPing") then
            local ping = 0
            pcall(function() ping = LP:GetNetworkPing() end)
            after(math.clamp(0.19 + ping * 0.5, 0.05, 0.35), flipCam)
        end
        if P(key, "camSpeed") then
            after(P(key, "camAfter") or 0, function() camFollow(er, P(key, "camSpeed"), P(key, "camDur") or 0.2) end)
        end
        if P(key, "attach") then attach(er, P(key, "attach"), P(key, "attachDur") or 0.3) end
        if P(key, "turn") then
            task.spawn(function()
                task.wait(P(key, "turnWait") or 0.2)
                local cam = WS.CurrentCamera
                if CFG.UT_CharTurn ~= false then
                    rotChar(P(key, "turn"))
                    task.wait(P(key, "turn2Wait") or 0.05)
                    rotChar(P(key, "turn2") or 0)
                    return
                end
                if not cam then return end
                local function turnBy(deg)
                    local n = 0
                    camStepFor(function()
                        n = n + 1
                        if n == 1 then cam.CFrame = cam.CFrame * CFrame.Angles(0, math.rad(deg), 0) end
                        return true
                    end)
                end
                turnBy(P(key, "turn"))
                task.wait(P(key, "turn2Wait") or 0.05)
                turnBy(P(key, "turn2") or 0)
            end)
        end
    end)
end

-- ===================== gatilhos =====================
local conns = {}
local function unbind(n) if conns[n] then conns[n]:Disconnect() conns[n] = nil end end

local function anyOn()
    for _, k in ipairs(S.ORDER) do if CFG["UT_" .. k] then return true end end
    return false
end

local function hook(c)
    local h = c:WaitForChild("Humanoid", 5)
    if not h then return end
    unbind("anim")
    conns.anim = h.AnimationPlayed:Connect(function(track)
        local id = K.animIdOf(track)
        if not id then return end
        local kinds = {}
        if K.UPPERCUT_ANIMS[id] then kinds.upper = true end
        if LETHAL_ANIMS[id] then kinds.lethal = true end
        if id == M4_ANIM then kinds.m4 = true end
        for _, k in ipairs(S.ORDER) do
            if CFG["UT_" .. k] then
                local set, any = customIds(k)
                -- com gatilho aprendido, só ele vale; sem, vale o padrão da tech
                if (any and set[id]) or (not any and kinds[S.PRESETS[k].trig]) then
                    task.spawn(run, k)
                    break -- uma tech por golpe, a primeira ligada
                end
            end
        end
    end)
end

local function refresh()
    unbind("anim") unbind("char")
    if not anyOn() then return end
    if LP.Character then task.spawn(hook, LP.Character) end
    conns.char = LP.CharacterAdded:Connect(function(c) task.wait(0.5) hook(c) end)
end

function S.panelFields(k)
    local fields = {}
    local labels = {
        start = {"Espera após o golpe (s)", 0, 2.5, 0.01}, jumpAt = {"Pular em (s)", 0, 1.5, 0.01}, jump = {"Força do pulo", 20, 90, 1},
        flip = {"Virar para trás em (s)", 0, 1, 0.01}, camAfter = {"Seguir alvo depois de (s)", 0, 1.5, 0.01}, camSpeed = {"Velocidade do giro", 0.2, 6, 0.1},
        camDur = {"Duração do giro (s)", 0.05, 1, 0.01}, attach = {"Altura ao colar", 0.5, 6, 0.1}, attachDur = {"Tempo colado (s)", 0.05, 1.2, 0.01},
        turn = {"Giro 1 (graus)", -180, 180, 1}, turnWait = {"Espera do giro 1 (s)", 0, 0.8, 0.01}, turn2 = {"Giro 2 (graus)", -180, 180, 1},
        turn2Wait = {"Espera do giro 2 (s)", 0, 0.8, 0.01}, home = {"Puxar até o alvo (s)", 0, 1, 0.01},
        back = {"Recuo (studs)", 0, 14, 0.5}, backTime = {"Tempo do recuo (s)", 0.05, 1, 0.01}, tw1 = {"Giro 1 (graus)", -180, 180, 1}, tw2 = {"Giro 2 (graus)", -180, 180, 1},
        tw3 = {"Giro 3 (graus)", -180, 180, 1}, tw4 = {"Giro 4 (graus)", -180, 180, 1}, twGap = {"Intervalo entre giros (s)", 0.02, 0.4, 0.01}, twHold = {"Duração total do giro (s)", 0.2, 1.5, 0.01},
        pathScale = {"Tamanho da curva", 0.1, 2, 0.05}, pathTime = {"Tempo da curva (s)", 0.1, 1.5, 0.01}, maxSpeed = {"Velocidade máxima", 20, 200, 1},
        cancel = {"Cancelar depois de (s)", 0, 1.5, 0.01}, lock = {"Tempo grudado (s)", 0, 0.6, 0.01},
        stud1 = {"Passo 1: altura (studs)", -12, 12, 0.1}, smooth1 = {"Passo 1: suavização (s)", 0, 1, 0.01}, delay1 = {"Passo 1: espera (s)", 0, 1, 0.01},
        stud2 = {"Passo 2: altura (studs)", -12, 12, 0.1}, smooth2 = {"Passo 2: suavização (s)", 0, 1, 0.01}, delay2 = {"Passo 2: espera (s)", 0, 1, 0.01},
        noclipTail = {"Atravessar depois (s)", 0, 1, 0.01}, lockWait = {"Espera para travar (s, + ping)", 0, 0.6, 0.01},
        lockDur = {"Tempo travado no alvo (s)", 0.1, 1.2, 0.01}, lockPrec = {"Precisão da trava (0-1)", 0.05, 1, 0.01},
    }
    local en = {
        start = "Wait after the move (s)", jumpAt = "Jump at (s)", jump = "Jump power", flip = "Turn around at (s)", camAfter = "Follow target after (s)",
        camSpeed = "Turn speed", camDur = "Turn duration (s)", attach = "Stick height", attachDur = "Stick time (s)", turn = "Turn 1 (deg)",
        turnWait = "Turn 1 wait (s)", turn2 = "Turn 2 (deg)", turn2Wait = "Turn 2 wait (s)", home = "Pull to target (s)",
        back = "Step back (studs)", backTime = "Step back time (s)", tw1 = "Spin 1 (deg)", tw2 = "Spin 2 (deg)", tw3 = "Spin 3 (deg)", tw4 = "Spin 4 (deg)",
        twGap = "Gap between spins (s)", twHold = "Total spin time (s)", pathScale = "Curve size", pathTime = "Curve time (s)", maxSpeed = "Max speed",
        cancel = "Cancel after (s)", lock = "Stick time (s)", stud1 = "Step 1: height (studs)", smooth1 = "Step 1: smoothing (s)", delay1 = "Step 1: wait (s)",
        stud2 = "Step 2: height (studs)", smooth2 = "Step 2: smoothing (s)", delay2 = "Step 2: wait (s)", noclipTail = "Pass-through after (s)", lockWait = "Wait before lock (s, + ping)",
        lockDur = "Lock time on target (s)", lockPrec = "Lock precision (0-1)",
    }
    for _, f in ipairs(S.FIELDS) do
        local v = P(k, f)
        local meta = labels[f]
        if type(v) == "number" and meta then
            fields[#fields + 1] = {label = L2(meta[1], en[f] or f), min = meta[2], max = meta[3], step = meta[4],
                get = function() return P(k, f) end, set = function(x) S.set(k, f, x) end}
        end
    end
    fields[#fields + 1] = {label = L2("Aprender gatilho (faça o golpe)", "Learn trigger (do the move)"), button = true, fn = function() S.learnTrigger(k) end, color = Color3.fromRGB(60, 150, 110)}
    fields[#fields + 1] = {label = L2("Apagar gatilho aprendido", "Clear learned trigger"), button = true, fn = function() S.clearTrigger(k) K.notify("Tech", L2("Voltou ao gatilho padrão.", "Back to the default trigger."), 3) end, color = Color3.fromRGB(150, 60, 70)}
    fields[#fields + 1] = {label = L2("Testar agora (sem golpe)", "Test now (no move)"), button = true, fn = function() lastRun = 0 task.spawn(run, k, true) end, color = Color3.fromRGB(100, 80, 200)}
    fields[#fields + 1] = {label = L2("Alcance do inimigo", "Enemy range"), min = 4, max = 30, step = 1,
        get = function() return CFG.UT_Range end, set = function(x) CFG.UT_Range = x end}
    fields[#fields + 1] = {label = L2("Girar só o personagem", "Turn character only"), list = {"sim", "não"},
        get = function() return (CFG.UT_CharTurn ~= false) and "sim" or "não" end,
        set = function(x) CFG.UT_CharTurn = (x == "sim") end}
    fields[#fields + 1] = {note = L2("Girar só o personagem desliga o Shift Lock durante a tech e não mexe na câmera.", "Character-only turn disables Shift Lock during the tech and never moves the camera.")}
    return fields
end

S.FEATURES = {}
for _, k in ipairs(S.ORDER) do
    local p = S.PRESETS[k]
    S.FEATURES[#S.FEATURES + 1] = {"UT_" .. k, p.label, p.en, function(on)
        CFG["UT_" .. k] = on
        refresh()
        if K.panel then
            if on then K.panel("ut_" .. k, L2(p.label, p.en), S.panelFields(k), {onClose = function()
                CFG["UT_" .. k] = false
                refresh()
                if K.uiToggle then pcall(K.uiToggle, {key = "UT_" .. k}, false) end
            end})
            else K.closePanel("ut_" .. k) end
        end
    end,
        L2("Gatilho: ", "Trigger: ") .. (p.trig == "upper" and L2("uppercut calibrado", "calibrated uppercut") or (p.trig == "lethal" and "Lethal" or (p.trig == "manual" and L2("manual (botão Testar agora)", "manual (Test now button)") or "Twisted/M4"))) .. L2(". Abre um mini painel para ajustar.", ". Opens a mini panel to tune it.")}
end

function S.reapply() refresh() end
function S.stopAll()
    for _, k in ipairs(S.ORDER) do CFG["UT_" .. k] = false end
    refresh()
end
