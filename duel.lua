-- Kovak HUB V3 - duel
-- Modo Duelos: dois jogadores com o hub, em servidor privado, escolhem modo e funções, o hub é resetado,
-- os dois vão para uma plataforma enorme e distante com área limite, 2 vidas cada, pontos/ranking local,
-- xadrez enquanto espera e vigilância mútua (anti-cheat). Nada aqui foi testado dentro do Roblox.
--
-- Limites honestos: não existe servidor central, então a busca é por troca de links de servidor privado e o
-- ranking é local (cada um guarda o seu). A vigilância usa o que o jogo replica do oponente (posição, animações,
-- vida) e o que o hub do oponente declara; um cliente modificado pode mentir, por isso as regras dependem
-- de os dois usarem o hub.

local K = shared.Kovak
local D = {}
K.mods.duel = D

local CFG = K.CFG
local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LP = Players.LocalPlayer

for k, v in pairs({D_RingInstant = true, D_Watch = true}) do if CFG[k] == nil then CFG[k] = v end end

local function L(pt, en) return (K.getLang and K.getLang() == "en") and en or pt end
D.L = L

-- ===================== Constantes (ajuste fino dentro do jogo) =====================
local LIVES = 2
local CENTER = Vector3.new(24000, 400, 24000)
local PLAT_HALF = 1000        -- plataforma de 2000 x 2000 studs
local LIMIT = 760             -- passou daqui = perde
local WARN_DIST = 140         -- avisa quando faltar isso para o limite
local SPAWN_DIST = 70         -- cada um começa a 70 studs do centro
local FALL_Y = 80             -- caiu mais que isso abaixo da plataforma = fora
local SELF_STRIKES = 2        -- avisos por função fora da lista antes de desclassificar (1 = na hora)
local TP_JUMP = 120           -- salto de posição em 0,1 s considerado teleporte
local SPEED_MAX = 75          -- studs/s médios em 1,5 s considerados velocidade anormal
local HOVER_TIME = 2.5        -- segundos parado no ar considerados voo
local CD_STRIKES = 3          -- reinícios antecipados da mesma animação (sem cooldown)
local PSKILL_DIST = 60        -- morte instantânea a mais que isso do oponente = suspeita

local THEME = (K.mods.v1 and K.mods.v1.THEME) or {}
local C_BG = Color3.fromRGB(18, 14, 32)
local C_CARD = Color3.fromRGB(32, 25, 56)
local C_LINE = Color3.fromRGB(58, 48, 92)
local C_ACC = Color3.fromRGB(139, 92, 246)
local C_MINT = Color3.fromRGB(34, 211, 166)
local C_TXT = Color3.fromRGB(236, 233, 250)
local C_MUT = Color3.fromRGB(160, 150, 195)
local C_BAD = Color3.fromRGB(239, 68, 68)
local C_WARN = Color3.fromRGB(250, 190, 60)

-- ===================== Dados salvos (ranking local) =====================
local FILE = "KovakHUB_Duels.json"
local data = {rating = 1000, wins = 0, losses = 0, dq = 0, streak = 0, best = 1000, hist = {}, h2h = {}, links = {mine = "", opp = ""}}

local function loadData()
    pcall(function()
        if isfile and isfile(FILE) then
            local d = HttpService:JSONDecode(readfile(FILE))
            if type(d) == "table" then
                for k, v in pairs(d) do data[k] = v end
            end
        end
    end)
    data.hist = type(data.hist) == "table" and data.hist or {}
    data.h2h = type(data.h2h) == "table" and data.h2h or {}
    data.links = type(data.links) == "table" and data.links or {mine = "", opp = ""}
end
local function saveData()
    pcall(function() writefile(FILE, HttpService:JSONEncode(data)) end)
end
loadData()

local TIERS = {
    {0, "Bronze"}, {1100, "Prata"}, {1300, "Ouro"}, {1500, "Platina"}, {1700, "Diamante"}, {1900, "Mestre"},
}
local function tierOf(r)
    local name = TIERS[1][2]
    for _, t in ipairs(TIERS) do if r >= t[1] then name = t[2] end end
    return name
end
D.tierOf = tierOf

local function eloDelta(mine, theirs, score)
    local exp = 1 / (1 + 10 ^ ((theirs - mine) / 400))
    local d = math.floor(32 * (score - exp) + 0.5)
    if score == 1 and d < 6 then d = 6 end
    if score == 0 and d > -6 then d = -6 end
    return d
end

-- ===================== Servidor privado e links =====================
function D.inPrivate()
    local ok, id = pcall(function() return game.PrivateServerId end)
    return ok and type(id) == "string" and id ~= ""
end
function D.isOwner()
    local ok, id = pcall(function() return game.PrivateServerOwnerId end)
    return ok and type(id) == "number" and id ~= 0 and id == LP.UserId
end

function D.parseLink(s)
    s = tostring(s or "")
    local code = s:match("privateServerLinkCode=([%w%-_]+)")
    local place = s:match("/games/(%d+)")
    return code, place
end

-- Sorteio determinístico: os dois lados calculam o mesmo resultado com os mesmos dois links.
function D.draw(myLink, oppLink)
    local mc, oc = D.parseLink(myLink), D.parseLink(oppLink)
    if mc and oc then
        if mc == oc then return nil, L("Os dois links são iguais.", "Both links are the same.") end
        local a, b = mc, oc
        if a > b then a, b = b, a end
        local h = 0
        for i = 1, #(a .. "|" .. b) do h = (h * 31 + (a .. "|" .. b):byte(i)) % 2147483647 end
        local host = (h % 2 == 0) and a or b
        return host == mc and "me" or "opp", L("Sorteado entre os dois servidores.", "Drawn between both servers.")
    elseif mc then
        return "me", L("Só você tem servidor: o duelo é no seu.", "Only you have a server: duel is on yours.")
    elseif oc then
        return "opp", L("Só o oponente tem servidor: o duelo é no dele.", "Only the opponent has a server: duel is on theirs.")
    end
    return nil, L("Cole pelo menos um link de servidor privado.", "Paste at least one private server link.")
end

function D.setLinks(mine, opp)
    data.links.mine = tostring(mine or "")
    data.links.opp = tostring(opp or "")
    saveData()
end
function D.getLinks() return data.links.mine or "", data.links.opp or "" end

function D.openServer(link)
    link = tostring(link or "")
    local code, place = D.parseLink(link)
    if not code then
        K.notify("Duelos", L("Link de servidor privado inválido.", "Invalid private server link."), 4)
        return false
    end
    local url = "https://www.roblox.com/games/" .. (place or tostring(game.PlaceId)) .. "?privateServerLinkCode=" .. code
    local opened = pcall(function() game:GetService("GuiService"):OpenBrowserWindow(url) end)
    local copied = K.copyText and K.copyText(url)
    if opened then
        K.notify("Duelos", L("Abrindo o servidor do duelo...", "Opening the duel server..."), 4)
    elseif copied then
        K.notify("Duelos", L("Link copiado: cole no navegador para entrar.", "Link copied: paste it in your browser to join."), 6)
    else
        K.notify("Duelos", L("Não consegui abrir nem copiar o link.", "Could not open or copy the link."), 5)
    end
    return opened or copied
end

-- ===================== Estado =====================
local S = {}
local ui = {}          -- widgets
local conns = {}       -- conexões a desligar no teardown
local peers = {}       -- jogadores com o hub que anunciaram presença
local seenSeq = {}
local seq = math.random(1, 900000)
local arenaModel
local origTechRun
local snapshot = {}
local savedCF

local function freshOpp()
    return {rating = 1000, ready = false, mode = nil, ver = -1, parts = {}, picks = nil, seen = tick(), chess = false}
end

local function resetState()
    S.state = "idle"
    S.oppName = nil
    S.target = nil
    S.isHost = false
    S.mode = "three"
    S.picks = {}
    S.pickVer = 0
    S.ready = false
    S.opp = freshOpp()
    S.flags = {rst = false, arena = false, pos = {}}
    S.lives = {me = LIVES, opp = LIVES}
    S.round = 1
    S.phase = "none"
    S.strikes = {self = 0, tp = 0, speed = 0, hover = 0, cd = {}}
    S.endInfo = nil
    S.chessWait = false
    S.chessInvite = false
end
S.session = 0
resetState()

local function note(text, dur, title)
    pcall(K.notify, title or "Duelos", text, dur or 4)
end

