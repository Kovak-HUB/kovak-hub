-- Kovak HUB V3
-- Notificações animadas com histórico, roda rápida (menu radial com seus favoritos), perfis de configuração,
-- diagnóstico (capacidades do executor + log de erros copiável) e boas-vindas animada.
-- Nada aqui foi testado dentro do Roblox.

local K = shared.Kovak
local V = {}
K.mods.v25 = V

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TS = game:GetService("TweenService")
local LP = Players.LocalPlayer

local DEFAULTS = {
    V25_Toasts = true, V25_ToastMax = 4, V25_WheelOn = false, V25_WheelSize = 54, V25_Fav = "",
    V25_Profiles = "", V25_Welcome = true, V25_WheelX = 0.04, V25_WheelY = 0.45,
}
for k, v in pairs(DEFAULTS) do if CFG[k] == nil then CFG[k] = v end end

local function L(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end
V.L = L

local THEME = (K.mods.v1 and K.mods.v1.THEME) or {
    bg = Color3.fromRGB(18, 14, 32), card = Color3.fromRGB(32, 25, 56), line = Color3.fromRGB(58, 48, 92),
    acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(34, 211, 166), txt = Color3.fromRGB(236, 233, 250),
    mut = Color3.fromRGB(160, 150, 195), bad = Color3.fromRGB(239, 68, 68), warn = Color3.fromRGB(250, 190, 60),
}

local conns = {}
local function track(c) conns[#conns + 1] = c return c end

local function corner(o, r) local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, r or 8) c.Parent = o return c end
local function stroke(o, col, th)
    local s = Instance.new("UIStroke") s.Color = col or THEME.line s.Thickness = th or 1 s.Parent = o return s
end
local function mkLabel(parent, text, size, col, bold)
    local t = Instance.new("TextLabel")
    t.BackgroundTransparency = 1
    t.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
    t.TextSize = size or 12
    t.TextColor3 = col or THEME.txt
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextWrapped = true
    t.Text = text or ""
    t.Parent = parent
    return t
end

local gui
local function getGui()
    if gui and gui.Parent then return gui end
    gui = Instance.new("ScreenGui")
    gui.Name = "KovakV25"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 60
    gui.IgnoreGuiInset = true
    pcall(function() gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
    gui.Parent = K.getGuiParent()
    return gui
end

-- ===================== Notificações animadas =====================
K.notifyLog = K.notifyLog or {}
local holder
local live = {}
local lastKey, lastAt = "", 0

local function ensureHolder()
    if holder and holder.Parent then return true end
    local ok = pcall(function()
        holder = Instance.new("Frame")
        holder.Name = "Toasts"
        holder.BackgroundTransparency = 1
        holder.Size = UDim2.new(0, 280, 1, -100)
        holder.Position = UDim2.new(1, -292, 0, 84)
        holder.Parent = getGui()
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 6)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.VerticalAlignment = Enum.VerticalAlignment.Top
        lay.Parent = holder
    end)
    return ok and holder ~= nil
end

local function kindColor(title)
    local t = tostring(title):lower()
    if t:find("erro") or t:find("error") or t:find("falha") or t:find("fail") then return THEME.bad end
    if t:find("pronto") or t:find("ready") or t:find("salv") or t:find("saved") then return THEME.acc2 end
    return THEME.acc
end

local order = 0
local function dismiss(entry)
    if not entry or entry.gone then return end
    entry.gone = true
    pcall(function()
        TS:Create(entry.card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            {Position = UDim2.new(1, 40, 0, 0), BackgroundTransparency = 1}):Play()
    end)
    task.delay(0.25, function() if entry.wrap then entry.wrap:Destroy() end end)
    for i = #live, 1, -1 do if live[i] == entry then table.remove(live, i) end end
end

function V.toast(title, text, duration)
    if not ensureHolder() then return false end
    local ok = pcall(function()
        local col = kindColor(title)
        local wrap = Instance.new("Frame")
        wrap.BackgroundTransparency = 1
        wrap.Size = UDim2.new(1, 0, 0, 0)
        wrap.AutomaticSize = Enum.AutomaticSize.Y
        order = order + 1
        wrap.LayoutOrder = order
        wrap.Parent = holder
        local card = Instance.new("Frame")
        card.BackgroundColor3 = THEME.bg
        card.BackgroundTransparency = 0.08
        card.Size = UDim2.new(1, 0, 0, 0)
        card.AutomaticSize = Enum.AutomaticSize.Y
        card.Position = UDim2.new(1, 40, 0, 0)
        card.Parent = wrap
        corner(card, 10)
        stroke(card, col, 1.2)
        local content = Instance.new("Frame")
        content.BackgroundTransparency = 1
        content.Size = UDim2.new(1, 0, 0, 0)
        content.AutomaticSize = Enum.AutomaticSize.Y
        content.Parent = card
        local pad = Instance.new("UIPadding")
        pad.PaddingLeft = UDim.new(0, 14) pad.PaddingRight = UDim.new(0, 10)
        pad.PaddingTop = UDim.new(0, 8) pad.PaddingBottom = UDim.new(0, 10)
        pad.Parent = content
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 2)
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Parent = content
        local bar = Instance.new("Frame")
        bar.BackgroundColor3 = col
        bar.BorderSizePixel = 0
        bar.Size = UDim2.new(0, 3, 1, -16)
        bar.Position = UDim2.new(0, 5, 0, 8)
        bar.ZIndex = 2
        bar.Parent = card
        local lt = mkLabel(content, tostring(title), 13, col, true)
        lt.Size = UDim2.new(1, 0, 0, 16) lt.LayoutOrder = 1
        lt.AutomaticSize = Enum.AutomaticSize.Y
        local lx = mkLabel(content, tostring(text), 12, THEME.txt, false)
        lx.Size = UDim2.new(1, 0, 0, 14) lx.LayoutOrder = 2
        lx.AutomaticSize = Enum.AutomaticSize.Y
        local prog = Instance.new("Frame")
        prog.BackgroundColor3 = col
        prog.BackgroundTransparency = 0.35
        prog.BorderSizePixel = 0
        prog.Size = UDim2.new(1, 0, 0, 2)
        prog.LayoutOrder = 3
        prog.Parent = content
        local btn = Instance.new("TextButton")
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.ZIndex = 5
        btn.Parent = card
        local entry = {wrap = wrap, card = card}
        live[#live + 1] = entry
        btn.MouseButton1Click:Connect(function() dismiss(entry) end)
        TS:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0, 0, 0, 0)}):Play()
        TS:Create(prog, TweenInfo.new(duration, Enum.EasingStyle.Linear), {Size = UDim2.new(0, 0, 0, 2)}):Play()
        task.delay(duration, function() dismiss(entry) end)
        while #live > math.max(1, math.floor(CFG.V25_ToastMax or 4)) do dismiss(live[1]) end
    end)
    return ok
