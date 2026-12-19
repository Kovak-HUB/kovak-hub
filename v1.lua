-- Kovak HUB V3 - núcleo V1
-- Painel mini (ajuste das techs na tela), checagem do dash, captura de animação, gravador de techs,
-- desenhar tech, armar várias techs com gatilho e HUD ao vivo (radar, alerta de perigo, DPS e dash).
-- Nada aqui foi testado dentro do Roblox.

local K = shared.Kovak
local V = {}
K.mods.v1 = V

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local WS = game:GetService("Workspace")
local LP = Players.LocalPlayer

local DEFAULTS = {
    DashGate = false, DashCD = 2.5, DashWait = 0.45, DashSpike = 30, DashWatch = true,
    MacroRange = 30, DrawSpeed = 40, DrawScale = 8,
    V1_Radar = false, V1_RadarRange = 120, V1_Danger = false, V1_DangerRange = 60, V1_Stats = false,
}
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end
pcall(K.loadConfig)

local THEME = {
    bg = Color3.fromRGB(18, 14, 32), card = Color3.fromRGB(32, 25, 56), line = Color3.fromRGB(58, 48, 92),
    acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(34, 211, 166), txt = Color3.fromRGB(236, 233, 250),
    mut = Color3.fromRGB(160, 150, 195), bad = Color3.fromRGB(239, 68, 68), warn = Color3.fromRGB(250, 190, 60),
}
V.THEME = THEME