-- ===================== Rede =====================
local function send(typ, ...)
    seq = seq + 1
    local parts = {typ}
    for _, a in ipairs({...}) do parts[#parts + 1] = tostring(a) end
    parts[#parts + 1] = tostring(seq)
    pcall(K.broadcastMessage, "DUEL:" .. table.concat(parts, "|"))
end

local function myCode()
    local c = D.parseLink(data.links.mine)
    return c or "-"
end

-- ===================== Funções disponíveis =====================
local function funcList()
    local out = {{key = "@techs", title = L("Tech Lib (executar techs)", "Tech Lib (run techs)")}}
    local ok, list = pcall(K.uiToggleList or function() return {} end)
    if ok and type(list) == "table" then
        for _, e in ipairs(list) do out[#out + 1] = e end
    end
    return out
end
local function titleOfKey(key)
    for _, e in ipairs(funcList()) do if e.key == key then return e.title end end
    return key
end

local function pickLimit()
    if S.mode == "one" then return 1 elseif S.mode == "three" then return 3 end
    return 9999
end
local function countSet(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function setToList(t)
    local l = {}
    for k in pairs(t) do l[#l + 1] = k end
    table.sort(l)
    return l
end

-- ===================== Ajudantes do personagem =====================
local function placeChar(cf)
    for _ = 1, 8 do
        local root = K.getRoot()
        if not root then task.wait(0.2) else
            pcall(function()
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = cf
            end)
            task.wait(0.12)
            if (root.Position - cf.Position).Magnitude < 20 then return true end
        end
    end
    return false
end
local function anchor(on)
    local root = K.getRoot()
    if root then pcall(function() root.Anchored = on and true or false end) end
end
local function mySide()
    return (LP.Name:lower() < tostring(S.oppName or ""):lower()) and -1 or 1
end
local function spawnCF()
    local side = mySide()
    local pos = CENTER + Vector3.new(side * SPAWN_DIST, 6, 0)
    return CFrame.lookAt(pos, CENTER + Vector3.new(0, 6, 0))
end
local function oppPlayer() return S.oppName and Players:FindFirstChild(S.oppName) or nil end

-- ===================== Arena =====================
local function mkPart(parent, size, pos, color, mat, transp, collide)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = collide ~= false
    p.CanQuery = collide ~= false
    p.CanTouch = false
    p.Size = size
    p.Position = pos
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Transparency = transp or 0
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function buildArena()
    if arenaModel then pcall(function() arenaModel:Destroy() end) end
    local m = Instance.new("Model")
    m.Name = "KovakDuelArena"
    local top = CENTER.Y
    mkPart(m, Vector3.new(PLAT_HALF * 2, 8, PLAT_HALF * 2), CENTER - Vector3.new(0, 4, 0), Color3.fromRGB(28, 20, 52))
    -- linhas de grade a cada 100 studs
    for i = -9, 9 do
        local off = i * 100
        local lc = (i == 0) and C_MINT or Color3.fromRGB(70, 52, 130)
        mkPart(m, Vector3.new(2 * LIMIT, 0.2, i == 0 and 2 or 0.8), CENTER + Vector3.new(0, 0.1, off), lc, Enum.Material.Neon, 0.4, false)
        mkPart(m, Vector3.new(i == 0 and 2 or 0.8, 0.2, 2 * LIMIT), CENTER + Vector3.new(off, 0.1, 0), lc, Enum.Material.Neon, 0.4, false)
    end
    -- faixa de perigo (limite até a borda): 4 placas vermelhas
    local band = PLAT_HALF - LIMIT
    local mid = (PLAT_HALF + LIMIT) / 2
    local red = Color3.fromRGB(190, 30, 50)
    mkPart(m, Vector3.new(PLAT_HALF * 2, 0.3, band), CENTER + Vector3.new(0, 0.15, mid), red, Enum.Material.Neon, 0.35, false)
    mkPart(m, Vector3.new(PLAT_HALF * 2, 0.3, band), CENTER + Vector3.new(0, 0.15, -mid), red, Enum.Material.Neon, 0.35, false)
    mkPart(m, Vector3.new(band, 0.3, PLAT_HALF * 2), CENTER + Vector3.new(mid, 0.15, 0), red, Enum.Material.Neon, 0.35, false)
    mkPart(m, Vector3.new(band, 0.3, PLAT_HALF * 2), CENTER + Vector3.new(-mid, 0.15, 0), red, Enum.Material.Neon, 0.35, false)
    -- paredes de vidro vermelho no limite (só visuais)
    local wallH = 90
    mkPart(m, Vector3.new(2 * LIMIT, wallH, 1), CENTER + Vector3.new(0, wallH / 2, LIMIT), red, Enum.Material.Neon, 0.82, false)
    mkPart(m, Vector3.new(2 * LIMIT, wallH, 1), CENTER + Vector3.new(0, wallH / 2, -LIMIT), red, Enum.Material.Neon, 0.82, false)
    mkPart(m, Vector3.new(1, wallH, 2 * LIMIT), CENTER + Vector3.new(LIMIT, wallH / 2, 0), red, Enum.Material.Neon, 0.82, false)
    mkPart(m, Vector3.new(1, wallH, 2 * LIMIT), CENTER + Vector3.new(-LIMIT, wallH / 2, 0), red, Enum.Material.Neon, 0.82, false)
    -- pontos de início
    for _, side in ipairs({-1, 1}) do
        mkPart(m, Vector3.new(14, 0.3, 14), CENTER + Vector3.new(side * SPAWN_DIST, 0.2, 0), side == -1 and C_ACC or C_MINT, Enum.Material.Neon, 0.3, false)
    end
    m.Parent = workspace
    arenaModel = m
end

-- ===================== Persistência de resultado =====================
local function applyResult(kind, oppName, oppRating, livesText, modeName)
    local score = (kind == "win" or kind == "dq_win" or kind == "walkover") and 1 or 0
    local delta = 0
    if kind ~= "void" then
        delta = eloDelta(data.rating, oppRating or 1000, score)
        if kind == "walkover" then delta = math.max(3, math.floor(delta / 2)) end
        if kind == "dq_loss" then delta = delta - 20 end
        if kind == "win" and livesText == "2-0" then delta = delta + 4 end
        if kind == "dq_win" then delta = math.max(delta, 6) end
    end
    data.rating = math.max(0, data.rating + delta)
    data.best = math.max(data.best or 1000, data.rating)
    if kind ~= "void" then
        if score == 1 then
            data.wins = data.wins + 1
            data.streak = math.max(0, data.streak) + 1
        else
            data.losses = data.losses + 1
            data.streak = 0
            if kind == "dq_loss" then data.dq = data.dq + 1 end
        end
        local h = data.h2h[oppName] or {w = 0, l = 0}
        if score == 1 then h.w = h.w + 1 else h.l = h.l + 1 end
        data.h2h[oppName] = h
    end
    table.insert(data.hist, 1, {t = os.time(), opp = oppName, res = kind, delta = delta, mode = modeName, lives = livesText})
    while #data.hist > 30 do table.remove(data.hist) end
    saveData()
    return delta
end

local MODE_NAME = {one = {"1 função", "1 function"}, three = {"3 funções", "3 functions"}, free = {"Livre", "Free"}}
local function modeLabel(m) local t = MODE_NAME[m] or MODE_NAME.three return L(t[1], t[2]) end

local RES_NAME = {
    win = {"Vitória", "Win"}, loss = {"Derrota", "Loss"}, dq_win = {"Vitória (oponente desclassificado)", "Win (opponent disqualified)"},
    dq_loss = {"Desclassificado", "Disqualified"}, walkover = {"Vitória (oponente saiu)", "Win (opponent left)"},
    void = {"Anulado (sem pontos)", "Void (no points)"},
}

-- ===================== Interface (criação) =====================
local function mk(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r) local c = Instance.new("UICorner", o) c.CornerRadius = UDim.new(0, r or 10) return c end
local function stroke(o, color, th, tr)
    local s = Instance.new("UIStroke", o)
    s.Color, s.Thickness, s.Transparency = color or C_LINE, th or 1.5, tr or 0
    return s
end
local function tween(o, t, props, style, dir)
    local tw = TS:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function ensureGui()
    if ui.gui and ui.gui.Parent then return ui.gui end
    local parent
    pcall(function() parent = K.getGuiParent() end)
    parent = parent or LP:WaitForChild("PlayerGui")
    local g = Instance.new("ScreenGui")
    g.Name = "KovakDuel"
    g.ResetOnSpawn = false
    g.IgnoreGuiInset = true
    g.DisplayOrder = 900
    g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    g.Parent = parent
    ui.gui = g
    return g
end

local refreshLobby, updateHud

local function scaleFor(w, h)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 450)
    return math.min(1, (vp.X - 16) / w, (vp.Y - 16) / h)
end

-- ----- Lobby -----
local function destroyLobby()
    if ui.lobby then pcall(function() ui.lobby:Destroy() end) end
    ui.lobby, ui.chips, ui.modeBtns = nil, nil, nil
end

local function playerCard(parent, x, isMe)
    local card = mk("Frame", parent, {Size = UDim2.fromOffset(276, 84), Position = UDim2.fromOffset(x, 46), BackgroundColor3 = C_CARD, BorderSizePixel = 0})
    corner(card, 12)
    stroke(card, isMe and C_ACC or C_MINT, 1.5, 0.35)
    local av = mk("ImageLabel", card, {Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(10, 12), BackgroundColor3 = C_BG, BorderSizePixel = 0, Image = ""})
    corner(av, 30)
    local name = mk("TextLabel", card, {Size = UDim2.new(1, -86, 0, 20), Position = UDim2.fromOffset(78, 10), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_TXT, Text = "?", TextTruncate = Enum.TextTruncate.AtEnd})
    local rank = mk("TextLabel", card, {Size = UDim2.new(1, -86, 0, 16), Position = UDim2.fromOffset(78, 31), BackgroundTransparency = 1,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_MUT, Text = ""})
    local pill = mk("TextLabel", card, {Size = UDim2.fromOffset(120, 20), Position = UDim2.fromOffset(78, 54), BackgroundColor3 = C_LINE, BorderSizePixel = 0,
        Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = C_TXT, Text = ""})
    corner(pill, 10)
    return {card = card, av = av, name = name, rank = rank, pill = pill}
end

local function setAvatar(img, userId)
    if not userId then img.Image = "" return end
    img.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=150&h=150"
end

local function openLobby()
    destroyLobby()
    local g = ensureGui()
    local W, H = 600, 408
    local root = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H),
        BackgroundColor3 = C_BG, BorderSizePixel = 0})
    corner(root, 16)
    local st = stroke(root, Color3.new(1, 1, 1), 2.5, 0)
    local grad = Instance.new("UIGradient", st)
    grad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, C_ACC), ColorSequenceKeypoint.new(0.5, C_MINT), ColorSequenceKeypoint.new(1, C_ACC)})
    local sc = Instance.new("UIScale", root)
    sc.Scale = 0.01
    tween(sc, 0.4, {Scale = scaleFor(W + 8, H + 8)}, Enum.EasingStyle.Back)
    conns[#conns + 1] = RS.Heartbeat:Connect(function(dt) if grad.Parent then grad.Rotation = (grad.Rotation + 60 * dt) % 360 end end)
    ui.lobby = root
    ui.lobbyScale = sc

    -- cabeçalho
    mk("TextLabel", root, {Size = UDim2.fromOffset(300, 30), Position = UDim2.fromOffset(16, 8), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
        TextSize = 20, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_TXT, Text = L("DUELO KOVAK", "KOVAK DUEL")})
    ui.status = mk("TextLabel", root, {Size = UDim2.fromOffset(330, 30), Position = UDim2.fromOffset(180, 8), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = C_MINT, Text = "", TextTruncate = Enum.TextTruncate.AtEnd})
    local hide = mk("TextButton", root, {Size = UDim2.fromOffset(60, 26), Position = UDim2.fromOffset(W - 72, 10), BackgroundColor3 = C_LINE, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = C_TXT, Text = L("Ocultar", "Hide")})
    corner(hide, 8)
    hide.MouseButton1Click:Connect(function() root.Visible = false end)

    -- cartões dos jogadores
    ui.meCard = playerCard(root, 12, true)
    ui.oppCard = playerCard(root, 312, false)
    mk("TextLabel", root, {Size = UDim2.fromOffset(24, 84), Position = UDim2.fromOffset(288, 46), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
        TextSize = 14, TextColor3 = C_WARN, Text = "VS"})
    ui.meCard.name.Text = LP.Name
    setAvatar(ui.meCard.av, LP.UserId)

    -- modo
    ui.modeLbl = mk("TextLabel", root, {Size = UDim2.fromOffset(180, 30), Position = UDim2.fromOffset(14, 138), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_MUT, Text = ""})
    ui.modeBtns = {}
    for i, m in ipairs({"one", "three", "free"}) do
        local b = mk("TextButton", root, {Size = UDim2.fromOffset(120, 28), Position = UDim2.fromOffset(190 + (i - 1) * 128, 139), BackgroundColor3 = C_CARD,
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = C_TXT, Text = modeLabel(m), AutoButtonColor = true})
        corner(b, 8)
        ui.modeBtns[m] = b
        b.MouseButton1Click:Connect(function() D.setMode(m) end)
    end

    -- funções
    local search = mk("TextBox", root, {Size = UDim2.fromOffset(292, 26), Position = UDim2.fromOffset(12, 176), BackgroundColor3 = C_CARD, Font = Enum.Font.Gotham,
        TextSize = 12, TextColor3 = C_TXT, PlaceholderText = L("Buscar função...", "Search function..."), PlaceholderColor3 = C_MUT, Text = "", ClearTextOnFocus = false})
    corner(search, 8)
    ui.pickInfo = mk("TextLabel", root, {Size = UDim2.fromOffset(292, 16), Position = UDim2.fromOffset(12, 204), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_MUT, Text = ""})
    local list = mk("ScrollingFrame", root, {Size = UDim2.fromOffset(292, 110), Position = UDim2.fromOffset(12, 222), BackgroundColor3 = C_CARD, BorderSizePixel = 0,
        ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
    corner(list, 10)
    local ll = Instance.new("UIListLayout", list)
    ll.Padding = UDim.new(0, 3)
    local lp = Instance.new("UIPadding", list)
    lp.PaddingTop, lp.PaddingLeft, lp.PaddingRight, lp.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 4), UDim.new(0, 4)
    ui.chips = {}
    for _, e in ipairs(funcList()) do
        local b = mk("TextButton", list, {Size = UDim2.new(1, -4, 0, 24), BackgroundColor3 = C_LINE, Font = Enum.Font.GothamMedium, TextSize = 12,
            TextColor3 = C_TXT, Text = e.title, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, AutoButtonColor = true})
        corner(b, 6)
        mk("UIPadding", b, {PaddingLeft = UDim.new(0, 8)})
        ui.chips[e.key] = {btn = b, title = e.title}
        b.MouseButton1Click:Connect(function() D.togglePick(e.key) end)
    end
    search:GetPropertyChangedSignal("Text"):Connect(function()
        local q = search.Text:lower()
        for _, c in pairs(ui.chips or {}) do c.btn.Visible = q == "" or c.title:lower():find(q, 1, true) ~= nil end
    end)

    -- escolhas do oponente
    mk("TextLabel", root, {Size = UDim2.fromOffset(270, 20), Position = UDim2.fromOffset(318, 176), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C_TXT, Text = L("Escolhas do oponente", "Opponent's picks")})
    local oppBox = mk("ScrollingFrame", root, {Size = UDim2.fromOffset(270, 134), Position = UDim2.fromOffset(318, 198), BackgroundColor3 = C_CARD, BorderSizePixel = 0,
        ScrollBarThickness = 4, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
    corner(oppBox, 10)
    ui.oppPicks = mk("TextLabel", oppBox, {Size = UDim2.new(1, -12, 0, 0), Position = UDim2.fromOffset(8, 6), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = C_TXT, Text = "-"})

    -- rodapé
    ui.readyBtn = mk("TextButton", root, {Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(12, 354), BackgroundColor3 = C_MINT, Font = Enum.Font.GothamBlack,
        TextSize = 15, TextColor3 = Color3.fromRGB(10, 30, 24), Text = L("PRONTO", "READY")})
    corner(ui.readyBtn, 10)
    ui.readyBtn.MouseButton1Click:Connect(function() D.setReady(not S.ready) end)
    ui.chessBtn = mk("TextButton", root, {Size = UDim2.fromOffset(150, 40), Position = UDim2.fromOffset(172, 354), BackgroundColor3 = C_ACC, Font = Enum.Font.GothamBold,
        TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = L("Jogar xadrez", "Play chess")})
    corner(ui.chessBtn, 10)
    ui.chessBtn.MouseButton1Click:Connect(function() D.chessInvite() end)
    local leave = mk("TextButton", root, {Size = UDim2.fromOffset(120, 40), Position = UDim2.fromOffset(W - 132, 354), BackgroundColor3 = Color3.fromRGB(190, 60, 80),
        Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), Text = L("Sair", "Leave")})
    corner(leave, 10)
    leave.MouseButton1Click:Connect(function() D.cancel() end)

    -- convite de xadrez recebido
    ui.invite = mk("Frame", root, {Size = UDim2.fromOffset(250, 40), Position = UDim2.fromOffset(332, 354), BackgroundColor3 = C_CARD, Visible = false})
    corner(ui.invite, 10)
    stroke(ui.invite, C_WARN, 1.5, 0)
    mk("TextLabel", ui.invite, {Size = UDim2.fromOffset(120, 40), Position = UDim2.fromOffset(6, 0), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 11, TextColor3 = C_WARN, TextWrapped = true, Text = L("Convite de xadrez!", "Chess invite!")})
    local yes = mk("TextButton", ui.invite, {Size = UDim2.fromOffset(56, 28), Position = UDim2.fromOffset(128, 6), BackgroundColor3 = C_MINT, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = Color3.fromRGB(10, 30, 24), Text = L("Aceitar", "Accept")})
    corner(yes, 8)
    local no = mk("TextButton", ui.invite, {Size = UDim2.fromOffset(56, 28), Position = UDim2.fromOffset(188, 6), BackgroundColor3 = C_LINE, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = C_TXT, Text = L("Recusar", "Decline")})
    corner(no, 8)
    yes.MouseButton1Click:Connect(function() D.chessAnswer(true) end)
    no.MouseButton1Click:Connect(function() D.chessAnswer(false) end)

    refreshLobby()
end

function refreshLobby()
    if not ui.lobby then return end
    local limit = pickLimit()
    local n = countSet(S.picks)
    -- status
    local txt
    if S.state == "searching" then txt = L("Procurando oponente neste servidor... (peça para ele abrir a aba Duelos)", "Looking for an opponent in this server... (ask them to open the Duels tab)")
    elseif S.state == "lobby" then txt = L("Escolha suas funções e aperte PRONTO.", "Pick your functions and press READY.")
    elseif S.state == "reset" then txt = L("Resetando o hub e preparando a arena...", "Resetting the hub and preparing the arena...")
    else txt = "" end
    ui.status.Text = txt
    -- cartões
    local tier = tierOf(data.rating)
    ui.meCard.rank.Text = tier .. "  •  " .. tostring(data.rating) .. " " .. L("pts", "pts")
    ui.meCard.pill.Text = S.ready and L("PRONTO", "READY") or L("Escolhendo...", "Choosing...")
    ui.meCard.pill.BackgroundColor3 = S.ready and C_MINT or C_LINE
    ui.meCard.pill.TextColor3 = S.ready and Color3.fromRGB(10, 30, 24) or C_TXT
    if S.oppName then
        ui.oppCard.name.Text = S.oppName
        local p = oppPlayer()
        setAvatar(ui.oppCard.av, p and p.UserId)
        ui.oppCard.rank.Text = tierOf(S.opp.rating) .. "  •  " .. tostring(S.opp.rating) .. " " .. L("pts", "pts")
        ui.oppCard.pill.Text = S.opp.ready and L("PRONTO", "READY") or L("Escolhendo...", "Choosing...")
        ui.oppCard.pill.BackgroundColor3 = S.opp.ready and C_MINT or C_LINE
        ui.oppCard.pill.TextColor3 = S.opp.ready and Color3.fromRGB(10, 30, 24) or C_TXT
    else
        ui.oppCard.name.Text = L("Aguardando...", "Waiting...")
        ui.oppCard.rank.Text = ""
        ui.oppCard.pill.Text = ""
        setAvatar(ui.oppCard.av, nil)
    end
    -- modo
    ui.modeLbl.Text = (S.isHost and L("Modo (você escolhe):", "Mode (you choose):") or (L("Modo (anfitrião", "Mode (host") .. (S.oppName and (": " .. S.oppName) or "") .. "):"))
    for m, b in pairs(ui.modeBtns) do
        b.BackgroundColor3 = (S.mode == m) and C_ACC or C_CARD
        b.TextTransparency = (S.isHost or S.mode == m) and 0 or 0.5
    end
    -- funções
    ui.pickInfo.Text = L("Escolhidas: ", "Picked: ") .. n .. (limit < 9999 and ("/" .. limit) or "")
    for key, c in pairs(ui.chips or {}) do
        local on = S.picks[key] == true
        c.btn.BackgroundColor3 = on and C_ACC or C_LINE
        c.btn.Text = (on and "✔ " or "") .. c.title
    end
    -- oponente
    if S.opp.picks then
        local l = {}
        for _, k in ipairs(setToList(S.opp.picks)) do l[#l + 1] = "• " .. titleOfKey(k) end
        ui.oppPicks.Text = #l > 0 and table.concat(l, "\n") or L("(nenhuma ainda)", "(none yet)")
    else
        ui.oppPicks.Text = S.oppName and L("Escolhendo...", "Choosing...") or "-"
    end
    -- botões
    ui.readyBtn.Text = S.ready and L("CANCELAR PRONTO", "UNREADY") or L("PRONTO", "READY")
    ui.readyBtn.BackgroundColor3 = S.ready and C_WARN or C_MINT
    ui.chessBtn.Visible = (S.state == "lobby")
    ui.readyBtn.Visible = (S.state == "lobby")
    ui.invite.Visible = S.chessInvite == true
end

-- ----- HUD da arena -----
local function destroyHud()
    if ui.hud then pcall(function() ui.hud:Destroy() end) end
    if ui.count then pcall(function() ui.count:Destroy() end) end
    ui.hud, ui.count, ui.hearts = nil, nil, nil
end

local function buildHud()
    destroyHud()
    local g = ensureGui()
    local hud = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -80), Size = UDim2.fromOffset(440, 74), BackgroundColor3 = C_BG, BackgroundTransparency = 0.1, BorderSizePixel = 0})
    corner(hud, 14)
    stroke(hud, C_ACC, 2, 0.2)
    local sc = Instance.new("UIScale", hud)
    sc.Scale = scaleFor(460, 200)
    ui.hud = hud
    tween(hud, 0.5, {Position = UDim2.new(0.5, 0, 0, 10)}, Enum.EasingStyle.Back)
    local function side(x, align, name, color)
        mk("TextLabel", hud, {Size = UDim2.fromOffset(170, 22), Position = UDim2.fromOffset(x, 8), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack,
            TextSize = 14, TextXAlignment = align, TextColor3 = color, Text = name, TextTruncate = Enum.TextTruncate.AtEnd})
    end
    side(12, Enum.TextXAlignment.Left, LP.Name, C_MINT)
    side(258, Enum.TextXAlignment.Right, tostring(S.oppName or "?"), C_ACC)
    ui.hearts = {me = {}, opp = {}}
    for i = 1, LIVES do
        local a = mk("Frame", hud, {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(12 + (i - 1) * 24, 36), BackgroundColor3 = C_BAD, BorderSizePixel = 0})
        corner(a, 9)
        ui.hearts.me[i] = a
        local b = mk("Frame", hud, {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(410 - (i - 1) * 24, 36), BackgroundColor3 = C_BAD, BorderSizePixel = 0})
        corner(b, 9)
        ui.hearts.opp[i] = b
    end
    ui.roundLbl = mk("TextLabel", hud, {Size = UDim2.fromOffset(120, 22), Position = UDim2.fromOffset(160, 8), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = C_WARN, Text = ""})
    ui.warnLbl = mk("TextLabel", hud, {Size = UDim2.fromOffset(440, 18), Position = UDim2.fromOffset(0, 54), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
        TextSize = 12, TextColor3 = C_BAD, Text = ""})
    ui.count = mk("TextLabel", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromOffset(500, 120), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBlack, TextSize = 90, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.3, Text = "", Visible = false})
    updateHud()