end

local origNotify = K.notify
-- Modo silencioso (padrão): corta avisos de "informação", mantém erros e respostas aos seus cliques.
local QUIET_TITLES = {["ULT!"] = true, ["Auto Escape"] = true, ["Camera TP"] = true, ["Auto-GG"] = true, ["Troll"] = true}
local seenQuiet = {}
local function quietDrop(title, text)
    if CFG.V25_Quiet == false then return false end
    local t, x = tostring(title), tostring(text)
    if QUIET_TITLES[t] then return true end
    if t == "Auto Trashcan" and x:find("eliminado", 1, true) then return true end
    -- "Grave X na aba Calibração" / dicas repetidas: só uma vez por sessão
    if (t == "Calibração" or t == "Calibration") and (x:find("Grave", 1, true) or x:find("Record", 1, true)) then
        if seenQuiet[x] then return true end
        seenQuiet[x] = true
    end
    -- qualquer aviso igual não repete em 8 s
    local k = t .. "|" .. x
    if seenQuiet[k] and tick() - seenQuiet[k] < 8 and not (t:find("Anti%-Kick") or t:find("Duel")) then return true end
    seenQuiet[k] = tick()
    return false
end

function K.notify(title, text, duration)
    duration = duration or 4
    title, text = K.tr(title), K.tr(text)
    if K.noiseNotify and K.noiseNotify(title, text) then return end
    if quietDrop(title, text) then return end
    local key = tostring(title) .. "|" .. tostring(text)
    if key == lastKey and tick() - lastAt < 1.2 then return end
    lastKey, lastAt = key, tick()
    table.insert(K.notifyLog, {t = os.time(), title = tostring(title), text = tostring(text)})
    if #K.notifyLog > 60 then table.remove(K.notifyLog, 1) end
    if CFG.V25_Toasts ~= false and V.toast(title, text, math.max(1.5, duration)) then return end
    return origNotify(title, text, duration)
