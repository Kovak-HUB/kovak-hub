-- Kovak HUB V3 - loader
-- CONFIGURE AQUI: usuário, repo e branch onde VOCÊ subiu todos os arquivos .lua.
-- Se o usuário do GitHub for outro, todos os módulos dão 404 até corrigir isto.
local GITHUB_USER = "Kovak-HUB"
local GITHUB_REPO = "kovak-hub"
local GITHUB_BRANCH = "main"

local BASE_URL = "https://raw.githubusercontent.com/" .. GITHUB_USER .. "/" .. GITHUB_REPO
    .. "/" .. GITHUB_BRANCH .. "/"
shared.KovakBaseUrl = BASE_URL -- utils.lua e o recarregamento da UI leem daqui

-- Ordem crítica: cada módulo depende dos anteriores
local MODULES = {
    "utils", "i18n", "combat", "movement", "techs", "techlib", "troll",
    "executor", "sukuna", "emotes", "extras", "power", "shield", "ultra", "arena", "swapset", "v1", "v25", "chess", "duel", "fun", "v3", "autos", "utech", "arcade", "delta", "preview", "ui",
}

-- Módulos extras: se faltarem no GitHub, o hub abre sem eles (só avisa quais subir)
local OPTIONAL = {i18n = true, arena = true, swapset = true, v1 = true, v25 = true, chess = true, duel = true, fun = true, v3 = true, autos = true, utech = true, arcade = true, delta = true}
local MIRROR = "https://cdn.jsdelivr.net/gh/" .. GITHUB_USER .. "/" .. GITHUB_REPO .. "@" .. GITHUB_BRANCH .. "/"

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local function getGuiParent()
    local ok, hui = pcall(function()
        return gethui and gethui()
    end)
    if ok and hui then return hui end
    local okCore = pcall(function() return CoreGui.Name end)
    if okCore then return CoreGui end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local function loaderLang()
    local lang = "pt"
    pcall(function()
        if isfile and isfile("KovakHUB_Lang.txt") then
            local v = readfile("KovakHUB_Lang.txt")
            if tostring(v):lower():find("en") then lang = "en" end
        end
    end)
    return lang
end
local LLANG = loaderLang()
local function LT(pt, en) return LLANG == "en" and en or pt end

-- Não depende de SetCore (falha silenciosa em vários executores)
local function showErrorGui(failed, titleText, titleColor)
    local gui = Instance.new("ScreenGui")
    gui.Name = "KovakLoaderError"
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 999
    gui.Parent = getGuiParent()

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromOffset(460, 40 + #failed * 36 + 52)
    frame.Position = UDim2.new(0.5, -230, 0.3, 0)
    frame.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -16, 0, 32)
    title.Position = UDim2.fromOffset(8, 4)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 16
    title.TextColor3 = titleColor or Color3.fromRGB(255, 80, 80)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = titleText or LT("Kovak HUB: falha ao carregar módulos", "Kovak HUB: failed to load modules")
    title.Parent = frame

    for i, f in ipairs(failed) do
        local row = Instance.new("TextLabel")
        row.Size = UDim2.new(1, -16, 0, 32)
        row.Position = UDim2.fromOffset(8, 36 + (i - 1) * 36)
        row.BackgroundTransparency = 1
        row.Font = Enum.Font.Gotham
        row.TextSize = 13
        row.TextColor3 = Color3.fromRGB(230, 230, 235)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.TextWrapped = true
        row.Text = f.name .. ": " .. tostring(f.err):gsub("https?://[^%s]+", "[link]")
        row.Parent = frame
    end

    local close = Instance.new("TextButton")
    close.Size = UDim2.fromOffset(100, 30)
    close.Position = UDim2.new(1, -108, 1, -38)
    close.BackgroundColor3 = Color3.fromRGB(255, 80, 80)
    close.Font = Enum.Font.GothamBold
    close.TextSize = 13
    close.TextColor3 = Color3.new(1, 1, 1)
    close.Text = "Fechar"
    close.Parent = frame
    Instance.new("UICorner", close).CornerRadius = UDim.new(0, 6)
    close.MouseButton1Click:Connect(function() gui:Destroy() end)