end

function updateHud()
    if not ui.hud or not ui.hearts then return end
    for i = 1, LIVES do
        ui.hearts.me[i].BackgroundColor3 = (i <= S.lives.me) and C_BAD or C_LINE
        ui.hearts.opp[i].BackgroundColor3 = (i <= S.lives.opp) and C_BAD or C_LINE
    end
    ui.roundLbl.Text = L("ROUND ", "ROUND ") .. S.round .. "  •  " .. modeLabel(S.mode)
end

local function bigText(text, color, hold)
    if not ui.count then return end
    ui.count.Text = text
    ui.count.TextColor3 = color or Color3.new(1, 1, 1)
    ui.count.Visible = true
    ui.count.TextTransparency = 0
    ui.count.TextSize = 40
    tween(ui.count, 0.3, {TextSize = 90}, Enum.EasingStyle.Back)
    if not hold then
        task.delay(0.8, function()
            if ui.count and ui.count.Text == text then tween(ui.count, 0.25, {TextTransparency = 1}) end
        end)
    end
end

-- ----- Resultado -----
local function showResult(kind, delta, oppName, livesText)
    local g = ensureGui()
    if ui.result then pcall(function() ui.result:Destroy() end) end
    local good = (kind == "win" or kind == "dq_win" or kind == "walkover")
    local color = kind == "void" and C_WARN or (good and C_MINT or C_BAD)
    local f = mk("Frame", g, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(380, 220), BackgroundColor3 = C_BG, BorderSizePixel = 0})
    corner(f, 16)
    stroke(f, color, 3, 0)
    local sc = Instance.new("UIScale", f)
    sc.Scale = 0.01
    tween(sc, 0.45, {Scale = scaleFor(400, 240)}, Enum.EasingStyle.Back)
    ui.result = f
    local rn = RES_NAME[kind] or RES_NAME.loss
    mk("TextLabel", f, {Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 14), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 26,
        TextColor3 = color, TextWrapped = true, Text = string.upper(L(rn[1], rn[2]))})
    mk("TextLabel", f, {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 72), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 14,
        TextColor3 = C_TXT, Text = "vs " .. tostring(oppName) .. (livesText and ("   •   " .. L("vidas ", "lives ") .. livesText) or "")})
    mk("TextLabel", f, {Size = UDim2.new(1, -20, 0, 36), Position = UDim2.fromOffset(10, 104), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, TextSize = 28,
        TextColor3 = (delta or 0) >= 0 and C_MINT or C_BAD, Text = ((delta or 0) >= 0 and "+" or "") .. tostring(delta or 0) .. " " .. L("pts", "pts")})
    mk("TextLabel", f, {Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 146), BackgroundTransparency = 1, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextColor3 = C_MUT, Text = tierOf(data.rating) .. "  •  " .. tostring(data.rating) .. " " .. L("pontos", "points")})
    local close = mk("TextButton", f, {Size = UDim2.fromOffset(140, 34), Position = UDim2.new(0.5, -70, 1, -46), BackgroundColor3 = color, Font = Enum.Font.GothamBold, TextSize = 14,
        TextColor3 = Color3.fromRGB(10, 10, 20), Text = L("Fechar", "Close")})
    corner(close, 10)
    close.MouseButton1Click:Connect(function() if ui.result then ui.result:Destroy() ui.result = nil end end)
    task.delay(14, function() if ui.result == f then pcall(function() f:Destroy() end) ui.result = nil end end)