local function L(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end
V.L = L

local conns = {}
local function track(c) conns[#conns + 1] = c return c end

-- ===================== GUI base =====================
local gui
local function getGui()
    if gui and gui.Parent then return gui end
    gui = Instance.new("ScreenGui")
    gui.Name = "KovakV2"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 40
    gui.IgnoreGuiInset = true
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
    gui.Parent = K.getGuiParent()
    return gui
end
V.getGui = getGui

local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 8) c.Parent = o return c end
local function stroke(o, col, th) local s = Instance.new("UIStroke") s.Color = col or THEME.line s.Thickness = th or 1 s.Parent = o return s end
local function label(parent, text, size, col, align)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Font = Enum.Font.GothamMedium
    t.TextSize = size or 12
    t.TextColor3 = col or THEME.txt
    t.TextXAlignment = align or Enum.TextXAlignment.Left
    t.Text = text or ""
    t.Parent = parent
    return t
end
local function button(parent, text, size, bg)
    local b = Instance.new("TextButton")
    b.AutoButtonColor = true
    b.BackgroundColor3 = bg or THEME.card
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = size or 12
    b.TextColor3 = THEME.txt
    b.Text = text or ""
    b.Parent = parent
    corner(b, 6)
    return b
end

local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function isMove(i) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

-- arrasto de janelas e sliders (um único par de conexões globais)
local dragWin, dragSlider
local inputWired = false
local function wireInput()
    if inputWired then return end
    inputWired = true
    track(UIS.InputChanged:Connect(function(i)
        if not isMove(i) then return end
        if dragWin then
            local d = i.Position - dragWin.start
            local o = dragWin.orig
            dragWin.target.Position = UDim2.new(o.X.Scale, o.X.Offset + d.X, o.Y.Scale, o.Y.Offset + d.Y)
        elseif dragSlider then
            dragSlider.apply(i.Position.X)
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if isPress(i) then dragWin = nil dragSlider = nil end
    end))
end
local function makeDraggable(handle, target)
    wireInput()
    handle.InputBegan:Connect(function(i)
        if isPress(i) then dragWin = {target = target, start = i.Position, orig = target.Position} end
    end)
end
V.makeDraggable = makeDraggable

-- ===================== painel mini =====================
-- fields: {label=, min=, max=, step=, get=fn, set=fn} | {label=, list={...}, get=fn, set=fn} | {label=, button=true, fn=fn} | {note=text}
local panels = {}
local PW = 236

function K.closePanel(id)
    local p = panels[id]
    if p then
        panels[id] = nil
        pcall(function() p.frame:Destroy() end)
    end
end

function K.panel(id, title, fields, opts)
    opts = opts or {}
    K.closePanel(id)
    wireInput()
    local g = getGui()
    local count = 0
    for _ in pairs(panels) do count = count + 1 end

    local frame = Instance.new("Frame")
    frame.Name = "Panel_" .. tostring(id)
    frame.BackgroundColor3 = THEME.bg
    frame.BackgroundTransparency = 0.04
    frame.BorderSizePixel = 0
    frame.Size = UDim2.fromOffset(PW, 40)
    frame.Position = UDim2.new(1, -(PW + 10) - (count % 4) * 18, 0, 70 + (count % 4) * 26)
    frame.Parent = g
    corner(frame, 10)
    stroke(frame, THEME.acc, 1.5)

    local head = Instance.new("Frame")
    head.BackgroundColor3 = THEME.card
    head.BorderSizePixel = 0
    head.Size = UDim2.new(1, 0, 0, 28)
    head.Parent = frame
    corner(head, 10)
    local ttl = label(head, title, 12, THEME.txt)
    ttl.Font = Enum.Font.GothamBold
    ttl.Position = UDim2.fromOffset(10, 0)
    ttl.Size = UDim2.new(1, -64, 1, 0)
    ttl.TextTruncate = Enum.TextTruncate.AtEnd
    makeDraggable(head, frame)

    local col = button(head, "–", 14, THEME.line)
    col.Size = UDim2.fromOffset(24, 20)
    col.Position = UDim2.new(1, -54, 0, 4)
    local close = button(head, "×", 14, THEME.bad)
    close.Size = UDim2.fromOffset(24, 20)
    close.Position = UDim2.new(1, -28, 0, 4)

    local body = Instance.new("ScrollingFrame")
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.Position = UDim2.fromOffset(0, 32)
    body.ScrollBarThickness = 3
    body.CanvasSize = UDim2.new(0, 0, 0, 0)
    body.Parent = frame

    local refreshers = {}
    local y = 4
    for _, f in ipairs(fields) do
        if f.min then
            local row = Instance.new("Frame")
            row.BackgroundTransparency = 1
            row.Size = UDim2.new(1, -16, 0, 40)
            row.Position = UDim2.fromOffset(8, y)
            row.Parent = body
            local lb = label(row, f.label, 11, THEME.mut)
            lb.Size = UDim2.new(0.62, 0, 0, 16)
            lb.TextTruncate = Enum.TextTruncate.AtEnd
            local vl = label(row, "", 11, THEME.acc2, Enum.TextXAlignment.Right)
            vl.Font = Enum.Font.GothamBold
            vl.Position = UDim2.fromScale(0.62, 0)
            vl.Size = UDim2.new(0.38, 0, 0, 16)
            local bar = Instance.new("Frame")
            bar.BackgroundColor3 = THEME.line
            bar.BorderSizePixel = 0
            bar.Position = UDim2.fromOffset(0, 21)
            bar.Size = UDim2.new(1, 0, 0, 8)
            bar.Parent = row
            corner(bar, 4)
            local fill = Instance.new("Frame")
            fill.BackgroundColor3 = THEME.acc
            fill.BorderSizePixel = 0
            fill.Size = UDim2.new(0, 0, 1, 0)
            fill.Parent = bar
            corner(fill, 4)
            local hit = Instance.new("TextButton")
            hit.BackgroundTransparency = 1
            hit.Text = ""
            hit.Position = UDim2.fromOffset(0, 14)
            hit.Size = UDim2.new(1, 0, 0, 24)
            hit.Parent = row
            local step = f.step or 0.01
            local function show(v)
                v = tonumber(v) or f.min
                local rel = (f.max > f.min) and math.clamp((v - f.min) / (f.max - f.min), 0, 1) or 0
                fill.Size = UDim2.new(rel, 0, 1, 0)
                vl.Text = (step >= 1) and tostring(math.floor(v + 0.5)) or string.format("%.2f", v)
            end
            local function apply(x)
                local w = bar.AbsoluteSize.X
                if w <= 0 then return end
                local rel = math.clamp((x - bar.AbsolutePosition.X) / w, 0, 1)
                local v = f.min + rel * (f.max - f.min)
                v = math.floor(v / step + 0.5) * step
                v = math.clamp(v, f.min, f.max)
                v = tonumber(string.format("%.4f", v))
                show(v)
                if f.set then pcall(f.set, v) end
            end
            hit.InputBegan:Connect(function(i)
                if isPress(i) then
                    dragSlider = {apply = apply}
                    apply(i.Position.X)
                end
            end)
            local cur = f.get and f.get()
            show(cur)
            refreshers[#refreshers + 1] = function() show(f.get and f.get()) end
            y = y + 44
        elseif f.list then
            local b = button(body, "", 11)
            b.Position = UDim2.fromOffset(8, y)
            b.Size = UDim2.new(1, -16, 0, 26)
            local function show()
                b.Text = f.label .. ": " .. tostring(f.get and f.get() or f.list[1])
            end
            show()
            b.MouseButton1Click:Connect(function()
                local cur = f.get and f.get()
                local idx = 1
                for i, v in ipairs(f.list) do if v == cur then idx = i break end end
                local nv = f.list[(idx % #f.list) + 1]
                if f.set then pcall(f.set, nv) end
                show()
            end)
            refreshers[#refreshers + 1] = show
            y = y + 30
        elseif f.button then
            local b = button(body, f.label, 11, f.color or THEME.acc)
            b.Position = UDim2.fromOffset(8, y)
            b.Size = UDim2.new(1, -16, 0, 26)
            b.MouseButton1Click:Connect(function() if f.fn then pcall(f.fn, b) end end)
            y = y + 30
        elseif f.note then
            local n = label(body, f.note, 10, THEME.mut)
            n.TextWrapped = true
            n.TextYAlignment = Enum.TextYAlignment.Top
            n.Position = UDim2.fromOffset(10, y)
            local lines = math.max(1, math.ceil(#f.note / 38))
            n.Size = UDim2.new(1, -20, 0, lines * 13)
            y = y + lines * 13 + 6
        end
    end
    local bodyH = math.min(y + 4, 300)
    body.Size = UDim2.new(1, 0, 0, bodyH)
    body.CanvasSize = UDim2.new(0, 0, 0, y + 4)
    frame.Size = UDim2.fromOffset(PW, 32 + bodyH)

    local collapsed = false
    col.MouseButton1Click:Connect(function()
        collapsed = not collapsed
        body.Visible = not collapsed
        frame.Size = UDim2.fromOffset(PW, collapsed and 28 or (32 + bodyH))
        col.Text = collapsed and "+" or "–"
    end)
    local obj = {frame = frame}
    function obj.refresh() for _, r in ipairs(refreshers) do pcall(r) end end
    close.MouseButton1Click:Connect(function()
        K.closePanel(id)
        if opts.onClose then pcall(opts.onClose) end
    end)
    panels[id] = obj
    return obj
end

-- ===================== checagem do dash =====================
K.dashLastOK = 0
K.dashFiredAt = 0
local lastSpeed = 0
track(RS.Heartbeat:Connect(function()
    if CFG.DashWatch == false then return end
    local r = K.getRoot()
    if not r then lastSpeed = 0 return end
    local v = r.AssemblyLinearVelocity
    local sp = Vector3.new(v.X, 0, v.Z).Magnitude
    local spike = CFG.DashSpike or 30
    if sp >= spike + 10 and sp - lastSpeed >= spike and tick() - K.dashLastOK > 0.3 then
        K.dashLastOK = tick()
        pcall(K.fire, "DASH_DETECTED")
    end
    lastSpeed = sp
end))

-- pronto = já passou o tempo de recarga desde o último dash que você realmente deu
function K.dashReady()
    local cd = CFG.DashCD or 2.5
    local rem = cd - (tick() - K.dashLastOK)
    if rem <= 0 then return true, 0 end
    return false, rem
end

-- espera o dash ficar disponível por até maxWait segundos; devolve true se pode usar
function K.dashGate(maxWait)
    if CFG.DashGate == false then return true end
    local ok, rem = K.dashReady()
    if ok then return true end
    if rem > (maxWait or CFG.DashWait or 0.45) then return false, rem end
    local t0 = tick()
    while tick() - t0 < rem + 0.02 do RS.Heartbeat:Wait() end
    return true
end

local learningDash = false
function V.learnDashCD(cb)
    if learningDash then return false end
    local hum = K.getHum()
    if not hum then return false end
    learningDash = true
    K.notify(L("Dash", "Dash"), L("Calibrando o recarregamento do dash por 10 s. Fique em campo aberto.", "Calibrating dash cooldown for 10 s. Stay in open ground."), 6)
    task.spawn(function()
        local stamps = {}
        local lastSeen = K.dashLastOK
        local t0 = tick()
        while tick() - t0 < 10 do
            K.dash("fwd")
            task.wait(0.2)
            if K.dashLastOK ~= lastSeen then
                lastSeen = K.dashLastOK
                stamps[#stamps + 1] = lastSeen
            end
        end
        learningDash = false
        local gaps = {}
        for i = 2, #stamps do gaps[#gaps + 1] = stamps[i] - stamps[i - 1] end
        if #gaps == 0 then
            K.notify("Dash", L("Não detectei dashes. Ajuste 'Sensibilidade do detector' ou use o valor manual.", "No dashes detected. Adjust 'Detector sensitivity' or use the manual value."), 7)
            if cb then cb(nil) end
            return
        end
        table.sort(gaps)
        local med = gaps[math.ceil(#gaps / 2)]
        CFG.DashCD = math.max(0.3, tonumber(string.format("%.2f", med - 0.1)))
        pcall(K.saveConfig)
        K.notify("Dash", L("Recarga medida: ", "Cooldown measured: ") .. CFG.DashCD .. "s", 6)
        if cb then cb(CFG.DashCD) end
    end)
    return true
end

-- ===================== captura de animação =====================
function K.captureAnim(seconds, cb)
    local hum = K.getHum()
    local an = hum and (hum:FindFirstChildOfClass("Animator") or hum)
    if not an then cb(nil) return false end
    local done = false
    local c
    local function finish(id)
        if done then return end
        done = true
        if c then c:Disconnect() end
        cb(id)
    end
    c = an.AnimationPlayed:Connect(function(track)
        local okP, looped = pcall(function() return track.Looped end)
        if okP and looped then return end
        local okL, len = pcall(function() return track.Length end)
        if okL and len > 0 and len < 0.2 then return end
        local id = K.animIdOf(track)
        if id then finish(id) end
    end)
    K.notify(L("Aprender gatilho", "Learn trigger"), L("Faça o golpe agora (", "Do the move now (") .. seconds .. "s).", seconds)
    task.delay(seconds, function() finish(nil) end)
    return true
end

-- ===================== movimento sem Shift Lock =====================
local slPrevRot, slPrevAuto
function K.noShiftlock(on)
    local h = K.getHum()
    local ok, gs = pcall(function() return UserSettings():GetService("UserGameSettings") end)
    if on then
        if h then if slPrevAuto == nil then slPrevAuto = h.AutoRotate end h.AutoRotate = false end
        if ok and gs then
            if slPrevRot == nil then slPrevRot = gs.RotationType end
            pcall(function() gs.RotationType = Enum.RotationType.MovementRelative end)
        end
    else
        if h and slPrevAuto ~= nil then h.AutoRotate = slPrevAuto end
        slPrevAuto = nil
        if ok and gs and slPrevRot ~= nil then pcall(function() gs.RotationType = slPrevRot end) end
        slPrevRot = nil
    end
end

-- ===================== execução de eventos =====================
local function doEvent(k)
    if k == "dash" then K.dash("fwd")
    elseif k == "dashL" then K.dash("left")
    elseif k == "dashR" then K.dash("right")
    elseif k == "dashB" then K.dash("back")
    elseif k == "m1" then K.m1()
    elseif k == "jump" then K.jump()
    elseif k == "ult" then K.ult()
    elseif k == "block1" then K.block(true)
    elseif k == "block0" then K.block(false)
    elseif k == "counter" then K.counter()
    else
        local n = tostring(k):match("^s(%d)$")
        if n then K.skill(tonumber(n)) end
    end
end
V.doEvent = doEvent

-- ===================== macros: gravar, desenhar, tocar =====================
local recS
local function r2(x) return math.floor(x * 100 + 0.5) / 100 end

function V.macroRecording() return recS ~= nil end

function V.macroStart()
    if recS then return false end
    if not K.CAN_RECORD then
        K.notify("Gravador", L("Seu executor não tem hookmetamethod: não dá para gravar.", "Your executor has no hookmetamethod: cannot record."), 7)
        return false
    end
    local root = K.getRoot()
    if not root then return false end
    local e = K.closestEnemy(CFG.MacroRange or 30)
    local ref = e and e.root or nil
    local s = {t0 = os.clock(), path = {}, ref = ref, base = root.CFrame, acc = 0}
    local started = K.startRecording(120, function(calls, seen, rs)
        local out = {}
        local t = (rs.firstAt and (rs.firstAt - rs.t0)) or 0
        for i, c in ipairs(calls) do
            if i > 1 then t = t + (c.dt or 0) end
            out[#out + 1] = {t = r2(t), args = c.args}
        end
        s.calls = out
        s.done = true
    end)
    if not started then return false end
    s.conn = RS.Heartbeat:Connect(function(dt)
        s.acc = s.acc + dt
        if s.acc < 0.05 then return end
        s.acc = 0
        local r = K.getRoot()
        if not r then return end
        local refCF = (s.ref and s.ref.Parent) and s.ref.CFrame or s.base
        local rel = refCF:ToObjectSpace(r.CFrame)
        local look = rel.LookVector
        local yaw = math.atan2(-look.X, -look.Z)
        local pitch = math.asin(math.clamp(look.Y, -1, 1))
        s.path[#s.path + 1] = {r2(os.clock() - s.t0), r2(rel.X), r2(rel.Y), r2(rel.Z), r2(yaw), r2(pitch)}
        if #s.path >= 2400 then V.macroStop("auto") end
    end)
    recS = s
    K.notify("Gravador", L("Gravando! Faça a tech inteira e toque em Parar e salvar.", "Recording! Do the whole tech and tap Stop & save."), 5)
    return true
end

function V.macroStop(name)
    local s = recS
    if not s then return false end
    recS = nil
    if s.conn then s.conn:Disconnect() end
    K.finishRecording()
    local dur = os.clock() - s.t0
    name = (name and name ~= "") and name or ("Tech " .. os.date("%H%M%S"))
    K.Macros[name] = {calls = s.calls or {}, path = s.path, events = {}, dur = r2(dur), follow = true, ref = s.ref ~= nil}
    pcall(K.saveConfig)
    K.notify("Gravador", L("Salvo: ", "Saved: ") .. name .. string.format(" (%.1fs, %d %s)", dur, #(s.calls or {}), L("golpes", "calls")), 6)
    return name
end

function V.macroCancel()
    local s = recS
    if not s then return end
    recS = nil
    if s.conn then s.conn:Disconnect() end
    K.cancelRecording()
end

function V.macroNames()
    local out = {}
    for n in pairs(K.Macros or {}) do out[#out + 1] = n end
    table.sort(out)
    return out
end

function V.macroDelete(name)
    if K.Macros[name] then K.Macros[name] = nil pcall(K.saveConfig) return true end
    return false
end

local playToken = 0
local playing = false
function V.macroPlaying() return playing end
function V.macroCancelPlay()
    playToken = playToken + 1
    K.seqCancel = true
    task.delay(0.1, function() K.seqCancel = false end)
    playing = false
    K.noShiftlock(false)
end

local function lerp(a, b, t) return a + (b - a) * t end

function V.macroPlay(name)
    local m = K.Macros[name]
    if not m then return false, "macro?" end
    if playing then return false, L("já tocando", "already playing") end
    local root = K.getRoot()
    local hum = K.getHum()
    if not root or not hum then return false, "char" end
    local e = K.closestEnemy(CFG.MacroRange or 30)
    local ref = e and e.root
    if m.ref and not ref then
        K.notify("Tech", L("Nenhum alvo por perto.", "No target nearby."), 3)
        return false, "alvo"
    end
    if CFG.DashGate ~= false then
        local needs = false
        for _, ev in ipairs(m.events or {}) do if tostring(ev.k):find("^dash") then needs = true break end end
        if needs and not K.dashGate(CFG.DashWait) then
            K.notify("Tech", L("Dash em recarga: tech não executada.", "Dash on cooldown: tech not run."), 2)
            return false, "dash"
        end
    end
    playToken = playToken + 1
    local token = playToken
    playing = true
    K.seqCancel = false
    local startCF = root.CFrame
    local t0 = os.clock()
    K.noShiftlock(true)
    local path = m.path or {}
    -- caminho desenhado à mão treme: suaviza por média móvel (raio PathSmooth) sem mexer nos tempos
    local sm = math.floor(tonumber(CFG.PathSmooth) or 0)
    if sm > 0 and #path > 2 then
        local sp = {}
        for i, pt in ipairs(path) do
            local lo, hi = math.max(1, i - sm), math.min(#path, i + sm)
            local sx, sy, sz, n = 0, 0, 0, 0
            for j = lo, hi do sx = sx + path[j][2] sy = sy + path[j][3] sz = sz + path[j][4] n = n + 1 end
            sp[i] = {pt[1], sx / n, sy / n, sz / n, pt[5], pt[6]}
        end
        path = sp
    end
    local lastPos
    local idx = 1
    -- eventos (técnicas desenhadas)
    for _, ev in ipairs(m.events or {}) do
        task.delay(ev.t or 0, function()
            if token == playToken then pcall(doEvent, ev.k) end
        end)
    end
    -- chamadas gravadas
    if m.calls and #m.calls > 0 then
        local list = {}
        local prev = m.calls[1].t or 0
        for i, c in ipairs(m.calls) do
            list[i] = {args = c.args, dt = (i == 1) and 0 or math.max(0, (c.t or 0) - prev)}
            prev = c.t or prev
        end
        task.delay(m.calls[1].t or 0, function()
            if token == playToken then K.replay(list, 1, #list, true) end
        end)
    end
    local total = math.max(m.dur or 0, (path[#path] and path[#path][1]) or 0, (m.events and m.events[#m.events] and m.events[#m.events].t or 0)) + 0.3
    task.spawn(function()
        local conn
        local function finish()
            if conn then conn:Disconnect() end
            if token == playToken then
                playing = false
                K.noShiftlock(false)
            end
        end
        conn = RS.Heartbeat:Connect(function()
            if token ~= playToken then finish() return end
            local r = K.getRoot()
            local h = K.getHum()
            if not r or not h or h.Health <= 0 then finish() return end
            local el = os.clock() - t0
            if el > total then finish() return end
            if m.follow == false or #path == 0 then return end
            while idx < #path and path[idx + 1][1] <= el do idx = idx + 1 end
            local a, b = path[idx], path[math.min(idx + 1, #path)]
            local f = (b[1] > a[1]) and math.clamp((el - a[1]) / (b[1] - a[1]), 0, 1) or 0
            local rel = CFrame.new(lerp(a[2], b[2], f), lerp(a[3], b[3], f), lerp(a[4], b[4], f))
                * CFrame.Angles(0, lerp(a[5], b[5], f), 0) * CFrame.Angles(lerp(a[6], b[6], f), 0, 0)
            local refCF = (ref and ref.Parent) and ref.CFrame or startCF
            local want = refCF * rel
            -- velocidade máxima do trajeto (evita teleporte longo em um frame)
            local maxSp = tonumber(CFG.PathMaxSpeed) or 0
            if maxSp > 0 and lastPos then
                local d = want.Position - lastPos
                local lim = maxSp * (1 / 60 + 0.004)
                if d.Magnitude > lim then want = CFrame.new(lastPos + d.Unit * lim) * (want - want.Position) end
            end
            lastPos = want.Position
            r.CFrame = want
            r.AssemblyLinearVelocity = Vector3.zero
        end)
    end)
    K.setStatus(L("Tech: ", "Tech: ") .. name)
    task.delay(total + 0.1, function() if token == playToken then K.setStatus("") end end)
    return true
end

-- ===================== desenhar tech =====================
local draw
local TOOLS = {
    {"path", "✏", THEME.acc}, {"dash", "DASH", Color3.fromRGB(34, 150, 230)}, {"m1", "M1", Color3.fromRGB(220, 120, 60)},
    {"s1", "1", Color3.fromRGB(180, 80, 200)}, {"s2", "2", Color3.fromRGB(180, 80, 200)}, {"s3", "3", Color3.fromRGB(180, 80, 200)},
    {"s4", "4", Color3.fromRGB(180, 80, 200)}, {"jump", "PULO", Color3.fromRGB(60, 190, 120)}, {"block1", "BLK+", Color3.fromRGB(110, 110, 170)},
    {"block0", "BLK-", Color3.fromRGB(110, 110, 170)}, {"ult", "ULT", Color3.fromRGB(230, 60, 90)}, {"wait", "ESPERA", THEME.warn},
}

function V.drawClose()
    if draw then
        for _, c in ipairs(draw.conns or {}) do pcall(function() c:Disconnect() end) end
        pcall(function() draw.frame:Destroy() end)
        draw = nil
    end
end

function V.drawOpen()
    V.drawClose()
    wireInput()
    local g = getGui()
    local SZ = 290
    local frame = Instance.new("Frame")
    frame.BackgroundColor3 = THEME.bg
    frame.BorderSizePixel = 0
    frame.Size = UDim2.fromOffset(SZ + 16, SZ + 124)
    frame.Position = UDim2.new(0.5, -(SZ + 16) / 2, 0.5, -(SZ + 124) / 2)
    frame.Parent = g
    corner(frame, 12)
    stroke(frame, THEME.acc, 2)
    local head = Instance.new("Frame")
    head.BackgroundColor3 = THEME.card
    head.BorderSizePixel = 0
    head.Size = UDim2.new(1, 0, 0, 28)
    head.Parent = frame
    corner(head, 12)
    local tl = label(head, L("Desenhar tech (o inimigo fica no centro, olhando para cima)", "Draw tech (enemy in the center, facing up)"), 11)
    tl.Font = Enum.Font.GothamBold
    tl.Position = UDim2.fromOffset(10, 0)
    tl.Size = UDim2.new(1, -40, 1, 0)
    tl.TextTruncate = Enum.TextTruncate.AtEnd
    makeDraggable(head, frame)
    local x = button(head, "×", 14, THEME.bad)
    x.Size = UDim2.fromOffset(24, 20)
    x.Position = UDim2.new(1, -28, 0, 4)
    x.MouseButton1Click:Connect(V.drawClose)

    local canvas = Instance.new("Frame")
    canvas.BackgroundColor3 = Color3.fromRGB(12, 9, 22)
    canvas.BorderSizePixel = 0
    canvas.ClipsDescendants = true
    canvas.Position = UDim2.fromOffset(8, 34)
    canvas.Size = UDim2.fromOffset(SZ, SZ)
    canvas.Parent = frame
    corner(canvas, 8)
    stroke(canvas, THEME.line, 1)
    for i = 1, 3 do
        for _, vertical in ipairs({true, false}) do
            local ln = Instance.new("Frame")
            ln.BackgroundColor3 = THEME.line
            ln.BackgroundTransparency = 0.6
            ln.BorderSizePixel = 0
            if vertical then ln.Size = UDim2.new(0, 1, 1, 0) ln.Position = UDim2.new(i / 4, 0, 0, 0)
            else ln.Size = UDim2.new(1, 0, 0, 1) ln.Position = UDim2.new(0, 0, i / 4, 0) end
            ln.Parent = canvas
        end
    end
    local center = Instance.new("Frame")
    center.AnchorPoint = Vector2.new(0.5, 0.5)
    center.Size = UDim2.fromOffset(18, 18)
    center.Position = UDim2.fromScale(0.5, 0.5)
    center.BackgroundColor3 = THEME.bad
    center.BorderSizePixel = 0
    center.Parent = canvas
    corner(center, 9)
    local face = label(canvas, "▲", 14, THEME.warn, Enum.TextXAlignment.Center)
    face.AnchorPoint = Vector2.new(0.5, 0.5)
    face.Size = UDim2.fromOffset(20, 16)
    face.Position = UDim2.new(0.5, 0, 0.5, -20)

    local d = {frame = frame, canvas = canvas, tool = "path", pts = {}, stamps = {}, nodes = {}, drawing = false}
    draw = d
    local scale = CFG.DrawScale or 8 -- px por stud

    local function addDot(px, py, col, size)
        local dot = Instance.new("Frame")
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.Size = UDim2.fromOffset(size or 5, size or 5)
        dot.Position = UDim2.fromOffset(px, py)
        dot.BackgroundColor3 = col or THEME.acc
        dot.BorderSizePixel = 0
        dot.Parent = canvas
        corner(dot, 3)
        d.nodes[#d.nodes + 1] = dot
        return dot
    end
    local function toLocal(pos)
        return pos.X - canvas.AbsolutePosition.X, pos.Y - canvas.AbsolutePosition.Y
    end
    local function nearestIdx(px, py)
        local best, bd = nil, math.huge
        for i, p in ipairs(d.pts) do
            local dd = (p[1] - px) ^ 2 + (p[2] - py) ^ 2
            if dd < bd then best, bd = i, dd end
        end
        return best
    end
    canvas.InputBegan:Connect(function(i)
        if not isPress(i) then return end
        local px, py = toLocal(i.Position)
        if d.tool == "path" then
            d.drawing = true
            d.pts[#d.pts + 1] = {px, py}
            addDot(px, py, #d.pts == 1 and THEME.acc2 or THEME.acc, #d.pts == 1 and 9 or 5)
        else
            local idx = nearestIdx(px, py)
            if not idx then K.notify("Desenhar", L("Desenhe o caminho primeiro (✏).", "Draw the path first (✏)."), 3) return end
            local tool
            for _, t in ipairs(TOOLS) do if t[1] == d.tool then tool = t end end
            local p = d.pts[idx]
            d.stamps[#d.stamps + 1] = {idx = idx, k = d.tool}
            local tag = label(canvas, tool and tool[2] or d.tool, 9, THEME.txt, Enum.TextXAlignment.Center)
            tag.Font = Enum.Font.GothamBold
            tag.BackgroundColor3 = tool and tool[3] or THEME.acc
            tag.BackgroundTransparency = 0.1
            tag.AnchorPoint = Vector2.new(0.5, 1)
            tag.Size = UDim2.fromOffset(34, 14)
            tag.Position = UDim2.fromOffset(p[1], p[2] - 4)
            corner(tag, 4)
            d.nodes[#d.nodes + 1] = tag
        end
    end)
    d.conns = {}
    d.conns[#d.conns + 1] = (UIS.InputChanged:Connect(function(i)
        if not d.drawing or not draw or draw ~= d or not isMove(i) then return end
        local px, py = toLocal(i.Position)
        local last = d.pts[#d.pts]
        if last and ((px - last[1]) ^ 2 + (py - last[2]) ^ 2) >= 49 and #d.pts < 350 then
            d.pts[#d.pts + 1] = {px, py}
            addDot(px, py)
        end
    end))
    d.conns[#d.conns + 1] = (UIS.InputEnded:Connect(function(i) if isPress(i) then d.drawing = false end end))

    -- paleta
    local pal = Instance.new("Frame")
    pal.BackgroundTransparency = 1
    pal.Position = UDim2.fromOffset(8, SZ + 40)
    pal.Size = UDim2.fromOffset(SZ, 50)
    pal.Parent = frame
    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.fromOffset(44, 22)
    grid.CellPadding = UDim2.fromOffset(4, 4)
    grid.Parent = pal
    local btns = {}
    local function pick(k)
        d.tool = k
        for kk, b in pairs(btns) do b.BackgroundTransparency = (kk == k) and 0 or 0.55 end
    end
    for _, t in ipairs(TOOLS) do
        local b = button(pal, t[2], 10, t[3])
        btns[t[1]] = b
        b.MouseButton1Click:Connect(function() pick(t[1]) end)
    end
    pick("path")

    local bar = Instance.new("Frame")
    bar.BackgroundTransparency = 1
    bar.Position = UDim2.fromOffset(8, SZ + 96)
    bar.Size = UDim2.fromOffset(SZ, 24)
    bar.Parent = frame
    local lay = Instance.new("UIListLayout")
    lay.FillDirection = Enum.FillDirection.Horizontal
    lay.Padding = UDim.new(0, 4)
    lay.Parent = bar
    local function mk(text, col, fn)
        local b = button(bar, text, 11, col)
        b.Size = UDim2.fromOffset(66, 24)
        b.MouseButton1Click:Connect(fn)
        return b
    end
    local function clear()
        for _, n in ipairs(d.nodes) do pcall(function() n:Destroy() end) end
        d.nodes, d.pts, d.stamps = {}, {}, {}
    end
    mk(L("Limpar", "Clear"), THEME.line, clear)
    mk(L("Desfazer", "Undo"), THEME.line, function()
        -- remove o último carimbo, ou o último trecho do caminho
        if #d.stamps > 0 then
            table.remove(d.stamps)
            local n = table.remove(d.nodes)
            if n then pcall(function() n:Destroy() end) end
        end
    end)
    local nameBox = Instance.new("TextBox")
    nameBox.PlaceholderText = L("nome", "name")
    nameBox.Text = ""
    nameBox.Font = Enum.Font.Gotham
    nameBox.TextSize = 11
    nameBox.TextColor3 = THEME.txt
    nameBox.BackgroundColor3 = THEME.card
    nameBox.BorderSizePixel = 0
    nameBox.Size = UDim2.fromOffset(70, 24)
    nameBox.ClearTextOnFocus = false
    nameBox.Parent = bar
    corner(nameBox, 6)

    -- compila caminho + carimbos em uma macro
    local function compile()
        if #d.pts < 2 then return nil, L("Desenhe um caminho com pelo menos 2 pontos.", "Draw a path with at least 2 points.") end
        local cx, cy = SZ / 2, SZ / 2
        local speed = math.max(5, CFG.DrawSpeed or 40)
        local path, events = {}, {}
        local stampsAt = {}
        for _, s in ipairs(d.stamps) do stampsAt[s.idx] = stampsAt[s.idx] or {} table.insert(stampsAt[s.idx], s.k) end
        local len, shift = 0, 0
        local lastYaw = 0
        for i, p in ipairs(d.pts) do
            if i > 1 then
                local q = d.pts[i - 1]
                len = len + math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) / scale
            end
            local px, pz = (p[1] - cx) / scale, (p[2] - cy) / scale
            local yaw = lastYaw
            if px * px + pz * pz > 1 then yaw = math.atan2(px, pz) end
            lastYaw = yaw
            local t = len / speed + shift
            path[#path + 1] = {r2(t), r2(px), 0, r2(pz), r2(yaw), 0}
            for _, k in ipairs(stampsAt[i] or {}) do
                if k == "wait" then
                    shift = shift + 0.25
                    path[#path + 1] = {r2(len / speed + shift), r2(px), 0, r2(pz), r2(yaw), 0}
                else
                    events[#events + 1] = {t = r2(t), k = k}
                end
            end
        end
        return {calls = {}, path = path, events = events, dur = path[#path][1], follow = true, ref = true}
    end
    mk(L("Testar", "Test"), THEME.acc2, function()
        local m, err = compile()
        if not m then K.notify("Desenhar", err, 4) return end
        K.Macros["__draft"] = m
        local ok, why = V.macroPlay("__draft")
        if not ok then K.notify("Desenhar", tostring(why), 3) end
    end)
    mk(L("Salvar", "Save"), THEME.acc, function()
        local m, err = compile()
        if not m then K.notify("Desenhar", err, 4) return end
        local nm = nameBox.Text ~= "" and nameBox.Text or ("Desenho " .. os.date("%H%M%S"))
        K.Macros[nm] = m
        pcall(K.saveConfig)
        K.notify("Desenhar", L("Salvo: ", "Saved: ") .. nm, 4)
        K.fire("MACROS_CHANGED")
    end)
end

-- ===================== armar várias techs (Tech Lib) =====================
local armed = {}
local armConns = {}
local lastFire = {}
local m1Counts = {}

local function tl() return K.mods.techlib end

local function techFire(name, why)
    local t = tl()
    if not t or t.isRunning() then return end
    if tick() - (lastFire[name] or 0) < 0.7 then return end
    lastFire[name] = tick()
    local prog = t.getProg(name) or ""
    if CFG.DashGate ~= false and prog:find("dash") then
        local ok = K.dashGate(CFG.DashWait)
        if not ok then
            K.debugPrint("tech", name .. ": dash em recarga")
            return
        end
    end
    t.run(name)
end

local function trigOf(name)
    local t = tl()
    return t and t.getTrigger(name) or "manual"
end

local function rewire()
    for _, c in pairs(armConns) do pcall(function() c:Disconnect() end) end
    armConns = {}
    K.off("UPPERCUT", V._onUpper)
    pcall(K.setActionHandler, "v1arm", nil)
    local any = next(armed) ~= nil
    if not any then return end
    K.on("UPPERCUT", V._onUpper)
    pcall(K.setActionHandler, "v1arm", V._onAction)
    local function hook(c)
        local h = c:WaitForChild("Humanoid", 5)
        if not h then return end
        if armConns.anim then armConns.anim:Disconnect() end
        armConns.anim = h.AnimationPlayed:Connect(function(track)
            local id = K.animIdOf(track)
            if not id then return end
            for name in pairs(armed) do
                local ids = trigOf(name):match("^anim:(.+)$")
                if ids then
                    for want in ids:gmatch("[^|]+") do
                        if want == id then task.spawn(techFire, name, "anim") break end
                    end
                end
            end
        end)
    end
    if LP.Character then task.spawn(hook, LP.Character) end
    armConns.char = LP.CharacterAdded:Connect(function(c) task.wait(0.6) hook(c) end)
end

function V._onUpper()
    for name in pairs(armed) do
        if trigOf(name) == "uppercut" then task.spawn(techFire, name, "uppercut") end
    end
end
function V._onAction(id)
    if id ~= "M1" then return end
    for name in pairs(armed) do
        local n = tonumber(trigOf(name):match("^m1:(%d+)$"))
        if n then
            local c = m1Counts[name] or {n = 0, t = 0}
            if tick() - c.t > (CFG.TwistedWindow or 1.5) then c.n = 0 end
            c.t = tick()
            c.n = c.n + 1
            m1Counts[name] = c
            if c.n >= n then c.n = 0 task.spawn(techFire, name, "m1") end
        end
    end
end

local TRIGGERS = {"manual", "uppercut", "m1:2", "m1:3", "m1:4"}

local function rangeFor(v)
    v = tonumber(v) or 0
    if math.abs(v) <= 1.5 then return 0, 1.5, 0.01 end
    if math.abs(v) <= 12 then return 0, math.max(12, v * 2), 0.1 end
    if v < 0 then return v * 3, -v * 3, 1 end
    return 0, math.max(v * 3, 100), 1
end

function V.techPanelFields(name)
    local t = tl()
    local fields = {}
    local prog = t.getProg(name) or ""
    local seen = {}
    for key in prog:gmatch("{(%w+)}") do
        local p = t.getP(name)
        if not seen[key] and type(p[key]) == "number" then
            seen[key] = true
            local mn, mx, st = rangeFor(p[key])
            fields[#fields + 1] = {label = key, min = mn, max = mx, step = st,
                get = function() return t.getP(name)[key] end, set = function(v) t.setP(name, key, v) end}
        end
    end
    local list = {}
    for _, v in ipairs(TRIGGERS) do list[#list + 1] = v end
    local cur = trigOf(name)
    if cur:find("^anim:") then list[#list + 1] = cur end
    fields[#fields + 1] = {label = L("Gatilho", "Trigger"), list = list,
        get = function() return trigOf(name) end,
        set = function(v) t.setTrigger(name, v) end}
    fields[#fields + 1] = {label = L("Aprender gatilho (animação)", "Learn trigger (animation)"), button = true, color = THEME.acc2, fn = function()
        K.captureAnim(8, function(id)
            if id then
                t.setTrigger(name, "anim:" .. id)
                K.notify(name, L("Gatilho: animação ", "Trigger: animation ") .. id, 4)
                if armed[name] then V.armTech(name, true) end
            else
                K.notify(name, L("Nenhuma animação detectada.", "No animation detected."), 3)
            end
        end)
    end}
    fields[#fields + 1] = {label = L("Executar agora", "Run now"), button = true, fn = function() techFire(name, "manual") end}
    fields[#fields + 1] = {label = L("Cancelar", "Cancel"), button = true, color = THEME.bad, fn = function() t.cancel() end}
    return fields
end

function V.armTech(name, on)
    local t = tl()
    if not t or t.getProg(name) == "" then return false end
    if on then
        armed[name] = true
        K.panel("tl_" .. name, name, V.techPanelFields(name), {onClose = function() armed[name] = nil rewire() end})
    else
        armed[name] = nil
        K.closePanel("tl_" .. name)
    end
    rewire()
    return true
end
function V.armedList()
    local out = {}
    for n in pairs(armed) do out[#out + 1] = n end
    table.sort(out)
    return out
end

-- ===================== HUD ao vivo =====================
local hudConns = {}
local radar, dangerGui, stats

local function setHud(name, c)
    if hudConns[name] then pcall(function() hudConns[name]:Disconnect() end) end
    hudConns[name] = c
end

function V.setRadar(on)
    CFG.V1_Radar = on
    setHud("radar", nil)
    if radar then pcall(function() radar:Destroy() end) radar = nil end
    if not on then return end
    wireInput()
    local R = 66
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(R * 2, R * 2)
    frame.Position = UDim2.new(0, 12, 0.5, -R)
    frame.BackgroundColor3 = THEME.bg
    frame.BackgroundTransparency = 0.25
    frame.BorderSizePixel = 0
    frame.Parent = getGui()
    corner(frame, R)
    stroke(frame, THEME.acc, 1.5)
    makeDraggable(frame, frame)
    local me = Instance.new("Frame")
    me.AnchorPoint = Vector2.new(0.5, 0.5)
    me.Size = UDim2.fromOffset(8, 8)
    me.Position = UDim2.fromScale(0.5, 0.5)
    me.BackgroundColor3 = THEME.acc2
    me.BorderSizePixel = 0
    me.Parent = frame
    corner(me, 4)
    radar = frame
    local dots, acc = {}, 0
    setHud("radar", RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.07 then return end
        acc = 0
        local mr, cam = K.getRoot(), WS.CurrentCamera
        if not mr or not cam then return end
        local range = CFG.V1_RadarRange or 120
        local list = K.getEnemiesInRange(range)
        local yaw = math.atan2(-cam.CFrame.LookVector.X, -cam.CFrame.LookVector.Z)
        for i = 1, math.max(#list, #dots) do
            local e = list[i]
            local dot = dots[i]
            if e then
                if not dot then
                    dot = Instance.new("Frame")
                    dot.AnchorPoint = Vector2.new(0.5, 0.5)
                    dot.Size = UDim2.fromOffset(7, 7)
                    dot.BorderSizePixel = 0
                    dot.Parent = frame
                    corner(dot, 4)
                    dots[i] = dot
                end
                local d = e.root.Position - mr.Position
                local x = d.X * math.cos(yaw) - d.Z * math.sin(yaw)
                local z = d.X * math.sin(yaw) + d.Z * math.cos(yaw)
                local px, pz = x / range * (R - 6), z / range * (R - 6)
                dot.Position = UDim2.new(0.5, px, 0.5, pz)
                local f = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
                dot.BackgroundColor3 = Color3.fromRGB(255 * (1 - f) + 60 * f, 70 + 150 * f, 70)
                dot.Visible = true
            elseif dot then
                dot.Visible = false
            end
        end
    end))
end

function V.setDanger(on)
    CFG.V1_Danger = on
    local cb = K.mods.combat
    if V._dangerCb and cb and cb.unregisterAttackCb then pcall(cb.unregisterAttackCb, "v1_danger") end
    V._dangerCb = false
    if not on or not cb or not cb.registerAttackCb then return end
    V._dangerCb = true
    cb.registerAttackCb("v1_danger", function(plr, track, dist, facing)
        if (dist or 999) > (CFG.V1_DangerRange or 60) then return end
        local cam, mr = WS.CurrentCamera, K.getRoot()
        local er = plr and plr.Character and K.getRoot(plr.Character)
        if not cam or not mr or not er then return end
        local rel = cam.CFrame:VectorToObjectSpace(er.Position - mr.Position)
        local mag = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
        if mag < 0.1 then return end
        local dx, dy = rel.X / mag, rel.Z / mag
        local arrow = label(getGui(), "▲", 26, facing and THEME.bad or THEME.warn, Enum.TextXAlignment.Center)
        arrow.Font = Enum.Font.GothamBlack
        arrow.AnchorPoint = Vector2.new(0.5, 0.5)
        arrow.Size = UDim2.fromOffset(30, 30)
        arrow.Position = UDim2.new(0.5, dx * 110, 0.5, dy * 110)
        arrow.Rotation = math.deg(math.atan2(dx, -dy))
        task.delay(0.1, function()
            pcall(function()
                game:GetService("TweenService"):Create(arrow, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
            end)
        end)
        task.delay(0.65, function() pcall(function() arrow:Destroy() end) end)
    end)
end

function V.setStats(on)
    CFG.V1_Stats = on
    setHud("stats", nil)
    if stats then pcall(function() stats:Destroy() end) stats = nil end
    if not on then return end
    wireInput()
    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(150, 62)
    frame.Position = UDim2.new(0, 12, 0, 120)
    frame.BackgroundColor3 = THEME.bg
    frame.BackgroundTransparency = 0.2
    frame.BorderSizePixel = 0
    frame.Parent = getGui()
    corner(frame, 8)
    stroke(frame, THEME.acc, 1.2)
    makeDraggable(frame, frame)
    local t1 = label(frame, "", 12)
    t1.Font = Enum.Font.GothamBold
    t1.Position = UDim2.fromOffset(8, 4)
    t1.Size = UDim2.new(1, -16, 0, 18)
    local t2 = label(frame, "", 11, THEME.mut)
    t2.Position = UDim2.fromOffset(8, 22)
    t2.Size = UDim2.new(1, -16, 0, 16)
    local barBg = Instance.new("Frame")
    barBg.BackgroundColor3 = THEME.line
    barBg.BorderSizePixel = 0
    barBg.Position = UDim2.fromOffset(8, 44)
    barBg.Size = UDim2.new(1, -16, 0, 10)
    barBg.Parent = frame
    corner(barBg, 5)
    local barFill = Instance.new("Frame")
    barFill.BorderSizePixel = 0
    barFill.Size = UDim2.fromScale(1, 1)
    barFill.Parent = barBg
    corner(barFill, 5)
    stats = frame
    local prev, window, total, acc = {}, {}, 0, 0
    setHud("stats", RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if acc < 0.1 then return end
        acc = 0
        local now = os.clock()
        for _, e in ipairs(K.getEnemiesInRange(35)) do
            local h = e.hum.Health
            local p = prev[e.hum]
            if p and h < p then
                window[#window + 1] = {now, p - h}
                total = total + (p - h)
            end
            prev[e.hum] = h
        end
        local sum = 0
        for i = #window, 1, -1 do
            if now - window[i][1] > 3 then table.remove(window, i) else sum = sum + window[i][2] end
        end
        t1.Text = string.format("DPS %.0f", sum / 3)
        t2.Text = L("Total ", "Total ") .. string.format("%.0f", total)
        local ok, rem = K.dashReady()
        local cd = CFG.DashCD or 2.5
        barFill.Size = UDim2.fromScale(ok and 1 or math.clamp(1 - rem / cd, 0, 1), 1)
        barFill.BackgroundColor3 = ok and THEME.acc2 or THEME.warn
    end))
end

-- ===================== Dash sem endlag =====================
-- Ao apertar dash (PC ou celular, lido do que o jogo envia): cancela o deslize do dash anterior e as animações de side dash,
-- e, se o jogo ainda está em recarga do dash para frente, tenta mandar o dash de novo.
local SIDE_ANIMS = {["10480793962"] = true, ["10480796021"] = true}
local noEndlagFn
function V.setNoEndlag(on)
    if noEndlagFn then K.off("REMOTE_OUT", noEndlagFn) noEndlagFn = nil end
    if not on then return end
    if K.watchSkills then K.watchSkills(true) end
    local last = 0
    noEndlagFn = function(args)
        local a = args and args[1]
        if type(a) ~= "table" or a.Goal ~= "KeyPress" or a.Key ~= Enum.KeyCode.Q then return end
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return end
        local old = root:FindFirstChild("dodgevelocity")
        if old then pcall(function() old:Destroy() end) end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local an = hum and hum:FindFirstChildOfClass("Animator")
        if an then
            for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
                local id = tostring(tr.Animation and tr.Animation.AnimationId or ""):match("%d+")
                if id and SIDE_ANIMS[id] then pcall(function() tr:Stop(0.05) end) end
            end
        end
        if a.Dash == Enum.KeyCode.W and char:FindFirstChild("UsedDash") and tick() - last > 0.25 then
            last = tick()
            task.defer(function() K.directDash("fwd") end)
        end
    end
    K.on("REMOTE_OUT", noEndlagFn)
end

-- ===================== Loop em curva (dash em laço que termina no inimigo) =====================
local LOOP_DEF = {
    LoopOn = false, LoopStem = 0.16, LoopTime = 0.2, LoopDeg = 220, LoopFinalDeg = 10, LoopFlick = 90, LoopFlickTime = 0.04,
    LoopHome = 0.85, LoopRange = 40, LoopSide = 1, LoopMove = 0, LoopSpeed = 125, LoopCD = 0.6,
    LoopTrigger = "manual",
}
for k, v in pairs(LOOP_DEF) do if CFG[k] == nil then CFG[k] = v end end
local loopRunning, loopNext, loopConn = false, 0, nil
local function ease(p) p = math.max(0, math.min(1, p)) return p * p * (3 - 2 * p) end
local function flat(v)
    local f = Vector3.new(v.X, 0, v.Z)
    if f.Magnitude < 1e-3 then return nil end
    return f.Unit
end
function V.loopRun(noDash)
    if loopRunning or tick() < loopNext then return false end
    local root, hum = K.getRoot(), K.getHum()
    if not (root and hum and hum.Health > 0) then return false end
    if not noDash and CFG.DashGate ~= false and K.dashGate and not K.dashGate(CFG.DashWait) then
        K.notify(L("Loop", "Loop"), L("Dash em recarga.", "Dash on cooldown."), 2)
        return false
    end
    loopRunning = true
    loopNext = tick() + (CFG.LoopCD or 0.6)
    local side = (CFG.LoopSide or 1) >= 0 and 1 or -1
    local t1 = CFG.LoopStem
    local t2 = t1 + CFG.LoopTime
    local t3 = t2 + 0.05
    local t4 = t3 + CFG.LoopFlickTime
    local tEnd = t4 + 0.12
    local loopRad, finalRad = math.rad(CFG.LoopDeg) * side, math.rad(CFG.LoopFinalDeg) * side
    local flickRad = -math.rad(CFG.LoopFlick)
    local startDir = flat(root.CFrame.LookVector) or Vector3.new(0, 0, -1)
    local e = K.closestEnemy and K.closestEnemy(CFG.LoopRange or 40)
    local target = e and K.getRoot(e)
    local oldAR = hum.AutoRotate
    hum.AutoRotate = false
    if K.noShiftlock then pcall(K.noShiftlock, true) end
    if not noDash then task.spawn(function() pcall(K.dash, "fwd") end) end
    local t0 = tick()
    local move = (CFG.LoopMove or 0) > 0
    local speed = CFG.LoopSpeed or 125
    local lv, att
    if move then
        att = Instance.new("Attachment") att.Parent = root
        lv = Instance.new("LinearVelocity")
        lv.Attachment0 = att lv.MaxForce = math.huge
        lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
        lv.PrimaryTangentAxis = Vector3.xAxis lv.SecondaryTangentAxis = Vector3.zAxis
        lv.RelativeTo = Enum.ActuatorRelativeTo.World
        lv.Parent = root
    end
    local conn
    local function finish()
        if conn then conn:Disconnect() conn = nil end
        if lv then pcall(function() lv:Destroy() end) end
        if att then pcall(function() att:Destroy() end) end
        if hum.Parent then hum.AutoRotate = oldAR end
        if K.noShiftlock then pcall(K.noShiftlock, false) end
        loopRunning = false
    end
    conn = RS.Heartbeat:Connect(function()
        if not (root.Parent and hum.Health > 0) then return finish() end
        local t = tick() - t0
        if t >= tEnd or K.seqCancel then return finish() end
        local heading
        if t < t1 then heading = 0
        elseif t < t2 then heading = loopRad * ease((t - t1) / CFG.LoopTime)
        elseif t < t3 then heading = loopRad + finalRad * ((t - t2) / 0.05)
        elseif t < t4 then heading = loopRad + finalRad + flickRad * ease((t - t3) / CFG.LoopFlickTime)
        else heading = loopRad + finalRad + flickRad end
        local dir = CFrame.Angles(0, heading, 0):VectorToWorldSpace(startDir)
        if target and target.Parent then
            local to = flat(target.Position - root.Position)
            if to then
                local w = (CFG.LoopHome or 0) * ease((t - t1) / math.max(t4 - t1, 0.05))
                dir = flat(dir:Lerp(to, w)) or dir
            end
        end
        if lv then lv.PlaneVelocity = Vector2.new(dir.X * speed, dir.Z * speed) end
        root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
    end)
    return true
end

local function loopFire(why)
    if not CFG.LoopOn then return end
    local trig = CFG.LoopTrigger or "manual"
    if why ~= "manual" and why ~= trig then return end
    task.spawn(V.loopRun, why == "dash")
end
local LOOP_TRIG = {"manual", "dash", "uppercut"}
function V.loopFields()
    local function sl(pt, en, key, mn, mx, st)
        return {label = L(pt, en), min = mn, max = mx, step = st, get = function() return CFG[key] end, set = function(v) CFG[key] = v end}
    end
    return {
        {label = L("Gatilho", "Trigger"), list = LOOP_TRIG, get = function() return CFG.LoopTrigger or "manual" end,
            set = function(v) CFG.LoopTrigger = v V.setLoop(true, true) end},
        sl("Laço (graus)", "Loop (degrees)", "LoopDeg", 90, 360, 5),
        sl("Tempo do laço (s)", "Loop time (s)", "LoopTime", 0.08, 0.5, 0.01),
        sl("Reta inicial (s)", "Initial straight (s)", "LoopStem", 0.05, 0.4, 0.01),
        sl("Flick final (graus)", "Final flick (degrees)", "LoopFlick", 0, 180, 5),
        sl("Curvar para o inimigo", "Curve toward enemy", "LoopHome", 0, 1, 0.05),
        sl("Alcance do inimigo", "Enemy range", "LoopRange", 10, 80, 1),
        sl("Lado (-1 esq, 1 dir)", "Side (-1 left, 1 right)", "LoopSide", -1, 1, 2),
        sl("Mover o personagem (0 = só gira)", "Move character (0 = turn only)", "LoopMove", 0, 1, 1),
        sl("Velocidade (se mover)", "Speed (if moving)", "LoopSpeed", 40, 200, 5),
        {label = L("Executar agora", "Run now"), button = true, fn = function() task.spawn(V.loopRun) end},
    }
end
function V.setLoop(on, keep)
    CFG.LoopOn = on and true or false
    if loopConn then K.off("UPPERCUT", loopConn.up) K.off("DASH_DETECTED", loopConn.dash) loopConn = nil end
    if not on then K.closePanel("v1_loop") return end
    loopConn = {up = function() loopFire("uppercut") end, dash = function() loopFire("dash") end}
    K.on("UPPERCUT", loopConn.up)
    K.on("DASH_DETECTED", loopConn.dash)
    if not keep then
        K.panel("v1_loop", L("Loop em curva", "Curved loop"), V.loopFields(), {onClose = function()
            V.setLoop(false)
            pcall(function() K.uiToggle({key = "LoopOn"}, false) end)
        end})
    end
end

-- ===================== Floater (após o uppercut: salta, dá dash e contorna o inimigo) =====================
local FL_DEF = {FloatOn = false, FloatDelay = 0.232, FloatJump = 55, FloatArc = 15, FloatFlip = 0.25, FloatCancel = 0.4,
    FloatRange = 8, FloatMode = "V1", FloatTrigger = "uppercut", FloatCD = 1.0}
for k, v in pairs(FL_DEF) do if CFG[k] == nil then CFG[k] = v end end
local flRunning, flNext, flFn, flNoclip = false, 0, nil, false
local flNoclipConn
local flTouched, flLast = {}, 0
local function flSetNoclip(on)
    flNoclip = on
    if on and not flNoclipConn then
        flNoclipConn = RS.Stepped:Connect(function()
            if not flNoclip then return end
            if tick() - flLast > 0.2 then
                flLast = tick()
                for _, e in ipairs(K.getEnemiesInRange(40)) do
                    for _, part in ipairs(e.char:GetDescendants()) do
                        if part:IsA("BasePart") and part.CanCollide then
                            part.CanCollide = false
                            flTouched[#flTouched + 1] = part
                        end
                    end
                end
            end
        end)
    elseif not on and flNoclipConn then
        flNoclipConn:Disconnect() flNoclipConn = nil
        for _, part in ipairs(flTouched) do
            if part.Parent then pcall(function() part.CanCollide = true end) end
        end
        flTouched = {}
    end
end
function V.floaterRun()
    if flRunning or tick() < flNext or not CFG.FloatOn then return false end
    local root, hum = K.getRoot(), K.getHum()
    if not (root and hum and hum.Health > 0) then return false end
    local e = K.closestEnemy(CFG.FloatRange)
    local tr = e and K.getRoot(e)
    if not tr then return false end
    flRunning = true
    flNext = tick() + (CFG.FloatCD or 1)
    task.spawn(function()
        task.wait(CFG.FloatDelay)
        if not (root.Parent and tr.Parent) then flRunning = false return end
        if CFG.DashGate ~= false and K.dashGate and not K.dashGate(CFG.DashWait) then
            K.notify("Floater", L("Dash em recarga.", "Dash on cooldown."), 2)
            flRunning = false
            return
        end
        local v = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(v.X, CFG.FloatJump, v.Z)
        flSetNoclip(true)
        pcall(K.dash, "fwd")
        local oldAR = hum.AutoRotate
        hum.AutoRotate = false
        if K.noShiftlock then pcall(K.noShiftlock, true) end
        local fwd = flat(tr.Position - root.Position) or root.CFrame.LookVector
        local side = Vector3.new(-fwd.Z, 0, fwd.X)
        local t0, flipped = tick(), false
        local conn
        local function finish(cancelForces)
            if conn then conn:Disconnect() conn = nil end
            flSetNoclip(false)
            if cancelForces and root.Parent then
                for _, o in ipairs(root:GetChildren()) do
                    if o:IsA("BodyVelocity") or o:IsA("LinearVelocity") then pcall(function() o:Destroy() end) end
                end
                root.AssemblyLinearVelocity = Vector3.zero
            end
            if hum.Parent then hum.AutoRotate = oldAR end
            if K.noShiftlock then pcall(K.noShiftlock, false) end
            flRunning = false
        end
        conn = RS.Heartbeat:Connect(function()
            if not (root.Parent and tr.Parent and hum.Health > 0) or K.seqCancel then return finish(false) end
            local el = tick() - t0
            local rp, tp = root.Position, tr.Position
            if CFG.FloatMode == "V1" then
                local ang = (el / 0.45) * (math.pi / 1.5)
                local rad = CFG.FloatArc * (1 - math.clamp(el / 0.45, 0, 1))
                local aim = tp + (side * math.cos(ang) + fwd * math.sin(ang)) * rad
                root.CFrame = CFrame.lookAt(rp, Vector3.new(aim.X, rp.Y, aim.Z))
            elseif el >= CFG.FloatFlip and not flipped then
                root.CFrame = root.CFrame * CFrame.Angles(0, math.pi, 0)
                flipped = true
            end
            local dxz = (Vector2.new(rp.X, rp.Z) - Vector2.new(tp.X, tp.Z)).Magnitude
            if el > CFG.FloatCancel and dxz < 2.2 then return finish(true) end
            if el > 1.5 then return finish(false) end
        end)
    end)
    return true
end
local FL_TRIG = {"uppercut", "manual"}
function V.setFloater(on, keep)
    CFG.FloatOn = on and true or false
    if flFn then K.off("UPPERCUT", flFn) flFn = nil end
    if not on then flSetNoclip(false) K.closePanel("v1_floater") return end
    flFn = function() if (CFG.FloatTrigger or "uppercut") == "uppercut" then task.spawn(V.floaterRun) end end
    K.on("UPPERCUT", flFn)
    if keep then return end
    local function sl(pt, en, key, mn, mx, st)
        return {label = L(pt, en), min = mn, max = mx, step = st, get = function() return CFG[key] end, set = function(v) CFG[key] = v end}
    end
    K.panel("v1_floater", "Floater", {
        {label = L("Gatilho", "Trigger"), list = FL_TRIG, get = function() return CFG.FloatTrigger end, set = function(v) CFG.FloatTrigger = v end},
        {label = L("Modo", "Mode"), list = {"V1", "V2"}, get = function() return CFG.FloatMode end, set = function(v) CFG.FloatMode = v end},
        sl("Espera (s)", "Delay (s)", "FloatDelay", 0, 0.6, 0.005),
        sl("Força do pulo", "Jump power", "FloatJump", 20, 90, 1),
        sl("Raio do arco (V1)", "Arc radius (V1)", "FloatArc", 2, 30, 1),
        sl("Atraso do giro 180 (V2)", "180 flip delay (V2)", "FloatFlip", 0, 0.8, 0.01),
        sl("Atraso do cancelamento (s)", "Cancel delay (s)", "FloatCancel", 0.1, 1, 0.01),
        sl("Alcance do inimigo", "Enemy range", "FloatRange", 3, 30, 1),
        {label = L("Executar agora", "Run now"), button = true, fn = function() task.spawn(V.floaterRun) end},
    }, {onClose = function()
        V.setFloater(false)
        pcall(function() K.uiToggle({key = "FloatOn"}, false) end)
    end})
end

function V.reapply()
    if CFG.V1_Radar then V.setRadar(true) end
    if CFG.V1_Danger then V.setDanger(true) end
    if CFG.V1_Stats then V.setStats(true) end
end

function V.stopAll()
    V.setNoEndlag(false)
    V.setLoop(false)
    V.setFloater(false)
    V.macroCancel()
    V.macroCancelPlay()
    V.drawClose()
    armed = {}
    rewire()
    for id in pairs(panels) do K.closePanel(id) end
    V.setRadar(false)
    V.setDanger(false)
    V.setStats(false)
    K.noShiftlock(false)
end

return V