end


-- ===================== Tela de carregamento animada =====================
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local function createLoadingScreen(total)
    local ok, api = pcall(function()
        local VIOLET, MINT = Color3.fromRGB(139, 92, 246), Color3.fromRGB(34, 211, 166)
        local gui = Instance.new("ScreenGui")
        gui.Name = "KovakLoading"
        gui.ResetOnSpawn = false
        gui.IgnoreGuiInset = true
        gui.DisplayOrder = 998
        gui.Parent = getGuiParent()

        local dim = Instance.new("Frame")
        dim.Size = UDim2.fromScale(1, 1)
        dim.BackgroundColor3 = Color3.fromRGB(6, 4, 14)
        dim.BackgroundTransparency = 1
        dim.BorderSizePixel = 0
        dim.ClipsDescendants = true
        dim.Parent = gui
        TweenService:Create(dim, TweenInfo.new(0.5), {BackgroundTransparency = 0.12}):Play()

        -- partículas flutuando
        local rnd = Random.new()
        local parts = {}
        for i = 1, 38 do
            local d = Instance.new("Frame")
            local sz = rnd:NextInteger(2, 6)
            d.Size = UDim2.fromOffset(sz, sz)
            d.Position = UDim2.fromScale(rnd:NextNumber(), rnd:NextNumber())
            d.BackgroundColor3 = (i % 3 == 0) and MINT or VIOLET
            d.BackgroundTransparency = rnd:NextNumber(0.35, 0.85)
            d.BorderSizePixel = 0
            d.Parent = dim
            Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
            parts[i] = {f = d, vx = rnd:NextNumber(-0.01, 0.01), vy = -rnd:NextNumber(0.01, 0.045), x = d.Position.X.Scale, y = d.Position.Y.Scale}
        end

        local card = Instance.new("Frame")
        card.AnchorPoint = Vector2.new(0.5, 0.5)
        card.Position = UDim2.fromScale(0.5, 0.5)
        card.Size = UDim2.fromOffset(340, 190)
        card.BackgroundColor3 = Color3.fromRGB(16, 12, 30)
        card.BackgroundTransparency = 0.05
        card.BorderSizePixel = 0
        card.Parent = gui
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 18)
        local stroke = Instance.new("UIStroke", card)
        stroke.Thickness = 2.5
        stroke.Color = Color3.new(1, 1, 1)
        local sg = Instance.new("UIGradient", stroke)
        sg.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(0.35, MINT),
            ColorSequenceKeypoint.new(0.7, VIOLET), ColorSequenceKeypoint.new(1, MINT),
        })
        local scale = Instance.new("UIScale", card)
        scale.Scale = 0.5
        TweenService:Create(scale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()

        -- anéis orbitais atrás do logo
        local function ring(size, thick, speed)
            local r = Instance.new("Frame")
            r.AnchorPoint = Vector2.new(0.5, 0.5)
            r.Position = UDim2.new(0.5, 0, 0, 52)
            r.Size = UDim2.fromOffset(size, size)
            r.BackgroundTransparency = 1
            r.Parent = card
            Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
            local st = Instance.new("UIStroke", r)
            st.Thickness = thick
            st.Color = Color3.new(1, 1, 1)
            local g = Instance.new("UIGradient", st)
            g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, VIOLET), ColorSequenceKeypoint.new(1, MINT)})
            g.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 0.2)})
            return {g = g, speed = speed}
        end
        local rings = {ring(70, 3, 220), ring(54, 2, -300)}

        -- logo letra por letra
        local word = "KOVAK"
        local letters = {}
        local lw = 30
        for i = 1, #word do
            local l = Instance.new("TextLabel")
            l.Size = UDim2.fromOffset(lw, 40)
            l.AnchorPoint = Vector2.new(0.5, 0.5)
            l.Position = UDim2.new(0.5, (i - (#word + 1) / 2) * (lw + 2), 0, 52)
            l.BackgroundTransparency = 1
            l.Font = Enum.Font.GothamBlack
            l.TextSize = 34
            l.Text = word:sub(i, i)
            l.TextColor3 = Color3.new(1, 1, 1)
            l.TextTransparency = 1
            l.Parent = card
            local lg = Instance.new("UIGradient", l)
            lg.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromRGB(216, 200, 255)), ColorSequenceKeypoint.new(1, MINT)})
            lg.Rotation = 90
            letters[i] = l
            task.delay(0.12 * i, function()
                TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Back), {TextTransparency = 0, Position = UDim2.new(0.5, (i - (#word + 1) / 2) * (lw + 2), 0, 52)}):Play()
            end)
            l.Position = l.Position + UDim2.fromOffset(0, -18)
        end
        local badge = Instance.new("TextLabel")
        badge.Size = UDim2.fromOffset(74, 18)
        badge.AnchorPoint = Vector2.new(0.5, 0)
        badge.Position = UDim2.new(0.5, 0, 0, 82)
        badge.BackgroundColor3 = VIOLET
        badge.BackgroundTransparency = 0.15
        badge.Font = Enum.Font.GothamBold
        badge.TextSize = 11
        badge.TextColor3 = Color3.new(1, 1, 1)
        badge.Text = "HUB  V2.5"
        badge.Parent = card
        Instance.new("UICorner", badge).CornerRadius = UDim.new(1, 0)

        local status = Instance.new("TextLabel")
        status.Size = UDim2.new(1, -24, 0, 16)
        status.Position = UDim2.fromOffset(12, 112)
        status.BackgroundTransparency = 1
        status.Font = Enum.Font.GothamMedium
        status.TextSize = 12
        status.TextColor3 = Color3.fromRGB(190, 184, 220)
        status.Text = LT("Iniciando...", "Starting...")
        status.Parent = card

        local back = Instance.new("Frame")
        back.Size = UDim2.new(1, -44, 0, 10)
        back.Position = UDim2.fromOffset(22, 136)
        back.BackgroundColor3 = Color3.fromRGB(36, 28, 60)
        back.BorderSizePixel = 0
        back.ClipsDescendants = true
        back.Parent = card
        Instance.new("UICorner", back).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.fromScale(0, 1)
        fill.BackgroundColor3 = Color3.new(1, 1, 1)
        fill.BorderSizePixel = 0
        fill.Parent = back
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local fg = Instance.new("UIGradient", fill)
        fg.Color = ColorSequence.new(VIOLET, MINT)
        local shine = Instance.new("Frame")
        shine.Size = UDim2.fromOffset(40, 10)
        shine.BackgroundColor3 = Color3.new(1, 1, 1)
        shine.BackgroundTransparency = 0.7
        shine.BorderSizePixel = 0
        shine.Parent = back

        local pct = Instance.new("TextLabel")
        pct.Size = UDim2.new(1, 0, 0, 14)
        pct.Position = UDim2.fromOffset(0, 152)
        pct.BackgroundTransparency = 1
        pct.Font = Enum.Font.GothamBold
        pct.TextSize = 11
        pct.TextColor3 = Color3.fromRGB(150, 144, 190)
        pct.Text = "0%"
        pct.Parent = card

        local tips = {
            LT("Dica: ligue uma tech para abrir o mini painel.", "Tip: enable a tech to open its mini panel."),
            LT("Dica: 'Gravar tech' copia a sua tech de verdade.", "Tip: 'Record tech' copies your real tech."),
            LT("Dica: peça ajuda para a Delta.", "Tip: ask Delta for help."),
            LT("Dica: calibre o dash para as techs não falharem.", "Tip: calibrate the dash so techs never misfire."),
        }
        local tip = Instance.new("TextLabel")
        tip.Size = UDim2.new(1, -20, 0, 14)
        tip.Position = UDim2.new(0, 10, 1, -20)
        tip.BackgroundTransparency = 1
        tip.Font = Enum.Font.Gotham
        tip.TextSize = 10
        tip.TextColor3 = Color3.fromRGB(125, 118, 165)
        tip.Text = tips[1]
        tip.Parent = card

        local alive = true
        local displayed = 0
        local target = 0
        local conn = RunService.RenderStepped:Connect(function(dt)
            local t = os.clock()
            sg.Rotation = (t * 140) % 360
            for _, r in ipairs(rings) do r.g.Rotation = (t * r.speed) % 360 end
            fg.Offset = Vector2.new(math.sin(t * 3) * 0.2, 0)
            displayed = displayed + (target - displayed) * math.min(1, dt * 8)
            fill.Size = UDim2.fromScale(math.clamp(displayed, 0, 1), 1)
            pct.Text = math.floor(displayed * 100 + 0.5) .. "%"
            local bw = back.AbsoluteSize.X
            shine.Position = UDim2.fromOffset(((t * 0.9) % 1.4 - 0.2) * bw, 0)
            for _, p in ipairs(parts) do
                p.x = p.x + p.vx * dt
                p.y = p.y + p.vy * dt
                if p.y < -0.05 then p.y = 1.05 p.x = rnd:NextNumber() end
                p.f.Position = UDim2.fromScale(p.x % 1, p.y)
            end
            badge.BackgroundTransparency = 0.15 + math.sin(t * 4) * 0.12
        end)
        task.spawn(function()
            local i = 1
            while alive do
                task.wait(1.6)
                if not alive then break end
                i = i % #tips + 1
                tip.Text = tips[i]
            end
        end)

        local obj = {}
        function obj.step(i, name)
            if not alive then return end
            status.Text = LT("Carregando ", "Loading ") .. tostring(name) .. "..."
            target = i / total
        end
        -- pergunta o idioma dentro do cartão (bloqueia até escolher) -> devolve "pt"/"en", skip
        function obj.askLang()
            local choice, skip = nil, false
            for _, o in ipairs({status, back, pct, tip, shine}) do o.Visible = false end
            local pane = Instance.new("Frame")
            pane.BackgroundTransparency = 1
            pane.Size = UDim2.new(1, 0, 0, 100)
            pane.Position = UDim2.fromOffset(0, 96)
            pane.Parent = card
            local q = Instance.new("TextLabel")
            q.Size = UDim2.new(1, -20, 0, 18)
            q.Position = UDim2.fromOffset(10, 0)
            q.BackgroundTransparency = 1
            q.Font = Enum.Font.GothamMedium
            q.TextSize = 13
            q.TextColor3 = Color3.fromRGB(215, 208, 240)
            q.Text = "Idioma / Language"
            q.Parent = pane
            local function mkBtn(txt, x, lang)
                local b = Instance.new("TextButton")
                b.Size = UDim2.fromOffset(142, 40)
                b.Position = UDim2.fromOffset(x, 24)
                b.BackgroundColor3 = lang == "pt" and VIOLET or MINT
                b.Font = Enum.Font.GothamBold
                b.TextSize = 15
                b.TextColor3 = Color3.new(1, 1, 1)
                b.Text = txt
                b.AutoButtonColor = true
                b.Parent = pane
                Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
                b.MouseButton1Click:Connect(function() choice = lang end)
            end
            mkBtn("Português", 18, "pt")
            mkBtn("English", 180, "en")
            local sk = Instance.new("TextButton")
            sk.Size = UDim2.new(1, -36, 0, 22)
            sk.Position = UDim2.fromOffset(18, 72)
            sk.BackgroundTransparency = 1
            sk.Font = Enum.Font.Gotham
            sk.TextSize = 11
            sk.TextColor3 = Color3.fromRGB(150, 144, 190)
            sk.Text = "[ ] Nunca mais perguntar / Never ask again"
            sk.Parent = pane
            sk.MouseButton1Click:Connect(function()
                skip = not skip
                sk.Text = (skip and "[x] " or "[ ] ") .. "Nunca mais perguntar / Never ask again"
                sk.TextColor3 = skip and MINT or Color3.fromRGB(150, 144, 190)
            end)
            while not choice and alive do task.wait(0.1) end
            pane:Destroy()
            for _, o in ipairs({status, back, pct, tip, shine}) do o.Visible = true end
            return choice or "pt", skip
        end
        -- some enquanto a ui pede a key/modo (modais próprios); volta com resume()
        function obj.pause() if alive then gui.Enabled = false end end
        function obj.resume() if alive then gui.Enabled = true end end
        function obj.say(text) if alive then status.Text = text end end
        function obj.done(text)
            if not alive then return end
            gui.Enabled = true
            alive = false
            target = 1
            status.Text = text or LT("Pronto!", "Ready!")
            task.delay(0.6, function()
                -- explosão de anel e saída
                local burst = Instance.new("Frame")
                burst.AnchorPoint = Vector2.new(0.5, 0.5)
                burst.Position = UDim2.fromScale(0.5, 0.5)
                burst.Size = UDim2.fromOffset(60, 60)
                burst.BackgroundTransparency = 1
                burst.Parent = gui
                Instance.new("UICorner", burst).CornerRadius = UDim.new(1, 0)
                local bs = Instance.new("UIStroke", burst)
                bs.Thickness = 4
                bs.Color = MINT
                TweenService:Create(burst, TweenInfo.new(0.6, Enum.EasingStyle.Quad), {Size = UDim2.fromOffset(900, 900)}):Play()
                TweenService:Create(bs, TweenInfo.new(0.6), {Transparency = 1}):Play()
                TweenService:Create(scale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.05}):Play()
                TweenService:Create(dim, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
                task.delay(0.65, function()
                    conn:Disconnect()
                    gui:Destroy()
                end)
            end)
        end
        return obj
    end)
    if ok then return api end
    return {step = function() end, done = function() end, askLang = function() return LLANG, false end, pause = function() end, resume = function() end, say = function() end}
end

local loaded = {}
local failed = {}
local missingOptional = {}

local function fetch(name)
    local urls = {
        BASE_URL .. name .. ".lua?t=" .. tostring(os.time()),
        BASE_URL .. name .. ".lua",
        MIRROR .. name .. ".lua",
    }
    local lastErr = LT("sem resposta", "no response")
    for _, url in ipairs(urls) do
        local ok, src = pcall(function()
            local okg, r = pcall(function() return game:HttpGet(url) end)
            if okg and type(r) == "string" and #r > 0 then return r end
            local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
            if req then
                local r2 = req({Url = url, Method = "GET"})
                if type(r2) == "table" and type(r2.Body) == "string" then return r2.Body end
            end
            return r
        end)
        if ok and type(src) == "string" and #src > 0 and not src:match("^%s*404") and not src:match("^%s*<!DOCTYPE") then
            return src, nil
        end
        lastErr = ok and "404/vazio" or "HTTP"
        task.wait(0.15)
    end
    return nil, lastErr
end

-- 1) a tela de carregamento aparece primeiro
local loadScreen = createLoadingScreen(#MODULES)

-- 2) baixa tudo em paralelo (4 de cada vez) enquanto a pessoa escolhe o idioma
local srcs, errs = {}, {}
do
    local nextIdx = 1
    for _ = 1, 4 do
        task.spawn(function()
            while true do
                local idx = nextIdx
                nextIdx = nextIdx + 1
                local name = MODULES[idx]
                if not name then return end
                local src, err = fetch(name)
                srcs[name] = src or false
                errs[name] = err
            end
        end)
    end
end

-- 3) idioma: pergunta aqui (e grava) se ainda não foi decidido
do
    local saved, skipAsk
    pcall(function() saved = isfile and isfile("KovakHUB_Lang.txt") and tostring(readfile("KovakHUB_Lang.txt")) or nil end)
    pcall(function() skipAsk = isfile and isfile("KovakHUB_LangSkip.txt") end)
    if saved ~= "en" and saved ~= "pt" then saved = nil end
    if skipAsk and saved then
        LLANG = saved
    else
        local lang, skip = loadScreen.askLang()
        LLANG = lang
        if writefile then
            pcall(writefile, "KovakHUB_Lang.txt", lang)
            if skip then pcall(writefile, "KovakHUB_LangSkip.txt", "1") end
        end
    end
    shared.KovakLang = LLANG