end

-- ===================== Limpeza =====================
local teardown
local function disconnectAll()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
end

local function restoreToggles()
    for _, k in ipairs(snapshot) do
        pcall(K.uiToggle, {key = k}, true)
        task.wait(0.04)
    end
    snapshot = {}
end

function teardown(keepUi)
    S.session = S.session + 1
    if origTechRun and K.mods.techlib then K.mods.techlib.run = origTechRun end
    origTechRun = nil
    pcall(anchor, false)
    if arenaModel then pcall(function() arenaModel:Destroy() end) arenaModel = nil end
    destroyHud()
    if not keepUi then destroyLobby() end
    if K.mods.chess and K.mods.chess.isOpen() then pcall(K.mods.chess.close) end
    local cf = savedCF
    savedCF = nil
    if cf then
        task.spawn(function()
            local root = K.getRoot()
            if root and (root.Position - CENTER).Magnitude < 2500 then placeChar(cf) end
        end)
    end
    task.spawn(restoreToggles)
    local keepLinks = data.links
    resetState()
    data.links = keepLinks
    disconnectAll()
end

-- ===================== Fim do duelo =====================
local function endDuel(iWon, reason, fromRemote)
    if S.state == "ended" or S.state == "idle" then return end
    local prevState = S.state
    S.state = "ended"
    S.phase = "none"
    local kind
    if reason == "void" then kind = "void"
    elseif reason:find("^dq") then kind = iWon and "dq_win" or "dq_loss"
    elseif reason == "walkover" then kind = "walkover"
    else kind = iWon and "win" or "loss" end
    if not fromRemote then
        send("END", iWon and LP.Name or tostring(S.oppName), reason)
    end
    local livesText = tostring(S.lives.me) .. "-" .. tostring(S.lives.opp)
    local delta = applyResult(kind, tostring(S.oppName), S.opp.rating, livesText, S.mode)
    local oppName = tostring(S.oppName)
    anchor(false)
    showResult(kind, delta, oppName, livesText)
    local rn = RES_NAME[kind]
    note(L(rn[1], rn[2]) .. " (" .. (delta >= 0 and "+" or "") .. delta .. ")", 6, L("Duelo", "Duel"))
    pcall(updateHud)
    local ses = S.session
    task.delay(6, function()
        if S.session == ses then teardown() end
    end)