end
V.origNotify = origNotify

function V.notifyHistory(n)
    local out = {}
    for i = math.max(1, #K.notifyLog - (n or 8) + 1), #K.notifyLog do
        local e = K.notifyLog[i]
        out[#out + 1] = os.date("%H:%M:%S", e.t) .. "  " .. e.title .. ": " .. e.text
    end
    return table.concat(out, "\n")
end

-- ===================== Boas-vindas =====================
-- avisa uma vez o que o executor atual NÃO tem (e o que o hub faz no lugar)
function V.compatToast()
    local c = K.COMPAT
    if not c or V._compatShown then return end
    V._compatShown = true
    local miss = c.missing or {}
    local parts = {}
    for _, m in ipairs(miss) do parts[#parts + 1] = m[1] end
    if #parts == 0 then return end
    K.notify(L("Executor: ", "Executor: ") .. tostring(c.name),
        L("Sem: ", "Missing: ") .. table.concat(parts, ", ") .. L(". Essas funções ficam limitadas, o resto funciona.", ". Those features are limited, everything else works."), 8)
end

function V.welcome()
    task.delay(5.5, function() pcall(V.compatToast) end)
    if CFG.V25_Welcome == false then return end
    pcall(function()
        local g = getGui()
        local f = Instance.new("Frame")
        f.AnchorPoint = Vector2.new(0.5, 0)
        f.Position = UDim2.new(0.5, 0, 0, -90)
        f.Size = UDim2.new(0, 300, 0, 64)
        f.BackgroundColor3 = THEME.bg
        f.BackgroundTransparency = 0.05
        f.Parent = g
        corner(f, 14)
        local st = stroke(f, THEME.acc, 2)
        local grad = Instance.new("UIGradient")
        grad.Color = ColorSequence.new(THEME.acc, THEME.acc2)
        grad.Parent = st
        local t1 = mkLabel(f, "Kovak HUB " .. tostring(K.VERSION), 18, THEME.txt, true)
        t1.Position = UDim2.new(0, 16, 0, 8) t1.Size = UDim2.new(1, -32, 0, 22)
        local hint = (UIS.TouchEnabled and not UIS.KeyboardEnabled)
            and L("Toque no botão Kovak para abrir o menu.", "Tap the Kovak button to open the menu.")
            or L("RightShift abre e fecha o menu.", "RightShift opens and closes the menu.")
        local t2 = mkLabel(f, tostring(K.getUIClass and K.getUIClass() or "") .. "  •  " .. hint, 12, THEME.mut, false)
        t2.Position = UDim2.new(0, 16, 0, 34) t2.Size = UDim2.new(1, -32, 0, 22)
        t2.TextTruncate = Enum.TextTruncate.AtEnd
        local rot = RS.RenderStepped:Connect(function(dt) grad.Rotation = (grad.Rotation + 120 * dt) % 360 end)
        TS:Create(f, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5, 0, 0, 14)}):Play()
        task.delay(4.2, function()
            pcall(function()
                TS:Create(f, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = UDim2.new(0.5, 0, 0, -90)}):Play()
            end)
            task.delay(0.45, function() rot:Disconnect() f:Destroy() end)
        end)
    end)
