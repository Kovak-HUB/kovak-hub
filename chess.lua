-- Kovak HUB V3 - chess
-- Xadrez completo para jogar com o oponente enquanto o duelo não começa: regras oficiais
-- (xeque, xeque-mate, afogamento, roque, en passant, promoção, regra dos 50 lances, material
-- insuficiente e repetição tripla). O motor foi conferido por contagem de lances (perft) fora do Roblox;
-- a interface não foi testada dentro do Roblox.

local K = shared.Kovak
local C = {}
if K and K.mods then K.mods.chess = C end

-- ===================== Motor =====================
local E = {}
C.engine = E

local N_OFF = {{1, 2}, {2, 1}, {2, -1}, {1, -2}, {-1, -2}, {-2, -1}, {-2, 1}, {-1, 2}}
local K_OFF = {{1, 0}, {1, 1}, {0, 1}, {-1, 1}, {-1, 0}, {-1, -1}, {0, -1}, {1, -1}}
local B_DIR = {{1, 1}, {-1, 1}, {-1, -1}, {1, -1}}
local R_DIR = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}

local function idx(f, r) return r * 8 + f + 1 end
local function onBoard(f, r) return f >= 0 and f <= 7 and r >= 0 and r <= 7 end
local function isWhite(p) return p ~= "." and p == p:upper() end

local function copyBoard(b)
    local n = {}
    for i = 1, 64 do n[i] = b[i] end
    return n
end