end

local function finishLoad()
    if shared.KovakLoadFinished then return end
    shared.KovakLoadFinished = true
    loadScreen.done(#failed > 0 and LT("Alguns módulos falharam", "Some modules failed") or LT("Pronto!", "Ready!"))
end
shared.KovakLoadFinished = nil
-- a ui chama isto depois da key/modo, antes de montar a janela
shared.KovakLoadResume = function()
    loadScreen.resume()
    loadScreen.say(LT("Montando a interface...", "Building the interface..."))
    task.delay(25, finishLoad) -- segurança: a tela nunca fica presa
end

for idx, name in ipairs(MODULES) do
    loadScreen.step(idx, name)
    local waited = 0
    while srcs[name] == nil and waited < 90 do task.wait(0.05) waited = waited + 0.05 end
    local src, err = srcs[name] or nil, errs[name]
    if not src then
        if OPTIONAL[name] then
            table.insert(missingOptional, {name = name .. ".lua", err = LT("não está no GitHub (suba este arquivo)", "not on GitHub (upload this file)")})
        else
            table.insert(failed, {name = name, err = LT("404 ou falha: ", "404 or failure: ") .. tostring(err or "timeout") .. LT(" (confira usuário/repo/branch no topo do loader)", " (check user/repo/branch at the top of the loader)")})
        end
    else
        local fn, compileErr = loadstring(src, "=" .. name)
        if not fn then
            table.insert(failed, {name = name, err = "loadstring: " .. tostring(compileErr)})
        else
            if name == "ui" then
                -- a UI bloqueia nos painéis de key/modo: roda em outra thread e a tela some só no fim
                loaded[name] = true
                loadScreen.pause()
                task.spawn(function()
                    local okUi, errUi = pcall(fn)
                    if not okUi then showErrorGui({{name = "ui", err = LT("execução: ", "execution: ") .. tostring(errUi)}}) end
                    finishLoad()
                end)
            else
                local okRun, result = pcall(fn)
                if okRun then
                    loaded[name] = result
                else
                    table.insert(OPTIONAL[name] and missingOptional or failed, {name = name, err = LT("execução: ", "execution: ") .. tostring(result)})
                end
            end
        end
    end

    -- utils é base de tudo: sem ele não adianta seguir
    if name == "utils" and not loaded.utils then break end
end

-- sem a ui (falha antes dela), a tela precisa sair
if not loaded.ui then finishLoad() end

if shared.Kovak then
    shared.Kovak.modules = loaded
    local names = {}
    for _, f in ipairs(failed) do names[#names + 1] = f.name end
    for _, f in ipairs(missingOptional) do names[#names + 1] = f.name end
    shared.Kovak.failedModules = names
end

if #failed > 0 then
    showErrorGui(failed)
elseif #missingOptional > 0 then
    showErrorGui(missingOptional, LT("Kovak HUB abriu sem alguns módulos extras", "Kovak HUB opened without some extra modules"), Color3.fromRGB(255, 200, 70))
end