end

-- ===================== Lista de toggles (vem da UI) =====================
local function toggleList()
    if K.uiToggleList then
        local ok, list = pcall(K.uiToggleList)
        if ok and type(list) == "table" then return list end
    end
    return {}
end
V.toggleList = toggleList

local function titleOf(key)
    for _, e in ipairs(toggleList()) do if e.key == key then return e.title end end
    return key
end

-- ===================== Perfis =====================
local function parseProfiles()
    local out, order = {}, {}
    for chunk in tostring(CFG.V25_Profiles or ""):gmatch("[^;]+") do
        local name, keys = chunk:match("^([^=]+)=(.*)$")
        if name then
            local set = {}
            for k in keys:gmatch("[^,]+") do set[#set + 1] = k end
            out[name] = set
            order[#order + 1] = name
        end
    end
    return out, order
end
local function saveProfiles(map, order)
    local parts = {}
    for _, n in ipairs(order) do
        if map[n] then parts[#parts + 1] = n .. "=" .. table.concat(map[n], ",") end
    end
    CFG.V25_Profiles = table.concat(parts, ";")
    pcall(K.saveConfig)
end
local function cleanName(n)
    n = tostring(n or ""):gsub("[;=,]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return n:sub(1, 24)
end
function V.profileNames()
    local _, order = parseProfiles()
    return order
end
function V.profileSave(name)
    name = cleanName(name)
    if name == "" then return false, L("Dê um nome ao perfil.", "Give the profile a name.") end
    local map, order = parseProfiles()
    local keys = {}
    for _, e in ipairs(toggleList()) do
        if CFG[e.key] == true and not tostring(e.key):find("^V25_") then keys[#keys + 1] = e.key end
    end
    if not map[name] then order[#order + 1] = name end
    map[name] = keys
    saveProfiles(map, order)
    return true, #keys
end
function V.profileDelete(name)
    local map, order = parseProfiles()
    if not map[name] then return false end
    map[name] = nil
    for i = #order, 1, -1 do if order[i] == name then table.remove(order, i) end end
    saveProfiles(map, order)
    return true
end
local loadingProfile = false
function V.profileLoad(name)
    local map = parseProfiles()
    local want = map[name]
    if not want or loadingProfile then return false end
    loadingProfile = true
    local set = {}
    for _, k in ipairs(want) do set[k] = true end
    task.spawn(function()
        local n = 0
        for _, e in ipairs(toggleList()) do
            if not tostring(e.key):find("^V25_") then
                local should = set[e.key] == true
                if (CFG[e.key] == true) ~= should then
                    pcall(K.uiToggle, {key = e.key}, should)
                    n = n + 1
                    task.wait(0.04)
                end
            end
        end
        loadingProfile = false
        K.notify(L("Perfil", "Profile"), name .. ": " .. n .. L(" alterações.", " changes."), 3)
    end)
    return true
end

-- ===================== Roda rápida =====================
local wheel = {root = nil, open = false, items = {}}
local function favList()
    local out = {}
    for k in tostring(CFG.V25_Fav or ""):gmatch("[^,]+") do out[#out + 1] = k end
    return out
end
function V.favSet(list)
    while #list > 8 do table.remove(list) end
    CFG.V25_Fav = table.concat(list, ",")
    if wheel.root then V.setWheel(true) end
end
function V.favAdd(key)
    local l = favList()
    for _, k in ipairs(l) do if k == key then return false end end
    if #l >= 8 then return false end
    l[#l + 1] = key
    V.favSet(l)
    return true
end
function V.favClear() V.favSet({}) end
function V.favRemoveLast()
    local l = favList()
    table.remove(l)
    V.favSet(l)
end
function V.favTitles()
    local out = {}
    for _, k in ipairs(favList()) do out[#out + 1] = (k == "@stop") and L("Parar tudo", "Stop everything") or titleOf(k) end
    return out
end

local function shortName(s)
    s = tostring(s):gsub("%b()", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local w = {}
    for x in s:gmatch("%S+") do w[#w + 1] = x end
    if #w >= 2 then return w[1]:sub(1, 6) .. "\n" .. w[2]:sub(1, 6) end
    return s:sub(1, 8)
end

local function closeWheelItems(animate)
    for _, it in ipairs(wheel.items) do
        if it.btn and it.btn.Parent then
            if animate then
                pcall(function()
                    TS:Create(it.btn, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, TextTransparency = 1}):Play()
                end)
                task.delay(0.2, function() it.btn:Destroy() end)
            else
                it.btn:Destroy()
            end
        end
    end
    wheel.items = {}
    wheel.open = false
end

local function refreshItemColors()
    for _, it in ipairs(wheel.items) do
        if it.btn and it.btn.Parent and it.key ~= "@stop" then
            local on = CFG[it.key] == true
            it.btn.BackgroundColor3 = on and THEME.acc2 or THEME.card
            it.btn.TextColor3 = on and Color3.fromRGB(10, 10, 20) or THEME.txt
        end
    end
end

local function openWheelItems()
    closeWheelItems(false)
    local favs = favList()
    if #favs == 0 then
        K.notify(L("Roda rápida", "Quick wheel"), L("Adicione favoritos na aba Início.", "Add favorites on the Home tab."), 4)
        return
    end
    wheel.open = true
    local n = #favs
    local radius = 40 + CFG.V25_WheelSize * 0.9 + n * 3
    local isz = 46
    -- perto da borda da tela os itens abrem em leque virado para o centro; no meio, círculo completo
    local vp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(800, 600)
    local c = wheel.root.AbsolutePosition + wheel.root.AbsoluteSize / 2
    local margin = radius + isz / 2 + 6
    local nearEdge = c.X < margin or c.Y < margin or c.X > vp.X - margin or c.Y > vp.Y - margin
    local toCenter = math.atan2(vp.Y / 2 - c.Y, vp.X / 2 - c.X)
    for i, key in ipairs(favs) do
        local ang
        if nearEdge then
            ang = (n == 1) and toCenter or (toCenter - math.pi / 2 + (i - 1) / (n - 1) * math.pi)
        else
            ang = (i - 1) / n * math.pi * 2 - math.pi / 2
        end
        local b = Instance.new("TextButton")
        b.AnchorPoint = Vector2.new(0.5, 0.5)
        b.Size = UDim2.fromOffset(isz, isz)
        b.Position = UDim2.new(0.5, 0, 0.5, 0)
        b.BackgroundColor3 = THEME.card
        b.BackgroundTransparency = 0.05
        b.Font = Enum.Font.GothamBold
        b.TextSize = 9
        b.TextColor3 = THEME.txt
        b.TextWrapped = true
        b.AutoButtonColor = false
        b.Text = (key == "@stop") and L("PARAR\nTUDO", "STOP\nALL") or shortName(titleOf(key))
        b.ZIndex = 3
        b.Parent = wheel.root
        corner(b, isz)
        stroke(b, THEME.acc, 1.2)
        local it = {btn = b, key = key}
        wheel.items[#wheel.items + 1] = it
        b.MouseButton1Click:Connect(function()
            if key == "@stop" then
                if K.stopEverything then K.stopEverything() end
            else
                pcall(K.uiToggle, {key = key}, not (CFG[key] == true))
            end
            task.delay(0.12, refreshItemColors)
        end)
        TS:Create(b, TweenInfo.new(0.28 + i * 0.03, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            {Position = UDim2.new(0.5, math.cos(ang) * radius, 0.5, math.sin(ang) * radius)}):Play()
    end
    refreshItemColors()
end

function V.setWheel(on)
    CFG.V25_WheelOn = on and true or false
    if wheel.spin then wheel.spin:Disconnect() wheel.spin = nil end
    if wheel.move then wheel.move:Disconnect() wheel.move = nil end
    if wheel.root then closeWheelItems(false) wheel.root:Destroy() wheel.root = nil end
    if not on then return end
    local size = math.clamp(CFG.V25_WheelSize or 54, 36, 90)
    local root = Instance.new("Frame")
    root.Name = "Wheel"
    root.BackgroundTransparency = 1
    root.Size = UDim2.fromOffset(size, size)
    root.Position = UDim2.new(CFG.V25_WheelX, 0, CFG.V25_WheelY, 0)
    root.Parent = getGui()
    wheel.root = root
    local center = Instance.new("TextButton")
    center.Size = UDim2.new(1, 0, 1, 0)
    center.BackgroundColor3 = THEME.bg
    center.BackgroundTransparency = 0.05
    center.Font = Enum.Font.GothamBold
    center.TextSize = math.floor(size * 0.38)
    center.TextColor3 = THEME.acc2
    center.Text = "K"
    center.AutoButtonColor = false
    center.ZIndex = 4
    center.Parent = root
    corner(center, size)
    local st = stroke(center, THEME.acc, 2)
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new(THEME.acc, THEME.acc2)
    grad.Parent = st
    local spin = RS.RenderStepped:Connect(function(dt)
        if not root.Parent then return end
        grad.Rotation = (grad.Rotation + (wheel.open and 220 or 40) * dt) % 360
    end)
    wheel.spin = spin
    -- toque abre/fecha; arrastar move a roda
    local dragging, moved, startPos, startMouse = false, false, nil, nil
    center.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            startPos = root.AbsolutePosition
            startMouse = Vector2.new(input.Position.X, input.Position.Y)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    if dragging and not moved then
                        if wheel.open then closeWheelItems(true) else openWheelItems() end
                    elseif moved and root.Parent then
                        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800, 600)
                        CFG.V25_WheelX = math.clamp(root.AbsolutePosition.X / vp.X, 0, 0.95)
                        CFG.V25_WheelY = math.clamp(root.AbsolutePosition.Y / vp.Y, 0, 0.92)
                    end
                    dragging = false
                end
            end)
        end
    end)
    wheel.move = UIS.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local d = Vector2.new(input.Position.X, input.Position.Y) - startMouse
        if not moved and d.Magnitude < 8 then return end
        moved = true
        if wheel.open then closeWheelItems(false) end
        root.Position = UDim2.fromOffset(startPos.X + d.X, startPos.Y + d.Y)
    end)
end

-- ===================== Diagnóstico =====================
local CAPS = {"hookmetamethod", "hookfunction", "getgenv", "writefile", "readfile", "isfile", "makefolder", "setclipboard",
    "toclipboard", "queue_on_teleport", "getconnections", "firesignal", "checkcaller", "newcclosure", "setfpscap", "request", "identifyexecutor"}

function V.capabilities()
    local env = (getgenv and getgenv()) or (getfenv and getfenv()) or _G
    local out = {}
    for _, c in ipairs(CAPS) do
        local ok, v = pcall(function() return env[c] end)
        out[#out + 1] = {name = c, ok = ok and v ~= nil}
    end
    return out
end

local function executorName()
    local ok, a, b = pcall(function() return identifyexecutor() end)
    if ok and a then return tostring(a) .. (b and (" " .. tostring(b)) or "") end
    return "?"
end

local fpsAvg = 60
track(RS.Heartbeat:Connect(function(dt) fpsAvg = fpsAvg + (1 / math.max(dt, 1e-3) - fpsAvg) * 0.05 end))
function V.fps() return math.floor(fpsAvg + 0.5) end
function V.ping()
    local ok, v = pcall(function()
        return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
    end)
    return ok and math.floor(v + 0.5) or 0
end
function V.activeCount()
    local n = 0
    for _, e in ipairs(toggleList()) do if CFG[e.key] == true then n = n + 1 end end
    return n
end
function V.statusText()
    local ready, rem = true, 0
    if K.dashReady then ready, rem = K.dashReady() end
    return string.format("FPS %d   Ping %d ms\n%s %s\n%s %d\nDash: %s",
        V.fps(), V.ping(), L("Classe", "Class"), tostring(K.getUIClass and K.getUIClass() or "?"),
        L("Recursos ligados", "Features on"), V.activeCount(),
        ready and L("pronto", "ready") or string.format(L("recarga %.1fs", "cooldown %.1fs"), rem or 0))
end

function V.report()
    local lines = {"Kovak HUB " .. tostring(K.VERSION) .. " - " .. L("relatório de diagnóstico", "diagnostic report")}
    lines[#lines + 1] = "Executor: " .. executorName()
    lines[#lines + 1] = L("Plataforma", "Platform") .. ": " .. ((UIS.TouchEnabled and not UIS.KeyboardEnabled) and "mobile" or "pc")
    lines[#lines + 1] = L("Classe", "Class") .. ": " .. tostring(K.getUIClass and K.getUIClass() or "?")
    lines[#lines + 1] = string.format("FPS %d / Ping %d ms", V.fps(), V.ping())
    local caps = {}
    for _, c in ipairs(V.capabilities()) do caps[#caps + 1] = (c.ok and "+" or "-") .. c.name end
    lines[#lines + 1] = "Executor API: " .. table.concat(caps, " ")
    lines[#lines + 1] = "K.CAN_RECORD: " .. tostring(K.CAN_RECORD)
    local failed = {}
    for _, f in ipairs(K.failedModules or {}) do failed[#failed + 1] = tostring(type(f) == "table" and f.name or f) end
    lines[#lines + 1] = L("Módulos com falha", "Failed modules") .. ": " .. (#failed > 0 and table.concat(failed, ", ") or L("nenhum", "none"))
    local mods = {}
    for name in pairs(K.mods or {}) do mods[#mods + 1] = name end
    table.sort(mods)
    lines[#lines + 1] = L("Módulos carregados", "Loaded modules") .. ": " .. table.concat(mods, ", ")
    local on = {}
    for _, e in ipairs(toggleList()) do if CFG[e.key] == true then on[#on + 1] = e.key end end
    lines[#lines + 1] = L("Ligados", "Enabled") .. ": " .. (#on > 0 and table.concat(on, ", ") or "-")
    if K.dashReady then
        local ok, rem = K.dashReady()
        lines[#lines + 1] = string.format("Dash: CD=%.2f %s", CFG.DashCD or 0, ok and "ready" or string.format("(%.1fs)", rem))
    end
    lines[#lines + 1] = L("Últimos erros", "Latest errors") .. ":"
    local errs = K.errLog or {}
    if #errs == 0 then lines[#lines + 1] = "  -" end
    for i = math.max(1, #errs - 14), #errs do
        local e = errs[i]
        lines[#lines + 1] = "  " .. os.date("%H:%M:%S", e.t) .. " " .. e.where .. ": " .. e.err:sub(1, 200)
    end
    return table.concat(lines, "\n")
end

function V.copyReport()
    local rep = V.report()
    if K.copyText and K.copyText(rep) then
        K.notify(L("Diagnóstico", "Diagnostics"), L("Relatório copiado.", "Report copied."), 3)
    else
        pcall(writefile, "KovakHUB_Report.txt", rep)
        K.notify(L("Diagnóstico", "Diagnostics"), L("Sem clipboard: salvo em KovakHUB_Report.txt", "No clipboard: saved to KovakHUB_Report.txt"), 5)
    end
end
function V.clearErrors() K.errLog = {} end

function V.reapply()
    if CFG.V25_WheelOn then V.setWheel(true) end
end

-- Só é chamado ao reexecutar o hub (K.destroyAll): o "Parar tudo" da UI não inclui este módulo,
-- porque a roda e as notificações fazem parte da interface.
function V.stopAll()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    if wheel.spin then pcall(function() wheel.spin:Disconnect() end) wheel.spin = nil end
    if wheel.move then pcall(function() wheel.move:Disconnect() end) wheel.move = nil end
    wheel.root, wheel.items, wheel.open = nil, {}, false
    live = {}
    holder = nil
    if gui then pcall(function() gui:Destroy() end) gui = nil end
end

return V