function E.fromFen(fen)
    local board = {}
    for i = 1, 64 do board[i] = "." end
    local parts = {}
    for w in fen:gmatch("%S+") do parts[#parts + 1] = w end
    local r = 7
    local f = 0
    for ch in parts[1]:gmatch(".") do
        if ch == "/" then r = r - 1 f = 0
        elseif ch:match("%d") then f = f + tonumber(ch)
        else board[idx(f, r)] = ch f = f + 1 end
    end
    local st = {board = board, white = (parts[2] or "w") == "w", castle = {K = false, Q = false, k = false, q = false},
        ep = nil, half = tonumber(parts[5]) or 0, full = tonumber(parts[6]) or 1}
    local cs = parts[3] or "-"
    for ch in cs:gmatch(".") do if st.castle[ch] ~= nil then st.castle[ch] = true end end
    local ep = parts[4]
    if ep and ep ~= "-" then
        local ef = ep:byte(1) - 96
        local er = tonumber(ep:sub(2, 2)) - 1
        st.ep = idx(ef - 1, er)
    end
    return st
end

function E.startState()
    return E.fromFen("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
end

local function attacked(b, f, r, byWhite)
    -- peões
    local pr = byWhite and r - 1 or r + 1
    local pawn = byWhite and "P" or "p"
    if onBoard(f - 1, pr) and b[idx(f - 1, pr)] == pawn then return true end
    if onBoard(f + 1, pr) and b[idx(f + 1, pr)] == pawn then return true end
    local knight, king = byWhite and "N" or "n", byWhite and "K" or "k"
    for _, o in ipairs(N_OFF) do
        local nf, nr = f + o[1], r + o[2]
        if onBoard(nf, nr) and b[idx(nf, nr)] == knight then return true end
    end
    for _, o in ipairs(K_OFF) do
        local nf, nr = f + o[1], r + o[2]
        if onBoard(nf, nr) and b[idx(nf, nr)] == king then return true end
    end
    local bishop, rook, queen = byWhite and "B" or "b", byWhite and "R" or "r", byWhite and "Q" or "q"
    for _, d in ipairs(B_DIR) do
        local nf, nr = f + d[1], r + d[2]
        while onBoard(nf, nr) do
            local p = b[idx(nf, nr)]
            if p ~= "." then
                if p == bishop or p == queen then return true end
                break
            end
            nf, nr = nf + d[1], nr + d[2]
        end
    end
    for _, d in ipairs(R_DIR) do
        local nf, nr = f + d[1], r + d[2]
        while onBoard(nf, nr) do
            local p = b[idx(nf, nr)]
            if p ~= "." then
                if p == rook or p == queen then return true end
                break
            end
            nf, nr = nf + d[1], nr + d[2]
        end
    end
    return false
end

local function kingPos(b, white)
    local k = white and "K" or "k"
    for i = 1, 64 do
        if b[i] == k then return (i - 1) % 8, math.floor((i - 1) / 8) end
    end
end

function E.inCheck(st, white)
    if white == nil then white = st.white end
    local f, r = kingPos(st.board, white)
    if not f then return false end
    return attacked(st.board, f, r, not white)
end

local function pseudo(st)
    local b, white = st.board, st.white
    local out = {}
    local function add(from, to, extra)
        local m = {from = from, to = to}
        if extra then for k, v in pairs(extra) do m[k] = v end end
        out[#out + 1] = m
    end
    for i = 1, 64 do
        local p = b[i]
        if p ~= "." and isWhite(p) == white then
            local f, r = (i - 1) % 8, math.floor((i - 1) / 8)
            local up = p:upper()
            if up == "P" then
                local dir = white and 1 or -1
                local startR = white and 1 or 6
                local promoR = white and 7 or 0
                local nr = r + dir
                if onBoard(f, nr) and b[idx(f, nr)] == "." then
                    if nr == promoR then
                        for _, pc in ipairs({"q", "r", "b", "n"}) do add(i, idx(f, nr), {promo = pc}) end
                    else
                        add(i, idx(f, nr))
                        if r == startR and b[idx(f, r + 2 * dir)] == "." then add(i, idx(f, r + 2 * dir), {dbl = true}) end
                    end
                end
                for _, df in ipairs({-1, 1}) do
                    local nf = f + df
                    if onBoard(nf, nr) then
                        local t = idx(nf, nr)
                        local tp = b[t]
                        if tp ~= "." and isWhite(tp) ~= white then
                            if nr == promoR then
                                for _, pc in ipairs({"q", "r", "b", "n"}) do add(i, t, {promo = pc}) end
                            else add(i, t) end
                        elseif st.ep == t then
                            add(i, t, {ep = true})
                        end
                    end
                end
            elseif up == "N" or up == "K" then
                local offs = up == "N" and N_OFF or K_OFF
                for _, o in ipairs(offs) do
                    local nf, nr = f + o[1], r + o[2]
                    if onBoard(nf, nr) then
                        local t = idx(nf, nr)
                        local tp = b[t]
                        if tp == "." or isWhite(tp) ~= white then add(i, t) end
                    end
                end
                if up == "K" then
                    local home = white and 0 or 7
                    if r == home and f == 4 and not attacked(b, 4, home, not white) then
                        local ks, qs = white and st.castle.K or st.castle.k, white and st.castle.Q or st.castle.q
                        local rookCh = white and "R" or "r"
                        if ks and b[idx(5, home)] == "." and b[idx(6, home)] == "." and b[idx(7, home)] == rookCh
                            and not attacked(b, 5, home, not white) and not attacked(b, 6, home, not white) then
                            add(i, idx(6, home), {castle = "k"})
                        end
                        if qs and b[idx(3, home)] == "." and b[idx(2, home)] == "." and b[idx(1, home)] == "." and b[idx(0, home)] == rookCh
                            and not attacked(b, 3, home, not white) and not attacked(b, 2, home, not white) then
                            add(i, idx(2, home), {castle = "q"})
                        end
                    end
                end
            else
                local dirs = {}
                if up == "B" or up == "Q" then for _, d in ipairs(B_DIR) do dirs[#dirs + 1] = d end end
                if up == "R" or up == "Q" then for _, d in ipairs(R_DIR) do dirs[#dirs + 1] = d end end
                for _, d in ipairs(dirs) do
                    local nf, nr = f + d[1], r + d[2]
                    while onBoard(nf, nr) do
                        local t = idx(nf, nr)
                        local tp = b[t]
                        if tp == "." then add(i, t)
                        else
                            if isWhite(tp) ~= white then add(i, t) end
                            break
                        end
                        nf, nr = nf + d[1], nr + d[2]
                    end
                end
            end
        end
    end
    return out
end

function E.apply(st, m)
    local b = copyBoard(st.board)
    local p = b[m.from]
    local white = st.white
    local captured = b[m.to]
    b[m.to] = p
    b[m.from] = "."
    if m.ep then
        local cr = math.floor((m.from - 1) / 8)
        local tf = (m.to - 1) % 8
        captured = b[idx(tf, cr)]
        b[idx(tf, cr)] = "."
    end
    if m.promo then b[m.to] = white and m.promo:upper() or m.promo:lower() end
    if m.castle then
        local home = white and 0 or 7
        if m.castle == "k" then b[idx(5, home)] = b[idx(7, home)] b[idx(7, home)] = "."
        else b[idx(3, home)] = b[idx(0, home)] b[idx(0, home)] = "." end
    end
    local castle = {K = st.castle.K, Q = st.castle.Q, k = st.castle.k, q = st.castle.q}
    if p == "K" then castle.K, castle.Q = false, false end
    if p == "k" then castle.k, castle.q = false, false end
    if m.from == idx(0, 0) or m.to == idx(0, 0) then castle.Q = false end
    if m.from == idx(7, 0) or m.to == idx(7, 0) then castle.K = false end
    if m.from == idx(0, 7) or m.to == idx(0, 7) then castle.q = false end
    if m.from == idx(7, 7) or m.to == idx(7, 7) then castle.k = false end
    local ep = nil
    if m.dbl then ep = math.floor((m.from + m.to) / 2) end
    local pawnMove = p:upper() == "P"
    return {board = b, white = not white, castle = castle, ep = ep,
        half = (pawnMove or captured ~= ".") and 0 or st.half + 1,
        full = st.full + (white and 0 or 1)}
end

function E.legalMoves(st)
    local out = {}
    for _, m in ipairs(pseudo(st)) do
        local ns = E.apply(st, m)
        local f, r = kingPos(ns.board, st.white)
        if f and not attacked(ns.board, f, r, not st.white) then out[#out + 1] = m end
    end
    return out
end

local FILES = "abcdefgh"
function E.sqName(i)
    return FILES:sub((i - 1) % 8 + 1, (i - 1) % 8 + 1) .. tostring(math.floor((i - 1) / 8) + 1)
end
function E.toUci(m)
    return E.sqName(m.from) .. E.sqName(m.to) .. (m.promo or "")
end
local function nameToSq(s)
    local f = FILES:find(s:sub(1, 1), 1, true)
    local r = tonumber(s:sub(2, 2))
    if not f or not r or r < 1 or r > 8 then return nil end
    return idx(f - 1, r - 1)
end
function E.findMove(st, uci)
    if type(uci) ~= "string" or #uci < 4 then return nil end
    local from, to = nameToSq(uci:sub(1, 2)), nameToSq(uci:sub(3, 4))
    if not from or not to then return nil end
    local promo = uci:sub(5, 5)
    if promo == "" then promo = nil end
    for _, m in ipairs(E.legalMoves(st)) do
        if m.from == from and m.to == to and (m.promo or nil) == promo then return m end
    end
    -- promoção sem letra = dama
    if not promo then
        for _, m in ipairs(E.legalMoves(st)) do
            if m.from == from and m.to == to and m.promo == "q" then return m end
        end
    end
    return nil
end

local function insufficient(b)
    local minors, other = 0, false
    for i = 1, 64 do
        local p = b[i]
        if p ~= "." then
            local u = p:upper()
            if u == "N" or u == "B" then minors = minors + 1
            elseif u ~= "K" then other = true end
        end
    end
    return not other and minors <= 1
end

function E.key(st)
    local t = {}
    for i = 1, 64 do t[i] = st.board[i] end
    return table.concat(t) .. (st.white and "w" or "b") ..
        (st.castle.K and "K" or "") .. (st.castle.Q and "Q" or "") .. (st.castle.k and "k" or "") .. (st.castle.q and "q" or "") ..
        tostring(st.ep or "")
end

-- devolve nil (em andamento) ou "mate", "stalemate", "fifty", "insufficient"
function E.status(st)
    local moves = E.legalMoves(st)
    if #moves == 0 then return E.inCheck(st) and "mate" or "stalemate" end
    if st.half >= 100 then return "fifty" end
    if insufficient(st.board) then return "insufficient" end
    return nil
end

function E.perft(st, depth)
    if depth == 0 then return 1 end
    local n = 0
    for _, m in ipairs(E.legalMoves(st)) do
        n = n + E.perft(E.apply(st, m), depth - 1)
    end
    return n
end

-- ===================== Jogo + interface =====================
local game_ = nil -- partida atual
local gui, boardFrame, squares, info, resultLbl, promoFrame
local selected, targets = nil, {}
local sink = {} -- conexões

local function L(pt, en) return (K and K.getLang and K.getLang() == "en") and en or pt end

local PIECE_TXT = {P = "P", N = "N", B = "B", R = "R", Q = "Q", K = "K"}
local PIECE_NAME = {P = {"Peão", "Pawn"}, N = {"Cavalo", "Knight"}, B = {"Bispo", "Bishop"}, R = {"Torre", "Rook"}, Q = {"Dama", "Queen"}, K = {"Rei", "King"}}

function C.isOpen() return gui ~= nil end

local function resultText(status, whiteToMove)
    if status == "mate" then
        return whiteToMove and L("Xeque-mate: pretas vencem", "Checkmate: black wins") or L("Xeque-mate: brancas vencem", "Checkmate: white wins")
    elseif status == "stalemate" then return L("Empate: afogamento", "Draw: stalemate")
    elseif status == "fifty" then return L("Empate: regra dos 50 lances", "Draw: fifty-move rule")
    elseif status == "insufficient" then return L("Empate: material insuficiente", "Draw: insufficient material")
    elseif status == "repeat" then return L("Empate: repetição tripla", "Draw: threefold repetition") end
    return ""
end

local render

local function finish(text, winnerWhite)
    if not game_ or game_.over then return end
    game_.over = true
    if resultLbl then resultLbl.Text = text resultLbl.Visible = true end
    if game_.opts.onEnd then pcall(game_.opts.onEnd, text, winnerWhite) end
end

local function checkEnd()
    local st = game_.state
    local s = E.status(st)
    if s then
        finish(resultText(s, st.white), s == "mate" and (not st.white) or nil)
        return true
    end
    local k = E.key(st)
    game_.seen[k] = (game_.seen[k] or 0) + 1
    if game_.seen[k] >= 3 then finish(resultText("repeat"), nil) return true end
    return false
end

local function playMove(m, fromRemote)
    if not game_ or game_.over then return false end
    game_.last = {m.from, m.to}
    game_.state = E.apply(game_.state, m)
    game_.moveCount = game_.moveCount + 1
    selected, targets = nil, {}
    render()
    if not checkEnd() then render() end
    if not fromRemote and game_.opts.send then pcall(game_.opts.send, "MV|" .. E.toUci(m)) end
    return true
end

local function myTurn()
    return game_ and not game_.over and game_.state.white == game_.iAmWhite
end

local function squareToUi(i)
    -- converte índice lógico em linha/coluna da tela (brancas embaixo, ou pretas embaixo)
    local f, r = (i - 1) % 8, math.floor((i - 1) / 8)
    if game_.iAmWhite then return f, 7 - r end
    return 7 - f, r
end

function render()
    if not gui or not game_ then return end
    local st = game_.state
    local checkSq
    if E.inCheck(st) then
        local kf, kr = kingPos(st.board, st.white)
        if kf then checkSq = idx(kf, kr) end
    end
    for i = 1, 64 do
        local s = squares[i]
        local f, r = (i - 1) % 8, math.floor((i - 1) / 8)
        local light = (f + r) % 2 == 1
        local col = light and Color3.fromRGB(226, 214, 255) or Color3.fromRGB(111, 78, 190)
        if game_.last and (game_.last[1] == i or game_.last[2] == i) then col = col:Lerp(Color3.fromRGB(250, 220, 90), 0.45) end
        if selected == i then col = Color3.fromRGB(34, 211, 166) end
        if checkSq == i then col = Color3.fromRGB(239, 68, 68) end
        s.btn.BackgroundColor3 = col
        local p = st.board[i]
        if p ~= "." then
            s.piece.Visible = true
            local w = isWhite(p)
            s.piece.BackgroundColor3 = w and Color3.fromRGB(252, 250, 255) or Color3.fromRGB(26, 20, 44)
            s.piece.Text = PIECE_TXT[p:upper()]
            s.piece.TextColor3 = w and Color3.fromRGB(40, 26, 80) or Color3.fromRGB(235, 228, 255)
            s.stroke.Color = w and Color3.fromRGB(139, 92, 246) or Color3.fromRGB(196, 181, 253)
        else
            s.piece.Visible = false
        end
        s.dot.Visible = targets[i] == true
    end
    if info then
        if game_.over then info.Text = L("Fim de jogo", "Game over")
        elseif myTurn() then info.Text = L("Sua vez", "Your turn") .. (E.inCheck(st) and " — " .. L("xeque!", "check!") or "")
        else info.Text = L("Vez de ", "Waiting for ") .. tostring(game_.opts.oppName or "?") end
    end
end

local function showPromo(from, to)
    if promoFrame then promoFrame:Destroy() end
    promoFrame = Instance.new("Frame")
    promoFrame.Size = UDim2.new(0, 220, 0, 56)
    promoFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    promoFrame.Position = UDim2.fromScale(0.5, 0.5)
    promoFrame.BackgroundColor3 = Color3.fromRGB(21, 15, 36)
    promoFrame.ZIndex = 20
    promoFrame.Parent = boardFrame
    Instance.new("UICorner", promoFrame).CornerRadius = UDim.new(0, 10)
    local st = Instance.new("UIStroke", promoFrame)
    st.Color, st.Thickness = Color3.fromRGB(139, 92, 246), 2
    for i, pc in ipairs({"q", "r", "b", "n"}) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(44, 44)
        b.Position = UDim2.fromOffset(6 + (i - 1) * 53, 6)
        b.BackgroundColor3 = Color3.fromRGB(52, 38, 90)
        b.Font = Enum.Font.GothamBlack
        b.TextSize = 20
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = pc:upper()
        b.ZIndex = 21
        b.Parent = promoFrame
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        b.MouseButton1Click:Connect(function()
            promoFrame:Destroy() promoFrame = nil
            for _, m in ipairs(E.legalMoves(game_.state)) do
                if m.from == from and m.to == to and m.promo == pc then playMove(m, false) return end
            end
        end)
    end
end

local function clickSquare(i)
    if not myTurn() then return end
    local st = game_.state
    local p = st.board[i]
    if selected and targets[i] then
        local cands = {}
        for _, m in ipairs(E.legalMoves(st)) do
            if m.from == selected and m.to == i then cands[#cands + 1] = m end
        end
        if #cands == 1 then playMove(cands[1], false)
        elseif #cands > 1 then showPromo(selected, i) end
        return
    end
    if p ~= "." and isWhite(p) == st.white then
        selected, targets = i, {}
        for _, m in ipairs(E.legalMoves(st)) do
            if m.from == i then targets[m.to] = true end
        end
    else
        selected, targets = nil, {}
    end
    render()
end

function C.close()
    for _, c in ipairs(sink) do pcall(function() c:Disconnect() end) end
    sink = {}
    if gui then pcall(function() gui:Destroy() end) end
    gui, boardFrame, squares, info, resultLbl, promoFrame = nil, nil, nil, nil, nil, nil
    game_, selected, targets = nil, nil, {}
end

-- opts: iAmWhite(bool), oppName, send(function(texto)), onEnd(function(texto, brancasVenceram)), onClose()
function C.open(opts)
    C.close()
    opts = opts or {}
    game_ = {state = E.startState(), iAmWhite = opts.iAmWhite ~= false, opts = opts, seen = {}, moveCount = 0}
    game_.seen[E.key(game_.state)] = 1
    local Players = game:GetService("Players")
    local UIS = game:GetService("UserInputService")
    local parent
    pcall(function() parent = (K.getGuiParent and K.getGuiParent()) end)
    if not parent then parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
    gui = Instance.new("ScreenGui")
    gui.Name = "KovakChess"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 950
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent

    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 450)
    local boardSize = math.floor(math.clamp(math.min(vp.Y - 150, vp.X - 40), 200, 440))

    local win = Instance.new("Frame")
    win.AnchorPoint = Vector2.new(0.5, 0.5)
    win.Position = UDim2.fromScale(0.5, 0.5)
    win.Size = UDim2.fromOffset(boardSize + 24, boardSize + 104)
    win.BackgroundColor3 = Color3.fromRGB(18, 14, 32)
    win.BorderSizePixel = 0
    win.Parent = gui
    Instance.new("UICorner", win).CornerRadius = UDim.new(0, 14)
    local ws = Instance.new("UIStroke", win)
    ws.Thickness, ws.Color = 2, Color3.fromRGB(139, 92, 246)
    local sc = Instance.new("UIScale", win)
    sc.Scale = 0.85
    game:GetService("TweenService"):Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), {Scale = 1}):Play()

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -90, 0, 24)
    title.Position = UDim2.fromOffset(12, 8)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 15
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextColor3 = Color3.fromRGB(245, 242, 255)
    title.Text = L("Xadrez  vs  ", "Chess  vs  ") .. tostring(opts.oppName or "?") .. "  (" .. (game_.iAmWhite and L("brancas", "white") or L("pretas", "black")) .. ")"
    title.Parent = win

    info = Instance.new("TextLabel")
    info.BackgroundTransparency = 1
    info.Size = UDim2.new(1, -24, 0, 18)
    info.Position = UDim2.fromOffset(12, 34)
    info.Font = Enum.Font.GothamMedium
    info.TextSize = 13
    info.TextXAlignment = Enum.TextXAlignment.Left
    info.TextColor3 = Color3.fromRGB(34, 211, 166)
    info.Text = ""
    info.Parent = win

    boardFrame = Instance.new("Frame")
    boardFrame.Size = UDim2.fromOffset(boardSize, boardSize)
    boardFrame.Position = UDim2.fromOffset(12, 58)
    boardFrame.BackgroundColor3 = Color3.fromRGB(10, 8, 20)
    boardFrame.BorderSizePixel = 0
    boardFrame.Parent = win

    squares = {}
    local sq = boardSize / 8
    for i = 1, 64 do
        local ux, uy = squareToUi(i)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.fromOffset(sq, sq)
        btn.Position = UDim2.fromOffset(ux * sq, uy * sq)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = boardFrame
        local piece = Instance.new("TextLabel")
        piece.AnchorPoint = Vector2.new(0.5, 0.5)
        piece.Position = UDim2.fromScale(0.5, 0.5)
        piece.Size = UDim2.fromScale(0.72, 0.72)
        piece.Font = Enum.Font.GothamBlack
        piece.TextScaled = true
        piece.Visible = false
        piece.Parent = btn
        Instance.new("UICorner", piece).CornerRadius = UDim.new(1, 0)
        local pst = Instance.new("UIStroke", piece)
        pst.Thickness = 2
        local tc = Instance.new("UITextSizeConstraint", piece)
        tc.MaxTextSize = 22
        local dot = Instance.new("Frame")
        dot.AnchorPoint = Vector2.new(0.5, 0.5)
        dot.Position = UDim2.fromScale(0.5, 0.5)
        dot.Size = UDim2.fromScale(0.3, 0.3)
        dot.BackgroundColor3 = Color3.fromRGB(34, 211, 166)
        dot.BackgroundTransparency = 0.15
        dot.BorderSizePixel = 0
        dot.Visible = false
        dot.ZIndex = 3
        dot.Parent = btn
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
        squares[i] = {btn = btn, piece = piece, stroke = pst, dot = dot}
        btn.MouseButton1Click:Connect(function() clickSquare(i) end)
    end

    resultLbl = Instance.new("TextLabel")
    resultLbl.AnchorPoint = Vector2.new(0.5, 0.5)
    resultLbl.Position = UDim2.fromScale(0.5, 0.5)
    resultLbl.Size = UDim2.new(1, -20, 0, 44)
    resultLbl.BackgroundColor3 = Color3.fromRGB(21, 15, 36)
    resultLbl.BackgroundTransparency = 0.05
    resultLbl.Font = Enum.Font.GothamBlack
    resultLbl.TextSize = 16
    resultLbl.TextColor3 = Color3.fromRGB(250, 220, 90)
    resultLbl.Visible = false
    resultLbl.ZIndex = 30
    resultLbl.Parent = boardFrame
    Instance.new("UICorner", resultLbl).CornerRadius = UDim.new(0, 10)

    local function mkBtn(text, x, color, fn)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0.5, -18, 0, 30)
        b.Position = UDim2.new(x, x == 0 and 12 or 6, 0, boardSize + 66)
        b.BackgroundColor3 = color
        b.Font = Enum.Font.GothamBold
        b.TextSize = 13
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = text
        b.AutoButtonColor = true
        b.Parent = win
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        b.MouseButton1Click:Connect(fn)
    end
    mkBtn(L("Desistir", "Resign"), 0, Color3.fromRGB(190, 60, 80), function()
        if game_ and not game_.over then
            if opts.send then pcall(opts.send, "RESIGN") end
            finish(L("Você desistiu", "You resigned"), not game_.iAmWhite)
        end
    end)
    mkBtn(L("Fechar", "Close"), 0.5, Color3.fromRGB(70, 60, 110), function()
        local cb = opts.onClose
        if game_ and not game_.over and opts.send then pcall(opts.send, "RESIGN") end
        C.close()
        if cb then pcall(cb) end
    end)

    -- arrastar a janela
    local dragging, dragStart, startPos
    win.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local p = input.Position
            local rel = p.Y - win.AbsolutePosition.Y
            if rel < 56 then dragging, dragStart, startPos = true, p, win.Position end
        end
    end)
    sink[#sink + 1] = UIS.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    sink[#sink + 1] = UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end)
    render()
end

-- lance recebido do oponente: "MV|e2e4" ou "RESIGN"
function C.receive(text)
    if not game_ or game_.over then return end
    if text == "RESIGN" then
        finish(L("O oponente desistiu", "Opponent resigned"), game_.iAmWhite)
        render()
        return
    end
    local uci = tostring(text):match("^MV|(%w+)$")
    if not uci then return end
    if game_.state.white == game_.iAmWhite then return end -- não é a vez do oponente
    local m = E.findMove(game_.state, uci)
    if m then playMove(m, true) end
end

function C.stopAll() C.close() end

return C