end

local function endByReason(iWon, reason) endDuel(iWon, reason, false) end

-- acusação (vigilância): o acusado perde na hora
local function accuse(reasonCode, reasonText)
    if S.state ~= "arena" then return end
    send("ACC", tostring(S.oppName), reasonCode)
    note(L("Oponente desclassificado: ", "Opponent disqualified: ") .. reasonText, 7, L("Anti-cheat", "Anti-cheat"))
    endDuel(true, "dq_" .. reasonCode, true)
end

-- ===================== Vidas e rounds =====================
local startInter

local function onMyLifeLost(reason)
    if S.state ~= "arena" or S.phase ~= "fight" then return end
    S.phase = "none"
    S.lives.me = S.lives.me - 1
    send("LIFE", reason, S.lives.me)
    updateHud()
    if S.lives.me <= 0 then endDuel(false, "lives", true) return end
    startInter()
end

local function onOppLife(reason, remaining)
    if S.state ~= "arena" then return end
    S.lives.opp = math.min(S.lives.opp, remaining)
    updateHud()
    if S.lives.opp <= 0 then endDuel(true, reason == "ringout" and "ringout" or "lives", true) return end
    if S.phase == "fight" then
        S.phase = "none"
        startInter()
    end
end

local function enablePicks()
    for k in pairs(S.picks) do
        if k ~= "@techs" then pcall(K.uiToggle, {key = k}, true) task.wait(0.04) end
    end
end

local function runCountdown(t, round)
    local ses = S.session
    S.phase = "count"
    task.spawn(function()
        anchor(true)
        local lastShown
        while S.session == ses and S.state == "arena" do
            local rem = t - workspace:GetServerTimeNow()
            if rem <= 0 then break end
            local n = math.ceil(rem)
            if n ~= lastShown and n <= 5 then lastShown = n bigText(tostring(n), C_WARN, true) end
            task.wait(0.05)
        end
        if S.session ~= ses or S.state ~= "arena" then return end
        anchor(false)
        S.phase = "fight"
        S.fightStart = tick()
        S.grace = tick() + 3
        bigText(L("VAI!", "FIGHT!"), C_MINT)
        if round == 1 then task.spawn(enablePicks) end
    end)
end

function startInter()
    local ses = S.session
    S.phase = "inter"
    bigText(L("Próximo round...", "Next round..."), C_WARN, true)
    task.spawn(function()
        task.wait(2.2)
        if S.session ~= ses or S.state ~= "arena" then return end
        local oldChar = LP.Character
        local hum = K.getHum()
        if not hum or hum.Health <= 0 then
            local t0 = tick()
            repeat task.wait(0.2) until S.session ~= ses or (LP.Character and LP.Character ~= oldChar and K.getRoot() and K.getHum() and K.getHum().Health > 0) or tick() - t0 > 15
        end
        if S.session ~= ses or S.state ~= "arena" then return end
        placeChar(spawnCF())
        anchor(true)
        S.round = S.round + 1
        updateHud()
        send("POSOK", S.round)
        local t0 = tick()
        while S.session == ses and not S.flags.pos[S.round] and tick() - t0 < 25 do task.wait(0.1) end
        if S.session ~= ses or S.state ~= "arena" then return end
        if not S.flags.pos[S.round] then
            note(L("O oponente não voltou para a arena.", "Opponent did not return to the arena."), 6)
            endDuel(true, "walkover", false)
            return
        end
        if S.isHost then
            local t = workspace:GetServerTimeNow() + 4
            send("GO", string.format("%.2f", t), S.round)
            runCountdown(t, S.round)
        end
    end)
end

-- ===================== Autovigilância (funções e techs) =====================
local function enforceSelf()
    if S.state ~= "arena" then return end
    local bad
    for _, e in ipairs(funcList()) do
        if e.key ~= "@techs" and CFG[e.key] == true and not S.picks[e.key] then bad = e break end
    end
    if bad then
        pcall(K.uiToggle, {key = bad.key}, false)
        S.strikes.self = S.strikes.self + 1
        if S.strikes.self >= SELF_STRIKES then
            note(L("Função fora da lista: ", "Function outside the list: ") .. bad.title, 7, L("Anti-cheat", "Anti-cheat"))
            send("DQ", "self")
            endDuel(false, "dq_self", true)
        else
            note(L("Função fora da lista desligada: ", "Function outside the list turned off: ") .. bad.title .. "  (" .. S.strikes.self .. "/" .. SELF_STRIKES .. ")", 6, L("Anti-cheat", "Anti-cheat"))
        end
    end
end

local function patchTechs()
    local tl = K.mods.techlib
    if not tl or origTechRun then return end
    origTechRun = tl.run
    tl.run = function(...)
        if S.state == "arena" and not S.picks["@techs"] then
            note(L("Tech Lib não está nas suas funções do duelo.", "Tech Lib is not in your duel functions."), 4, L("Anti-cheat", "Anti-cheat"))
            return false, "bloqueado no duelo"
        end
        return origTechRun(...)
    end
end

-- ===================== Vigilância do oponente =====================
local W = {char = nil, lastPos = nil, lastT = 0, buf = {}, airT = 0, outT = 0, deadT = 0, lastAnim = 0, animLog = {}, speedBad = 0, healthLog = {}}

local function bindOpp(char)
    W.char = char
    W.lastPos = nil
    W.buf = {}
    W.airT, W.outT, W.deadT = 0, 0, 0
    W.grace = tick() + 4
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local animator = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3))
    if animator then
        conns[#conns + 1] = animator.AnimationPlayed:Connect(function(track)
            W.lastAnim = tick()
            if S.state ~= "arena" or S.phase ~= "fight" or CFG.D_Watch == false then return end
            local id = K.animIdOf and K.animIdOf(track)
            if not id or track.Looped or track.Length < 0.6 then return end
            if K.ATTACK_ANIMS and K.ATTACK_ANIMS[id] then return end
            local rec = W.animLog[id]
            local now = tick()
            if rec and now - rec.t < track.Length * 0.5 then
                rec.n = rec.n + 1
                if now - rec.first > 25 then rec.n, rec.first = 1, now end
                if rec.n >= CD_STRIKES then accuse("cooldown", L("usando golpe sem cooldown", "using a move with no cooldown")) end
            else
                if not rec or now - rec.first > 25 then W.animLog[id] = {t = now, n = 0, first = now} else rec.t = now end
            end
            if W.animLog[id] then W.animLog[id].t = now end
        end)
    end
end

local acc = 0
local selfAcc = 0
local function stepWatch(dt)
    if S.state ~= "arena" then return end
    local myRoot, myHum = K.getRoot(), K.getHum()

    -- ----- eu: limite e queda -----
    if S.phase == "fight" and myRoot then
        local p = myRoot.Position
        local dx, dz = math.abs(p.X - CENTER.X), math.abs(p.Z - CENTER.Z)
        local edge = math.max(dx, dz)
        local toLimit = LIMIT - edge
        if ui.warnLbl then
            if toLimit < WARN_DIST then
                ui.warnLbl.Text = L("PERTO DO LIMITE: ", "NEAR THE LIMIT: ") .. math.max(0, math.floor(toLimit)) .. " studs"
                ui.warnLbl.TextTransparency = 0.5 + 0.5 * math.sin(tick() * 10) * 0.5
            else
                ui.warnLbl.Text = ""
            end
        end
        local fell = p.Y < CENTER.Y - FALL_Y
        if edge > LIMIT or fell then
            local reason = fell and "fall" or "ringout"
            if CFG.D_RingInstant ~= false and reason == "ringout" then
                S.phase = "none"
                S.lives.me = 0
                send("LIFE", "ringout", 0)
                updateHud()
                note(L("Você passou do limite!", "You crossed the limit!"), 5, L("Duelo", "Duel"))
                endDuel(false, "ringout", true)
                return
            end
            if myHum then pcall(function() myHum.Health = 0 end) end
            pcall(function() if LP.Character then LP.Character:BreakJoints() end end)
            onMyLifeLost(reason)
            return
        end
        if myHum and myHum.Health <= 0 then onMyLifeLost("death") return end
    end

    -- ----- cada 0,1 s: oponente -----
    acc = acc + dt
    if acc < 0.1 then return end
    local step = acc
    acc = 0
    local plr = oppPlayer()
    if not plr then return end
    local char = plr.Character
    if char ~= W.char then bindOpp(char) end
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    local now = tick()

    if S.phase == "fight" then
        local p = root.Position
        -- backup de limite
        local edge = math.max(math.abs(p.X - CENTER.X), math.abs(p.Z - CENTER.Z))
        if edge > LIMIT + 25 or p.Y < CENTER.Y - FALL_Y - 40 then
            W.outT = W.outT + step
            if W.outT > 1.8 then
                W.outT = 0
                onOppLife("ringout", CFG.D_RingInstant ~= false and 0 or S.lives.opp - 1)
                return
            end
        else
            W.outT = 0
        end
        -- backup de morte
        if hum.Health <= 0 then
            W.deadT = W.deadT + step
            if W.deadT > 2.5 then W.deadT = 0 onOppLife("death", S.lives.opp - 1) return end
        else
            W.deadT = 0
        end
        if CFG.D_Watch ~= false and now > (S.grace or 0) and now > (W.grace or 0) and hum.Health > 0 then
            -- teleporte
            if W.lastPos and (p - W.lastPos).Magnitude > TP_JUMP then
                S.strikes.tp = S.strikes.tp + 1
                if S.strikes.tp >= 2 then accuse("teleporte", L("teleporte", "teleport")) return end
            end
            W.lastPos = p
            -- velocidade média em 1,5 s
            W.buf[#W.buf + 1] = {t = now, p = Vector3.new(p.X, 0, p.Z)}
            while #W.buf > 0 and now - W.buf[1].t > 1.5 do table.remove(W.buf, 1) end
            if #W.buf > 8 then
                local span = W.buf[#W.buf].t - W.buf[1].t
                if span > 1.2 then
                    local sp = (W.buf[#W.buf].p - W.buf[1].p).Magnitude / span
                    if sp > SPEED_MAX then
                        W.speedBad = W.speedBad + 1
                        if W.speedBad >= 6 then accuse("velocidade", L("velocidade anormal", "abnormal speed")) return end
                    else
                        W.speedBad = math.max(0, W.speedBad - 1)
                    end
                end
            end
            -- voo: parado no ar, longe do chão
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {char, LP.Character}
            local hit = workspace:Raycast(p, Vector3.new(0, -10, 0), params)
            local vy = root.AssemblyLinearVelocity.Y
            if not hit and math.abs(vy) < 1 and now - W.lastAnim > 1.2 then
                W.airT = W.airT + step
                if W.airT > HOVER_TIME then
                    S.strikes.hover = S.strikes.hover + 1
                    W.airT = 0
                    if S.strikes.hover >= 2 then accuse("voo", L("voando", "flying")) return end
                end
            else
                W.airT = 0
            end
        else
            W.lastPos = root.Position
            W.buf = {}
        end
    end
end

-- morte instantânea suspeita (menu do servidor privado, por exemplo)
local function bindSelf(char)
    local hum = char and (char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5))
    if not hum then return end
    local log = {}
    conns[#conns + 1] = hum.HealthChanged:Connect(function(h)
        local now = tick()
        log[#log + 1] = {t = now, h = h}
        while #log > 0 and now - log[1].t > 0.4 do table.remove(log, 1) end
        if h <= 0 and S.state == "arena" and S.phase == "fight" and CFG.D_Watch ~= false then
            local top = 0
            for _, e in ipairs(log) do if e.h > top then top = e.h end end
            local opp = oppPlayer()
            local oroot = opp and opp.Character and opp.Character:FindFirstChild("HumanoidRootPart")
            local mroot = K.getRoot(char)
            if top >= hum.MaxHealth * 0.6 and oroot and mroot and (oroot.Position - mroot.Position).Magnitude > PSKILL_DIST
                and tick() - W.lastAnim > 2 and tick() > (S.grace or 0) then
                accuse("morte_suspeita", L("morte instantânea sem ataque (menu do servidor?)", "instant death without an attack (server menu?)"))
            end
        end
    end)
end

-- ===================== Fases do duelo =====================
local function abort(text)
    note(text, 7, L("Duelo", "Duel"))
    send("BYE")
    teardown()
end

local function arenaPhase()
    local ses = S.session
    S.state = "arena"
    S.phase = "none"
    refreshLobby()
    savedCF = K.getRoot() and K.getRoot().CFrame or nil
    buildArena()
    destroyLobby()
    buildHud()
    patchTechs()
    local ok = placeChar(spawnCF())
    anchor(true)
    if not ok then
        abort(L("O jogo bloqueou o teleporte para a arena.", "The game blocked the teleport to the arena."))
        return
    end
    -- hooks
    conns[#conns + 1] = RS.Heartbeat:Connect(stepWatch)
    conns[#conns + 1] = LP.CharacterAdded:Connect(function(c) task.wait(0.5) bindSelf(c) end)
    if LP.Character then bindSelf(LP.Character) end
    task.spawn(function()
        while S.session == ses and S.state == "arena" do
            task.wait(0.4)
            if S.phase == "fight" then pcall(enforceSelf) end
        end
    end)
    task.spawn(function() -- relatório periódico das funções ativas
        while S.session == ses and S.state == "arena" do
            send("ST", table.concat(setToList(S.picks), ","))
            task.wait(8)
        end
    end)
    S.flags.arenaMe = true
    send("INARENA")
    local t0 = tick()
    while S.session == ses and not S.flags.arena and tick() - t0 < 35 do task.wait(0.1) end
    if S.session ~= ses then return end
    if not S.flags.arena then abort(L("O oponente não entrou na arena.", "Opponent did not enter the arena.")) return end
    if S.isHost then
        local t = workspace:GetServerTimeNow() + 5
        send("GO", string.format("%.2f", t), 1)
        runCountdown(t, 1)
    end
end

local function resetPhase()
    local ses = S.session
    S.state = "reset"
    refreshLobby()
    snapshot = {}
    for _, e in ipairs(funcList()) do
        if e.key ~= "@techs" and CFG[e.key] == true then snapshot[#snapshot + 1] = e.key end
    end
    pcall(K.stopEverything)
    task.wait(0.3)
    for _, e in ipairs(funcList()) do
        if e.key ~= "@techs" and CFG[e.key] == true then pcall(K.uiToggle, {key = e.key}, false) end
    end
    if K.mods.chess and K.mods.chess.isOpen() then pcall(K.mods.chess.close) end
    send("RSTOK")
    local t0 = tick()
    while S.session == ses and not S.flags.rst and tick() - t0 < 25 do task.wait(0.1) end
    if S.session ~= ses then return end
    if not S.flags.rst then abort(L("O oponente não confirmou o reset.", "Opponent did not confirm the reset.")) return end
    task.wait(0.3)
    arenaPhase()
end

-- ===================== Lobby =====================
local function bothReady()
    local o = S.opp
    return S.state == "lobby" and S.ready and o.ready and o.picks ~= nil and o.ver == o.picksVer and countSet(S.picks) >= 1 and countSet(o.picks) >= 1
end

local function sendPicks()
    local csv = table.concat(setToList(S.picks), ",")
    local chunks = {}
    for i = 1, math.max(1, #csv), 110 do chunks[#chunks + 1] = csv:sub(i, i + 109) end
    for i, c in ipairs(chunks) do send("PICKS", S.pickVer, i, #chunks, c) end
end

local function sendLobby()
    send("LOBBY", S.mode, S.ready and 1 or 0, S.pickVer, data.rating)
end

local function maybeStart()
    if S.isHost and bothReady() then
        send("START")
        task.spawn(resetPhase)
    end
end

function D.setMode(m)
    if S.state ~= "lobby" or not S.isHost or not MODE_NAME[m] then return end
    S.mode = m
    local lim = pickLimit()
    local l = setToList(S.picks)
    while #l > lim do S.picks[table.remove(l)] = nil end
    S.pickVer = S.pickVer + 1
    S.ready = false
    sendPicks()
    sendLobby()
    refreshLobby()
end

function D.togglePick(key)
    if S.state ~= "lobby" then return end
    if S.picks[key] then S.picks[key] = nil
    else
        if countSet(S.picks) >= pickLimit() then
            note(L("Limite do modo atingido: ", "Mode limit reached: ") .. pickLimit(), 3)
            return
        end
        S.picks[key] = true
    end
    S.pickVer = S.pickVer + 1
    S.ready = false
    sendPicks()
    sendLobby()
    refreshLobby()
end

function D.setReady(v)
    if S.state ~= "lobby" then return end
    if v and countSet(S.picks) < 1 then
        note(L("Escolha pelo menos 1 função.", "Pick at least 1 function."), 3)
        return
    end
    S.ready = v and true or false
    sendLobby()
    refreshLobby()
    maybeStart()
end

local function enterLobby(name)
    S.state = "lobby"
    S.oppName = name
    S.opp = freshOpp()
    S.target = nil
    local owner
    pcall(function() owner = game.PrivateServerOwnerId end)
    local p = oppPlayer()
    if owner and owner ~= 0 and owner == LP.UserId then S.isHost = true
    elseif owner and owner ~= 0 and p and owner == p.UserId then S.isHost = false
    else S.isHost = LP.Name:lower() < name:lower() end
    openLobby()
    note(L("Oponente encontrado: ", "Opponent found: ") .. name, 5)
    sendLobby()
    sendPicks()
    local ses = S.session
    task.spawn(function()
        while S.session == ses and S.state == "lobby" do
            task.wait(4)
            if S.state == "lobby" then
                sendLobby()
                if tick() - S.opp.seen > 30 then
                    note(L("O oponente sumiu do lobby.", "Opponent left the lobby."), 5)
                    D.cancel()
                    return
                end
            end
        end
    end)
end

-- ===================== Busca =====================
function D.search()
    if S.state ~= "idle" then
        if ui.lobby then ui.lobby.Visible = true end
        return false
    end
    if not D.inPrivate() then
        note(L("Duelos só funcionam em servidor privado. Entre no seu servidor privado ou no do oponente.", "Duels only work in a private server. Join your private server or the opponent's."), 8)
        return false
    end
    if not (K.uiToggleList and #K.uiToggleList() > 0) then
        note(L("A interface ainda está carregando.", "The interface is still loading."), 4)
        return false
    end
    S.state = "searching"
    S.session = S.session + 1
    local ses = S.session
    openLobby()
    local iter = 0
    task.spawn(function()
        while S.session == ses and S.state == "searching" do
            iter = iter + 1
            if iter % 3 == 1 then send("HELLO", myCode(), data.rating, 0) end
            -- escolhe candidato
            local best
            for name, p in pairs(peers) do
                if tick() - p.t < 10 and not p.busy and Players:FindFirstChild(name) then
                    local mc = myCode()
                    if mc == "-" or p.code == "-" or p.code == mc then
                        if not best or name:lower() < best:lower() then best = name end
                    end
                end
            end
            if S.target and (not peers[S.target] or tick() - peers[S.target].t > 12) then S.target = nil end
            S.target = S.target or best
            if S.target then send("PAIR", S.target) end
            refreshLobby()
            task.wait(1)
        end
    end)
    refreshLobby()
    return true
end

function D.cancel()
    if S.state == "idle" then return end
    local st = S.state
    if st == "arena" then
        -- sair no meio do duelo conta como derrota (abandono)
        send("LIFE", "left", 0)
        endDuel(false, "lives", true)
        return
    end
    if st == "lobby" or st == "reset" then send("BYE") end
    if ui.lobby then destroyLobby() end
    teardown()
end

function D.openPanel()
    if ui.lobby then ui.lobby.Visible = true return true end
    return false
end

-- ===================== Xadrez =====================
local function openChess(iAmWhite)
    local C = K.mods.chess
    if not C then note(L("Módulo de xadrez ausente (suba chess.lua).", "Chess module missing (upload chess.lua)."), 5) return end
    C.open({iAmWhite = iAmWhite, oppName = S.oppName,
        send = function(t) send("CHESS", t) end,
        onEnd = function(text) note(text, 6, L("Xadrez", "Chess")) end})
end

function D.chessInvite()
    if S.state ~= "lobby" then return end
    if K.mods.chess and K.mods.chess.isOpen() then return end
    S.chessWait = true
    send("CHESS", "INV")
    note(L("Convite de xadrez enviado.", "Chess invite sent."), 3)
end

function D.chessAnswer(yes)
    S.chessInvite = false
    refreshLobby()
    if yes then
        send("CHESS", "ACC")
        openChess(false)
    else
        send("CHESS", "DEC")
    end
end

-- ===================== Mensagens =====================
local function onMessage(sender, text)
    local parts = {}
    for p in (text .. "|"):gmatch("([^|]*)|") do parts[#parts + 1] = p end
    local typ, n = parts[1], parts[#parts]
    local key = sender .. ":" .. tostring(n) .. ":" .. tostring(typ)
    if seenSeq[key] then return end
    seenSeq[key] = true
    local cnt = 0
    for _ in pairs(seenSeq) do cnt = cnt + 1 end
    if cnt > 600 then seenSeq = {} end

    local isOpp = S.oppName and sender == S.oppName
    if isOpp then S.opp.seen = tick() end

    if typ == "HELLO" then
        peers[sender] = {t = tick(), code = parts[2] or "-", rating = tonumber(parts[3]) or 1000, busy = parts[4] == "1"}
    elseif typ == "PAIR" then
        if parts[2] == LP.Name and S.state == "searching" and (S.target == nil or S.target == sender) and Players:FindFirstChild(sender) then
            send("PAIR", sender)
            local r = peers[sender] and peers[sender].rating or 1000
            enterLobby(sender)
            S.opp.rating = r
            refreshLobby()
        end
    elseif not isOpp then
        return
    elseif typ == "LOBBY" then
        local o = S.opp
        if S.state == "lobby" then
            if not S.isHost and MODE_NAME[parts[2]] and S.mode ~= parts[2] then
                S.mode = parts[2]
                local lim = pickLimit()
                local l = setToList(S.picks)
                local changed = false
                while #l > lim do S.picks[table.remove(l)] = nil changed = true end
                if changed then S.pickVer = S.pickVer + 1 S.ready = false sendPicks() sendLobby() end
            end
            o.ready = parts[3] == "1"
            o.ver = tonumber(parts[4]) or -1
            o.rating = tonumber(parts[5]) or o.rating
            refreshLobby()
            maybeStart()
        end
    elseif typ == "PICKS" then
        local o = S.opp
        local v, i, total, chunk = tonumber(parts[2]), tonumber(parts[3]), tonumber(parts[4]), parts[5] or ""
        if v and i and total then
            if o.partsVer ~= v then o.parts = {} o.partsVer = v end
            o.parts[i] = chunk
            local all = true
            for j = 1, total do if o.parts[j] == nil then all = false end end
            if all then
                local csv = table.concat(o.parts, "", 1, total)
                local set = {}
                for k in csv:gmatch("[^,]+") do set[k] = true end
                o.picks, o.picksVer = set, v
                refreshLobby()
                maybeStart()
            end
        end
    elseif typ == "START" then
        if S.state == "lobby" and S.ready and S.opp.ready and not S.isHost then
            task.spawn(resetPhase)
        end
    elseif typ == "RSTOK" then S.flags.rst = true
    elseif typ == "INARENA" then S.flags.arena = true
    elseif typ == "POSOK" then S.flags.pos[tonumber(parts[2]) or 0] = true
    elseif typ == "GO" then
        local t, round = tonumber(parts[2]), tonumber(parts[3]) or 1
        if t and S.state == "arena" and not S.isHost then runCountdown(t, round) end
    elseif typ == "LIFE" then
        onOppLife(parts[2] or "death", tonumber(parts[3]) or 0)
    elseif typ == "ACC" then
        if parts[2] == LP.Name and S.state == "arena" then
            note(L("Você foi desclassificado pelo oponente: ", "You were disqualified by the opponent: ") .. tostring(parts[3]), 8, L("Anti-cheat", "Anti-cheat"))
            endDuel(false, "dq_" .. tostring(parts[3]), true)
        end
    elseif typ == "DQ" then
        if S.state == "arena" then
            note(L("O oponente foi desclassificado (função fora da lista).", "Opponent disqualified (function outside the list)."), 7, L("Anti-cheat", "Anti-cheat"))
            endDuel(true, "dq_self", true)
        end
    elseif typ == "END" then
        if S.state == "arena" then
            local winner = parts[2]
            endDuel(winner == LP.Name, tostring(parts[3] or "lives"), true)
        end
    elseif typ == "ST" then
        -- relatório do hub do oponente: funções ativas fora do que ele declarou
        if S.state == "arena" and S.phase == "fight" and S.opp.picks and CFG.D_Watch ~= false then
            for k in (parts[2] or ""):gmatch("[^,]+") do
                if not S.opp.picks[k] then accuse("funcao_extra", L("funções fora da lista", "functions outside the list")) return end
            end
        end
    elseif typ == "BYE" then
        if S.state == "lobby" or S.state == "reset" then
            note(L("O oponente saiu do duelo.", "Opponent left the duel."), 5)
            if ui.lobby then destroyLobby() end
            teardown()
        elseif S.state == "arena" then
            endDuel(true, "walkover", true)
        end
    elseif typ == "CHESS" then
        local sub = table.concat(parts, "|", 2, #parts - 1)
        if sub == "INV" then
            if S.state == "lobby" then S.chessInvite = true refreshLobby() note(L("Convite de xadrez de ", "Chess invite from ") .. sender, 5) end
        elseif sub == "ACC" then
            if S.chessWait then S.chessWait = false openChess(true) end
        elseif sub == "DEC" then
            S.chessWait = false
            note(L("O oponente recusou o xadrez.", "Opponent declined chess."), 4)
        else
            if K.mods.chess then K.mods.chess.receive(sub) end
        end
    end
end
K.on("DUEL", onMessage)

-- jogador saiu do servidor
table.insert(K._conns, Players.PlayerRemoving:Connect(function(plr)
    peers[plr.Name] = nil
    if not S.oppName or plr.Name ~= S.oppName then return end
    if S.state == "lobby" or S.state == "reset" then
        note(L("O oponente saiu do servidor.", "Opponent left the server."), 5)
        if ui.lobby then destroyLobby() end
        teardown()
    elseif S.state == "arena" then
        if D.isOwner() then
            -- o dono do servidor não ganha pontos quando o convidado some (evita expulsar para vencer)
            note(L("O oponente saiu/foi removido do servidor: duelo anulado, sem pontos.", "Opponent left/was removed from the server: duel voided, no points."), 8, L("Anti-cheat", "Anti-cheat"))
            endDuel(false, "void", true)
        else
            endDuel(true, "walkover", true)
        end
    end
end))

-- ===================== Textos para a aba =====================
function D.statusText()
    local lines = {}
    lines[#lines + 1] = (D.inPrivate() and L("Servidor privado: sim", "Private server: yes") or L("Servidor privado: NÃO (duelos só funcionam em privado)", "Private server: NO (duels only work in private)"))
    if D.inPrivate() then lines[#lines + 1] = D.isOwner() and L("Você é o dono deste servidor.", "You own this server.") or L("Você é convidado neste servidor.", "You are a guest in this server.") end
    local st = {idle = L("Parado", "Idle"), searching = L("Procurando oponente", "Looking for opponent"), lobby = L("No lobby", "In lobby"),
        reset = L("Preparando", "Preparing"), arena = L("Duelo em andamento", "Duel in progress"), ended = L("Finalizando", "Finishing")}
    lines[#lines + 1] = L("Estado: ", "State: ") .. (st[S.state] or S.state) .. (S.oppName and (" • " .. S.oppName) or "")
    return table.concat(lines, "\n")
end

function D.rankText()
    local total = data.wins + data.losses
    local wr = total > 0 and math.floor(data.wins / total * 100 + 0.5) or 0
    return tierOf(data.rating) .. "  •  " .. data.rating .. " " .. L("pontos", "points") .. "  (" .. L("melhor ", "best ") .. tostring(data.best) .. ")\n" ..
        L("Vitórias ", "Wins ") .. data.wins .. "  " .. L("Derrotas ", "Losses ") .. data.losses .. "  " .. L("Desclassificações ", "DQ ") .. data.dq ..
        "  " .. L("Taxa ", "Rate ") .. wr .. "%  " .. L("Sequência ", "Streak ") .. data.streak
end

function D.historyText()
    if #data.hist == 0 then return L("Nenhum duelo ainda.", "No duels yet.") end
    local l = {}
    for i = 1, math.min(10, #data.hist) do
        local h = data.hist[i]
        local rn = RES_NAME[h.res] or RES_NAME.loss
        l[#l + 1] = os.date("%d/%m %H:%M", h.t or 0) .. "  " .. tostring(h.opp) .. "  " .. L(rn[1], rn[2]) .. "  " .. ((h.delta or 0) >= 0 and "+" or "") .. tostring(h.delta or 0)
    end
    return table.concat(l, "\n")
end

function D.rivalsText()
    local arr = {}
    for name, h in pairs(data.h2h) do arr[#arr + 1] = {name = name, w = h.w, l = h.l} end
    table.sort(arr, function(a, b) return (a.w + a.l) > (b.w + b.l) end)
    if #arr == 0 then return "-" end
    local l = {}
    for i = 1, math.min(8, #arr) do l[#l + 1] = arr[i].name .. "  " .. arr[i].w .. "V - " .. arr[i].l .. "D" end
    return table.concat(l, "\n")
end

function D.resetRanking()
    local links = data.links
    data = {rating = 1000, wins = 0, losses = 0, dq = 0, streak = 0, best = 1000, hist = {}, h2h = {}, links = links}
    saveData()
end

function D.rulesText()
    return L(
        "• Só em servidor privado. Cada um cola o link do seu servidor e o do oponente: o sorteio é igual nos dois lados.\n" ..
        "• No servidor, os dois abrem esta aba e tocam em Entrar no duelo. O hub acha o outro jogador com o hub.\n" ..
        "• Modos: 1 função, 3 funções ou livre. O anfitrião escolhe. Antes de começar o hub é resetado e só as suas funções ficam liberadas.\n" ..
        "• Arena: plataforma gigante longe do mapa. Passar do limite vermelho = derrota imediata (configurável). 2 vidas cada.\n" ..
        "• Desclassificação: função fora da lista, teleporte, velocidade ou voo anormais, golpe repetido sem cooldown, morte instantânea sem ataque.\n" ..
        "• Se o oponente sumir do servidor e você for o dono, o duelo é anulado (sem pontos).",
        "• Private server only. Each one pastes their own server link and the opponent's: the draw is identical on both sides.\n" ..
        "• In the server, both open this tab and tap Enter duel. The hub finds the other hub user.\n" ..
        "• Modes: 1 function, 3 functions or free. The host picks. Before it starts the hub is reset and only your functions stay enabled.\n" ..
        "• Arena: giant platform far from the map. Crossing the red limit = instant loss (configurable). 2 lives each.\n" ..
        "• Disqualification: function outside the list, teleport, abnormal speed or flying, repeating a move with no cooldown, instant death without an attack.\n" ..
        "• If the opponent vanishes and you own the server, the duel is voided (no points).")
end

function D.stopAll()
    if S.state ~= "idle" then
        pcall(function() if S.state == "lobby" or S.state == "reset" then send("BYE") end end)
        if ui.lobby then destroyLobby() end
        teardown()
    end
    if ui.gui then pcall(function() ui.gui:Destroy() end) ui.gui = nil end
end

D.getData = function() return data end

return D
