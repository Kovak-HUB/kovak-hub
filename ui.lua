-- Kovak HUB V3 - ui
-- Interface WindUI com tema próprio, painel de key nativo do WindUI, HUD com FPS/ping/status
-- e abas: Início, Combate, Trashcan, Techs, Troll, Movimento, Visual, Executor,
-- Calibração, Conta, Discord. TODA seção usa K.canUseUI (exibição); as permissões reais
-- (troll, executor) são impostas nos módulos com K.canUse.
-- A API do WindUI usada aqui foi conferida contra o main.lua da release atual (nomes de
-- opções e métodos), mas não foi executada no Roblox.

local K = shared.Kovak
local mods = K.mods
local CFG = K.CFG
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")

if K.UI and K.UI.destroy then pcall(K.UI.destroy) end

local WINDUI_URLS = {
    "https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
    "https://cdn.jsdelivr.net/gh/Footagesus/WindUI@main/dist/main.lua",
}
local okLoad, WindUI = false, "sem resposta"
for _, url in ipairs(WINDUI_URLS) do
    okLoad, WindUI = pcall(function()
        local src = K.httpGet and K.httpGet(url) or game:HttpGet(url)
        return loadstring(src)()
    end)
    if okLoad and type(WindUI) == "table" then break end
end
if not okLoad or type(WindUI) ~= "table" then
    K.notify("Kovak HUB", "Falha ao carregar o WindUI: " .. tostring(K.clean and K.clean(WindUI) or WindUI), 8)
    K.log("WindUI não carregou: " .. tostring(WindUI))
    return
end
K.WindUI = WindUI

local function hex(h) return Color3.fromHex(h) end
local VIOLET, CYAN, GREEN = hex("#8b5cf6"), hex("#22d3ee"), hex("#22d3a6")

WindUI:AddTheme({
    Name = "Kovak",
    Accent = hex("#2a1b4d"),
    Dialog = hex("#171126"),
    Outline = hex("#c4b5fd"),
    Text = hex("#f5f2ff"),
    Placeholder = hex("#8f86ad"),
    Background = hex("#0e0a1a"),
    Button = hex("#7c3aed"),
    Icon = hex("#c4b5fd"),
    Toggle = GREEN,
    Slider = VIOLET,
    Checkbox = VIOLET,
    Primary = VIOLET,
    SliderIcon = hex("#a78bfa"),
    PanelBackground = hex("#ffffff"),
    PanelBackgroundTransparency = 0.95,
    LabelBackground = hex("#000000"),
    LabelBackgroundTransparency = 0.75,
    ElementBackground = hex("#1b1530"),
    ElementBackgroundTransparency = 0,
})


-- temas extras do Kovak (escolha na aba Visual > Aparência do hub)
do
    local function mk(name, bg, dialog, accent, outline, primary, toggle, el)
        WindUI:AddTheme({
            Name = name, Accent = hex(accent), Dialog = hex(dialog), Outline = hex(outline), Text = hex("#f7f5ff"),
            Placeholder = hex("#9a93b8"), Background = hex(bg), Button = hex(primary), Icon = hex(outline),
            Toggle = hex(toggle), Slider = hex(primary), Checkbox = hex(primary), Primary = hex(primary),
            SliderIcon = hex(outline), PanelBackground = hex("#ffffff"), PanelBackgroundTransparency = 0.95,
            LabelBackground = hex("#000000"), LabelBackgroundTransparency = 0.75,
            ElementBackground = hex(el), ElementBackgroundTransparency = 0,
        })
    end
    mk("Kovak Aurora", "#06121a", "#0b1f2b", "#0e3a4a", "#7ef0d4", "#14b8a6", "#f472b6", "#0f2a38")
    mk("Kovak Ouro", "#120d04", "#1d1507", "#3a2a0a", "#ffd36b", "#f59e0b", "#fde047", "#241a08")
    mk("Kovak Sakura", "#180a14", "#26101f", "#4a1a3a", "#ffb3d9", "#ec4899", "#a78bfa", "#2d1226")
    mk("Kovak Sangue", "#120506", "#1e0a0c", "#3d0f14", "#ff9aa5", "#e11d48", "#fb7185", "#260d10")
end

-- ===================== Janela (com painel de key do WindUI) =====================
-- CreateWindow bloqueia até a key ser validada. A key vale pela tabela K.CLASS_KEYS;
-- se já existe classe salva (KovakHUB_Key.txt), o painel nem aparece.

-- ===================== Primeira execução: key (obrigatória) + idioma =====================
-- Painel próprio (ScreenGui com fallback gethui -> CoreGui -> PlayerGui). A key fica salva
-- (KovakHUB_Key.txt) e só é pedida de novo se você sair da conta. O idioma é pedido depois,
-- com a opção "não perguntar novamente" (KovakHUB_Lang.txt / KovakHUB_LangSkip.txt).

local LANG = "pt"
local function T(pt, en) return LANG == "en" and en or pt end
function K.getLang() return LANG end

local function safeGuiParent()
    local ok, hui = pcall(function() return gethui and gethui() end)
    if ok and hui then return hui end
    local okC = pcall(function() return game:GetService("CoreGui").Name end)
    if okC then return game:GetService("CoreGui") end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local TweenService = game:GetService("TweenService")
local RunSvc = game:GetService("RunService")
local PURPLE, BLUE, PINK = Color3.fromRGB(139, 92, 246), Color3.fromRGB(59, 130, 246), Color3.fromRGB(236, 72, 153)

local function tween(o, t, props, style, dir)
    local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
    tw:Play()
    return tw
end

local function mk(class, parent, props)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    if class == "TextButton" or class == "TextBox" then
        Instance.new("UICorner", o).CornerRadius = UDim.new(0, 10)
    end
    return o
end

-- Botão com animação de hover/press
local function animBtn(b, base, hover)
    b.AutoButtonColor = false
    b.BackgroundColor3 = base
    b.MouseEnter:Connect(function() tween(b, 0.12, {BackgroundColor3 = hover}) end)
    b.MouseLeave:Connect(function() tween(b, 0.18, {BackgroundColor3 = base}) end)
    b.MouseButton1Down:Connect(function() tween(b, 0.07, {BackgroundColor3 = hover:Lerp(Color3.new(0, 0, 0), 0.25)}) end)
    b.MouseButton1Up:Connect(function() tween(b, 0.15, {BackgroundColor3 = hover}) end)
end

-- Janela modal animada: fundo com partículas, borda com gradiente girando, "pop" na entrada.
-- build(box, close) monta o conteúdo; close() faz fade-out e destrói.
local function modal(build, w, h, chanText)
    local gui = Instance.new("ScreenGui")
    gui.Name = "KovakModal"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 1000
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = safeGuiParent()

    local dim = mk("Frame", gui, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(6, 4, 14),
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true})
    tween(dim, 0.35, {BackgroundTransparency = 0.18})

    -- partículas subindo
    local rnd = Random.new()
    for i = 1, 16 do
        local size = rnd:NextInteger(3, 7)
        local p = mk("Frame", dim, {Size = UDim2.fromOffset(size, size), BorderSizePixel = 0,
            BackgroundColor3 = (i % 3 == 0) and BLUE or ((i % 3 == 1) and PURPLE or PINK),
            BackgroundTransparency = 0.55, Position = UDim2.fromScale(rnd:NextNumber(), rnd:NextNumber())})
        Instance.new("UICorner", p).CornerRadius = UDim.new(1, 0)
        task.spawn(function()
            while gui.Parent do
                local dur = rnd:NextNumber(6, 12)
                local x = rnd:NextNumber()
                p.Position = UDim2.fromScale(x, 1.05)
                local tw = tween(p, dur, {Position = UDim2.fromScale(x + rnd:NextNumber(-0.08, 0.08), -0.08)}, Enum.EasingStyle.Linear)
                tw.Completed:Wait()
            end
        end)
    end

    local box = mk("Frame", dim, {Size = UDim2.fromOffset(w or 360, h or 300), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(21, 15, 36), BackgroundTransparency = 1})
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 16)
    local scale = Instance.new("UIScale", box)
    scale.Scale = 0.8
    local st = Instance.new("UIStroke", box)
    st.Thickness = 2.5
    st.Color = Color3.new(1, 1, 1)
    local grad = Instance.new("UIGradient", st)
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, PURPLE), ColorSequenceKeypoint.new(0.5, BLUE), ColorSequenceKeypoint.new(1, PINK)})
    local spin = RunSvc.Heartbeat:Connect(function(dt) grad.Rotation = (grad.Rotation + dt * 90) % 360 end)
    tween(box, 0.35, {BackgroundTransparency = 0.04})
    tween(scale, 0.45, {Scale = 1}, Enum.EasingStyle.Back)

    local closed = false
    local function close()
        if closed then return end
        closed = true
        spin:Disconnect()
        tween(scale, 0.25, {Scale = 0.9}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        tween(box, 0.25, {BackgroundTransparency = 1})
        tween(dim, 0.3, {BackgroundTransparency = 1})
        for _, d in ipairs(box:GetDescendants()) do
            pcall(function()
                if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then tween(d, 0.2, {TextTransparency = 1}) end
            end)
        end
        task.delay(0.35, function() gui:Destroy() end)
    end
    -- mascote "Kovak-chan" acima da janela, com balão de fala
    local chan = mk("ImageLabel", box, {Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(6, -70),
        BackgroundColor3 = Color3.fromRGB(34, 26, 58), Image = "rbxthumb://type=Asset&id=106130959455775&w=150&h=150",
        ScaleType = Enum.ScaleType.Crop, BorderSizePixel = 0})
    Instance.new("UICorner", chan).CornerRadius = UDim.new(1, 0)
    local cst = Instance.new("UIStroke", chan)
    cst.Thickness, cst.Color = 2.5, PURPLE
    local bubble = mk("TextLabel", box, {Size = UDim2.new(1, -86, 0, 44), Position = UDim2.fromOffset(78, -62),
        BackgroundColor3 = Color3.fromRGB(245, 240, 255), Font = Enum.Font.GothamBold, TextSize = 13, TextWrapped = true,
        TextColor3 = Color3.fromRGB(40, 28, 70), Text = chanText or "Kovak-chan (｡•̀ᴗ-)✧"})
    Instance.new("UICorner", bubble).CornerRadius = UDim.new(0, 12)
    task.spawn(function()
        while gui.Parent do
            tween(chan, 0.9, {Position = UDim2.fromOffset(6, -76)}, Enum.EasingStyle.Sine)
            task.wait(0.9)
            tween(chan, 0.9, {Position = UDim2.fromOffset(6, -70)}, Enum.EasingStyle.Sine)
            task.wait(0.9)
        end
    end)
    build(box, close)
    return gui
end

local function shake(box)
    local base = box.Position
    task.spawn(function()
        for _, dx in ipairs({10, -10, 7, -7, 3, 0}) do
            tween(box, 0.04, {Position = base + UDim2.fromOffset(dx, 0)})
            task.wait(0.045)
        end
        box.Position = base
    end)
end

local function askKey()
    local done = false
    modal(function(box, close)
        mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack, TextSize = 24, TextColor3 = Color3.fromRGB(245, 242, 255), Text = "KOVAK HUB"})
        local sub = mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 46), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = PURPLE, Text = tostring(K.VERSION)})
        mk("TextLabel", box, {Size = UDim2.new(1, -30, 0, 44), Position = UDim2.fromOffset(15, 72), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 13, TextWrapped = true, TextColor3 = Color3.fromRGB(190, 180, 220),
            Text = "Cole sua key para entrar. A gente salva pra você não digitar de novo.\nPaste your key to enter. We'll remember it for next time."})
        local input = mk("TextBox", box, {Size = UDim2.new(1, -30, 0, 44), Position = UDim2.fromOffset(15, 124),
            BackgroundColor3 = Color3.fromRGB(34, 26, 58), Font = Enum.Font.GothamMedium, TextSize = 15, ClearTextOnFocus = false,
            TextColor3 = Color3.new(1, 1, 1), PlaceholderText = "KEY", PlaceholderColor3 = Color3.fromRGB(143, 134, 173), Text = ""})
        local istroke = Instance.new("UIStroke", input)
        istroke.Color, istroke.Thickness, istroke.Transparency = PURPLE, 1.5, 0.6
        input.Focused:Connect(function() tween(istroke, 0.15, {Transparency = 0}) end)
        input.FocusLost:Connect(function() tween(istroke, 0.2, {Transparency = 0.6}) end)
        local msg = mk("TextLabel", box, {Size = UDim2.new(1, -30, 0, 18), Position = UDim2.fromOffset(15, 174), BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = Color3.fromRGB(255, 120, 120), Text = ""})
        local go = mk("TextButton", box, {Size = UDim2.new(0.5, -20, 0, 42), Position = UDim2.fromOffset(15, 202),
            Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), Text = "Entrar / Enter"})
        animBtn(go, Color3.fromRGB(124, 58, 237), Color3.fromRGB(147, 90, 250))
        local dc = mk("TextButton", box, {Size = UDim2.new(0.5, -20, 0, 42), Position = UDim2.new(0.5, 5, 0, 202),
            Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = "Discord"})
        animBtn(dc, Color3.fromRGB(70, 80, 200), Color3.fromRGB(95, 106, 230))
        mk("TextLabel", box, {Size = UDim2.new(1, -30, 0, 22), Position = UDim2.fromOffset(15, 258), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(143, 134, 173), Text = K.DISCORD_INVITE})
        local busy = false
        local function submit()
            if busy then return end
            busy = true
            local class = K.setKey((((input.Text or ""):gsub("^%s+", "")):gsub("%s+$", "")))
            if class then
                tween(istroke, 0.2, {Color = Color3.fromRGB(34, 211, 166), Transparency = 0})
                msg.TextColor3 = Color3.fromRGB(34, 211, 166)
                msg.Text = "Acesso liberado: " .. class .. " / Access granted"
                task.delay(0.9, function() close() done = true end)
            else
                shake(box)
                tween(istroke, 0.15, {Color = Color3.fromRGB(255, 90, 90), Transparency = 0})
                msg.TextColor3 = Color3.fromRGB(255, 120, 120)
                msg.Text = "Key inválida / Invalid key"
                task.delay(0.8, function() tween(istroke, 0.3, {Color = PURPLE, Transparency = 0.6}) busy = false end)
            end
        end
        go.MouseButton1Click:Connect(submit)
        input.FocusLost:Connect(function(enter) if enter then submit() end end)
        dc.MouseButton1Click:Connect(function()
            if K.copyText(K.DISCORD_INVITE) then msg.TextColor3 = Color3.fromRGB(34, 211, 166) msg.Text = "Discord copiado / copied" end
        end)
    end, 360, 296, "Oi! Eu sou a Kovak-chan~ Cola tua key aqui (つ≧▽≦)つ")
    while not done do task.wait(0.1) end
end

local function askLang()
    local done = false
    local skip = false
    local chosen = LANG
    modal(function(box, close)
        local title = mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.fromRGB(245, 242, 255), Text = "Idioma / Language"})
        local hint = mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.fromRGB(170, 160, 205), Text = "Escolha para continuar / Pick to continue"})
        local cards = {}
        local function card(code, big, name, x, accent)
            local b = mk("TextButton", box, {Size = UDim2.new(0.5, -22, 0, 96), Position = UDim2.new(x, x == 0 and 15 or 7, 0, 76),
                Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(34, 26, 58)})
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
            local s = Instance.new("UIStroke", b)
            s.Color, s.Thickness, s.Transparency = accent, 2, 0.8
            mk("TextLabel", b, {Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 10), BackgroundTransparency = 1,
                Font = Enum.Font.GothamBlack, TextSize = 32, TextColor3 = accent, Text = big})
            mk("TextLabel", b, {Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 62), BackgroundTransparency = 1,
                Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), Text = name})
            cards[code] = {btn = b, stroke = s, accent = accent}
            return b
        end
        local function refresh()
            for code, c in pairs(cards) do
                local sel = code == chosen
                tween(c.stroke, 0.2, {Transparency = sel and 0 or 0.8})
                tween(c.btn, 0.2, {BackgroundColor3 = sel and Color3.fromRGB(52, 38, 90) or Color3.fromRGB(34, 26, 58)})
            end
            title.Text = chosen == "en" and "Choose your language" or "Escolha seu idioma"
            hint.Text = chosen == "en" and "Tap Continue to enter the hub" or "Toque em Continuar para entrar no hub"
        end
        card("pt", "PT", "Português", 0, PURPLE).MouseButton1Click:Connect(function() chosen = "pt" refresh() end)
        card("en", "EN", "English", 0.5, BLUE).MouseButton1Click:Connect(function() chosen = "en" refresh() end)

        -- interruptor animado "nunca mais perguntar"
        local row = mk("TextButton", box, {Size = UDim2.new(1, -30, 0, 36), Position = UDim2.fromOffset(15, 184), Text = "",
            AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(34, 26, 58)})
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 10)
        mk("TextLabel", row, {Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Color3.fromRGB(220, 210, 245), Text = "Nunca mais perguntar / Never ask again"})
        local track = mk("Frame", row, {Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -50, 0.5, -10),
            BackgroundColor3 = Color3.fromRGB(70, 60, 100), BorderSizePixel = 0})
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
        local knob = mk("Frame", track, {Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(2, 2),
            BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0})
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
        row.MouseButton1Click:Connect(function()
            skip = not skip
            tween(knob, 0.18, {Position = skip and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)}, Enum.EasingStyle.Back)
            tween(track, 0.18, {BackgroundColor3 = skip and Color3.fromRGB(34, 211, 166) or Color3.fromRGB(70, 60, 100)})
        end)

        local go = mk("TextButton", box, {Size = UDim2.new(1, -30, 0, 44), Position = UDim2.fromOffset(15, 232),
            Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), Text = "Continuar / Continue"})
        animBtn(go, Color3.fromRGB(124, 58, 237), Color3.fromRGB(147, 90, 250))
        go.MouseButton1Click:Connect(function()
            LANG = chosen
            pcall(writefile, "KovakHUB_Lang.txt", chosen)
            if skip then pcall(writefile, "KovakHUB_LangSkip.txt", "1") end
            close()
            done = true
        end)
        refresh()
    end, 360, 292, "Qual idioma você prefere? / Which language? (•◡•)")
    while not done do task.wait(0.1) end
end


local function askMode()
    local done = false
    local chosen = "normal"
    modal(function(box, close)
        mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 14), BackgroundTransparency = 1,
            Font = Enum.Font.GothamBlack, TextSize = 20, TextColor3 = Color3.fromRGB(245, 242, 255), Text = T("Escolha o modo", "Choose your mode")})
        mk("TextLabel", box, {Size = UDim2.new(1, -20, 0, 18), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Color3.fromRGB(170, 160, 205), Text = T("Dá para trocar depois na aba Conta", "You can change it later in the Account tab")})
        local opts = {
            {"lite", "LITE", T("Leve: menos funções, para celular/PC fraco", "Light: fewer features, for weak phones/PCs"), BLUE},
            {"normal", "NORMAL", T("Todas as funções padrão", "All standard features"), PURPLE},
            {"ultra", "ULTRA", T("Tudo + pacote extra de funções", "Everything + extra feature pack"), PINK},
        }
        local rows = {}
        local function refresh()
            for code, r in pairs(rows) do
                local sel = code == chosen
                tween(r.stroke, 0.2, {Transparency = sel and 0 or 0.8})
                tween(r.btn, 0.2, {BackgroundColor3 = sel and Color3.fromRGB(52, 38, 90) or Color3.fromRGB(34, 26, 58)})
            end
        end
        for i, o in ipairs(opts) do
            local b = mk("TextButton", box, {Size = UDim2.new(1, -30, 0, 54), Position = UDim2.fromOffset(15, 72 + (i - 1) * 62),
                Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(34, 26, 58)})
            local st = Instance.new("UIStroke", b)
            st.Color, st.Thickness, st.Transparency = o[4], 2, 0.8
            mk("TextLabel", b, {Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(12, 6), BackgroundTransparency = 1,
                Font = Enum.Font.GothamBlack, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = o[4], Text = o[2]})
            mk("TextLabel", b, {Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(12, 30), BackgroundTransparency = 1,
                Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(200, 192, 225), Text = o[3]})
            rows[o[1]] = {btn = b, stroke = st}
            b.MouseButton1Click:Connect(function() chosen = o[1] refresh() end)
        end
        refresh()
        local go = mk("TextButton", box, {Size = UDim2.new(1, -30, 0, 44), Position = UDim2.fromOffset(15, 264),
            Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), Text = T("Continuar", "Continue")})
        animBtn(go, Color3.fromRGB(124, 58, 237), Color3.fromRGB(147, 90, 250))
        go.MouseButton1Click:Connect(function()
            pcall(writefile, "KovakHUB_Mode.txt", chosen)
            close()
            done = true
        end)
    end, 360, 326, "Escolhe teu modo! Dá pra trocar depois (｡♥‿♥｡)")
    while not done do task.wait(0.1) end
    return chosen
end

do
    local savedLang, skipAsk = nil, false
    pcall(function() savedLang = isfile("KovakHUB_Lang.txt") and readfile("KovakHUB_Lang.txt") or nil end)
    pcall(function() skipAsk = isfile("KovakHUB_LangSkip.txt") end)
    if savedLang == "en" or savedLang == "pt" then LANG = savedLang end
    if shared.KovakLang == "en" or shared.KovakLang == "pt" then
        -- o loader já perguntou o idioma na tela de carregamento
        LANG = shared.KovakLang
    elseif not (skipAsk and savedLang) then askLang() end
end

if not K.KEY_CLASS then
    K.notify("Kovak HUB", "Cole sua key no painel / Paste your key in the panel", 6)
    askKey()
    if not K.KEY_CLASS then return end
end

local MODE = "normal"
do
    local saved
    pcall(function() saved = isfile("KovakHUB_Mode.txt") and readfile("KovakHUB_Mode.txt") or nil end)
    if saved == "lite" or saved == "normal" or saved == "ultra" then MODE = saved else MODE = askMode() end
end
K.MODE = MODE
if shared.KovakLoadResume then pcall(shared.KovakLoadResume) end
local BG_IDS = {lite = "89696692377381", normal = "106130959455775", ultra = "128008937859953"}

local cam = workspace.CurrentCamera
local vp = cam and cam.ViewportSize or Vector2.new(800, 450)
local width = math.clamp(vp.X - 60, 380, 640)
local height = math.clamp(vp.Y - 70, 260, 470)
local sidebar = (UIS.TouchEnabled and not UIS.KeyboardEnabled) and 150 or 190

local Window = WindUI:CreateWindow({
    Title = "Kovak HUB",
    Icon = "crown",
    Author = "The Strongest Battlegrounds • " .. K.VERSION,
    Folder = "KovakHUB",
    Background = "rbxthumb://type=Asset&id=" .. BG_IDS[MODE] .. "&w=768&h=432",
    BackgroundImageTransparency = 0.78,
    Size = UDim2.fromOffset(width, height),
    Theme = "Kovak",
    Transparent = true,
    SideBarWidth = sidebar,
    ScrollBarEnabled = true,
    User = {Enabled = true, Anonymous = false},
    OpenButton = {
        Title = "Kovak",
        Icon = "crown",
        CornerRadius = UDim.new(1, 0),
        StrokeThickness = 2,
        Draggable = true,
        OnlyMobile = false,
        Enabled = true,
        Color = ColorSequence.new(VIOLET, CYAN),
    },
})
if not Window then
    K.log("WindUI não criou a janela (já existe uma aberta?).")
    return
end

-- No modo inglês, textos escritos só em português passam pelo dicionário (i18n.lua) ao criar cada elemento
do
    local TR_KEYS = {"Title", "Desc", "Placeholder", "Content", "Name"}
    local function trCfg(cfg)
        if type(cfg) == "table" then
            if LANG == "en" then
                for _, k in ipairs(TR_KEYS) do
                    if type(cfg[k]) == "string" then cfg[k] = K.tr(cfg[k]) end
                end
            end
            -- erro dentro de um botão/toggle/slider vai para o log do Diagnóstico em vez de sumir
            local cb = cfg.Callback
            if type(cb) == "function" then
                local label = tostring(cfg.Title or cfg.Name or "?")
                cfg.Callback = function(...)
                    local ok, err = pcall(cb, ...)
                    if not ok and K.logError then K.logError("UI: " .. label, err) end
                end
            end
        end
        return cfg
    end
    local function wrapObj(obj, depth)
        return setmetatable({}, {
            __index = function(_, key)
                local v = obj[key]
                if type(v) == "function" then
                    return function(_, ...)
                        local args = {...}
                        trCfg(args[1])
                        local r = v(obj, table.unpack(args, 1, select("#", ...)))
                        if (key == "Tab" or key == "Section") and type(r) == "table" and depth < 3 then return wrapObj(r, depth + 1) end
                        return r
                    end
                end
                return v
            end,
            __newindex = function(_, key, val) obj[key] = val end,
        })
    end
    Window = wrapObj(Window, 0)
end

pcall(function() Window:SetToggleKey(Enum.KeyCode.RightShift) end)
pcall(function() Window:Tag({Title = K.VERSION, Color = VIOLET}) end)

-- Agora que a classe é conhecida: liga o broadcast do Sukuna (EXECUTOR) e anuncia o tier
if mods.sukuna and mods.sukuna.init then mods.sukuna.init() end
K.broadcastTier()

-- ===================== Utilidades =====================

local statusHandlers = {}
local slotHandlers = {}
local animHandlers = {}
local emoteHandlers = {}
local hudConn
local hudGui
local uiToggles = {}
local startFarm

local function copyDiscord()
    if K.copyText(K.DISCORD_INVITE) then
        K.notify("Kovak", "Discord copiado.", 3)
    else
        K.notify("Kovak", "Sem setclipboard no executor. Link: " .. K.DISCORD_INVITE, 8)
    end
end


-- ===================== Anúncio do PREMIUM (só no FREE, raramente) =====================
-- Aparece só quando a UI abre, com intervalo mínimo e sorteio, para não encher. Preço e como pegar estão em K.PREMIUM_AD.
K.PREMIUM_AD = {price = "500 ROBUX", minGapMin = 90, chance = 0.35}
local premAdGui
function K.closePremiumAd()
    if premAdGui then pcall(function() premAdGui:Destroy() end) premAdGui = nil end
end
function K.showPremiumAd()
    K.closePremiumAd()
    local TSv, RSv = K.Services.TweenService, K.Services.RunService
    local ok, err = pcall(function()
        local sg = Instance.new("ScreenGui")
        sg.Name = "KovakPremiumAd" sg.ResetOnSpawn = false sg.DisplayOrder = 90 sg.IgnoreGuiInset = true
        pcall(function() sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
        sg.Parent = K.getGuiParent()
        premAdGui = sg
        local conns = {}
        local function close()
            for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
            if premAdGui == sg then premAdGui = nil end
            pcall(function() sg:Destroy() end)
        end
        local dim = Instance.new("TextButton")
        dim.Size = UDim2.fromScale(1, 1) dim.BackgroundColor3 = Color3.new(0, 0, 0) dim.BackgroundTransparency = 0.35
        dim.Text = "" dim.AutoButtonColor = false dim.Parent = sg

        local card = Instance.new("Frame")
        card.AnchorPoint = Vector2.new(0.5, 0.5) card.Position = UDim2.fromScale(0.5, 0.5)
        card.Size = UDim2.fromOffset(330, 420) card.BackgroundColor3 = Color3.fromRGB(12, 8, 24)
        card.ClipsDescendants = true card.Parent = sg
        local lim = Instance.new("UISizeConstraint") lim.MaxSize = Vector2.new(360, 440) lim.Parent = card
        Instance.new("UICorner", card).CornerRadius = UDim.new(0, 20)
        local bgGrad = Instance.new("UIGradient", card)
        bgGrad.Color = ColorSequence.new(Color3.fromRGB(34, 12, 64), Color3.fromRGB(8, 6, 20))
        bgGrad.Rotation = 90
        local st = Instance.new("UIStroke", card) st.Thickness = 2.5 st.Color = Color3.new(1, 1, 1)
        local stg = Instance.new("UIGradient", st)
        stg.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 215, 90)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(190, 90, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 90)),
        })

        -- faíscas subindo
        math.randomseed(os.clock() * 1000)
        for i = 1, 16 do
            local sp = Instance.new("Frame")
            local sz = math.random(4, 8)
            sp.Size = UDim2.fromOffset(sz, sz) sp.Rotation = 45 sp.BorderSizePixel = 0
            sp.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(255, 220, 110) or Color3.fromRGB(200, 130, 255)
            sp.BackgroundTransparency = 1 sp.Parent = card
            task.spawn(function()
                task.wait(math.random() * 2)
                while sp.Parent do
                    local x = math.random(10, 310)
                    sp.Position = UDim2.fromOffset(x, 420)
                    sp.BackgroundTransparency = 0.2
                    local dur = 2.5 + math.random() * 2
                    local tw = TSv:Create(sp, TweenInfo.new(dur, Enum.EasingStyle.Sine), {Position = UDim2.fromOffset(x + math.random(-30, 30), math.random(20, 140)), BackgroundTransparency = 1})
                    tw:Play() tw.Completed:Wait()
                end
            end)
        end

        -- título com letras que mudam de cor
        local titleHolder = Instance.new("Frame")
        titleHolder.BackgroundTransparency = 1 titleHolder.Position = UDim2.fromOffset(0, 26) titleHolder.Size = UDim2.new(1, 0, 0, 40)
        titleHolder.Parent = card
        local tl = Instance.new("UIListLayout", titleHolder)
        tl.FillDirection = Enum.FillDirection.Horizontal tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
        tl.VerticalAlignment = Enum.VerticalAlignment.Center tl.Padding = UDim.new(0, 2)
        local letters = {}
        for _, ch in ipairs(string.split("KOVAK PREMIUM", "")) do
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1 l.Size = UDim2.fromOffset(ch == " " and 10 or 22, 40)
            l.Text = ch l.Font = Enum.Font.GothamBlack l.TextSize = 28 l.TextColor3 = Color3.new(1, 1, 1)
            l.Parent = titleHolder
            local ls = Instance.new("UIStroke", l) ls.Thickness = 1.5 ls.Color = Color3.fromRGB(30, 10, 60)
            table.insert(letters, l)
        end
        local t0 = os.clock()
        table.insert(conns, RSv.RenderStepped:Connect(function()
            local t = os.clock() - t0
            for i, l in ipairs(letters) do
                l.TextColor3 = Color3.fromHSV((t * 0.22 + i * 0.045) % 1, 0.7, 1)
                l.Position = UDim2.fromOffset(0, math.sin(t * 3 + i * 0.6) * 2)
            end
            stg.Rotation = (t * 90) % 360
        end))

        local sub = Instance.new("TextLabel")
        sub.BackgroundTransparency = 1 sub.Position = UDim2.fromOffset(16, 70) sub.Size = UDim2.new(1, -32, 0, 22)
        sub.Text = T("Desbloqueie o hub no máximo", "Unlock the hub at full power") sub.Font = Enum.Font.GothamMedium
        sub.TextSize = 14 sub.TextColor3 = Color3.fromRGB(210, 190, 255) sub.Parent = card

        -- preço com brilho passando
        local price = Instance.new("Frame")
        price.AnchorPoint = Vector2.new(0.5, 0) price.Position = UDim2.new(0.5, 0, 0, 100) price.Size = UDim2.fromOffset(210, 52)
        price.BackgroundColor3 = Color3.fromRGB(255, 255, 255) price.ClipsDescendants = true price.Parent = card
        Instance.new("UICorner", price).CornerRadius = UDim.new(0, 14)
        local pg = Instance.new("UIGradient", price)
        pg.Color = ColorSequence.new(Color3.fromRGB(255, 200, 60), Color3.fromRGB(255, 120, 40)) pg.Rotation = 20
        local pt = Instance.new("TextLabel")
        pt.BackgroundTransparency = 1 pt.Size = UDim2.fromScale(1, 1) pt.Text = K.PREMIUM_AD.price
        pt.Font = Enum.Font.GothamBlack pt.TextSize = 28 pt.TextColor3 = Color3.fromRGB(40, 14, 0) pt.Parent = price
        local shine = Instance.new("Frame")
        shine.Size = UDim2.new(0, 26, 1.6, 0) shine.Rotation = 20 shine.BorderSizePixel = 0 shine.AnchorPoint = Vector2.new(0, 0.5)
        shine.Position = UDim2.new(-0.3, 0, 0.5, 0) shine.BackgroundColor3 = Color3.new(1, 1, 1) shine.BackgroundTransparency = 0.55
        shine.Parent = price
        task.spawn(function()
            while shine.Parent do
                shine.Position = UDim2.new(-0.3, 0, 0.5, 0)
                local tw = TSv:Create(shine, TweenInfo.new(1.1, Enum.EasingStyle.Quad), {Position = UDim2.new(1.2, 0, 0.5, 0)})
                tw:Play() tw.Completed:Wait()
                task.wait(1.2)
            end
        end)

        local perks = {
            T("Aba Troll completa e alvos selecionáveis", "Full Troll tab with selectable targets"),
            T("Radar de inimigos na tela (só PREMIUM)", "On-screen enemy radar (PREMIUM only)"),
            T("Espiar e ir até qualquer jogador", "Spectate and go to any player"),
            T("Novidades antes de todo mundo", "New stuff before everyone else"),
        }
        local y = 168
        for _, txt in ipairs(perks) do
            local dot = Instance.new("Frame")
            dot.Size = UDim2.fromOffset(7, 7) dot.Rotation = 45 dot.Position = UDim2.fromOffset(24, y + 8) dot.BorderSizePixel = 0
            dot.BackgroundColor3 = Color3.fromRGB(255, 205, 80) dot.Parent = card
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1 l.Position = UDim2.fromOffset(40, y) l.Size = UDim2.new(1, -56, 0, 22)
            l.Text = txt l.Font = Enum.Font.GothamMedium l.TextSize = 13 l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextColor3 = Color3.fromRGB(235, 228, 255) l.Parent = card
            y = y + 25
        end

        local how = Instance.new("TextLabel")
        how.BackgroundTransparency = 1 how.Position = UDim2.fromOffset(18, 274) how.Size = UDim2.new(1, -36, 0, 54)
        how.TextWrapped = true how.Font = Enum.Font.Gotham how.TextSize = 12 how.TextColor3 = Color3.fromRGB(190, 175, 225)
        how.Text = T("Como pegar: entre no Discord, pegue o link do item, compre e mande seu usuário do Roblox. Seu nome é liberado no hub.",
            "How to get it: join the Discord, grab the item link, buy it and send your Roblox username. Your name gets unlocked in the hub.")
        how.Parent = card

        local function btn(txt, yy, c1, c2, fn)
            local b = Instance.new("TextButton")
            b.Position = UDim2.fromOffset(18, yy) b.Size = UDim2.new(1, -36, 0, 40) b.Text = txt
            b.Font = Enum.Font.GothamBold b.TextSize = 15 b.TextColor3 = Color3.new(1, 1, 1) b.AutoButtonColor = true
            b.BackgroundColor3 = Color3.new(1, 1, 1) b.Parent = card
            Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
            local g = Instance.new("UIGradient", b) g.Color = ColorSequence.new(c1, c2) g.Rotation = 0
            b.MouseButton1Click:Connect(function() pcall(fn) end)
            return b
        end
        btn(T("Copiar convite do Discord", "Copy Discord invite"), 338, Color3.fromRGB(88, 101, 242), Color3.fromRGB(160, 80, 220), function()
            copyDiscord()
        end)
        btn(T("Agora não", "Not now"), 384, Color3.fromRGB(60, 50, 90), Color3.fromRGB(40, 34, 64), close)
        dim.MouseButton1Click:Connect(close)

        card.Size = UDim2.fromOffset(280, 360) card.BackgroundTransparency = 1
        TSv:Create(card, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(330, 420), BackgroundTransparency = 0}):Play()
    end)
    if not ok then K.log("anúncio premium: " .. tostring(err)) end
end

-- decide se mostra: FREE, sorteio e intervalo mínimo entre anúncios (salvo na config)
function K.maybeShowPremiumAd(force)
    if K.canUse("PREMIUM") then return end
    local now = os.time()
    if not force then
        if (CFG.PremAdLast or 0) + K.PREMIUM_AD.minGapMin * 60 > now then return end
        if math.random() > K.PREMIUM_AD.chance then return end
    end
    CFG.PremAdLast = now
    if K.saveConfig then pcall(K.saveConfig) end
    K.showPremiumAd()
end

-- abre o anúncio (raramente) quando a UI é aberta; se esta versão do WindUI não avisa a abertura, mostra uma vez logo após carregar
do
    local hooked = pcall(function()
        Window:OnOpen(function() task.delay(0.5, K.maybeShowPremiumAd) end)
    end)
    if not hooked then task.delay(4, K.maybeShowPremiumAd) end
end

local function callModule(mod, fnName, ...)
    local f = mod and mod[fnName]
    if f then
        local ok, err = pcall(f, ...)
        if not ok then K.log(fnName .. ": " .. tostring(err)) end
    else
        K.log("função ausente: " .. tostring(fnName))
    end
end

local UIINDEX = {}
local ACC = {["á"]="a",["à"]="a",["â"]="a",["ã"]="a",["é"]="e",["ê"]="e",["í"]="i",["ó"]="o",["ô"]="o",["õ"]="o",["ú"]="u",["ç"]="c"}
local function deacc(s) return (tostring(s):lower():gsub("[\195][\128-\191]", function(c) return ACC[c] or c end)) end
function K.uiSearch(q)
    q = deacc(q)
    local out = {}
    if q == "" then return out end
    local words = {}
    for w in q:gmatch("%S+") do words[#words + 1] = w end
    for _, e in ipairs(UIINDEX) do
        local hay = deacc(e.title .. " " .. (e.desc or "") .. " " .. (e.key or ""))
        local okAll = true
        for _, w in ipairs(words) do if not hay:find(w, 1, true) then okAll = false break end end
        if okAll then out[#out + 1] = e end
    end
    local tl = K.mods.techlib
    if tl and tl.search then
        for _, n in ipairs(tl.search(q)) do out[#out + 1] = {title = "Tech: " .. n, desc = "Tech da biblioteca", tech = n} end
    end
    return out
end

-- Liga/desliga uma função do índice (usado pela Delta e pela aba Buscar)
function K.uiToggle(entry, v)
    if not entry or not (entry.fn or entry.key) then return false end
    local t = entry.key and uiToggles[entry.key]
    if t and t.Set then
        local ok = pcall(function() t:Set(v) end)
        if ok then return true end
    end
    if not entry.fn then return false end
    return (pcall(entry.fn, v))
end

function K.uiToggleList()
    local out, seen = {}, {}
    for _, e in ipairs(UIINDEX) do
        if e.key and uiToggles[e.key] and not seen[e.key] and not tostring(e.key):find("^V25_") then
            seen[e.key] = true
            out[#out + 1] = {key = e.key, title = tostring(e.title)}
        end
    end
    return out
end

local function addToggle(section, title, cfgKey, mod, name, desc, icon)
    UIINDEX[#UIINDEX + 1] = {title = title, desc = desc, key = cfgKey, fn = function(v)
        CFG[cfgKey] = v
        if v then callModule(mod, "start" .. name) else callModule(mod, "stop" .. name) end
    end}
    local t = section:Toggle({
        Title = title, Desc = desc, Icon = icon, Value = false,
        Callback = function(v)
            CFG[cfgKey] = v
            if v then callModule(mod, "start" .. name) else callModule(mod, "stop" .. name) end
        end,
    })
    uiToggles[cfgKey] = t
    return t
end

-- Toggle com função própria fn(v)
local function plainToggle(section, title, cfgKey, fn, desc, icon, default)
    UIINDEX[#UIINDEX + 1] = {title = title, desc = desc, key = cfgKey, fn = function(v)
        if cfgKey then CFG[cfgKey] = v end
        pcall(fn, v)
    end}
    local t = section:Toggle({
        Title = title, Desc = desc, Icon = icon, Value = default or false,
        Callback = function(v)
            if cfgKey then CFG[cfgKey] = v end
            local ok, err = pcall(fn, v)
            if not ok then K.log(title .. ": " .. tostring(err)) end
        end,
    })
    if cfgKey then uiToggles[cfgKey] = t end
    return t
end

local function addSlider(section, title, cfgKey, min, max, step, apply)
    section:Slider({
        Title = title, Step = step,
        Value = {Min = min, Max = max, Default = CFG[cfgKey]},
        Callback = function(v)
            CFG[cfgKey] = v
            if apply then apply() end
        end,
    })
end

local function addPctSlider(section, title, cfgKey, minPct, maxPct)
    section:Slider({
        Title = title, Step = 1,
        Value = {Min = minPct, Max = maxPct, Default = math.floor(CFG[cfgKey] * 100 + 0.5)},
        Callback = function(v) CFG[cfgKey] = v / 100 end,
    })
end

local function setDesc(obj, text)
    pcall(function() obj:SetDesc(K.tr(text)) end)
end

local function lockedSection(tab, title, tierLabel)
    local sec = tab:Section({Title = "🔒 " .. title .. T(" bloqueado", " locked"), Opened = true})
    sec:Paragraph({Title = T("Disponível em ", "Available in ") .. tierLabel, Desc = T("Entre no Discord: ", "Join the Discord: ") .. K.DISCORD_INVITE})
    sec:Button({Title = T("Copiar Discord", "Copy Discord"), Icon = "copy", Callback = copyDiscord})
    return sec
end

local function playerNames()
    local out = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= K.LP then table.insert(out, p.Name) end
    end
    if #out == 0 then out = {"(ninguém)"} end
    return out
end

local function confirm(title, content, onYes)
    local ok = pcall(function()
        Window:Dialog({
            Title = title, Content = content,
            Buttons = {
                {Title = T("Confirmar", "Confirm"), Variant = "Primary", Callback = onYes},
                {Title = T("Cancelar", "Cancel"), Variant = "Tertiary"},
            },
        })
    end)
    if not ok then onYes() end
end

local stopEverything
stopEverything = function()
    for _, name in ipairs({"combat", "movement", "techs", "techlib", "ultra", "troll", "executor", "sukuna", "movesets", "emotes", "extras", "power", "shield", "arena", "swapset", "autos", "utech", "arcade", "v1"}) do
        local m = mods[name]
        if m and m.stopAll then pcall(m.stopAll) end
    end
    for _, t in pairs(uiToggles) do
        pcall(function() t:Set(false) end)
    end
    K.setStatus("")
    K.notify("Kovak", "Tudo parado.", 3)
end
K.stopEverything = stopEverything
K.notify("Kovak HUB", "Modo " .. K.PLATFORM .. " ativado automaticamente.", 4)

-- ===================== Modo Farm (painel de estatísticas) =====================

local farmGui, farmConn
local farmPaused = false
local farmKind
local FARMS = {
    trash = {flag = "AutoTrash", title = {"Modo Farm Trashcan", "Trashcan Farm Mode"}, thrown = {"Lixeiras jogadas: ", "Cans thrown: "}},
    kill = {flag = "AutoFarm", title = {"Modo Auto Farm", "Auto Farm Mode"}, thrown = {"Golpes: ", "Swings: "}},
}

local function farmApi(kind)
    local cb = mods.combat
    if kind == "trash" then
        return cb.startAutoTrash, cb.stopAutoTrash, cb.getTrashStats, cb.resetTrashStats
    end
    return cb.startAutoFarm, cb.stopAutoFarm, cb.getFarmStats, cb.resetFarmStats
end

local function stopFarm(backToHub)
    if farmConn then farmConn:Disconnect() farmConn = nil end
    if farmGui then farmGui:Destroy() farmGui = nil end
    farmPaused = false
    if backToHub and farmKind then
        local def = FARMS[farmKind]
        local _, stop = farmApi(farmKind)
        CFG[def.flag] = false
        pcall(stop)
        pcall(function() uiToggles[def.flag]:Set(false) end)
        pcall(function() Window:Open() end)
    end
    farmKind = nil
end

startFarm = function(kind)
    if not true then return end
    stopFarm(false)
    farmKind = kind
    local def = FARMS[kind]
    local start, stop, stats, reset = farmApi(kind)
    reset()
    CFG[def.flag] = true
    start()
    pcall(function() Window:Close() end)

    farmGui = Instance.new("ScreenGui")
    farmGui.Name = "KovakFarm"
    farmGui.ResetOnSpawn = false
    farmGui.DisplayOrder = 30
    farmGui.Parent = K.getGuiParent()
    local box = Instance.new("Frame")
    box.Size = UDim2.fromOffset(250, 250)
    box.Position = UDim2.fromOffset(12, 70)
    box.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
    box.BackgroundTransparency = 0.1
    box.Active = true
    box.Draggable = true
    box.Parent = farmGui
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 12)
    local st = Instance.new("UIStroke", box)
    st.Color, st.Thickness = Color3.fromRGB(34, 211, 166), 2

    local function label(y, size, bold)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -20, 0, size + 4)
        l.Position = UDim2.fromOffset(10, y)
        l.BackgroundTransparency = 1
        l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
        l.TextSize = size
        l.TextColor3 = Color3.fromRGB(245, 242, 255)
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextTruncate = Enum.TextTruncate.AtEnd
        l.Parent = box
        return l
    end
    local title = label(8, 16, true)
    title.Text = "Kovak • " .. T(def.title[1], def.title[2])
    title.TextColor3 = Color3.fromRGB(34, 211, 166)
    local lines = {}
    for i = 1, 7 do lines[i] = label(34 + (i - 1) * 22, 13, false) end
    local statusLbl = label(34 + 7 * 22, 11, false)
    statusLbl.TextColor3 = Color3.fromRGB(170, 160, 200)

    local function button(x, w, text, color, fn)
        local b = Instance.new("TextButton")
        b.Size = UDim2.fromOffset(w, 34)
        b.Position = UDim2.new(0, x, 1, -42)
        b.BackgroundColor3 = color
        b.Font = Enum.Font.GothamBold
        b.TextSize = 13
        b.TextColor3 = Color3.new(1, 1, 1)
        b.Text = text
        b.Parent = box
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        b.MouseButton1Click:Connect(fn)
        return b
    end
    local pauseBtn
    pauseBtn = button(10, 110, T("Pausar", "Pause"), Color3.fromRGB(124, 58, 237), function()
        farmPaused = not farmPaused
        if farmPaused then
            CFG[def.flag] = false
            pcall(stop)
            pauseBtn.Text = T("Retomar", "Resume")
        else
            CFG[def.flag] = true
            start()
            pauseBtn.Text = T("Pausar", "Pause")
        end
    end)
    button(130, 110, T("Voltar ao script", "Back to script"), Color3.fromRGB(190, 60, 80), function() stopFarm(true) end)

    local function fmt(sec)
        sec = math.floor(sec)
        return string.format("%02d:%02d:%02d", math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
    end
    local acc, active = 0, 0
    farmConn = RS.Heartbeat:Connect(function(dt)
        acc = acc + dt
        if not farmPaused then active = active + dt end
        if acc < 0.4 then return end
        acc = 0
        local s2 = stats()
        local pct = s2.throws > 0 and math.floor(s2.hits / s2.throws * 100) or 0
        local perHour = active > 5 and math.floor(s2.kills / active * 3600) or 0
        lines[1].Text = T("Tempo ativo: ", "Uptime: ") .. fmt(active)
        lines[2].Text = "Kills: " .. s2.kills
        lines[3].Text = T("Alvos escolhidos: ", "Targets picked: ") .. s2.targets
        lines[4].Text = T(def.thrown[1], def.thrown[2]) .. s2.throws
        lines[5].Text = T("Acertos: ", "Hits: ") .. s2.hits .. " (" .. pct .. "%)"
        lines[6].Text = T("Kills por hora: ", "Kills per hour: ") .. perHour
        lines[7].Text = T("Alvo atual: ", "Current target: ") .. (s2.target or "-")
        statusLbl.Text = farmPaused and T("Pausado", "Paused") or (K.status ~= "" and K.status or "...")
    end)
end


local NULL
NULL = setmetatable({}, {__index = function() return NULL end, __call = function() return NULL end})
local LITE_SKIP = {Fun = true, Arena = true, Arcade = true, Trash = true, Techs = true, Emotes = true, Assist = true, Power = true, MoveSets = true, Troll = true, Vis = true, Exec = true}
local function mkTab(key, props)
    if MODE == "lite" and LITE_SKIP[key] then return NULL end
    return Window:Tab(props)
end

-- ===================== HUD (classe, FPS, ping, status) =====================

hudGui = Instance.new("ScreenGui")
hudGui.Name = "KovakHUD"
hudGui.ResetOnSpawn = false
hudGui.Parent = K.getGuiParent()

local hudClassLabel, hudStatsLabel, hudStatusLabel, hudFrame
do
    local class = K.getUIClass()
    local color = K.ClassColors[class] or Color3.new(1, 1, 1)
    local frame = K.createFrame(hudGui, {
        Size = UDim2.fromOffset(280, 66),
        Position = UDim2.new(1, -290, 0, 10),
        BackgroundColor3 = Color3.fromRGB(16, 12, 28),
        BackgroundTransparency = 0.15,
    })
    hudFrame = frame
    frame.Visible = CFG.ShowHUD ~= false
    Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = 1.5
    stroke.Parent = frame
    local text = "Kovak • " .. tostring(class)
    if K.SIMULATED_CLASS then text = text .. " (preview)" end
    local avatar = Instance.new("ImageLabel")
    avatar.Size = UDim2.fromOffset(50, 50)
    avatar.Position = UDim2.fromOffset(8, 8)
    avatar.BackgroundColor3 = Color3.fromRGB(30, 22, 52)
    avatar.BorderSizePixel = 0
    avatar.Parent = frame
    Instance.new("UICorner", avatar).CornerRadius = UDim.new(1, 0)
    local avStroke = Instance.new("UIStroke")
    avStroke.Color = color
    avStroke.Thickness = 2
    avStroke.Parent = avatar
    task.spawn(function()
        local okT, img = pcall(function()
            return Players:GetUserThumbnailAsync(K.LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
        end)
        if okT and img then avatar.Image = img end
    end)
    hudClassLabel = K.createLabel(frame, {
        Size = UDim2.new(1, -70, 0, 20), Position = UDim2.fromOffset(66, 4), Text = K.LP.DisplayName .. " • " .. tostring(class) .. (K.SIMULATED_CLASS and " (preview)" or ""),
        Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
    hudStatsLabel = K.createLabel(frame, {
        Size = UDim2.new(1, -70, 0, 14), Position = UDim2.fromOffset(66, 25), Text = "",
        TextSize = 11, TextColor3 = Color3.fromRGB(170, 160, 200),
        TextXAlignment = Enum.TextXAlignment.Left,
    })
    hudStatusLabel = K.createLabel(frame, {
        Size = UDim2.new(1, -70, 0, 16), Position = UDim2.fromOffset(66, 42), Text = "pronto",
        TextSize = 12, TextColor3 = Color3.fromRGB(34, 211, 166),
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    })
end

local hudAcc = 0
hudConn = RS.Heartbeat:Connect(function(dt)
    hudAcc = hudAcc + dt
    if hudAcc < 0.5 then return end
    hudAcc = 0
    hudStatsLabel.Text = string.format("%d FPS • %d ms", math.floor(K.getFPS()), math.floor(K.getPing()))
end)

local function onStatus(text)
    hudStatusLabel.Text = (text ~= "" and text) or "pronto"
end
K.on("STATUS", onStatus)
table.insert(statusHandlers, onStatus)

-- ===================== Abas na ordem final (busca no topo, grupos por assunto) =====================
local SearchTab = Window:Tab({Title = T("Buscar", "Search"), Icon = "search"})
local Home = Window:Tab({Title = T("Início", "Home"), Icon = "house"})
pcall(function() Window:Divider() end)
local Combat = Window:Tab({Title = T("Combate", "Combat"), Icon = "swords"})
local PowerTab = mkTab("Power", {Title = T("Poder", "Power"), Icon = "zap"})
local AssistTab = mkTab("Assist", {Title = T("Assistentes", "Assists"), Icon = "navigation"})
local ArenaTab = mkTab("Arena", {Title = T("Hitbox e Farm", "Hitbox & Farm"), Icon = "crosshair"})
local TrashTab = mkTab("Trash", {Title = "Trashcan", Icon = "trash-2"})
local ShieldTab = Window:Tab({Title = T("Proteção", "Shield"), Icon = "shield"})
pcall(function() Window:Divider() end)
local TechTab = mkTab("Techs", {Title = "Techs", Icon = "zap"})
local TLTab = Window:Tab({Title = "Tech Lib", Icon = "library"})
local MoveSetTab = mkTab("MoveSets", {Title = "Movesets", Icon = "wand-sparkles"})
local EmoteTab = mkTab("Emotes", {Title = "Emotes", Icon = "sparkles"})
pcall(function() Window:Divider() end)
local MoveTab = Window:Tab({Title = T("Movimento", "Movement"), Icon = "wind"})
local VisTab = mkTab("Vis", {Title = "Visual", Icon = "eye"})
local LiveTab = mkTab("Live", {Title = T("Ao vivo", "Live"), Icon = "radar"})
local ArcTab = mkTab("Arcade", {Title = "Arcade", Icon = "gamepad-2"})
pcall(function() Window:Divider() end)
local FunTab = mkTab("Fun", {Title = T("Diversão", "Fun"), Icon = "party-popper"})
local TrollTab = mkTab("Troll", {Title = "Troll", Icon = "skull"})
local PremTab = mkTab("Premium", {Title = "Premium", Icon = "crown"})
local ExecTab = mkTab("Exec", {Title = "Executor", Icon = "crown"})
local DuelTab = mkTab("Duel", {Title = T("Duelos", "Duels"), Icon = "swords"})
pcall(function() Window:Divider() end)
local CalTab = Window:Tab({Title = T("Calibração", "Calibration"), Icon = "sliders-horizontal"})
local DeltaTab = Window:Tab({Title = "Delta", Icon = "sparkles"})
local ProfTab = Window:Tab({Title = T("Perfil", "Profile"), Icon = "user-round"})
local AccTab = Window:Tab({Title = T("Conta", "Account"), Icon = "key-round"})
local DiscordTab = Window:Tab({Title = "Discord", Icon = "message-circle"})

-- ===================== Buscar (primeira aba) =====================
do
    local sec = SearchTab:Section({Title = T("Pesquisar funções do hub", "Search hub functions"), Opened = true})
    local results, picked = {}, nil
    local info
    local dd
    sec:Input({Title = T("Digite o que procura", "Type what you need"), Placeholder = "hitbox, block, tech, lag...", Callback = function(v)
        results = K.uiSearch(v)
        local names = {}
        for i, e in ipairs(results) do names[i] = e.title end
        if #names == 0 then names = {T("(nada encontrado)", "(nothing found)")} end
        pcall(function() dd:Refresh(names) end)
        picked = results[1]
        if picked then
            pcall(function() dd:Select(picked.title) end)
            setDesc(info, picked.desc or "")
        else
            setDesc(info, T("Nada encontrado. Tente outra palavra.", "Nothing found. Try another word."))
        end
    end})
    dd = sec:Dropdown({Title = T("Resultados", "Results"), Values = {T("(pesquise acima)", "(search above)")}, Callback = function(v)
        for _, e in ipairs(results) do if e.title == v then picked = e break end end
        if picked then setDesc(info, picked.desc or "") end
    end})
    info = sec:Paragraph({Title = T("Descrição", "Description"), Desc = "-"})
    local function setState(v)
        if not picked then return end
        if picked.tech then
            if v and mods.techlib then mods.techlib.run(picked.tech) end
            return
        end
        local t = picked.key and uiToggles[picked.key]
        if t then pcall(function() t:Set(v) end) else pcall(picked.fn, v) end
        K.notify(T("Buscar", "Search"), picked.title .. (v and " ON" or " OFF"), 2)
    end
    sec:Button({Title = T("Ligar / executar", "Turn on / run"), Icon = "power", Callback = function() setState(true) end})
    sec:Button({Title = T("Desligar", "Turn off"), Icon = "power-off", Callback = function() setState(false) end})
end

-- ===================== Início =====================

do
    local hs = Home:Section({Title = T("Painel", "Panel"), Opened = true})
    hs:Toggle({Title = T("Mostrar cartão (nome/classe) na tela", "Show on-screen card (name/class)"), Default = CFG.ShowHUD ~= false, Callback = function(v)
        CFG.ShowHUD = v and true or false
        if hudFrame then hudFrame.Visible = CFG.ShowHUD end
    end})
    hs:Paragraph({
        Title = T("Classe: ", "Class: ") .. tostring(K.getUIClass()),
        Desc = T("Bem-vindo, ", "Welcome, ") .. K.LP.DisplayName .. T(". Comece pela aba Calibração: grave M1, Block e Dash uma vez, e as funções passam a funcionar também no celular.", ". Start in the Calibration tab: record M1, Block and Dash once, and the functions also work on mobile."),
    })
    hs:Button({Title = T("Restaurar botões do jogo", "Restore game buttons"), Icon = "refresh-cw", Callback = function()
        K.restoreTouchUI() K.notify("Hub", T("Botões restaurados.", "Buttons restored."), 3)
    end})
    local statusPara = hs:Paragraph({Title = T("Status ao vivo", "Live status"), Desc = T("Tudo parado.", "Everything stopped.")})
    local function homeStatus(text)
        setDesc(statusPara, (text ~= "" and text) or "Tudo parado.")
    end
    K.on("STATUS", homeStatus)
    table.insert(statusHandlers, homeStatus)

    local act = Home:Section({Title = T("Ações rápidas", "Quick actions"), Opened = true})
    act:Button({Title = T("Parar tudo", "Stop everything"), Icon = "circle-stop", Callback = stopEverything})
    act:Button({Title = T("Salvar configurações", "Save settings"), Icon = "save", Callback = function()
        K.notify("Kovak", K.saveConfig() and "Config salva." or "Falha ao salvar (writefile).", 3)
    end})
    act:Button({Title = T("Copiar Discord", "Copy Discord"), Icon = "copy", Callback = copyDiscord})
    do -- V2.5: roda rápida, perfis, notificações e diagnóstico
        local v25 = mods.v25
        if v25 then
            local qs = Home:Section({Title = T("Roda rápida e perfis", "Quick wheel & profiles"), Opened = false})
            qs:Toggle({Title = T("Roda rápida (botão K arrastável)", "Quick wheel (draggable K button)"), Default = CFG.V25_WheelOn == true, Callback = function(v) v25.setWheel(v) end})
            local favPara = qs:Paragraph({Title = T("Favoritos da roda", "Wheel favorites"), Desc = "-"})
            local function showFav()
                local l = v25.favTitles()
                setDesc(favPara, #l > 0 and table.concat(l, ", ") or T("(vazio)", "(empty)"))
            end
            local list, titles, pick = {}, {}, nil
            local function rebuild()
                list = {{key = "@stop", title = T("Parar tudo", "Stop everything")}}
                for _, e in ipairs(K.uiToggleList()) do list[#list + 1] = e end
                titles = {}
                for _, e in ipairs(list) do titles[#titles + 1] = e.title end
            end
            rebuild()
            local favDD = qs:Dropdown({Title = T("Escolher função para a roda", "Pick a function for the wheel"), Values = titles, Value = titles[1], Callback = function(v) pick = v end})
            qs:Button({Title = T("Adicionar à roda (máx. 8)", "Add to wheel (max 8)"), Icon = "plus", Callback = function()
                rebuild()
                pcall(function() favDD:Refresh(titles) end)
                for _, e in ipairs(list) do
                    if e.title == (pick or titles[1]) then v25.favAdd(e.key) break end
                end
                showFav()
            end})
            qs:Button({Title = T("Remover o último", "Remove last"), Icon = "minus", Callback = function() v25.favRemoveLast() showFav() end})
            qs:Button({Title = T("Limpar favoritos", "Clear favorites"), Icon = "trash-2", Callback = function() v25.favClear() showFav() end})
            showFav()

            local pname = ""
            local profDD
            local chosen
            qs:Input({Title = T("Nome do perfil", "Profile name"), Placeholder = "duelo", Callback = function(v) pname = tostring(v or "") end})
            qs:Button({Title = T("Salvar funções ligadas como perfil", "Save enabled functions as profile"), Icon = "save", Callback = function()
                local ok, n = v25.profileSave(pname)
                if ok then
                    K.notify("Kovak", T("Perfil salvo: ", "Profile saved: ") .. pname .. " (" .. tostring(n) .. ")", 4)
                    pcall(function() profDD:Refresh(v25.profileNames()) end)
                else
                    K.notify("Kovak", tostring(n), 4)
                end
            end})
            local names0 = v25.profileNames()
            profDD = qs:Dropdown({Title = T("Perfis salvos", "Saved profiles"), Values = #names0 > 0 and names0 or {"-"}, Value = names0[1] or "-", Callback = function(v) chosen = v end})
            qs:Button({Title = T("Carregar perfil", "Load profile"), Icon = "play", Callback = function()
                local c = chosen or v25.profileNames()[1]
                if c then v25.profileLoad(c) end
            end})
            qs:Button({Title = T("Apagar perfil", "Delete profile"), Icon = "trash-2", Callback = function()
                local c = chosen or v25.profileNames()[1]
                if c then v25.profileDelete(c) pcall(function() profDD:Refresh(v25.profileNames()) end) end
            end})

            local gh = Home:Section({Title = T("Invisibilidade real", "Real invisibility"), Opened = true})
            gh:Toggle({Title = T("Fantasma (invisível para os outros)", "Ghost (invisible to others)"), Icon = "ghost", Default = false,
                Desc = T("Diferente do block invisível (que é só visual): aqui seu corpo sai do mapa de verdade. Desligue para reaparecer.", "Unlike invisible block (visual only): your body really leaves the map. Turn off to reappear."),
                Callback = function(v) if K.mods.fun then K.mods.fun.setGhost(v) else K.notify("Fantasma", T("fun.lua não foi carregado.", "fun.lua not loaded."), 3) end end})

            local dg = Home:Section({Title = T("Notificações e diagnóstico", "Notifications & diagnostics"), Opened = false})
            dg:Toggle({Title = T("Modo silencioso (corta avisos de ult, dicas e repetidos)", "Quiet mode (cuts ult alerts, tips and repeats)"), Default = CFG.V25_Quiet ~= false, Callback = function(v) CFG.V25_Quiet = v end})
            dg:Toggle({Title = T("Notificações animadas", "Animated notifications"), Default = CFG.V25_Toasts ~= false, Callback = function(v) CFG.V25_Toasts = v end})
            dg:Button({Title = T("Copiar relatório de diagnóstico", "Copy diagnostics report"), Icon = "copy", Callback = function() v25.copyReport() end})
            dg:Button({Title = T("Limpar log de erros", "Clear error log"), Icon = "trash-2", Callback = function() v25.clearErrors() end})
            task.defer(function() pcall(v25.reapply) pcall(v25.welcome) end)
        end
    end

    local share = Home:Section({Title = T("Compartilhar configuração", "Share configuration"), Opened = false})
    share:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Exportar copia um código KOVAK1:... com seus ajustes, golpes gravados, câmeras das techs, emotes e waypoints. A sua key NÃO vai junto. Quem receber cola em Importar.",
            "Export copies a KOVAK1:... code with your settings, recorded moves, tech cameras, emotes and waypoints. Your key is NOT included. The receiver pastes it in Import."),
    })
    share:Button({Title = T("Exportar (copiar código)", "Export (copy code)"), Icon = "copy", Callback = function()
        local code = K.exportConfigCode()
        if not code then K.notify("Kovak", "Falha ao gerar o código.", 4) return end
        if K.copyText(code) then
            K.notify("Kovak", T("Código copiado (", "Code copied (") .. #code .. " chars)", 4)
        else
            pcall(writefile, "KovakHUB_Share.txt", code)
            K.notify("Kovak", "Sem setclipboard: código salvo em KovakHUB_Share.txt", 6)
        end
    end})
    local pasted = ""
    share:Input({Title = T("Colar código para importar", "Paste code to import"), Placeholder = "KOVAK1:...",
        Callback = function(v) pasted = tostring(v or "") end})
    share:Button({Title = T("Importar configuração", "Import configuration"), Icon = "download", Callback = function()
        confirm(T("Importar configuração", "Import configuration"),
            T("Isto substitui seus ajustes e gravações atuais pelos do código. Continuar?", "This replaces your current settings and recordings with the code's. Continue?"),
            function()
                local ok, err = K.importConfigCode(pasted)
                if ok then
                    K.notify("Kovak", T("Importado. Recarregando a interface...", "Imported. Reloading the interface..."), 4)
                    task.delay(0.6, function() if K.reloadUI then K.reloadUI() end end)
                else
                    K.notify("Kovak", tostring(err), 5)
                end
            end)
    end})
    act:Button({Title = T("O que falta calibrar? (console)", "What is left to calibrate? (console)"), Icon = "info", Callback = function() K.reportUnset() end})
end

-- ===================== Combate =====================

do
    local cb = mods.combat

    local def = Combat:Section({Title = T("Defesa", "Defense"), Opened = true})
    addToggle(def, "Auto Block", "AutoBlock", cb, "AutoBlock", "Segura o block quando um inimigo de frente ataca", "shield")
    addToggle(def, "Auto Parry", "AutoParry", cb, "AutoParry", "Toque curto de block no golpe")
    addToggle(def, "Auto Counter", "AutoCounter", cb, "AutoCounter", "Usa o counter gravado")
    addToggle(def, "Auto Evade", "AutoEvade", cb, "AutoEvade", "Dash para trás ao ser atacado")
    addToggle(def, "Auto Escape", "AutoEscape", cb, "AutoEscape", "Foge para uma plataforma com vida baixa", "heart-pulse")
    addSlider(def, "Alcance de reação", "ParryRange", 6, 40, 1)
    plainToggle(def, "Block preditivo (soma a velocidade do inimigo)", "PredictiveBlock", function() end,
        "Aumenta o alcance quando o inimigo vem correndo na sua direção", "radar", CFG.PredictiveBlock)
    addSlider(def, "Momento do impacto na animação (s)", "HitMoment", 0.05, 0.8, 0.01)
    addSlider(def, "Antecedência do block (s) — perfect block ~0.2", "PerfectLead", 0.05, 0.4, 0.01)
    addSlider(def, "Segurar depois do golpe (s)", "BlockAfter", 0.1, 0.8, 0.05)
    addSlider(def, "Máximo com block aberto (s)", "BlockMaxHold", 0.4, 3, 0.1)
    addToggle(def, "Auto Ragdoll Cancel", "AutoRagdollCancel", cb, "AutoRagdollCancel", "Dash ~0.1s antes de tocar o chão quando você é lançado (precisa do Dash gravado)", "tornado")
    addPctSlider(def, "Fugir abaixo de (% de vida)", "EscapePct", 5, 60)
    plainToggle(def, "Heurística de ataque", "AttackHeuristic", function() end,
        "Detecta ataques sem calibrar (animação de ação não repetitiva). Pode dar falso positivo.", "radar", CFG.AttackHeuristic)

    local free = Combat:Section({Title = T("Treino e utilidades (FREE)", "Training and utilities (FREE)"), Opened = true})
    plainToggle(free, "Alvejar dummies (bonecos de treino)", "TargetDummies", function() end,
        "Faz Kill Aura, Supa Tech, Auto Kill, ESP etc. enxergarem os dummies, para você testar", "bot", CFG.TargetDummies)
    plainToggle(free, "Olhar para o inimigo mais próximo", "FaceNearest", function(v) mods.movement.toggleFaceNearest(v) end,
        "Vira seu personagem para o alvo (30 studs)", "locate-fixed")

    addToggle(free, "Anti-Stun", "AntiStun", cb, "AntiStun", "Tira o PlatformStand/ragdoll quando o jogo te trava", "shield")
    addToggle(free, "Orbit Strafe (circular o inimigo)", "OrbitStrafe", cb, "OrbitStrafe", "Gira em volta do inimigo mais próximo olhando para ele", "rotate-cw")
    addSlider(free, "Raio do strafe", "StrafeRadius", 3, 20, 1)
    addSlider(free, "Velocidade do strafe", "StrafeSpeed", 0.5, 8, 0.1)
    addToggle(free, "TP Behind (teleporta atrás do inimigo)", "TPBehind", cb, "TPBehind", "Repete a cada alguns segundos", "navigation")
    addSlider(free, "Intervalo do TP Behind (s)", "TPBehindGap", 0.2, 4, 0.1)

    local atk = Combat:Section({Title = T("Ataque", "Attack"), Opened = false})
    addToggle(atk, "Kill Aura", "KillAura", cb, "KillAura", "Ataca o inimigo mais próximo", "flame")
    addSlider(atk, "Alcance da aura", "AuraRange", 4, 40, 1)
    addToggle(atk, "Auto Combo", "AutoCombo", cb, "AutoCombo", nil, "hand-fist")
    addToggle(atk, "Aimbot de câmera", "Aimbot", cb, "Aimbot", "Trava a câmera no inimigo dentro do FOV", "crosshair")
    plainToggle(atk, "Exigir botão direito (PC)", "AimRequireHold", function() end, "Desligue no celular", nil, CFG.AimRequireHold)
    addSlider(atk, "FOV do aimbot", "AimFOV", 10, 180, 1)
    addSlider(atk, "Suavização", "AimSmooth", 1, 20, 1)

    if true then
        local v = Combat:Section({Title = "VIP+", Opened = false})
        addToggle(v, "M1 Punish", "M1Punish", cb, "M1Punish", "M1 logo após o ataque inimigo acabar", "zap")
        addToggle(v, "Auto Ult", "AutoUlt", cb, "AutoUlt", "Tenta a ultimate com inimigo perto (grave a Ultimate)", "sparkles")
        addToggle(v, "Auto Skills (rodízio dos golpes gravados)", "AutoSkills", cb, "AutoSkills", "Usa Golpe 1-4 gravados no inimigo mais próximo", "swords")
        addSlider(v, "Intervalo por golpe (s)", "SkillGap", 0.5, 10, 0.1)
        addToggle(v, "Magnet (colado atrás do inimigo)", "Magnet", cb, "Magnet", "Acompanha cada movimento do alvo", "magnet")
        addSlider(v, "Distância do magnet", "MagnetDist", 2, 10, 0.5)
    else
        lockedSection(Combat, "M1 Punish e Auto Ult", "VIP+")
    end

    if true then
        local p = Combat:Section({Title = "PREMIUM+", Opened = false})
        addToggle(p, "Hitbox", "Hitbox", cb, "Hitbox", "Expande a hitbox dos inimigos", "scan-eye")
        addSlider(p, "Tamanho da hitbox", "HitboxSize", 4, 40, 1)
        addToggle(p, "Underground", "Underground", cb, "Underground", "Desativa o void enquanto ativo")
        addToggle(p, "Under Enemy", "UnderEnemy", cb, "UnderEnemy")
        addToggle(p, "Auto Black Flash", "AutoBlackFlash", cb, "AutoBlackFlash",
            "Parry perfeito no M1 inimigo, depois 2 M1 seguidos (Critical -> Black Flash, janela de 4s)", "zap")
        addSlider(p, "Intervalo entre os 2 M1 (s)", "BFGap", 0.1, 0.8, 0.02)
        local af = Combat:Section({Title = T("Auto Farm (PREMIUM+)", "Auto Farm (PREMIUM+)"), Opened = true})
        af:Paragraph({Title = T("O que faz", "What it does"), Desc = T("Escolhe alvo (dummy e/ou jogador), vai atrás dele, bate sem parar, usa seus golpes gravados e troca ao matar. Combine com Auto Block e Auto Escape.", "Picks a target (dummy and/or player), goes behind it, hits non-stop, uses your recorded moves and switches after a kill. Combine with Auto Block and Auto Escape.")})
        addToggle(af, "Auto Farm", "AutoFarm", cb, "AutoFarm", nil, "bot")
        plainToggle(af, "Alvejar dummies", "FarmDummies", function() end, nil, nil, CFG.FarmDummies)
        plainToggle(af, "Alvejar jogadores", "FarmPlayers", function() end, nil, nil, CFG.FarmPlayers)
        plainToggle(af, "Priorizar menor vida", "FarmLowest", function() end, nil, nil, CFG.FarmLowest)
        plainToggle(af, "Usar golpes gravados", "FarmSkills", function() end, nil, nil, CFG.FarmSkills)
        addSlider(af, "Intervalo entre M1 (s)", "FarmGap", 0.1, 0.8, 0.02)
        addSlider(af, "Distância atrás do alvo", "FarmBehind", 2, 8, 0.5)
        af:Button({Title = T("Abrir Modo Farm (painel)", "Open Farm Mode (panel)"), Icon = "play", Callback = function() startFarm("kill") end})
        addToggle(p, "Top Lay (deitado em cima do inimigo)", "TopLay", cb, "TopLay", "Fica de bruços sobre a cabeça do alvo, rosto virado para ele", "ghost")
        addSlider(p, "Altura sobre o alvo", "TopHeight", 1.5, 8, 0.1)

        local vt = Combat:Section({Title = T("Void Trap (PREMIUM+)", "Void Trap (PREMIUM+)"), Opened = true})
        vt:Paragraph({
            Title = T("Para golpes que prendem/puxam o inimigo", "For moves that grab/pull the enemy"),
            Desc = T("Detecta seu personagem (Garou: golpes 2 e 3; Atomic Samurai: golpe 2) e, ao usar o golpe, leva você e o inimigo preso para perto do void. Quando ele é solto, você volta e ele cai. Os nomes dos golpes são suposições: se não detectar, marque os golpes abaixo ou grave-os na Calibração.", "Detects your character (Garou: moves 2 and 3; Atomic Samurai: move 2) and, when you use the move, takes you and the grabbed enemy near the void. When released you return and he falls. Move names are guesses: if not detected, tick the moves below or record them in Calibration."),
        })
        local detPara = vt:Paragraph({Title = T("Personagem detectado", "Detected character"), Desc = T("Toque em Detectar (precisa estar com os golpes na hotbar).", "Tap Detect (the moves must be on the hotbar).")})
        vt:Button({Title = T("Detectar personagem", "Detect character"), Icon = "scan-eye", Callback = function()
            local id, label = cb.detectCharacter()
            setDesc(detPara, label and (label .. " (dispara nos golpes " .. table.concat(cb.CHAR_PROFILES[id].slots, ", ") .. ")") or "Não identificado: escolha abaixo ou marque os golpes manualmente.")
        end})
        vt:Dropdown({
            Title = T("Personagem", "Character"), Values = {"auto", "garou", "atomic", "tatsumaki"}, Value = CFG.VoidChar,
            Callback = function(v) CFG.VoidChar = v end,
        })
        plainToggle(vt, "Void Trap automático", "VoidTrap", function(v)
            if v then cb.startVoidTrap() else cb.stopVoidTrap() end
        end, nil, "skull")
        for n = 1, 4 do
            plainToggle(vt, "Disparar no Golpe " .. n, "VoidSkill" .. n, function() end, nil, nil, CFG["VoidSkill" .. n])
        end
        addSlider(vt, "Atraso até o golpe prender (s)", "VoidDelay", 0, 1.5, 0.05)
        addSlider(vt, "Tempo máximo no void (s)", "VoidHold", 1, 10, 0.1)
        addSlider(vt, "Espera para o golpe prender (s)", "VoidGrab", 0.3, 3, 0.1)
        addSlider(vt, "Altura sobre o fundo do void (studs)", "VoidMargin", 8, 80, 1)
        vt:Button({Title = T("Void Trap agora (manual)", "Void Trap now (manual)"), Icon = "zap", Callback = function()
            if not cb.voidTrapNow() then K.notify("Void Trap", "Já em andamento ou sem personagem.", 3) end
        end})
    else
        lockedSection(Combat, "Hitbox, Underground e Under Enemy", "PREMIUM+")
    end

    if K.canUseUI("ADMIN") then
        local a = Combat:Section({Title = "ADMIN+", Opened = false})
        addToggle(a, "Auto Kill", "AutoKill", cb, "AutoKill", "Alvo de menos vida, fica atrás e ataca; troca ao matar", "skull")
        addSlider(a, "Alcance de busca", "KillRange", 50, 1000, 10)
        addSlider(a, "Distância atrás do alvo", "KillBehind", 2, 10, 1)
        plainToggle(a, "Priorizar menor vida", "KillLowestHp", function() end, nil, nil, CFG.KillLowestHp)
    else
        lockedSection(Combat, "Auto Kill", "ADMIN+")
    end
end

-- ===================== Trashcan =====================

if true then
    local cb = mods.combat
    local ts = TrashTab:Section({Title = T("Auto Trashcan (PREMIUM+)", "Auto Trashcan (PREMIUM+)"), Opened = true})
    ts:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Acha um alvo com pouca vida, pega uma lixeira (socando), teleporta para trás dele, joga e repete até ele morrer. Depois escolhe outro alvo. Antes de usar: grave M1 e registre a lixeira abaixo.", "Finds a low-health target, grabs a trashcan (punching it), teleports behind him, throws and repeats until he dies. Then picks another target. Before using: record M1 and register the trashcan below."),
    })
    addToggle(ts, "Ativar Auto Trashcan", "AutoTrash", cb, "AutoTrash", nil, "trash-2")
    local trashStatus = ts:Paragraph({Title = "Status", Desc = T("Parado.", "Stopped.")})
    local function trashStatusHandler(text)
        setDesc(trashStatus, (text ~= "" and text) or "Parado.")
    end
    K.on("STATUS", trashStatusHandler)
    table.insert(statusHandlers, trashStatusHandler)

    local tune = TrashTab:Section({Title = T("Ajustes", "Tuning"), Opened = true})
    addPctSlider(tune, "Atacar quem tem menos de (% de vida)", "TrashHpPct", 5, 100)
    plainToggle(tune, "Qualquer alvo (ignorar limite de vida)", "TrashAny", function() end, nil, nil, CFG.TrashAny)
    addSlider(tune, "Distância atrás do alvo (studs)", "TrashBehind", 2, 12, 1)
    addSlider(tune, "Antecipação da mira (s)", "TrashLead", 0, 0.4, 0.01)
    addSlider(tune, "Intervalo entre socos (s)", "TrashPunchGap", 0.1, 0.8, 0.05)
    addSlider(tune, "Espera após jogar (s)", "TrashThrowGap", 0.3, 2, 0.05)
    plainToggle(tune, "Assumir que peguei após socar", "TrashAssumeHold", function() end,
        "Ligue se o hub não conseguir confirmar que você está segurando a lixeira", nil, CFG.TrashAssumeHold)

    local farm = TrashTab:Section({Title = T("Modo Farm", "Farm Mode"), Opened = true})
    farm:Paragraph({
        Title = T("Painel de farm", "Farm panel"),
        Desc = T("Esconde o hub e abre um painel com tempo ativo, kills, lançamentos, acertos e kills/hora. O botão Voltar traz o script normal.",
            "Hides the hub and opens a panel with uptime, kills, throws, hits and kills/hour. The Back button brings the normal script back."),
    })
    farm:Button({Title = T("Iniciar Modo Farm", "Start Farm Mode"), Icon = "play", Callback = function() startFarm("trash") end})

    local reg = TrashTab:Section({Title = T("Lixeiras do mapa", "Map trashcans"), Opened = true})
    local countPara = reg:Paragraph({
        Title = T("Registro", "Log"),
        Desc = K.TRASH.name and ("Registrada: " .. K.TRASH.name) or "Nenhuma registrada: usando busca genérica por nome (trash/garbage/dumpster).",
    })
    reg:Button({Title = T("Contar lixeiras no mapa", "Count trashcans on the map"), Icon = "locate-fixed", Callback = function()
        task.spawn(function()
            local n = cb.trashCount()
            setDesc(countPara, n .. " lixeira(s) encontrada(s) com o nome atual.")
            K.notify("Trashcan", n .. " lixeira(s) encontrada(s).", 4)
        end)
    end})
    local picked
    local candDrop = reg:Dropdown({
        Title = T("Objetos perto de você", "Objects near you"), Values = {"(escaneie perto de uma lixeira)"},
        Callback = function(v) picked = v end,
    })
    reg:Button({Title = T("Escanear perto de mim", "Scan near me"), Icon = "scan-eye", Callback = function()
        local list = cb.trashCandidates()
        local names = {}
        for _, c in ipairs(list) do
            table.insert(names, c.name)
        end
        if #names == 0 then names = {"(nada perto)"} end
        pcall(function() candDrop:Refresh(names) end)
        K.notify("Trashcan", #list .. " objeto(s) perto. Escolha a lixeira na lista.", 5)
    end})
    reg:Button({Title = T("Registrar o selecionado como lixeira", "Register selected as trashcan"), Icon = "check", Callback = function()
        if not picked or picked:sub(1, 1) == "(" then
            K.notify("Trashcan", "Escaneie e escolha um objeto primeiro.", 4)
            return
        end
        task.spawn(function()
            local n = cb.useTrashName(picked)
            setDesc(countPara, "Registrada: " .. picked .. " (" .. n .. " no mapa)")
            K.notify("Trashcan", picked .. " registrada: " .. n .. " no mapa.", 5)
        end)
    end})
    reg:Button({Title = T("Limpar registro", "Clear log"), Icon = "undo", Callback = function()
        cb.clearTrashName()
        setDesc(countPara, "Nenhuma registrada: usando busca genérica por nome.")
    end})
else
    lockedSection(TrashTab, "Auto Trashcan", "PREMIUM+")
end

-- ===================== Techs =====================

if true then
    local tc = mods.techs
    local sel = tc.PRESETS[1]
    local ts = TechTab:Section({Title = T("Techs gravadas (PREMIUM+)", "Recorded techs (PREMIUM+)"), Opened = true})
    ts:Paragraph({
        Title = T("Como usar", "How to use"),
        Desc = T("Escolha a tech, toque em Gravar, e faça a tech inteira no jogo dentro de 8 segundos. Depois toque em Executar. Cada tech fica salva na sua config.", "Pick the tech, tap Record, and do the whole tech in-game within 8 seconds. Then tap Run. Each tech is saved in your config."),
    })
    local techStatus = ts:Paragraph({Title = T("Tech selecionada", "Selected tech"), Desc = sel .. ": " .. tc.status(sel)})
    local function refreshTech()
        setDesc(techStatus, sel .. ": " .. tc.status(sel))
    end
    ts:Dropdown({
        Title = "Tech", Values = tc.PRESETS, Value = sel,
        Callback = function(v)
            sel = v
            refreshTech()
        end,
    })
    ts:Button({Title = T("Executar", "Run"), Icon = "play", Callback = function() tc.play(sel) end})
    ts:Button({Title = T("Gravar", "Record"), Icon = "video", Callback = function() tc.record(sel) end})
    ts:Button({Title = T("Cancelar execução", "Cancel run"), Icon = "circle-stop", Callback = function() tc.cancel() end})
    ts:Button({Title = T("Apagar gravação", "Delete recording"), Icon = "trash-2", Callback = function()
        tc.clear(sel)
        refreshTech()
    end})
    local techHandler = function() refreshTech() end
    K.on("SLOT_CHANGED", techHandler)
    table.insert(slotHandlers, techHandler)

    local guide = TechTab:Section({Title = T("Guia das techs (wiki da comunidade)", "Tech guide (community wiki)"), Opened = false})
    guide:Paragraph({Title = "Twisted", Desc = T("Acerte os 4 M1, ande um pouco para trás e dê dash para frente antes do alvo cair no chão. Grave exatamente isso.", "Land the 4 M1s, walk back a little and dash forward before the target hits the ground. Record exactly that.")})
    guide:Paragraph({Title = "Supa (Martial Artist)", Desc = T("Uppercut do dragão a ~45 graus andando para o inimigo. Depois: Earth Splitting Strike a 3/4 da altura do pulo, com a câmera virada para o dragão.", "Dragon uppercut at ~45 degrees walking toward the enemy. Then: Earth Splitting Strike at 3/4 of the jump height, camera facing the dragon.")})
    guide:Paragraph({Title = "Oreo, K1MG, King, Kiba", Desc = T("Não achei passos confiáveis e escritos dessas techs. Faça você mesmo uma vez com a gravação (8s): o hub repete idêntico depois.", "I found no reliable written steps for these techs. Do it yourself once with the recorder (8s): the hub repeats it identically.")})
    local cfgSec = TechTab:Section({Title = T("Ajustes", "Tuning"), Opened = false})
    local supa = TechTab:Section({Title = T("Supa Tech automática", "Automatic Supa Tech"), Opened = true})
    plainToggle(supa, T("Supa Tech (dash colado após uppercut)", "Supa Tech (stuck dash after uppercut)"), "SupaOn", function(v)
        if v then tc.startSupaTech() else tc.stopSupaTech() end
        if K.panel then
            if v then
                K.panel("supa", "Supa Tech", {
                    {label = T("Espera pós-uppercut (s)", "Wait after uppercut (s)"), min = 0, max = 0.6, step = 0.01, get = function() return CFG.SupaDelay end, set = function(x) CFG.SupaDelay = x end},
                    {label = T("Duração (s)", "Duration (s)"), min = 0.2, max = 2, step = 0.05, get = function() return CFG.SupaTime end, set = function(x) CFG.SupaTime = x end},
                    {label = T("Intervalo entre dashes (s)", "Gap between dashes (s)"), min = 0.05, max = 0.6, step = 0.01, get = function() return CFG.SupaGap end, set = function(x) CFG.SupaGap = x end},
                    {label = T("Distância para colar", "Stick distance"), min = 2, max = 8, step = 0.5, get = function() return CFG.SupaStick end, set = function(x) CFG.SupaStick = x end},
                }, {onClose = function() if K.uiToggle then pcall(K.uiToggle, {key = "SupaOn"}, false) end tc.stopSupaTech() end})
            else
                K.closePanel("supa")
            end
        end
    end, T("Ao fazer seu uppercut, dá dash sozinho (se o dash estiver pronto) e fica colado no inimigo. Precisa do uppercut aprendido na Calibração.", "On your uppercut it dashes by itself (if the dash is ready) and sticks to the enemy. Needs the uppercut learned in Calibration."), "tornado")
    supa:Slider({Title = T("Espera pós-uppercut (s)", "Wait after uppercut (s)"), Step = 0.02, Value = {Min = 0, Max = 0.6, Default = CFG.SupaDelay}, Callback = function(v) CFG.SupaDelay = v end})
    supa:Slider({Title = T("Duração (s)", "Duration (s)"), Step = 0.05, Value = {Min = 0.2, Max = 2, Default = CFG.SupaTime}, Callback = function(v) CFG.SupaTime = v end})
    supa:Slider({Title = T("Intervalo entre dashes (s)", "Gap between dashes (s)"), Step = 0.01, Value = {Min = 0.05, Max = 0.6, Default = CFG.SupaGap}, Callback = function(v) CFG.SupaGap = v end})
    supa:Slider({Title = T("Distância para colar (studs)", "Stick distance (studs)"), Step = 0.5, Value = {Min = 2, Max = 8, Default = CFG.SupaStick}, Callback = function(v) CFG.SupaStick = v end})
    local v1 = mods.v1
    if v1 then
        -- ===== Gravar tech de verdade =====
        local rs = TechTab:Section({Title = T("Gravar tech (grave de verdade)", "Record tech (real recording)"), Opened = false})
        rs:Paragraph({Title = T("Como usar", "How to use"), Desc = T(
            "1) Fique perto de um inimigo ou dummy. 2) Toque em Começar a gravar. 3) Faça a tech inteira no jogo: dash, M1, golpes, movimento. 4) Toque em Parar e salvar. O hub guarda o que o jogo enviou e o seu caminho em relação ao inimigo, e reproduz igual (colando no alvo). Sem montar passos em listas.",
            "1) Stand near an enemy or dummy. 2) Tap Start recording. 3) Do the whole tech in game: dash, M1, moves, movement. 4) Tap Stop & save. The hub stores what the game sent and your path relative to the enemy, and replays it the same way (sticking to the target). No step lists to build.")})
        local macroName, macroSel = "", nil
        rs:Input({Title = T("Nome da tech", "Tech name"), Placeholder = T("ex.: MinhaTech", "e.g. MyTech"), Callback = function(v) macroName = tostring(v or "") end})
        rs:Button({Title = T("Começar a gravar", "Start recording"), Icon = "circle-dot", Callback = function() v1.macroStart() end})
        local macroDD
        local function macroList()
            local l = v1.macroNames()
            local out = {}
            for _, n in ipairs(l) do if n:sub(1, 2) ~= "__" then out[#out + 1] = n end end
            if #out == 0 then out = {T("(nenhuma)", "(none)")} end
            return out
        end
        rs:Button({Title = T("Parar e salvar", "Stop & save"), Icon = "square", Callback = function()
            local nm = v1.macroStop(macroName)
            if nm then
                pcall(function() macroDD:Refresh(macroList()) end)
                macroSel = nm
            end
        end})
        rs:Button({Title = T("Cancelar gravação", "Cancel recording"), Icon = "x", Callback = function() v1.macroCancel() end})
        macroDD = rs:Dropdown({Title = T("Techs gravadas/desenhadas", "Recorded/drawn techs"), Values = macroList(), Callback = function(v) macroSel = v end})
        rs:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function() pcall(function() macroDD:Refresh(macroList()) end) end})
        local function selMacro()
            if not macroSel or not K.Macros[macroSel] then K.notify("Tech", T("Escolha uma tech da lista.", "Pick a tech from the list."), 3) return nil end
            return macroSel
        end
        rs:Button({Title = T("Executar", "Run"), Icon = "play", Callback = function()
            local n = selMacro()
            if n then
                local ok, why = v1.macroPlay(n)
                if not ok then K.notify("Tech", tostring(why), 3) end
            end
        end})
        rs:Button({Title = T("Mini painel da tech", "Tech mini panel"), Icon = "sliders-horizontal", Callback = function()
            local n = selMacro()
            if not n then return end
            local m = K.Macros[n]
            K.panel("macro_" .. n, n, {
                {label = T("Seguir o caminho", "Follow path"), list = {"sim", "não"}, get = function() return (m.follow ~= false) and "sim" or "não" end,
                    set = function(v) m.follow = (v == "sim") pcall(K.saveConfig) end},
                {label = T("Executar", "Run"), button = true, fn = function() v1.macroPlay(n) end},
                {label = T("Parar", "Stop"), button = true, color = Color3.fromRGB(239, 68, 68), fn = function() v1.macroCancelPlay() end},
                {note = T("Dica: se a tech escorregar, desligue 'Seguir o caminho' e deixe só os golpes gravados.", "Tip: if the tech drifts, turn off 'Follow path' and keep only the recorded moves.")},
            })
        end})
        rs:Button({Title = T("Parar execução", "Stop run"), Icon = "circle-stop", Callback = function() v1.macroCancelPlay() end})
        rs:Button({Title = T("Apagar a selecionada", "Delete selected"), Icon = "trash-2", Callback = function()
            local n = selMacro()
            if n then v1.macroDelete(n) macroSel = nil pcall(function() macroDD:Refresh(macroList()) end) end
        end})
        K.on("MACROS_CHANGED", function() pcall(function() macroDD:Refresh(macroList()) end) end)

        -- ===== Desenhar tech =====
        local dr = TechTab:Section({Title = T("Desenhar tech", "Draw tech"), Opened = false})
        dr:Paragraph({Title = T("Como usar", "How to use"), Desc = T(
            "Abre um quadro com o inimigo no centro (olhando para cima). Com ✏ desenhe o caminho que você quer fazer em volta dele (começa no ponto verde). Depois toque em DASH, M1, 1-4, PULO, ULT, BLK ou ESPERA e toque no caminho para colocar a ação ali. Toque em Testar para ver e em Salvar para guardar junto das techs gravadas.",
            "Opens a board with the enemy in the center (facing up). With ✏ draw the path you want around it (it starts at the green dot). Then tap DASH, M1, 1-4, JUMP, ULT, BLK or WAIT and tap the path to place the action there. Tap Test to try it and Save to keep it with the recorded techs.")})
        dr:Button({Title = T("Abrir quadro de desenho", "Open drawing board"), Icon = "pencil", Callback = function() v1.drawOpen() end})
        dr:Button({Title = T("Fechar quadro", "Close board"), Icon = "x", Callback = function() v1.drawClose() end})
        addSlider(dr, T("Velocidade do caminho (studs/s)", "Path speed (studs/s)"), "DrawSpeed", 10, 120, 1)
        addSlider(dr, T("Suavizar o traço (0 = como desenhou)", "Smooth the stroke (0 = as drawn)"), "PathSmooth", 0, 12, 1)
        addSlider(dr, T("Velocidade máxima ao tocar (0 = sem limite)", "Max speed when playing (0 = no limit)"), "PathMaxSpeed", 0, 400, 5)

        -- ===== Dash =====
        local dh = TechTab:Section({Title = T("Dash: checagem e recarga", "Dash: check and cooldown"), Opened = false})
        dh:Paragraph({Title = T("Para que serve", "What it is for"), Desc = T(
            "Antes de uma tech que usa dash, o hub vê se o seu dash para frente já voltou. Se ainda estiver em recarga, ele espera um pouco ou não executa a tech (assim ela não sai pela metade). O detector aprende pelos seus dashes de verdade.",
            "Before a tech that dashes, the hub checks whether your forward dash is back. If still on cooldown it waits a little or skips the tech (so it never runs half done). The detector learns from your real dashes.")})
        plainToggle(dh, T("Checar o dash antes das techs", "Check dash before techs"), "DashGate", function() end, nil, "gauge", CFG.DashGate ~= false)
        plainToggle(dh, T("Detector de dash ligado", "Dash detector on"), "DashWatch", function() end, nil, "radar", CFG.DashWatch ~= false)
        dh:Button({Title = T("Calibrar recarga do dash (10 s)", "Calibrate dash cooldown (10 s)"), Icon = "timer", Callback = function() v1.learnDashCD() end})
        dh:Button({Title = T("O dash está pronto?", "Is the dash ready?"), Icon = "info", Callback = function()
            local ok, rem = K.dashReady()
            K.notify("Dash", ok and T("Pronto.", "Ready.") or (T("Em recarga: ", "On cooldown: ") .. string.format("%.1fs", rem)), 3)
        end})
        addSlider(dh, T("Recarga do dash (s)", "Dash cooldown (s)"), "DashCD", 0.3, 8, 0.05)
        addSlider(dh, T("Esperar até (s) antes de desistir", "Wait up to (s) before giving up"), "DashWait", 0, 2, 0.05)
        addSlider(dh, T("Sensibilidade do detector", "Detector sensitivity"), "DashSpike", 10, 80, 1)
        plainToggle(dh, T("Techs giram só o personagem (sem Shift Lock)", "Techs turn only the character (no Shift Lock)"), "UT_CharTurn", function() end, nil, "move", CFG.UT_CharTurn ~= false)
        plainToggle(dh, T("Tech Lib desliga o Shift Lock ao executar", "Tech Lib disables Shift Lock when it runs"), "AutoNoShiftlock", function() end, nil, "lock-open", CFG.AutoNoShiftlock ~= false)
        plainToggle(dh, T("Dash sem endlag", "No-endlag dash"), "V1_NoEndlag", function(v) v1.setNoEndlag(v) end,
            T("Ao dar dash cancela o deslize/animação do dash anterior e tenta repetir o dash para frente se o jogo ainda estiver em recarga. Teste no jogo.",
              "When you dash it cancels the previous dash slide/animation and tries to repeat the forward dash if the game is still on cooldown. Test in-game."), "zap", false)
        plainToggle(dh, T("Floater (após o uppercut)", "Floater (after the uppercut)"), "FloatOn", function(v) v1.setFloater(v) end,
            T("Depois do uppercut: espera, salta, dá o dash e contorna o inimigo em arco até colar nele. Só gira o personagem, a câmera não mexe. Abre mini painel; no celular use o botão Executar agora.",
              "After the uppercut: waits, jumps, dashes and arcs around the enemy until close. Turns only the character, camera untouched. Opens a mini panel; on mobile use the Run now button."), "move", false)
        plainToggle(dh, T("Loop em curva (dash em laço até o inimigo)", "Curved loop (looping dash ending on the enemy)"), "LoopOn", function(v) v1.setLoop(v) end,
            T("O personagem faz uma reta, um laço, um flick e termina virado para o inimigo mais próximo (só gira o personagem, a câmera não mexe). Abre um mini painel para ajustar.",
              "Your character runs a straight, a loop, a flick and ends facing the nearest enemy (turns only the character, camera untouched). Opens a mini panel to tune it."), "repeat", false)
    end

    cfgSec:Slider({Title = T("Multiplicador de delay", "Delay multiplier"), Step = 0.05,
        Value = {Min = 0.1, Max = 3, Default = CFG.TechDelayMul},
        Callback = function(v) CFG.TechDelayMul = v end})
    plainToggle(cfgSec, "Auto-tech no uppercut (Oreo)", nil, function(v)
        if v then tc.startAutoUppercutTech("Oreo") else tc.stopAutoUppercutTech() end
    end, "Requer aprender o uppercut na aba Calibração e gravar a tech Oreo", "repeat")
    cfgSec:Slider({Title = T("Atraso da auto-tech (s)", "Auto-tech delay (s)"), Step = 0.01,
        Value = {Min = 0, Max = 1, Default = CFG.OreoStart},
        Callback = function(v) CFG.OreoStart = v end})
else
    lockedSection(TechTab, "Techs", "PREMIUM+")
end

-- ===================== Tech Lib =====================

if mods.techlib then
    local tl = mods.techlib
    pcall(tl.syncCustom)
    local sel = tl.ORDER[1]
    local loading = false
    local cat = "Todas"
    local ctl = {}
    local info
    local function names()
        local out = {}
        for _, n in ipairs(tl.byCategory(cat)) do table.insert(out, n) end
        return out
    end
    local function describe()
        local d = tl.DEF[sel]
        local ok, bad = tl.stats()
        setDesc(info, sel .. " [" .. d.status .. "] · " .. d.cat .. "\n" .. d.desc ..
            "\nGatilho: " .. tl.getTrigger(sel) .. " · Sucesso " .. ok .. " / Falha " .. bad)
    end
    local function loadSel()
        loading = true
        local p = tl.getP(sel)
        pcall(function() ctl.d1:Set(p.d1) end)
        pcall(function() ctl.d2:Set(p.d2) end)
        pcall(function() ctl.sens:Set(p.sens) end)
        pcall(function() ctl.steps:Set(p.steps) end)
        pcall(function() ctl.yaw:Set(p.yaw) end)
        pcall(function() ctl.turns:Set(p.turns) end)
        pcall(function() ctl.up:Set(p.up) end)
        pcall(function() ctl.up2:Set(p.up2) end)
        pcall(function() ctl.dir:Select(K.tr(p.dir == "L" and "Esquerda" or "Direita")) end)
        pcall(function() ctl.curve:Select(K.tr(p.curve == "linear" and "Linear" or "Curva")) end)
        pcall(function() ctl.prog:Set(tl.getProg(sel)) end)
        pcall(function() ctl.hot:Set(tl.getHotkey(sel) or "") end)
        pcall(function()
            local cur = tl.getTrigger(sel)
            local vals = {"manual", "m1:2", "m1:3", "m1:4", "uppercut"}
            local seen = {}
            for _, x in ipairs(vals) do seen[x] = true end
            if not seen[cur] then vals[#vals + 1] = cur end
            ctl.trig:Refresh(vals)
            ctl.trig:Select(cur)
        end)
        pcall(function() tl.setActive(sel) end)
        loading = false
        describe()
    end
    local function setP(k) return function(v) if not loading then tl.setP(sel, k, v) end end end

    local sec = TLTab:Section({Title = T("Biblioteca de techs", "Tech library"), Opened = true})
    info = sec:Paragraph({Title = T("Tech selecionada", "Selected tech"), Desc = "-"})
    sec:Paragraph({Title = T("Aviso", "Note"), Desc = T(
        "Os programas são aproximações editáveis (não confirmadas). Ajuste os tempos e use os gravadores da Calibração se preferir. Não testado no Roblox.",
        "Programs are editable approximations (unconfirmed). Tune timings or use the Calibration recorders. Not tested in Roblox.")})
    sec:Dropdown(K.trDD({Title = T("Categoria", "Category"), Values = tl.CATS, Value = "Todas", Callback = function(v)
        cat = v
        local l = names()
        pcall(function() ctl.pick:Refresh(l) end)
        if l[1] then sel = l[1]; pcall(function() ctl.pick:Select(sel) end); loadSel() end
    end}))
    sec:Input({Title = T("Buscar", "Search"), Placeholder = "oreo, twisted, backdash...", Callback = function(v)
        local l = tl.search(v)
        if #l > 0 then pcall(function() ctl.pick:Refresh(l) end); sel = l[1]; pcall(function() ctl.pick:Select(sel) end); loadSel() end
    end})
    ctl.pick = sec:Dropdown({Title = "Tech", Values = names(), Value = sel, Callback = function(v) sel = v loadSel() end})
    sec:Button({Title = T("Executar", "Run"), Icon = "play", Callback = function()
        local ok, err = tl.run(sel)
        if not ok then K.notify("TechLib", tostring(err), 3) end
    end})
    sec:Button({Title = T("Testar no dummy/alvo", "Test on dummy/target"), Icon = "crosshair", Callback = function() tl.test(sel) end})
    sec:Button({Title = T("CANCELAR (emergência)", "CANCEL (emergency)"), Icon = "circle-stop", Callback = tl.cancel})
    sec:Button({Title = T("Marcar sucesso", "Mark success"), Icon = "check", Callback = function() tl.mark(sel, true) describe() end})
    sec:Button({Title = T("Marcar falha", "Mark failure"), Icon = "x", Callback = function() tl.mark(sel, false) describe() end})
    sec:Toggle({Title = T("Favorita", "Favorite"), Default = false, Callback = function(v) if not loading then tl.setFav(sel, v) end end})
    local histPara = sec:Paragraph({Title = T("Histórico", "History"), Desc = "-"})
    sec:Button({Title = T("Atualizar histórico", "Refresh history"), Icon = "refresh-cw", Callback = function()
        local h = tl.history()
        setDesc(histPara, #h > 0 and table.concat(h, "\n") or "-")
        describe()
    end})

    local par = TLTab:Section({Title = T("Parâmetros da tech", "Tech parameters"), Opened = true})
    local function sl(key, title, mn, mx, st)
        ctl[key] = par:Slider({Title = title, Step = st, Value = {Min = mn, Max = mx, Default = mn}, Callback = setP(key)})
    end
    sl("d1", T("Atraso antes (s)", "Delay before (s)"), 0, 1, 0.01)
    sl("d2", T("Atraso depois (s)", "Delay after (s)"), 0, 1, 0.01)
    sl("sens", T("Sensibilidade da câmera (x)", "Camera sensitivity (x)"), 0.2, 3, 0.05)
    sl("steps", T("Passos do flick", "Flick steps"), 1, 24, 1)
    sl("yaw", T("Ângulo do flick (graus)", "Flick angle (deg)"), 0, 360, 5)
    sl("turns", T("Giros (multi-turn)", "Turns (multi-turn)"), 1, 4, 1)
    sl("up", T("Skill principal (0 = nenhuma)", "Main skill (0 = none)"), 0, 4, 1)
    sl("up2", T("Skill secundária (0 = nenhuma)", "Second skill (0 = none)"), 0, 4, 1)
    ctl.dir = par:Dropdown(K.trDD({Title = T("Direção", "Direction"), Values = {"Direita", "Esquerda"}, Value = "Direita", Callback = function(v)
        if not loading then tl.setP(sel, "dir", v == "Esquerda" and "L" or "R") end
    end}))
    ctl.curve = par:Dropdown(K.trDD({Title = T("Câmera", "Camera"), Values = {"Curva", "Linear"}, Value = "Curva", Callback = function(v)
        if not loading then tl.setP(sel, "curve", v == "Linear" and "linear" or "curve") end
    end}))
    ctl.prog = par:Input({Title = T("Programa (editável)", "Program (editable)"), Placeholder = "w:0.1,dash,...", Callback = function(v)
        if not loading and tostring(v or "") ~= "" then tl.setProg(sel, tostring(v)) end
    end})
    ctl.hot = par:Input({Title = T("Tecla (só PC, ex: G)", "Hotkey (PC only, e.g. G)"), Placeholder = "G", Callback = function(v)
        if not loading then tl.setHotkey(sel, tostring(v or ""):upper()) end
    end})
    ctl.trig = par:Dropdown({Title = T("Gatilho (celular e PC)", "Trigger (mobile & PC)"), Values = {"manual", "m1:2", "m1:3", "m1:4", "uppercut", "anim:13294471966", "anim:10479335397|13380255751", "anim:10491993682"}, Value = "manual", Callback = function(v)
        if not loading then tl.setTrigger(sel, v) describe() end
    end})
    par:Button({Title = T("Restaurar padrão", "Reset to default"), Icon = "undo-2", Callback = function() tl.reset(sel) loadSel() end})

    local au = TLTab:Section({Title = T("Execução automática", "Auto trigger"), Opened = true})
    au:Paragraph({Title = T("Como funciona", "How it works"), Desc = T(
        "Ligue para a tech selecionada disparar sozinha pelo gatilho (uppercut, 2-4 M1 ou animação). Se o gatilho estiver em 'manual', o hub usa 'uppercut'.",
        "Turn on to make the selected tech fire by itself from its trigger (uppercut, 2-4 M1 or animation). If the trigger is 'manual', the hub uses 'uppercut'.")})
    ctl.auto = au:Toggle({Title = T("Executar sozinha (gatilho)", "Auto-run (trigger)"), Default = false, Callback = function(v)
        if loading then return end
        if v then
            if tl.getTrigger(sel) == "manual" then
                tl.setTrigger(sel, "uppercut")
                pcall(function() ctl.trig:Select("uppercut") end)
            end
            tl.setActive(sel)
            tl.setAuto(true, sel)
            K.notify("TechLib", sel .. " → " .. tl.getTrigger(sel), 4)
        else
            tl.setAuto(false)
        end
        describe()
    end})
    local sx = TLTab:Section({Title = T("Shift Lock e giro", "Shift Lock & spin"), Opened = true})
    sx:Paragraph({Title = "Spin Dash", Desc = T(
        "Tira o Shift Lock, dá o dash, gira o personagem e religa. Use as techs 'Spin Dash'. Passos novos: slx (Shift Lock off), slr (volta), spin:graus:seg:passos, home+:vel / home- (guiar até o alvo).",
        "Turns Shift Lock off, dashes, spins the character, turns it back on. Use the 'Spin Dash' techs. New steps: slx, slr, spin:deg:sec:steps, home+:speed / home-.")})
    sx:Toggle({Title = T("Face Lock (olhar o inimigo mais próximo)", "Face Lock (face nearest enemy)"), Default = false, Callback = function(v) tl.setFaceLock(v) end})
    sx:Button({Title = T("Shift Lock OFF agora", "Shift Lock OFF now"), Icon = "x", Callback = function() tl.forceShiftlock("off") end})
    sx:Button({Title = T("Shift Lock ON agora", "Shift Lock ON now"), Icon = "check", Callback = function() tl.forceShiftlock("on") end})
    sx:Button({Title = T("Shift Lock padrão do jogo", "Game default Shift Lock"), Icon = "undo-2", Callback = function() tl.forceShiftlock("game") end})
    task.defer(loadSel)
end



-- ===================== Golpes pela ferramenta (Console Move) =====================
do
    local gs = TLTab:Section({Title = T("Entrada direta e golpes por nome", "Direct input & moves by name"), Opened = false})
    gs:Paragraph({Title = T("Para que serve", "What it does"), Desc = T(
        "Entrada direta: M1, block e dash saem pelo canal do próprio personagem (funciona no celular sem teclado). Golpes por nome usam a ferramenta do golpe, sem depender da tecla.",
        "Direct input: M1, block and dash go through your character's channel (works on mobile). Moves by name use the move tool, no key needed.")})
    gs:Toggle({Title = T("Entrada direta (M1/Block/Dash)", "Direct input (M1/Block/Dash)"), Default = CFG.DirectInput ~= false, Callback = function(v)
        CFG.DirectInput = v CFG.DirectDash = v
    end})
    gs:Toggle({Title = T("Skills 1-4 pela ordem das ferramentas", "Skills 1-4 by tool order"), Default = CFG.SkillByTool == true, Callback = function(v) CFG.SkillByTool = v end})
    local picked
    local dd = gs:Dropdown({Title = T("Suas ferramentas/golpes", "Your tools/moves"), Values = K.toolList(), Callback = function(v) picked = v end})
    gs:Button({Title = T("Atualizar lista", "Refresh"), Icon = "refresh-cw", Callback = function() pcall(function() dd:Refresh(K.toolList()) end) end})
    gs:Button({Title = T("Usar golpe selecionado", "Use selected move"), Icon = "play", Callback = function()
        if picked and K.useTool(picked) then K.notify("Golpe", picked, 2) else K.notify("Golpe", T("Escolha um golpe da lista.", "Pick a move."), 3) end
    end})
end

-- ===================== Criar techs próprias =====================
if mods.techlib then
    local tl = mods.techlib
    local csec = TLTab:Section({Title = T("Tech em texto (avançado)", "Text program (advanced)"), Opened = false})
    local cname, cprog = "", ""
    local cprogBox
    csec:Paragraph({Title = T("Criar tech de verdade", "Real tech creation"), Desc = T(
        "Para criar sua tech sem escolher nada em lista: vá na aba Techs e use 'Gravar tech' (você luta e o hub grava ações, tempos, dash e a trajetória) ou 'Desenhar tech' (desenhe o caminho no quadro). Aqui embaixo fica só o modo avançado: gravar como programa em texto e editar à mão. O gatilho da tech se escolhe ao armá-la (painel pequeno).",
        "To create your tech without picking from lists: open the Techs tab and use 'Record tech' (you fight and the hub records actions, timing, dash and the path) or 'Draw tech' (draw the path on the board). This section is only the advanced mode: record as a text program and edit by hand. The tech trigger is chosen when you arm it (small panel).")})
    csec:Button({Title = T("Gravar como texto", "Record as text"), Callback = function()
        tl.recStart()
        if mods.arena then
            mods.arena.onRecStopped = function(p) cprog = p pcall(function() cprogBox:Set(p) end) end
            pcall(mods.arena.recHud, true)
        end
        K.notify("TechLib", T("Gravando... faça a sequência (ou use o painel de botões) e toque em Parar.", "Recording... do the sequence (or use the button panel) then tap Stop."), 4)
    end})
    csec:Button({Title = T("Parar gravação", "Stop recording"), Callback = function()
        cprog = tl.recStop()
        if mods.arena then pcall(mods.arena.recHud, false) end
        pcall(function() cprogBox:Set(cprog) end)
        K.notify("TechLib", T("Gravado: ", "Recorded: ") .. (cprog ~= "" and cprog or "(vazio)"), 5)
    end})
    cprogBox = csec:Input({Title = T("Programa (editável)", "Program (editable)"), Placeholder = "m1,w:0.1,dash,s2", Callback = function(v) cprog = v end})
    csec:Input({Title = T("Nome da tech", "Tech name"), Placeholder = T("Minha tech 1", "My tech 1"), Callback = function(v) cname = v end})
    csec:Button({Title = T("Salvar tech", "Save tech"), Callback = function()
        local ok, err = tl.createCustom(cname, cprog, "")
        if ok then
            pcall(K.saveConfig)
            K.notify("TechLib", T("Salva em 'Minhas techs'. Reabra a aba para ver na lista.", "Saved in 'Minhas techs'. Re-open the tab to see it."), 5)
        else K.notify("TechLib", tostring(err), 5) end
    end})
    csec:Button({Title = T("Testar programa agora", "Test program now"), Callback = function()
        local ok = tl.createCustom("__teste", cprog, "")
        if ok then tl.run("__teste") task.delay(8, function() tl.deleteCustom("__teste") end) end
    end})
    if K.getUIClass() == "ADMIN" or K.getUIClass() == "EXECUTOR" then
        csec:Button({Title = T("Prévia da trajetória do programa", "Preview program trajectory"), Icon = "route", Callback = function()
            local ok = tl.createCustom("__prev", cprog, "")
            if not ok then return end
            local okP, info = tl.previewPath("__prev")
            tl.deleteCustom("__prev")
            K.notify("Trajetória", okP and (T("Linha azul por ", "Blue line for ") .. tostring(info) .. T(" deslocamentos (estimativa).", " moves (estimate).")) or tostring(info), 5)
        end})
    end
    csec:Button({Title = T("Apagar tech própria (nome acima)", "Delete own tech (name above)"), Callback = function()
        K.notify("TechLib", tl.deleteCustom(cname) and "Apagada." or "Nenhuma tech própria com esse nome.", 4)
        pcall(K.saveConfig)
    end})
end

-- ===================== Emotes =====================

-- ===================== Ao vivo (radar, perigo, DPS, dash) =====================
if mods.v1 then
    local v1 = mods.v1
    local lv = LiveTab:Section({Title = T("HUD dinâmico", "Dynamic HUD"), Opened = true})
    lv:Paragraph({Title = T("O que é", "What it is"), Desc = T(
        "Radar redondo com os inimigos (cor pela vida), setas vermelhas que apontam quem está atacando você e um medidor com DPS, dano total e barra de recarga do dash. Todos arrastáveis.",
        "Round radar with enemies (color by health), red arrows pointing to whoever is attacking you and a meter with DPS, total damage and a dash cooldown bar. All draggable.")})
    plainToggle(lv, T("Radar de inimigos", "Enemy radar"), "V1_Radar", function(v) v1.setRadar(v) end, nil, "radar", CFG.V1_Radar)
    addSlider(lv, T("Alcance do radar (studs)", "Radar range (studs)"), "V1_RadarRange", 40, 400, 10)
    plainToggle(lv, T("Alerta de perigo (setas)", "Danger alert (arrows)"), "V1_Danger", function(v) v1.setDanger(v) end, nil, "bell-ring", CFG.V1_Danger)
    addSlider(lv, T("Alcance do alerta (studs)", "Alert range (studs)"), "V1_DangerRange", 15, 150, 5)
    plainToggle(lv, T("Medidor DPS + dash", "DPS + dash meter"), "V1_Stats", function(v) v1.setStats(v) end, nil, "gauge", CFG.V1_Stats)
    task.defer(function() pcall(v1.reapply) end)
else
    local lv = LiveTab:Section({Title = T("Módulo ausente", "Module missing"), Opened = true})
    lv:Paragraph({Title = "v1.lua", Desc = T(
        "O módulo v1.lua não foi carregado, então esta aba está vazia. Confira se o arquivo v1.lua está no seu repositório (mesmo nome, mesma pasta do loader) e execute de novo.",
        "The v1.lua module did not load, so this tab is empty. Make sure v1.lua is in your repository (same name, same folder as the loader) and run again.")})
end


do
    local em = mods.emotes
    local sel, candSel
    local lib = EmoteTab:Section({Title = T("Biblioteca de emotes", "Emote library"), Opened = true})
    lib:Paragraph({
        Title = T("Todos os emotes, mesmo sem ter", "All emotes, even if you don't own them"),
        Desc = T("A animação toca no seu personagem e os outros jogadores veem. Para ter os IDs: ligue Espionar (copia os emotes que os outros usam) ou digite um ID.",
            "The animation plays on your character and other players see it. To get IDs: enable Spy (copies emotes others use) or type an ID."),
    })
    local dd = lib:Dropdown({
        Title = "Emote", Values = (#K.Emotes > 0) and em.list() or {"(vazio)"},
        Callback = function(v) sel = v end,
    })
    local function refreshLib()
        local names = em.list()
        if #names == 0 then names = {"(vazio)"} end
        pcall(function() dd:Refresh(names) end)
    end
    lib:Button({Title = T("Tocar", "Play"), Icon = "play", Callback = function()
        if not sel or sel == "(vazio)" then K.notify("Emotes", "Escolha um emote.", 3) return end
        if not em.play(sel) then K.notify("Emotes", "Não deu para tocar.", 3) end
    end})
    lib:Button({Title = T("Parar emote", "Stop emote"), Icon = "circle-stop", Callback = function() em.stop() end})
    lib:Button({Title = T("Apagar da biblioteca", "Delete from library"), Icon = "trash-2", Callback = function()
        if sel then em.remove(sel) end
    end})
    plainToggle(lib, T("Repetir (loop)", "Loop"), "EmoteLoop", function() end, nil, "repeat", CFG.EmoteLoop)
    plainToggle(lib, T("Parar ao andar", "Stop when moving"), "EmoteStopOnMove", function() end, nil, nil, CFG.EmoteStopOnMove)
    local defDD = lib:Dropdown({Title = T("Emotes padrão do Roblox", "Default Roblox emotes"), Values = em.DEFAULT,
        Callback = function(v) em.play(v) end})

    local add = EmoteTab:Section({Title = T("Adicionar por ID", "Add by ID"), Opened = false})
    local nm, idv = "", ""
    add:Input({Title = T("Nome", "Name"), Callback = function(v) nm = tostring(v or "") end})
    add:Input({Title = "ID", Callback = function(v) idv = tostring(v or "") end})
    add:Button({Title = T("Salvar emote", "Save emote"), Icon = "save", Callback = function()
        if em.add(nm, idv) then K.notify("Emotes", "Salvo.", 3) else K.notify("Emotes", "ID inválido ou já existe.", 3) end
    end})
    add:Button({Title = T("Testar o ID", "Test the ID"), Icon = "play", Callback = function() em.playId(idv:match("%d+")) end})

    local spy = EmoteTab:Section({Title = T("Espionar e coletar", "Spy and collect"), Opened = true})
    plainToggle(spy, T("Espionar emotes dos outros", "Spy on others' emotes"), "EmoteSpy", function(v)
        if v then em.startSpy() else em.stopSpy() end
    end, T("Lista as animações de ação que os outros tocam", "Lists action animations others play"), "eye")
    plainToggle(spy, T("Auto-coletar (salva sozinho o que parece emote)", "Auto-collect (saves what looks like an emote)"), "EmoteAutoClaim",
        function() end, T("Salva na biblioteca animações com nome emote/dance/taunt...", "Saves animations named emote/dance/taunt..."), "download", CFG.EmoteAutoClaim)
    spy:Button({Title = T("Aprender os meus emotes (10s)", "Learn my emotes (10s)"), Icon = "brain", Callback = function() em.learnMine(10) end})
    local cdd = spy:Dropdown({Title = T("Candidatos coletados", "Collected candidates"), Values = {"(vazio)"}, Callback = function(v) candSel = v end})
    spy:Button({Title = T("Atualizar candidatos", "Refresh candidates"), Icon = "refresh-cw", Callback = function()
        local l = em.candidateList()
        if #l == 0 then l = {"(vazio)"} end
        pcall(function() cdd:Refresh(l) end)
    end})
    spy:Button({Title = T("Testar candidato", "Preview candidate"), Icon = "play", Callback = function()
        local id = candSel and candSel:match("^(%d+)")
        if id then em.playId(id) end
    end})
    spy:Button({Title = T("Salvar candidato na biblioteca", "Save candidate to library"), Icon = "save", Callback = function()
        local id = candSel and candSel:match("^(%d+)")
        if not id then return end
        local c = em.candidates[id]
        em.add(c and c.name or nil, id)
    end})
    local emH = function() refreshLib() end
    K.on("EMOTES_CHANGED", emH)
    table.insert(emoteHandlers, emH)
end

-- ===================== Assist (extras.lua) =====================

do
    local ex = mods.extras
    local dash = AssistTab:Section({Title = "Dash Assist", Opened = true})
    dash:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Quando VOCÊ dá um dash, o hub vira o personagem e a câmera para o inimigo mais próximo (funciona com shiftlock). No side dash, o lado do dash aponta para o inimigo; no dash normal, você vai de frente nele. Precisa gravar Dash, Dash Esquerda e Dash Direita na Calibração para o hub reconhecer qual você usou.",
            "When YOU dash, the hub turns your character and camera to the nearest enemy (works with shiftlock). On a side dash the dash side points at the enemy; on a front dash you go straight at them. Record Dash, Dash Left and Dash Right in Calibration so the hub can tell which one you used."),
    })
    plainToggle(dash, "Dash Assist", "DashAssist", function(v) ex.setDashAssist(v) end, nil, "navigation")
    plainToggle(dash, T("Assistir side dash", "Assist side dash"), "DashAssistSide", function() end, nil, nil, CFG.DashAssistSide)
    plainToggle(dash, T("Assistir dash normal (frente)", "Assist front dash"), "DashAssistFront", function() end, nil, nil, CFG.DashAssistFront)
    addSlider(dash, T("Alcance do lock-on", "Lock-on range"), "DashAssistRange", 10, 120, 1)
    addSlider(dash, T("Ângulo do side dash (0 = direto no inimigo)", "Side dash angle (0 = straight at enemy)"), "DashAssistAngle", 0, 80, 1)
    addSlider(dash, T("Duração do lock (s)", "Lock duration (s)"), "DashAssistTime", 0.15, 1, 0.05)

    if mods.power and mods.power.setInfSideDash then
        local pw2 = mods.power
        local inf = AssistTab:Section({Title = T("Side dash infinito", "Infinite side dash"), Opened = true})
        inf:Paragraph({
            Title = T("Como funciona", "How it works"),
            Desc = T("Side dash sem esperar cooldown: quando o jogo recusa seu dash, o hub dispara o comando e desliza você para o lado em volta do inimigo. Grave Dash Esquerda e Dash Direita na Calibração. O deslize é local; animação e i-frames só vêm se o servidor aceitar o comando.",
                "Side dash without waiting for cooldown: when the game refuses your dash, the hub fires the command and slides you sideways around the enemy. Record Dash Left and Dash Right in Calibration. The slide is local; animation and i-frames only come if the server accepts the command."),
        })
        plainToggle(inf, T("Side dash infinito", "Infinite side dash"), "InfSideDash", function(v) pw2.setInfSideDash(v) end, nil, "chevrons-right")
        addSlider(inf, T("Distância (studs)", "Distance (studs)"), "InfDashDist", 4, 40, 1)
        addSlider(inf, T("Duração (s)", "Duration (s)"), "InfDashTime", 0.08, 0.5, 0.01)
        addSlider(inf, T("Intervalo mínimo (s)", "Minimum gap (s)"), "InfDashGap", 0.05, 0.6, 0.01)
        addSlider(inf, T("Alcance para achar o inimigo (studs)", "Range to find the enemy (studs)"), "InfDashRange", 10, 120, 1)
        plainToggle(inf, T("Girar em volta do inimigo", "Circle around the enemy"), "InfDashFace", function() end, nil, nil, CFG.InfDashFace)
        plainToggle(inf, T("Limpar cooldown local do dash", "Clear local dash cooldown"), "InfDashClean", function() end, nil, nil, CFG.InfDashClean)
        plainToggle(inf, T("Auto strafe (dash lateral sozinho perto de inimigo)", "Auto strafe (side dash on its own near an enemy)"), "InfDashAuto", function() end, nil, nil, CFG.InfDashAuto)
        addSlider(inf, T("Intervalo do auto strafe (s)", "Auto strafe gap (s)"), "InfDashAutoGap", 0.15, 1.2, 0.05)
    end

    local cam = AssistTab:Section({Title = "Camlock", Opened = true})
    plainToggle(cam, "Camlock", "Camlock", function(v) ex.setCamlock(v) end,
        T("Trava a câmera no inimigo mais próximo e mantém nele; funciona com shiftlock", "Locks the camera onto the nearest enemy and sticks to it; works with shiftlock"), "locate-fixed")
    addSlider(cam, T("Alcance", "Range"), "CamlockRange", 15, 200, 1)
    addSlider(cam, T("Suavização (1 = instantâneo)", "Smoothing (1 = instant)"), "CamlockSmooth", 0.05, 1, 0.05)
    addSlider(cam, T("Antecipação da mira (s)", "Aim lead (s)"), "CamlockLead", 0, 0.3, 0.01)

    local hud = AssistTab:Section({Title = "HUDs", Opened = true})
    plainToggle(hud, "Target HUD", "TargetHUD", function(v) ex.setTargetHUD(v) end, T("Vida, distância, DPS, dano total e combo do alvo", "Target HP, distance, DPS, total damage and combo"), "crosshair")
    plainToggle(hud, "Radar", "Radar", function(v) ex.setRadar(v) end, T("Mini-mapa com inimigos (dummies em amarelo)", "Minimap with enemies (dummies in yellow)"), "radar")
    addSlider(hud, T("Alcance do radar", "Radar range"), "RadarRange", 40, 400, 5)
    plainToggle(hud, "Tracers", "Tracers", function(v) ex.setTracers(v) end, T("Linhas até cada inimigo", "Lines to every enemy"), "eye")
    plainToggle(hud, T("Números de dano", "Damage numbers"), "DamageNumbers", function(v) ex.setDamageNumbers(v) end, nil, "flame")

    local tools = AssistTab:Section({Title = T("Ferramentas", "Tools"), Opened = false})
    plainToggle(tools, T("Modo streamer (esconde nomes)", "Streamer mode (hide names)"), "Streamer", function(v) ex.setStreamer(v) end, nil, "eye-off")
    plainToggle(tools, "Auto Rejoin", "AutoRejoin", function(v) ex.setAutoRejoin(v) end, T("Volta ao jogo sozinho se você cair", "Rejoins automatically if you disconnect"), "refresh-cw")
    plainToggle(tools, T("Botão de pânico na tela", "On-screen panic button"), "PanicButton", function(v) ex.setPanicButton(v) end,
        T("Para tudo e te leva para a zona segura com um toque", "Stops everything and sends you to the safe zone in one tap"), "shield")

    if true then
        local sd = AssistTab:Section({Title = "PREMIUM+", Opened = true})
        plainToggle(sd, "Side Dodge", "SideDodge", function(v) ex.setSideDodge(v) end,
            T("Dá side dash (alterna os lados) ao ser atacado. Precisa de Dash Esquerda/Direita gravados.", "Side dashes (alternating sides) when attacked. Needs Dash Left/Right recorded."), "wind")
        addSlider(sd, T("Intervalo mínimo (s)", "Minimum gap (s)"), "SideDodgeGap", 1, 8, 0.1)
    else
        lockedSection(AssistTab, "Side Dodge", "PREMIUM+")
    end
    if true then
        local tn = AssistTab:Section({Title = "VIP+", Opened = true})
        plainToggle(tn, "Auto Taunt", "AutoTaunt", function(v) ex.setAutoTaunt(v) end,
            T("Toca um emote da sua biblioteca quando um inimigo perto de você morre", "Plays an emote from your library when a nearby enemy dies"), "message-circle")
    else
        lockedSection(AssistTab, "Auto Taunt", "VIP+")
    end
end

-- ===================== Poder (power.lua) =====================

do
    local pw = mods.power
    local LP = Players.LocalPlayer
    local function setList(keys)
        for _, k in ipairs(keys) do
            local t = uiToggles[k]
            if t then pcall(function() t:Set(true) end) end
        end
    end
    local pre = PowerTab:Section({Title = T("Presets (1 toque)", "Presets (1 tap)"), Opened = true})
    pre:Paragraph({
        Title = T("O que fazem", "What they do"),
        Desc = T("Ligam vários recursos de uma vez (só os que sua classe pode usar). Para desligar, use Parar tudo no Início.",
            "Turn several features on at once (only those your class can use). Use Stop everything on Home to turn off."),
    })
    pre:Button({Title = T("Duelo", "Duel"), Icon = "swords", Callback = function()
        setList({"AutoBlock", "AutoBlackFlash", "M1Magnet", "SkillAssist", "DashBoost", "NoKnockback", "PingComp", "DashAssist", "Camlock"})
    end})
    pre:Button({Title = T("Defesa total", "Full defense"), Icon = "shield", Callback = function()
        setList({"AutoBlock", "BlinkDodge", "FaceAttacker", "NoKnockback", "PingComp", "AutoRagdollCancel", "AntiStun"})
    end})
    pre:Button({Title = T("Caçador", "Hunter"), Icon = "crosshair", Callback = function()
        setList({"KillSteal", "M1Magnet", "PunishTP", "AutoBlock", "NoKnockback"})
    end})

    local off = PowerTab:Section({Title = T("Assistentes de ataque", "Attack assists"), Opened = true})
    off:Paragraph({
        Title = T("Importante", "Important"),
        Desc = T("Estes recursos agem na hora em que VOCÊ usa M1, golpe, ult ou dash. Para o hub reconhecer cada ação, grave-as antes na Calibração (M1, Golpe 1-4, Ult, Dash...). Exigem executor com hookmetamethod.",
            "These act the moment YOU use M1, a skill, ult or dash. Record each action first in Calibration (M1, Skill 1-4, Ult, Dash...). Need an executor with hookmetamethod."),
    })
    if true then
        plainToggle(off, "Skill Assist", "SkillAssist", function(v) pw.setSkillAssist(v) end,
            T("Seus golpes 1-4 viram e travam a câmera no inimigo mais próximo", "Skills 1-4 turn you and lock the camera onto the nearest enemy"), "target")
        plainToggle(off, "Ult Assist", "UltAssist", function(v) pw.setUltAssist(v) end,
            T("A ult mira no inimigo mais próximo (trava mais longa)", "Ult aims at the nearest enemy (longer lock)"), "sparkles")
        plainToggle(off, T("Aproximar ao usar golpe", "Close in on skill"), "AssistClose", function() end,
            T("Se o inimigo estiver longe, teleporta para perto antes do golpe", "If the enemy is far, teleports next to them before the skill"), "move")
        addSlider(off, T("Alcance dos assistentes", "Assist range"), "AssistRange", 10, 120, 1)
        plainToggle(off, "M1 Magnet", "M1Magnet", function(v) pw.setM1Magnet(v) end,
            T("Seu M1 nunca erra: cola atrás do inimigo e mira", "Your M1 never misses: snaps behind the enemy and aims"), "magnet")
        addSlider(off, T("Alcance do M1 Magnet", "M1 Magnet range"), "M1MagnetRange", 5, 40, 1)
        plainToggle(off, "Dash Boost", "DashBoost", function(v) pw.setDashBoost(v) end,
            T("Seus dashes vão mais longe (frente, lado e trás)", "Your dashes travel further (front, side, back)"), "chevrons-right")
        addSlider(off, T("Extra dash frente (studs)", "Front dash extra (studs)"), "DashBoostFront", 0, 30, 1)
        addSlider(off, T("Extra dash lado (studs)", "Side dash extra (studs)"), "DashBoostSide", 0, 30, 1)
        addSlider(off, T("Extra dash trás (studs)", "Back dash extra (studs)"), "DashBoostBack", 0, 30, 1)
        plainToggle(off, "Air Combo Lock", "AirLock", function(v) pw.setAirLock(v) end,
            T("Se você e o inimigo estão no ar, acompanha a altura dele", "When you and the enemy are airborne, follows his height"), "feather")
    else
        lockedSection(PowerTab, T("Assistentes de ataque", "Attack assists"), "PREMIUM+")
    end
    plainToggle(off, "M1 Spam", "M1Spam", function(v) pw.setM1Spam(v) end,
        T("M1 em velocidade máxima", "M1 at max speed"), "mouse-pointer-click")
    plainToggle(off, T("M1 Spam só perto de inimigo", "M1 Spam only near enemy"), "M1SpamNear", function() end, nil, nil, CFG.M1SpamNear)
    addSlider(off, T("Intervalo do M1 Spam (s)", "M1 Spam gap (s)"), "M1SpamGap", 0.03, 0.3, 0.01)

    if mods.ultra then
        local ul = mods.ultra
        local nd = PowerTab:Section({Title = T("Dash sem cooldown e anti-status", "No dash cooldown & anti-status"), Opened = true})
        for _, f in ipairs(ul.FEATURES) do
            if f[1] == "Status" then
                plainToggle(nd, T(f[3], f[4]), f[2], function(v) f[5](v) end, f[6], nil, CFG[f[2]])
            end
        end
    end

    local mob = PowerTab:Section({Title = T("Mobile / PC (automático)", "Mobile / PC (automatic)"), Opened = true})
    mob:Paragraph({
        Title = T("Dispositivo detectado: ", "Detected device: ") .. K.PLATFORM,
        Desc = K.IS_MOBILE
            and T("Modo celular: botão flutuante de Camera TP (arraste e toque), dash infinito pelo botão real do jogo, sem teclas.", "Mobile mode: floating Camera TP button (drag and tap), infinite dash through the game's real button, no keys.")
            or T("Modo PC: Camera TP na tecla T, dash infinito pela tecla Q com A/D, teclas Z/X/V nos movesets.", "PC mode: Camera TP on the T key, infinite dash on Q with A/D, Z/X/V keys for movesets."),
    })
    plainToggle(mob, "Camera TP", "CamTP", function(v) pw.setCamTP(v) end,
        K.IS_MOBILE and T("Botão flutuante com a imagem do hub: toque e você teleporta para onde a câmera olha", "Floating button with the hub image: tap to teleport where the camera looks")
            or T("Aperte T para teleportar para onde a câmera olha", "Press T to teleport where the camera looks"), "locate-fixed")
    addSlider(mob, T("Alcance do Camera TP", "Camera TP range"), "CamTPRange", 50, 800, 10)

    if true then
        local adv = PowerTab:Section({Title = T("Combos e invisibilidade", "Combos and invisibility"), Opened = true})
        adv:Toggle({Title = T("Fantasma (invisível para os outros)", "Ghost (invisible to others)"), Icon = "ghost", Default = false,
            Desc = T("Seu corpo vai para uma plataforma embaixo do mapa e a câmera segue um boneco local por cima do mapa. Os outros não veem você e você não consegue bater. Desligue para reaparecer.",
                "Your body moves to a platform under the map and the camera follows a local dummy above it. Others can't see you and you can't hit. Turn off to reappear."),
            Callback = function(v) if K.mods.fun then K.mods.fun.setGhost(v) else K.notify("Fantasma", T("Módulo ausente.", "Module missing."), 3) end end})
        plainToggle(adv, "Slam Lay", "SlamLay", function(v) pw.setSlamLay(v) end,
            T("Depois do seu golpe, se o inimigo cai no chão você deita em cima dele (rosto na cabeça), dá dash e, quando o dash pega, volta ao normal. Precisa do Dash gravado.",
                "After your hit, if the enemy drops to the ground you lie on top of him (face on his head), dash, and when the dash connects you return to normal. Needs Dash recorded."), "layers")
        addSlider(adv, T("Atraso até o dash (s)", "Delay before dash (s)"), "SlamDashDelay", 0.02, 0.5, 0.01)
        plainToggle(adv, "Instant Twisted", "InstantTwisted", function(v) pw.setInstantTwisted(v) end,
            T("Depois de 4 M1 seguidos espera um instante e dá dash para frente sozinho. Precisa do Dash gravado.",
                "After 4 straight M1s waits a moment and dashes forward by itself. Needs Dash recorded."), "zap")
        addSlider(adv, T("M1 seguidos para disparar", "M1s in a row to trigger"), "TwistedHits", 2, 8, 1)
        addSlider(adv, T("Espera antes do dash (s) - original: 0.36 celular / 0.53 mouse", "Wait before dash (s) - original: 0.36 mobile / 0.53 mouse"), "TwistedDelay", 0.05, 1, 0.01)
        addSlider(adv, T("Janela entre M1 (s)", "Window between M1s (s)"), "TwistedWindow", 0.5, 3, 0.1)
        adv:Paragraph({
            Title = T("Sky Ghost (experimental)", "Sky Ghost (experimental)"),
            Desc = T("Seu personagem real fica no alto; você vê um fantasma transparente embaixo (só você) e a câmera fica lá embaixo. Ao usar M1/golpe/ult o personagem desce na hora, o comando é enviado já embaixo (acerta de verdade, sem hitbox maior) e ele sobe de novo. Grave M1 e os golpes na Calibração. Não testado no jogo: depende de como o servidor valida a posição.",
                "Your real character stays high up; you see a transparent ghost below (only you) and the camera stays down there. On M1/skill/ult the character drops instantly, the command is sent while it is down (real hit, no bigger hitbox) and it goes back up. Record M1 and skills in Calibration. Untested in game: depends on how the server validates position."),
        })
        plainToggle(adv, "Sky Ghost", "SkyGhost", function(v) pw.setSkyGhost(v) end, nil, "ghost")
        addSlider(adv, T("Altura (studs)", "Height (studs)"), "SkyHeight", 20, 150, 5)
        addSlider(adv, T("Tempo embaixo após o golpe (s)", "Time down after hit (s)"), "SkyHold", 0.15, 1, 0.05)
    end

    local def = PowerTab:Section({Title = T("Defesa", "Defense"), Opened = true})
    plainToggle(def, T("Bloquear habilidades inimigas (golpes longos)", "Block enemy skills (long moves)"), "SkillBlock", function() end,
        T("Para golpes/habilidades longos, segura o block do início ao fim da animação", "For long moves/skills, holds block from start to end of the animation"), "shield-alert", CFG.SkillBlock)
    addSlider(def, T("Alcance para bloquear habilidades", "Skill block range"), "SkillBlockRange", 12, 60, 1)
    addSlider(def, T("Pausa dos TPs ao usar golpe (s)", "TP pause when using a move (s)"), "ActionPause", 0.1, 1.2, 0.05)
    plainToggle(def, T("Compensar ping no Perfect Block", "Ping compensation (Perfect Block)"), "PingComp", function() end,
        T("Aperta o block mais cedo pela metade do seu ping", "Presses block earlier by half your ping"), "wifi")
    plainToggle(def, "Always Block", "AlwaysBlock", function(v) pw.setAlwaysBlock(v) end,
        T("Mantém o block aberto perto de inimigos (reabre entre ciclos)", "Keeps block up near enemies (reopens between cycles)"), "shield-check")
    addSlider(def, T("Alcance do Always Block", "Always Block range"), "AlwaysBlockRange", 8, 80, 1)
    plainToggle(def, "No Knockback", "NoKnockback", function(v) pw.setNoKnockback(v) end,
        T("Corta a velocidade quando você é lançado/ragdoll", "Cuts your velocity when launched/ragdolled"), "anchor")
    plainToggle(def, "Auto Face Attacker", "FaceAttacker", function(v) pw.setFaceAttacker(v) end,
        T("Vira para quem está te atacando", "Turns to whoever is attacking you"), "refresh-cw")
    if true then
        plainToggle(def, "Blink Dodge", "BlinkDodge", function(v) pw.setBlinkDodge(v) end,
            T("Teleporta de lado no instante do golpe inimigo (sem dash)", "Teleports sideways at the instant of the enemy hit (no dash)"), "zap")
        addSlider(def, T("Distância do blink (studs)", "Blink distance (studs)"), "BlinkDist", 4, 16, 1)
        addSlider(def, T("Intervalo mínimo do blink (s)", "Blink minimum gap (s)"), "BlinkGap", 0.3, 3, 0.1)
        plainToggle(def, "Punish TP", "PunishTP", function(v) pw.setPunishTP(v) end,
            T("Quando o golpe do inimigo termina, vai atrás dele e dá 3 M1", "When the enemy attack ends, goes behind him and hits 3x M1"), "swords")
    end

    if true then
        local ag = PowerTab:Section({Title = T("Agressivo (PREMIUM+)", "Aggressive (PREMIUM+)"), Opened = true})
        plainToggle(ag, "Hit & Run", "HitAndRun", function(v) pw.setHitAndRun(v) end,
            T("Aparece atrás, M1, dash para trás e repete. Precisa do Dash gravado.", "Appears behind, M1, dashes back and repeats. Needs Dash recorded."), "repeat")
        addSlider(ag, T("Espera após o M1 (s)", "Wait after M1 (s)"), "HitRunHit", 0.1, 0.8, 0.02)
        addSlider(ag, T("Espera após o dash (s)", "Wait after dash (s)"), "HitRunBack", 0.2, 2, 0.05)
        plainToggle(ag, "Fling Aura", "FlingAura", function(v) pw.setFlingAura(v) end,
            T("Arremessa quem chegar perto (só alvos de classe menor que a sua)", "Flings anyone who gets close (only targets of a lower class)"), "tornado")
        addSlider(ag, T("Alcance do Fling Aura", "Fling Aura range"), "FlingAuraRange", 6, 40, 1)
        local sel
        local function names()
            local out = {}
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then table.insert(out, p.Name) end end
            if #out == 0 then out = {"(ninguém)"} end
            return out
        end
        local dd = ag:Dropdown({Title = T("Jogador para Loop TP", "Player for Loop TP"), Values = names(),
            Callback = function(v) sel = v end})
        ag:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function()
            pcall(function() dd:Refresh(names()) end)
        end})
        local front = false
        ag:Toggle({Title = T("Loop TP pela frente (padrão: atrás)", "Loop TP in front (default: behind)"), Value = false,
            Callback = function(v) front = v end})
        local ltp = ag:Toggle({Title = "Loop TP", Value = false, Desc = T("Fica colado no jogador escolhido", "Stays glued to the chosen player"),
            Callback = function(v)
                CFG.LoopTP = v
                if v and not sel then K.notify("Loop TP", T("Escolha um jogador.", "Pick a player."), 3) end
                pw.loopTP(sel, front and "front" or "behind", v and sel ~= nil)
            end})
        uiToggles.LoopTP = ltp
    end
    if true then
        local ks = PowerTab:Section({Title = "VIP+", Opened = true})
        plainToggle(ks, "Kill Steal", "KillSteal", function(v) pw.setKillSteal(v) end,
            T("Vai terminar jogadores com pouca vida, em qualquer lugar do mapa", "Goes to finish low-HP players anywhere on the map"), "skull")
        addSlider(ks, T("Vida máxima do alvo (%)", "Max target HP (%)"), "KillStealPct", 0.05, 0.6, 0.01)
    end

    local ut = PowerTab:Section({Title = T("Utilidades", "Utilities"), Opened = true})
    plainToggle(ut, "Air Walk", "AirWalk", function(v) pw.setAirWalk(v) end,
        T("Plataforma invisível sob seus pés (local)", "Invisible platform under your feet (local)"), "cloud")
    ut:Button({Title = T("Air Walk: subir", "Air Walk: up"), Icon = "arrow-up", Callback = function() pw.airWalkShift(4) end})
    ut:Button({Title = T("Air Walk: descer", "Air Walk: down"), Icon = "arrow-down", Callback = function() pw.airWalkShift(-4) end})
    plainToggle(ut, T("Gravidade lunar", "Moon gravity"), "MoonGravity", function(v) pw.setMoonGravity(v) end,
        T("Reduz a gravidade (local)", "Lowers gravity (local)"), "moon")
    addSlider(ut, T("Valor da gravidade", "Gravity value"), "GravityValue", 20, 190, 1, function()
        if CFG.MoonGravity then pw.setMoonGravity(true) end
    end)
    plainToggle(ut, T("Painel de botões (celular)", "Button pad (mobile)"), "Pad", function(v) pw.setPad(v) end,
        T("Painel arrastável com M1, Block, Dash, golpes, ult e suas techs gravadas", "Draggable pad with M1, Block, Dash, skills, ult and your recorded techs"), "layout-grid")

    local more = PowerTab:Section({Title = T("Mais ferramentas", "More tools"), Opened = false})
    do
        local msel
        local function pnames()
            local out = {}
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then table.insert(out, p.Name) end end
            table.sort(out)
            if #out == 0 then out = {"(ninguém)"} end
            return out
        end
        local pd = more:Dropdown({Title = T("Jogador", "Player"), Values = pnames(), Callback = function(v) msel = v end})
        more:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function()
            pcall(function() pd:Refresh(pnames()) end)
        end})
        more:Button({Title = T("Assistir jogador", "Spectate player"), Icon = "eye", Callback = function() pw.spectate(msel) end})
        more:Button({Title = T("Parar de assistir", "Stop spectating"), Icon = "eye-off", Callback = function() pw.spectate(nil) end})
        plainToggle(more, T("Seguir jogador (andando)", "Follow player (walking)"), "Follow", function(v)
            if v and not msel then K.notify("Seguir", T("Escolha um jogador.", "Pick a player."), 3) end
            pw.follow(msel, v and msel ~= nil)
        end, nil, "footprints")
        plainToggle(more, T("HUD de kills/mortes", "Kills/deaths HUD"), "StatsHUD", function(v) pw.setStatsHUD(v) end,
            T("Conta mortes de inimigos perto de você e suas mortes", "Counts enemy deaths near you and your own deaths"), "chart-column")
        more:Button({Title = "Server Hop", Icon = "shuffle", Callback = function() pw.serverHop() end})
        more:Button({Title = "Rejoin", Icon = "refresh-cw", Callback = function() pw.rejoin() end})
    end

    local wl = PowerTab:Section({Title = "Whitelist", Opened = false})
    wl:Paragraph({
        Title = T("Amigos protegidos", "Protected friends"),
        Desc = T("Quem estiver na lista nunca é alvo de nenhum recurso de combate do hub (auto farm, kill, magnet...). Separe nomes por vírgula.",
            "Anyone on the list is never targeted by any combat feature of the hub (auto farm, kill, magnet...). Separate names with commas."),
    })
    wl:Input({Title = T("Nomes", "Names"), Value = CFG.WhitelistCsv or "", Placeholder = T("amigo1, amigo2", "friend1, friend2"),
        Callback = function(v) CFG.WhitelistCsv = tostring(v or "") end})
    plainToggle(wl, T("Proteger meus amigos do Roblox", "Protect my Roblox friends"), "WhitelistFriends", function() end, nil, "users", CFG.WhitelistFriends)
end

-- ===================== Proteção (shield.lua) =====================

do
    local sh = mods.shield
    local s1 = ShieldTab:Section({Title = T("Proteções do cliente", "Client protections"), Opened = true})
    s1:Paragraph({
        Title = T("Importante", "Important"),
        Desc = T("Essas proteções reduzem o que o jogo consegue ver ou fazer com você, mas não são garantia contra detecção.",
            "These protections reduce what the game can see or do to you, but they are not a guarantee against detection."),
    })
    plainToggle(s1, "Anti-Kick", "AntiKick", function(v) sh.setAntiKick(v) end,
        T("Bloqueia o kick vindo do jogo (precisa de hookmetamethod)", "Blocks game-side kicks (needs hookmetamethod)"), "shield-off", CFG.AntiKick)
    plainToggle(s1, T("Nomes aleatórios nas janelas", "Random window names"), "RandomNames", function(v) sh.setRandomNames(v) end,
        T("Troca os nomes das janelas do hub por texto aleatório", "Replaces hub window names with random text"), "shuffle", CFG.RandomNames)
    local s2 = ShieldTab:Section({Title = "Staff", Opened = true})
    plainToggle(s2, T("Alerta de staff", "Staff alert"), "StaffAlert", function(v) sh.setStaffAlert(v) end,
        T("Avisa quando entra alguém com rank alto no grupo do jogo ou com nome da sua lista", "Warns when someone with a high group rank or a name on your list joins"), "bell")
    plainToggle(s2, T("Trocar de servidor ao detectar staff", "Server hop on staff"), "StaffLeave", function() end, nil, "log-out", CFG.StaffLeave)
    s2:Input({Title = T("Nomes de staff conhecidos", "Known staff names"), Value = CFG.StaffNames or "", Placeholder = T("nome1, nome2", "name1, name2"),
        Callback = function(v) CFG.StaffNames = tostring(v or "") end})
    addSlider(s2, T("Rank mínimo no grupo", "Minimum group rank"), "StaffRank", 2, 255, 1)
    local s3 = ShieldTab:Section({Title = T("Extras", "Extras"), Opened = true})
    plainToggle(s3, T("Som de kill", "Kill sound"), "KillSound", function(v) sh.setKillSound(v) end,
        T("Toca um som quando um inimigo morre perto de você", "Plays a sound when an enemy dies near you"), "volume-2")
end

-- ===================== Movesets =====================


-- ===================== Arena (hitbox, Hit Farm, anti-lag, punidores, trajetória) =====================
if mods.arena then
    local ar = mods.arena
    local groups, order = {}, {}
    for _, f in ipairs(ar.FEATURES) do
        local g = f[1]
        if not (g == "Trajetória" and not (K.getUIClass() == "ADMIN" or K.getUIClass() == "EXECUTOR")) then
            if not groups[g] then groups[g] = {} table.insert(order, g) end
            table.insert(groups[g], f)
        end
    end
    local fs = ArenaTab:Section({Title = T("Hit Farm (Suiryu / qualquer personagem)", "Hit Farm (Suiryu / any character)"), Opened = true})
    fs:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Teleporta você para uma plataforma bem alta, dá a hitbox gigante em todo mundo e fica dando M1/skills; tenta a ult de tempos em tempos (o servidor ignora se não estiver pronta). Mostra tempo, mortes vistas e permite trocar de servidor. A hitbox máxima do Roblox é 2048 studs, então o alcance é de uns 1000 studs; se o servidor usa streaming, quem está longe nem existe no seu cliente. Não testado no jogo.",
            "Teleports you to a high platform, gives everyone a giant hitbox and spams M1/skills; tries the ult every few seconds (server ignores it if not ready). Shows time, deaths seen and lets you hop servers. Roblox max part size is 2048 studs so reach is about 1000 studs; with streaming enabled far players do not exist on your client. Untested in-game."),
    })
    fs:Input({Title = T("Nome da ferramenta da ult (opcional)", "Ult tool name (optional)"), Placeholder = T("ex.: nome exato do golpe", "e.g. exact move name"), Callback = function(v) CFG.A_FarmUltName = tostring(v or "") end})
    plainToggle(fs, T("Trocar de servidor automaticamente", "Auto server hop"), "A_FarmHop", function() end, T("Troca após o tempo definido ou se tiver poucos inimigos e retoma o farm sozinho.", "Hops after the set time or when few enemies and resumes the farm."), nil, CFG.A_FarmHop)
    plainToggle(fs, T("Usar M1", "Use M1"), "A_FarmM1", function() end, nil, nil, CFG.A_FarmM1)
    plainToggle(fs, T("Usar skills 1-4", "Use skills 1-4"), "A_FarmSkills", function() end, nil, nil, CFG.A_FarmSkills)
    fs:Button({Title = T("Iniciar Hit Farm", "Start Hit Farm"), Icon = "play", Callback = function()
        pcall(function() Window:Close() end)
        ar.farmStart()
    end})
    fs:Button({Title = T("Parar Hit Farm", "Stop Hit Farm"), Icon = "square", Callback = function() ar.farmStop(true) end})
    for _, g in ipairs(order) do
        local sec = ArenaTab:Section({Title = g, Opened = true})
        for _, f in ipairs(groups[g]) do
            plainToggle(sec, T(f[3], f[4]), f[2], function(v) f[5](v) end, f[6], nil, CFG[f[2]])
        end
        if g == "Desempenho" then
            sec:Dropdown({Title = T("Nível do anti-lag", "Anti-lag level"), Values = {"1", "2", "3"}, Value = tostring(CFG.A_AntiLagLevel or 2),
                Callback = function(v)
                    CFG.A_AntiLagLevel = tonumber(v) or 2
                    if CFG.A_AntiLag then ar.setAntiLag(true) end
                end})
        end
    end
    if mods.autos then
        local au = mods.autos
        local asec = TechTab:Section({Title = T("Automatismos de golpe", "Move automations"), Opened = true})
        for _, f in ipairs(au.FEATURES) do
            plainToggle(asec, T(f[2], f[3]), f[1], function(v) f[4](v) end, f[5], nil, CFG[f[1]])
        end
        asec:Input({Title = T("Upper Grasp: nome da ferramenta", "Upper Grasp: tool name"), Placeholder = CFG.AU_GraspTool or "", Callback = function(v) if tostring(v or "") ~= "" then CFG.AU_GraspTool = tostring(v) end end})
        asec:Paragraph({Title = T("Gatilhos", "Triggers"), Desc = T("Cada automatismo abre um mini painel ao ligar. Se um não disparar, use 'Aprender gatilho' e faça o golpe uma vez.", "Each automation opens a mini panel when enabled. If one does not fire, use 'Learn trigger' and do the move once.")})
        for _, kd in ipairs({{"surf", "Hunter Surf"}, {"dunk", "Lethal Dunk"}, {"grasp", "Upper Grasp"}, {"clip", "DashClip"}}) do
            asec:Button({Title = T("Aprender gatilho: ", "Learn trigger: ") .. kd[2], Icon = "target", Callback = function() au.learn(kd[1]) end})
        end
        task.defer(function() pcall(au.reapply) end)
    end
    if mods.utech then
        local ut = mods.utech
        local usec = TechTab:Section({Title = T("Techs de uppercut / lethal / twisted", "Uppercut / lethal / twisted techs"), Opened = true})
        usec:Paragraph({Title = T("Como funciona", "How it works"), Desc = T(
            "Cada tech reage à sua animação (uppercut calibrado, Lethal Whirlwind ou Twisted M1-4): espera, dá dash, pula, vira ou segue a câmera no alvo e pode colar no inimigo. Só a primeira tech ligada daquele gatilho roda. Calibre seu uppercut em Calibração. Os tempos iniciais podem precisar de ajuste.",
            "Each tech reacts to your animation (calibrated uppercut, Lethal Whirlwind or Twisted M4): waits, dashes, jumps, turns or follows the camera on the target and can stick to the enemy. Only the first enabled tech per trigger runs. Calibrate your uppercut first. Starting timings may need tuning.")})
        for _, f in ipairs(ut.FEATURES) do
            plainToggle(usec, T(f[2], f[3]), f[1], function(v) f[4](v) end, f[5], nil, CFG[f[1]])
        end
        usec:Paragraph({Title = T("Ajuste", "Tuning"), Desc = T("Ao ligar uma tech abre um mini painel na tela com todos os tempos e o alcance. Arraste o painel; feche com ×.", "Turning a tech on opens an on-screen mini panel with all timings and range. Drag the panel; close it with ×.")})
        task.defer(function() pcall(ut.reapply) end)
    end
    local tps = ArenaTab:Section({Title = T("Teleporte para jogador", "Teleport to player"), Opened = false})
    local tpName
    local function plist()
        local l = {}
        for _, pl in ipairs(K.Services.Players:GetPlayers()) do if pl ~= K.LP then l[#l + 1] = pl.Name end end
        return l
    end
    local tpDD = tps:Dropdown({Title = T("Jogador", "Player"), Values = plist(), Callback = function(v) tpName = v end})
    tps:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function() pcall(function() tpDD:Refresh(plist()) end) end})
    tps:Button({Title = T("Teleportar", "Teleport"), Icon = "navigation", Callback = function()
        local pl = tpName and K.Services.Players:FindFirstChild(tpName)
        local r, mr = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart"), K.getRoot()
        if r and mr then mr.CFrame = r.CFrame * CFrame.new(0, 0, 3) else K.notify("TP", T("Jogador não encontrado.", "Player not found."), 3) end
    end})
    local sl = ArenaTab:Section({Title = T("Ajustes", "Tuning"), Opened = false})
    for _, d in ipairs(ar.SLIDERS) do addSlider(sl, T(d[2], d[3]), d[1], d[4], d[5], d[6]) end
    sl:Input({Title = T("IDs extras de animação de ult inimiga (separe por vírgula)", "Extra enemy ult anim IDs (comma separated)"), Placeholder = "123456, 789012", Callback = function(v) CFG.A_UltIds = tostring(v or "") end})
    if K.getUIClass() == "ADMIN" or K.getUIClass() == "EXECUTOR" then
        sl:Button({Title = T("Limpar linhas de trajetória", "Clear trajectory lines"), Icon = "eraser", Callback = ar.clearPaths})
        plainToggle(sl, T("Rastro sempre (não só durante techs)", "Always trail (not only during techs)"), "A_TrailAlways", function() end, nil, nil, CFG.A_TrailAlways)
    end
    task.defer(function() pcall(ar.reapply) end)
end

-- ===================== Motor de movesets próprio =====================
if MoveSetTab ~= NULL and mods.swapset then
    local sw = mods.swapset
    local ss = MoveSetTab:Section({Title = T("Meu moveset (troca de animações)", "My moveset (animation swap)"), Opened = false})
    ss:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Você cria regras: quando SEU personagem tocar a animação-gatilho, o motor para ela e toca outra no lugar (a partir do tempo e velocidade que escolher), com efeitos locais opcionais: partículas nos braços, texto, som e empurrão. É só visual para você: dano e cooldown continuam os do golpe original. Use o 'Modo aprender' para descobrir o ID da animação de cada golpe e cole em Gatilho. O ID da animação nova precisa ser de uma animação pública que o jogo consiga carregar.",
            "Create rules: when YOUR character plays the trigger animation, the engine stops it and plays another in its place (from the time and speed you pick), with optional local effects: arm particles, text, sound and push. It is visual for you only: damage and cooldown stay those of the original move. Use Learn mode to find each move's animation ID and paste it in Trigger. The new animation ID must be a public animation the game can load."),
    })
    for _, f in ipairs(sw.FEATURES) do
        plainToggle(ss, T(f[2], f[3]), f[1], function(v) f[4](v) end, f[5], nil, CFG[f[1]])
    end
    ss:Dropdown(K.trDD({Title = T("Cor da barra de vida", "Health bar color"), Values = sw.COLOR_NAMES, Value = CFG.SW_HPColor or "azul", Callback = function(v) CFG.SW_HPColor = v end}))
    ss:Input({Title = T("Título da barra de vida", "Health bar title"), Placeholder = CFG.SW_HPText or "Limitless", Callback = function(v) CFG.SW_HPText = tostring(v or "") end})
    local packSel = "Gojo"
    ss:Dropdown(K.trDD({Title = T("Pacote pronto", "Ready pack"), Values = sw.packNames(), Value = "Gojo", Callback = function(v) packSel = v end}))
    ss:Button({Title = T("Instalar pacote (liga o motor e renomeia a hotbar)", "Install pack (enables engine, renames hotbar)"), Icon = "wand-sparkles", Callback = function()
        local ok = sw.installPack(packSel)
        pcall(function() uiToggles.SW_On:Set(true) end)
        K.notify("Moveset", ok and (packSel .. T(" instalado. Dê os golpes para ver as trocas.", " installed. Use your moves to see the swaps.")) or T("Pacote não encontrado.", "Pack not found."), 5)
    end})
    local form = {name = "minha regra", trigger = "", replace = "", start = 0, speed = 1, dur = 0, text = "", color = "nenhum", sound = "", push = 0, pushDur = 0.5, hold = 0, killOthers = true}
    local inputs = {}
    local function num(k) return function(v) form[k] = tonumber(v) or 0 end end
    local function field(key, title, ph, numeric)
        inputs[key] = ss:Input({Title = title, Placeholder = ph, Callback = numeric and num(key) or function(v) form[key] = tostring(v or "") end})
    end
    field("name", T("Nome da regra", "Rule name"), "minha regra")
    field("trigger", T("Gatilho: ID da animação original", "Trigger: original animation ID"), "10469643643")
    field("replace", T("ID da animação nova (opcional)", "New animation ID (optional)"), "13294471966")
    field("start", T("Começar em (segundos)", "Start at (seconds)"), "0", true)
    field("speed", T("Velocidade", "Speed"), "1", true)
    field("dur", T("Parar após (s, 0 = até o fim)", "Stop after (s, 0 = natural end)"), "0", true)
    field("text", T("Texto sobre a cabeça (opcional)", "Overhead text (optional)"), "")
    field("sound", T("ID de som (opcional)", "Sound ID (optional)"), "")
    field("push", T("Empurrão para frente (studs)", "Forward push (studs)"), "0", true)
    field("pushDur", T("Duração do empurrão (s)", "Push duration (s)"), "0.5", true)
    field("hold", T("Ficar parado (s)", "Stand still (s)"), "0", true)
    ss:Dropdown(K.trDD({Title = T("Cor das partículas", "Particle color"), Values = sw.COLOR_NAMES, Value = "nenhum", Callback = function(v) form.color = v end}))
    plainToggle(ss, T("Parar as outras animações de ação", "Stop other action animations"), nil, function(v) form.killOthers = v end, nil, nil, true)
    ss:Button({Title = T("Usar último ID visto como gatilho", "Use last seen ID as trigger"), Icon = "target", Callback = function()
        local id = sw.lastLearned()
        if not id then K.notify("Moveset", T("Ligue o modo aprender e dê um golpe.", "Enable learn mode and attack."), 4) return end
        form.trigger = id
        pcall(function() inputs.trigger:Set(id) end)
        K.notify("Moveset", T("Gatilho: ", "Trigger: ") .. id, 3)
    end})
    local presetNames = {}
    for n in pairs(sw.PRESETS) do presetNames[#presetNames + 1] = n end
    table.sort(presetNames)
    ss:Dropdown(K.trDD({Title = T("Carregar modelo no formulário", "Load template into form"), Values = presetNames, Callback = function(v)
        local pr = sw.PRESETS[v]
        if not pr then return end
        for k, val in pairs(pr) do form[k] = val end
        for k, box in pairs(inputs) do pcall(function() box:Set(tostring(form[k] or "")) end) end
        K.notify("Moveset", T("Modelo carregado (confira antes de salvar).", "Template loaded (review before saving)."), 4)
    end}))
    ss:Button({Title = T("Salvar regra", "Save rule"), Icon = "save", Callback = function()
        local ok, err = sw.addRule(form)
        K.notify("Moveset", ok and T("Regra salva.", "Rule saved.") or tostring(err), 4)
    end})
    ss:Button({Title = T("Listar regras", "List rules"), Icon = "list", Callback = function()
        local l = sw.listNames()
        K.notify("Regras", #l > 0 and table.concat(l, ", ") or T("Nenhuma.", "None."), 6)
    end})
    ss:Button({Title = T("Apagar regra (nome acima)", "Delete rule (name above)"), Icon = "trash-2", Callback = function()
        K.notify("Moveset", sw.removeRule(form.name) and T("Apagada.", "Deleted.") or T("Não achei essa regra.", "Rule not found."), 3)
    end})
    local nm = sw.getNames()
    local hn = MoveSetTab:Section({Title = T("Nomes na hotbar (1-4)", "Hotbar names (1-4)"), Opened = false})
    local newNames = {nm[1] or "", nm[2] or "", nm[3] or "", nm[4] or ""}
    for i = 1, 4 do
        hn:Input({Title = T("Nome do slot ", "Slot name ") .. i, Placeholder = newNames[i] ~= "" and newNames[i] or "", Callback = function(v) newNames[i] = tostring(v or "") end})
    end
    hn:Button({Title = T("Aplicar nomes", "Apply names"), Icon = "check", Callback = function() sw.setNames(newNames) end})
    task.defer(function() pcall(sw.reapply) end)
end


-- ===================== Buscar funções =====================

-- ===================== Delta (assistente) =====================
if mods.delta then
    local dl = mods.delta
    local sec = DeltaTab:Section({Title = T("Delta, sua assistente", "Delta, your assistant"), Opened = true})
    sec:Paragraph({
        Title = "Delta",
        Desc = T("Oi, eu sou a Delta. Posso procurar scripts (só mostro os links), achar funções do hub, dar dicas de lag, block, techs, hitbox, farm e moveset, e dizer seu status. Escreva abaixo.",
            "Hi, I am Delta. I can look up scripts (links only), find hub functions, give tips on lag, block, techs, hitbox, farm and movesets, and show your status. Type below."),
        Image = "rbxthumb://type=Asset&id=132532131563553&w=420&h=420",
        ImageSize = 120,
    })
    plainToggle(sec, T("Delta ligada", "Delta enabled"), "DeltaOn", function(v) dl.setOn(v) end, nil, "sparkles", CFG.DeltaOn ~= false)
    local logP = sec:Paragraph({Title = T("Conversa", "Chat"), Desc = "-"})
    local log = {}
    local function push(line)
        log[#log + 1] = line
        while #log > 8 do table.remove(log, 1) end
        setDesc(logP, table.concat(log, "\n"))
    end
    local function ask(txt)
        push(T("Você: ", "You: ") .. txt)
        dl.ask(txt, function(reply) push("Delta: " .. reply) end)
    end
    sec:Input({Title = T("Pergunte à Delta", "Ask Delta"), Placeholder = "procure script tsb", Callback = function(v)
        v = tostring(v or "")
        if v ~= "" then ask(v) end
    end})
    local qs = DeltaTab:Section({Title = T("Atalhos", "Shortcuts"), Opened = false})
    for _, q in ipairs({"status", "como reduzir lag", "procure script the strongest battlegrounds", "dica de block", "ajuda"}) do
        qs:Button({Title = q, Callback = function() ask(q) end})
    end
end


-- ===================== Arcade =====================
if mods.arcade then
    local ac = mods.arcade
    local s1 = ArcTab:Section({Title = T("Leitura de luta e conforto", "Fight reading and comfort"), Opened = true})
    for _, f in ipairs(ac.FEATURES) do
        plainToggle(s1, T(f[2], f[3]), f[1], function(v) f[4](v) end, f[5], nil, CFG[f[1]])
    end
    s1:Input({Title = T("Mensagem do Auto-GG", "Auto-GG message"), Placeholder = CFG.AR_GGText or "gg", Callback = function(v) CFG.AR_GGText = tostring(v or "gg") end})
    local s2 = ArcTab:Section({Title = T("Botões de tech na tela (celular)", "On-screen tech buttons (mobile)"), Opened = true})
    s2:Paragraph({Title = T("Como funciona", "How it works"), Desc = T(
        "Escolha uma tech da biblioteca e toque em Adicionar: aparece um botão arrastável na tela que executa a tech com um toque. Ficam salvos.",
        "Pick a library tech and tap Add: a draggable on-screen button appears that runs the tech with one tap. They are saved.")})
    local pick
    local names = mods.techlib and mods.techlib.search("") or {}
    s2:Dropdown({Title = T("Tech", "Tech"), Values = names, Callback = function(v) pick = v end})
    s2:Button({Title = T("Adicionar botão", "Add button"), Icon = "plus", Callback = function()
        if pick and ac.addTechBtn(pick) then K.notify("Arcade", T("Botão criado: ", "Button created: ") .. pick, 3)
        else K.notify("Arcade", T("Escolha uma tech (ou ela já tem botão).", "Pick a tech (or it already has a button)."), 3) end
    end})
    s2:Button({Title = T("Remover botão", "Remove button"), Icon = "minus", Callback = function()
        K.notify("Arcade", (pick and ac.removeTechBtn(pick)) and T("Removido.", "Removed.") or T("Nada para remover.", "Nothing to remove."), 3)
    end})
    s2:Button({Title = T("Ver botões criados", "List buttons"), Icon = "list", Callback = function()
        local l = ac.listTechBtns()
        K.notify("Arcade", #l > 0 and table.concat(l, ", ") or T("Nenhum.", "None."), 6)
    end})
    local s3 = ArcTab:Section({Title = T("Ajustes", "Tuning"), Opened = false})
    for _, d in ipairs(ac.SLIDERS) do addSlider(s3, T(d[2], d[3]), d[1], d[4], d[5], d[6]) end
    task.defer(function() pcall(ac.reapply) end)
end

-- ===================== Troll =====================

if K.canUseUI("PREMIUM") then
    local tr = mods.troll
    local selected
    local TS = TrollTab:Section({Title = T("Alvo (PREMIUM+)", "Target (PREMIUM+)"), Opened = true})
    local function trollNames()
        local out = {}
        for _, p in ipairs(tr.getTrollablePlayers()) do table.insert(out, p.Name) end
        table.sort(out)
        if #out == 0 then out = {"(nenhum alvo permitido)"} end
        return out
    end
    local lastKey = ""
    local dropdown = TS:Dropdown({
        Title = T("Jogador", "Player"), Values = trollNames(),
        Callback = function(v) selected = Players:FindFirstChild(v) end,
    })
    local function refreshTargets(force)
        local names = trollNames()
        local key = table.concat(names, "|")
        if key == lastKey and not force then return end
        lastKey = key
        pcall(function() dropdown:Refresh(names) end)
        if selected and not table.find(names, selected.Name) then selected = nil end
    end
    lastKey = table.concat(trollNames(), "|")
    TS:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function() refreshTargets(true) end})
    Players.PlayerAdded:Connect(function() task.delay(1, refreshTargets) end)
    Players.PlayerRemoving:Connect(function() task.delay(0.3, refreshTargets) end)
    task.spawn(function()
        while Window and task.wait(5) do refreshTargets() end
    end)
    TS:Paragraph({
        Title = T("Quem aparece aqui", "Who shows up here"),
        Desc = T("Só jogadores de classe estritamente menor que a sua (detectada por mensagem; sem detecção = FREE).", "Only players of a strictly lower class than yours (detected by message; no detection = FREE)."),
    })

    local act = TrollTab:Section({Title = T("Ações", "Actions"), Opened = true})
    local function need(fn)
        return function()
            if not selected then K.notify("Troll", "Selecione um alvo.", 3) return end
            fn(selected)
        end
    end
    act:Button({Title = "Fling", Icon = "tornado", Callback = need(tr.flingPlayer)})
    act:Button({Title = T("Lançar para cima", "Launch upward"), Icon = "rocket", Callback = need(tr.flingUp)})
    plainToggle(act, "Loop fling", nil, function(v)
        if not selected then K.notify("Troll", "Selecione um alvo.", 3) return end
        tr.loopFling(selected, v)
    end, "Repete o fling até o alvo morrer ou sair", "repeat")
    act:Button({Title = T("Fling em todos os permitidos", "Fling everyone allowed"), Icon = "wind", Callback = function() tr.flingAll() end})
    plainToggle(act, "Orbitar o alvo", nil, function(v)
        if not selected then K.notify("Troll", "Selecione um alvo.", 3) return end
        tr.orbitPlayer(selected, v)
    end, nil, "rotate-cw")
    plainToggle(act, "Sentar na cabeça", nil, function(v)
        if not selected then K.notify("Troll", "Selecione um alvo.", 3) return end
        tr.sitOnHead(selected, v)
    end, nil, "arrow-up")
    act:Button({Title = T("Observar o alvo", "Spectate target"), Icon = "eye", Callback = need(function(p)
        if not mods.movement.spectate(p) then K.notify("Troll", "Alvo sem personagem.", 3) end
    end)})
    act:Button({Title = T("Parar de observar", "Stop spectating"), Icon = "undo", Callback = function() mods.movement.stopSpectate() end})
    act:Button({Title = T("Teleportar até o alvo", "Teleport to target"), Icon = "map-pin", Callback = need(mods.movement.tpToPlayer)})
    act:Button({Title = T("Parar tudo (troll)", "Stop everything (troll)"), Icon = "circle-stop", Callback = function() tr.stopAll() end})
else
    lockedSection(TrollTab, "Troll", "PREMIUM+")
end


-- ===================== Premium =====================

if K.canUseUI("PREMIUM") then
    local v3p = mods.v3
    local rd = PremTab:Section({Title = T("Radar de combate", "Combat radar"), Opened = true})
    plainToggle(rd, T("Radar de inimigos", "Enemy radar"), "V3_Radar", function(v) if v3p then v3p.setRadar(v) end end,
        T("Círculo na tela com todos os jogadores em volta (gira com a câmera) e um painel do mais próximo com nome, distância e vida. Vermelho = perto.", "On-screen circle with every player around you (rotates with the camera) and a panel for the nearest one with name, distance and health. Red = close."), "crosshair")
    addSlider(rd, T("Alcance do radar", "Radar range"), "V3_RadarRange", 40, 400, 10)
    addSlider(rd, T("Tamanho do radar (aplica ao religar)", "Radar size (applies on re-enable)"), "V3_RadarSize", 100, 260, 10)

    local wp = PremTab:Section({Title = T("Pontos salvos", "Saved spots"), Opened = true})
    local wpName, wpSel = "", nil
    local wpDrop = wp:Dropdown({Title = T("Ponto", "Spot"), Values = v3p and v3p.wpNames() or {}, Callback = function(v) wpSel = v end})
    local function wpRefresh() if v3p then pcall(function() wpDrop:Refresh(v3p.wpNames()) end) end end
    wp:Input({Title = T("Nome do ponto novo", "New spot name"), Placeholder = "ex: meio", Callback = function(v) wpName = tostring(v or "") end})
    wp:Button({Title = T("Salvar onde estou", "Save my position"), Icon = "map-pin", Callback = function()
        if v3p and v3p.wpSave(wpName) then wpRefresh() K.notify("Premium", T("Ponto salvo.", "Spot saved."), 3)
        else K.notify("Premium", T("Escreva um nome e esteja com personagem vivo.", "Type a name and have a living character."), 4) end
    end})
    wp:Button({Title = T("Ir até o ponto", "Go to spot"), Icon = "chevrons-right", Callback = function()
        if not (v3p and wpSel and v3p.wpGo(wpSel)) then K.notify("Premium", T("Escolha um ponto.", "Pick a spot."), 3) end
    end})
    wp:Button({Title = T("Apagar o ponto", "Delete spot"), Icon = "x", Callback = function()
        if v3p and wpSel then v3p.wpDelete(wpSel) wpSel = nil wpRefresh() end
    end})

else
    lockedSection(PremTab, "Premium", "PREMIUM+")
end


-- ===================== Movimento =====================

do
    local mv = mods.movement
    local sec = MoveTab:Section({Title = T("Movimento", "Movement"), Opened = true})
    plainToggle(sec, "Speed", "SpeedOn", function() mv.applySpeed() end, nil, "zap")
    addSlider(sec, "Velocidade", "Speed", 16, 200, 1)
    plainToggle(sec, "Speed por CFrame (não reseta)", "SpeedCFrame", function() if CFG.SpeedOn then mv.applySpeed() end end,
        "O jogo reseta o WalkSpeed; este modo soma deslocamento por frame. Desligue para usar WalkSpeed direto.", nil, CFG.SpeedCFrame)
    plainToggle(sec, "Jump Power", "JumpOn", function() mv.applyJumpPower() end)
    addSlider(sec, "Força do pulo", "JumpPower", 50, 300, 1, function() if CFG.JumpOn then mv.applyJumpPower() end end)
    plainToggle(sec, "Fly", "Fly", function(v) if v then mv.startFly() else mv.stopFly() end end, nil, "wind")
    addSlider(sec, "Velocidade do fly", "FlySpeed", 10, 300, 1)
    plainToggle(sec, "Noclip", "Noclip", function(v) mv.toggleNoclip(v) end)
    plainToggle(sec, "Pulo infinito", "InfJump", function(v) mv.toggleInfJump(v) end)
    plainToggle(sec, "No Slow (experimental)", "NoSlow", function(v) mv.toggleNoSlow(v) end,
        "Impede o jogo de reduzir sua velocidade de andar")

    local prot = MoveTab:Section({Title = T("Proteção", "Protection"), Opened = false})
    plainToggle(prot, "Anti-AFK", "AntiAFK", function(v) mv.toggleAntiAFK(v) end, nil, "shield")
    plainToggle(prot, "Anti Fling (limites não calibrados)", "AntiFling", function(v) mv.toggleAntiFling(v) end)
    plainToggle(prot, "AFK safe zone", "AFKSafeZone", function(v) mv.toggleAFKSafeZone(v) end,
        "Leva você a uma plataforma no alto e volta ao desligar")

    local fx = MoveTab:Section({Title = T("Extras (FREE)", "Extras (FREE)"), Opened = true})
    plainToggle(fx, "Anti-Void (volta ao último chão seguro)", "AntiVoid", function(v) mv.toggleAntiVoid(v) end, nil, "shield")
    plainToggle(fx, T("Escudo do vazio (imune, sem teleportar)", "Void shield (immune, no teleport)"), "V3_VoidShield", function(v) if mods.v3 then mods.v3.setVoidShield(v) end end,
        T("Um piso invisível segue você logo acima da altura onde o servidor apaga as peças: se cair no vazio, você para em cima dele e fica vivo no mesmo lugar.", "An invisible floor follows you just above the height where the server deletes parts: if you fall into the void you stop on it and stay alive in place."), "shield")
    plainToggle(fx, "Girar (spin)", "Spin", function(v) mv.toggleSpin(v) end, nil, "rotate-cw")
    addSlider(fx, "Velocidade do giro", "SpinSpeed", 1, 40, 1)
    plainToggle(fx, "Zoom da câmera ilimitado", "MaxZoom", function(v) mv.toggleMaxZoom(v) end)

    local tp = MoveTab:Section({Title = T("Teleporte", "Teleport"), Opened = false})
    tp:Button({Title = T("TP para onde a câmera mira", "TP where the camera aims"), Icon = "map-pin", Callback = function()
        if not mv.tpToAim() then K.notify("TP", "Nada na mira.", 3) end
    end})
    plainToggle(tp, "Click TP (Ctrl + clique, só PC)", "ClickTP", function(v) mv.toggleClickTP(v) end)
    local wpName = "ponto1"
    tp:Input({Title = T("Nome do waypoint", "Waypoint name"), Value = wpName, Callback = function(v) wpName = v end})
    tp:Button({Title = T("Salvar waypoint aqui", "Save waypoint here"), Icon = "check", Callback = function()
        if K.saveWaypoint(wpName) then K.notify("Waypoint", "Salvo: " .. wpName, 3) end
    end})
    tp:Button({Title = T("Ir ao waypoint", "Go to waypoint"), Callback = function()
        if not K.teleportWaypoint(wpName) then K.notify("Waypoint", "Não existe: " .. wpName, 3) end
    end})
    tp:Button({Title = T("Apagar waypoint", "Delete waypoint"), Icon = "trash-2", Callback = function() K.deleteWaypoint(wpName) end})

    local srv = MoveTab:Section({Title = T("Servidor", "Server"), Opened = false})
    srv:Button({Title = T("Rejoin (mesmo servidor)", "Rejoin (same server)"), Icon = "refresh-cw", Callback = function() mv.rejoin() end})
    srv:Button({Title = T("Server hop: mais cheio", "Server hop: fullest"), Icon = "users", Callback = function() mv.serverHop("cheio") end})
    srv:Button({Title = T("Server hop: mais vazio", "Server hop: emptiest"), Icon = "server", Callback = function() mv.serverHop("vazio") end})
end

-- ===================== Visual =====================

do
    local mv, cb = mods.movement, mods.combat
    local es = VisTab:Section({Title = "ESP", Opened = true})
    addToggle(es, "ESP (nome, vida, distância)", "ESP", cb, "ESP", "Fica vermelho forte quando o inimigo ataca", "eye")
    addSlider(es, "Alcance do ESP", "ESPRange", 50, 2000, 10)
    es:Toggle({Title = T("Contador de mortes no ESP", "Death counter on ESP"), Icon = "skull", Default = CFG.F_DeathESP ~= false,
        Desc = T("Mostra quantas vezes cada jogador morreu desde que você entrou no servidor.", "Shows how many times each player died since you joined the server."),
        Callback = function(v) CFG.F_DeathESP = v end})

    local cs = VisTab:Section({Title = T("Câmera e luz", "Camera and light"), Opened = true})
    plainToggle(cs, "Campo de visão (FOV)", "FOVOn", function(v) mv.toggleFOV(v) end)
    addSlider(cs, "Valor do FOV", "FOV", 30, 120, 1)
    plainToggle(cs, "Fullbright", "Fullbright", function(v) mv.toggleFullbright(v) end)
    plainToggle(cs, "FPS boost", "FPSBoost", function(v) mv.toggleFPSBoost(v) end, "Reduz qualidade e partículas")
    plainToggle(cs, "Antilag", "Antilag", function(v) mv.toggleAntilag(v) end)

    local wx = VisTab:Section({Title = T("Mundo (FREE)", "World (FREE)"), Opened = true})
    plainToggle(wx, "Raio-X (paredes transparentes)", "Xray", function(v) mv.toggleXray(v) end, nil, "scan-eye")
    plainToggle(wx, "Sem neblina", "NoFog", function(v) mv.toggleNoFog(v) end)
    plainToggle(wx, "Sem efeitos (blur, bloom, cor)", "NoEffects", function(v) mv.toggleNoEffects(v) end)
    plainToggle(wx, "Controlar a hora do dia", "ClockOn", function(v) mv.toggleClock(v) end, nil, "star")
    addSlider(wx, "Hora (0-24)", "ClockTime", 0, 24, 0.5)

    local th = VisTab:Section({Title = T("Aparência do hub", "Hub appearance"), Opened = true})
    th:Dropdown({
        Title = T("Tema", "Theme"), Values = {"Kovak", "Kovak Aurora", "Kovak Ouro", "Kovak Sakura", "Kovak Sangue", "Dark", "Rose", "Indigo", "Sky", "Violet", "Amber", "Plant"},
        Value = "Kovak",
        Callback = function(v) pcall(function() WindUI:SetTheme(v) end) end,
    })
    plainToggle(th, "Janela transparente", nil, function(v)
        pcall(function() Window:ToggleTransparency(v) end)
    end, nil, "palette", true)
end

-- ===================== Diversão =====================
do
    local fn = mods.fun
    if not fn then
        local ms = FunTab:Section({Title = T("Módulo ausente", "Module missing"), Opened = true})
        ms:Paragraph({Title = "fun.lua", Desc = T("Suba o arquivo fun.lua no seu GitHub (mesma pasta do loader) e execute de novo.", "Upload fun.lua to your GitHub (same folder as the loader) and run again.")})
    else
        local fl = FunTab:Section({Title = T("Fling", "Fling"), Opened = true})
        fl:Paragraph({Title = T("Como funciona", "How it works"), Desc = T(
            "Fling: seu personagem gira com força e gruda no alvo por uns segundos; o alvo é arremessado. Depois você volta pro lugar. Touch fling: quem encostar em você voa. Funciona pela física do seu personagem, então depende do servidor aceitar.",
            "Fling: your character spins hard and sticks to the target for a few seconds; the target gets launched. Then you return to your spot. Touch fling: anyone who touches you flies. It uses your character physics, so it depends on the server accepting it.")})
        local chosen
        local dd
        dd = fl:Dropdown({Title = T("Jogador", "Player"), Values = fn.playerNames(), Callback = function(v) chosen = v end})
        fl:Button({Title = T("Atualizar lista de jogadores", "Refresh player list"), Icon = "refresh-cw", Callback = function()
            pcall(function() dd:Refresh(fn.playerNames()) end)
        end})
        fl:Button({Title = T("Fling no jogador escolhido", "Fling chosen player"), Icon = "rocket", Callback = function()
            if not chosen then K.notify("Fling", T("Escolha um jogador na lista.", "Pick a player in the list."), 3) return end
            fn.flingByName(chosen)
        end})
        fl:Button({Title = T("Fling no mais próximo", "Fling nearest"), Icon = "target", Callback = function() fn.flingNearest() end})
        fl:Button({Title = T("Fling em todos (um por vez)", "Fling everyone (one by one)"), Icon = "tornado", Callback = function() fn.flingAll() end})
        addSlider(fl, T("Potência do fling", "Fling power"), "F_FlingPower", 50000, 5000000, 50000)
        addSlider(fl, T("Tempo máximo por alvo (s)", "Max time per target (s)"), "F_FlingTime", 0.8, 6, 0.1)
        plainToggle(fl, T("Touch fling (quem encosta voa)", "Touch fling (anyone touching you flies)"), "F_Touch", function(v) fn.setTouch(v) end, nil, "wind")
        addSlider(fl, T("Potência do touch fling", "Touch fling power"), "F_TouchPower", 1000, 100000, 1000)

        local sh = FunTab:Section({Title = T("Para mostrar pros amigos", "To show your friends"), Opened = true})
        plainToggle(sh, T("Helicóptero (gira e flutua)", "Helicopter (spin and float)"), "F_Heli", function(v) fn.setHeli(v) end, T("Os outros jogadores veem você girando no ar.", "Other players see you spinning in the air."), "tornado")
        addSlider(sh, T("Velocidade do giro", "Spin speed"), "F_HeliSpeed", 4, 60, 1)
        addSlider(sh, T("Altura", "Height"), "F_HeliHeight", 3, 40, 1)
        plainToggle(sh, T("Levitar (flutua e balança)", "Hover (float and bob)"), "F_Hover", function(v) fn.setHover(v) end, nil, "ghost")
        addSlider(sh, T("Altura da levitação", "Hover height"), "F_HoverHeight", 2, 30, 1)
        plainToggle(sh, T("Fingir de morto", "Play dead"), "F_Dead", function(v) fn.setDead(v) end, T("Você cai deitado e fica parado. Desligue para levantar.", "You drop flat and stay still. Turn off to get up."), "skull")
        plainToggle(sh, T("Anéis de energia (só na sua tela)", "Energy rings (your screen only)"), "F_Rings", function(v) fn.setRings(v) end, nil, "orbit")
        plainToggle(sh, T("Rastro de sombras (só na sua tela)", "Shadow trail (your screen only)"), "F_Shadows", function(v) fn.setShadows(v) end, nil, "sparkles")
        plainToggle(sh, T("Modo disco (luz arco-íris)", "Disco mode (rainbow light)"), "F_Disco", function(v) fn.setDisco(v) end, T("Só na sua tela. Bom para gravar vídeo.", "Your screen only. Good for recording video."), "disc-3")
        sh:Button({Title = T("Confete!", "Confetti!"), Icon = "party-popper", Callback = function() fn.confetti() end})
    end
end

-- ===================== V3: ajudante de tech, combate extra, atalhos =====================
do
    local v3 = mods.v3
    if v3 then
        local th = TechTab:Section({Title = T("Ajudante de tech", "Tech helper"), Opened = false})
        plainToggle(th, T("Ajudante de tech (inclina na curva)", "Tech helper (tilts in the curve)"), "V3_TechHelper", function(v) v3.setTechHelper(v) end,
            T("Depois do dash/lethal o corpo inclina para cima por um instante mantendo a velocidade.", "After the dash/lethal the body tilts up for a moment keeping its speed."), "zap")
        addSlider(th, T("Espera antes (s)", "Wait before (s)"), "V3_THDelay", 0, 1, 0.01)
        addSlider(th, T("Tempo inclinado (s)", "Tilt time (s)"), "V3_THHold", 0.03, 0.6, 0.01)
        addSlider(th, T("Inclinação (%)", "Tilt (%)"), "V3_THPercent", 0, 100, 1)

        local cx = PowerTab:Section({Title = T("Combate extra", "Extra combat"), Opened = false})
        plainToggle(cx, T("Sem lentidão ao bloquear", "No slowdown while blocking"), "V3_NoBlockSlow", function(v) v3.setNoBlockSlow(v) end, nil, "zap")
        plainToggle(cx, T("Side dash curto", "Short side dash"), "V3_InstantSide", function(v) v3.setInstantSide(v) end,
            T("Corta a animação do side dash logo depois do começo.", "Cuts the side dash animation shortly after it starts."), "chevrons-right")
        addSlider(cx, T("Corte do side dash (s)", "Side dash cut (s)"), "V3_SideStop", 0.05, 0.6, 0.01)
        plainToggle(cx, T("M1 sem animação (só na sua tela)", "M1 without animation (your screen only)"), "V3_InvisM1", function(v) v3.setInvisM1(v) end, nil, "ghost")
        plainToggle(cx, T("Sem braços do Barrage (Careca)", "No Barrage arms (Bald)"), "V3_NoBarrage", function(v) v3.setNoBarrage(v) end, nil, "skull")

        local fk = FunTab:Section({Title = T("Dash falso e de cabeça para baixo", "Fake dash and upside down"), Opened = false})
        fk:Button({Title = T("Dash falso (sem recarga)", "Fake dash (no cooldown)"), Icon = "chevrons-right", Callback = function() v3.fakeDash() end})
        addSlider(fk, T("Distância do dash falso", "Fake dash distance"), "V3_FakeDist", 8, 80, 1)
        addSlider(fk, T("Velocidade do dash falso", "Fake dash speed"), "V3_FakeSpeed", 40, 250, 5)
        plainToggle(fk, T("De cabeça para baixo (os outros veem)", "Upside down (others see it)"), "V3_Upside", function(v) v3.setUpsideDown(v) end,
            T("Seu corpo aparece invertido para os outros; a sua câmera desce para acompanhar.", "Your body looks flipped to others; your camera drops to match."), "ghost")

        plainToggle(fk, T("Sem cabeça (só na sua tela)", "Headless (your screen only)"), "V3_Headless", function(v) v3.setHeadless(v) end, nil, "skull")

        local kb = VisTab:Section({Title = T("Visual extra (só na sua tela)", "Extra visuals (your screen only)"), Opened = false})
        plainToggle(kb, T("Perna Korblox", "Korblox leg"), "V3_Korblox", function(v) v3.setKorblox(v) end,
            T("Troca a perna direita por uma perna Korblox só para você.", "Swaps your right leg for a Korblox leg, for you only."), "skull")
        plainToggle(kb, T("Barra de ult personalizada", "Custom ult bar"), "V3_UltBar", function(v) v3.setUltBar(v) end,
            T("Muda a cor da barra de ult e dos cooldowns (e o nome da ult, se você escrever um).", "Changes the ult bar and cooldown colour (and the ult name if you type one)."), "zap")
        addSlider(kb, T("Cor: vermelho", "Colour: red"), "V3_UBR", 0, 255, 1)
        addSlider(kb, T("Cor: verde", "Colour: green"), "V3_UBG", 0, 255, 1)
        addSlider(kb, T("Cor: azul", "Colour: blue"), "V3_UBB", 0, 255, 1)
        kb:Input({Title = T("Nome da ult (opcional)", "Ult name (optional)"), Value = CFG.V3_UBText or "", Callback = function(v)
            CFG.V3_UBText = tostring(v or "") v3.refreshUltBar()
        end})
        kb:Button({Title = T("Aplicar cor agora", "Apply colour now"), Icon = "zap", Callback = function() v3.refreshUltBar() end})

        local td = Combat:Section({Title = "True Down Slam", Opened = false})
        td:Button({Title = T("Fazer o True Down Slam agora", "Do True Down Slam now"), Icon = "chevrons-right", Callback = function() task.spawn(v3.trueDownSlam) end})
        plainToggle(td, T("True Down Slam automático", "Automatic True Down Slam"), "V3_TDSAuto", function(v) v3.setTDSAuto(v) end,
            T("Pula e solta o M1 quando a animação do 2º M1 toca. Se não disparar, troque o ID abaixo.", "Jumps and releases M1 when the 2nd-M1 animation plays. If it does not fire, change the ID below."), "zap")
        td:Input({Title = T("ID da animação que dispara", "Trigger animation ID"), Value = tostring(CFG.V3_TDSAnim or "10469630950"), Callback = function(v)
            local id = tostring(v or ""):match("%d+")
            if id then CFG.V3_TDSAnim = id end
        end})
        local ed = Combat:Section({Title = "Emote Dash", Opened = false})
        ed:Dropdown({Title = T("Tipo", "Type"), Values = {"Straight", "Right", "Left"}, Callback = function(v) CFG.V3_EDType = v end})
        addSlider(ed, T("Atraso (s)", "Delay (s)"), "V3_EDDelay", 0, 0.3, 0.005)
        ed:Button({Title = T("Fazer o Emote Dash", "Do Emote Dash"), Icon = "chevrons-right", Callback = function() task.spawn(v3.emoteDash) end})
        local ka = Combat:Section({Title = T("Matar todos", "Kill all"), Opened = false})
        plainToggle(ka, T("Matar todos (rodízio rápido)", "Kill all (fast rotation)"), "V3_KillAll", function(v) v3.setKillAll(v) end,
            T("Vai atrás de cada jogador vivo, bate em rajada e troca de alvo quando morre ou resiste. O dano é decidido pelo servidor.", "Goes after each living player, hits in bursts and switches when they die or resist. Damage is decided by the server."), "skull")
        addSlider(ka, T("Golpes por frame", "Hits per frame"), "V3_KABurst", 1, 10, 1)
        addSlider(ka, T("Tempo máximo por alvo (s)", "Max time per target (s)"), "V3_KAMax", 0.5, 6, 0.1)
        addSlider(ka, T("Distância atrás do alvo", "Distance behind target"), "V3_KABehind", 2, 6, 0.1)
        plainToggle(ka, T("Tela preta (FPS máximo)", "Black screen (max FPS)"), "V3_BlackScreen", function(v) v3.setBlackScreen(v) end,
            T("Desliga a imagem 3D para o aparelho não travar; o jogo e o hub continuam rodando.", "Turns the 3D image off so a weak device does not choke; the game and hub keep running."), "ghost")

        local ua = Combat:Section({Title = T("Desbloquear tudo", "Unlock everything"), Opened = false})
        plainToggle(ua, T("Desbloquear tudo (emotes, cosméticos, passes)", "Unlock all (emotes, cosmetics, passes)"), "V3_UnlockAll", function(v) v3.setUnlockAll(v) end,
            T("Libera no seu cliente: respostas de gamepass/asset, valores de posse e cadeados da interface.", "Unlocks on your client: gamepass/asset answers, ownership values and UI locks."), "zap")
        ua:Button({Title = T("Varrer e liberar agora", "Scan and unlock now"), Icon = "zap", Callback = function()
            K.notify(T("Desbloquear", "Unlock"), tostring(v3.unlockScan()) .. T(" itens/cadeados liberados.", " items/locks unlocked."), 4)
        end})
        addSlider(ua, T("Altura do fantasma (0 = automático)", "Ghost height (0 = auto)"), "F_GhostY", -1000, 400, 10)

        plainToggle(cx, T("Sem fadiga", "No fatigue"), "V3_NoFatigue", function(v) v3.setNoFatigue(v) end,
            T("Liga o atributo NoFatigue que o jogo lê.", "Turns on the NoFatigue attribute the game reads."), "zap")

        local ml = MoveTab:Section({Title = T("Atalhos do mapa", "Map shortcuts"), Opened = false})
        local pick = v3.locationNames()[1]
        ml:Dropdown({Title = T("Local", "Place"), Values = v3.locationNames(), Callback = function(v) pick = v end})
        ml:Button({Title = T("Ir para o local", "Go to place"), Icon = "map-pin", Callback = function()
            if not v3.gotoLocation(pick) then K.notify("TP", T("Sem personagem.", "No character."), 3) end
        end})
        ml:Toggle({Title = T("Voltar onde morreu", "Respawn where you died"), Icon = "skull", Default = false,
            Callback = function(v) v3.setRespawnAtDeath(v) end})
    end
end

-- ===================== Executor =====================

if K.canUseUI("EXECUTOR") then
    local ex = mods.executor
    local es = ExecTab:Section({Title = "Executor", Opened = true})
    plainToggle(es, "Animações próprias", nil, function(v)
        if v then ex.startExecutorAnims() else ex.stopExecutorAnims() end
    end, nil, "wind")
    es:Input({Title = "Walk ID", Value = CFG.WalkId, Callback = function(v) ex.setWalkId(v) end})
    es:Input({Title = "Fly ID", Value = CFG.FlyId, Callback = function(v) ex.setFlyId(v) end})
    es:Input({Title = "Idle ID", Value = CFG.IdleId, Callback = function(v) ex.setIdleId(v) end})
    local auraNames, auraIds = {}, {}
    for _, a in ipairs(ex.AURAS) do
        table.insert(auraNames, a.label)
        auraIds[a.label] = a.id
    end
    es:Dropdown({
        Title = T("Estilo da aura", "Aura style"), Values = auraNames, Value = ex.AURAS[1].label,
        Callback = function(v) ex.setAuraStyle(auraIds[v]) end,
    })
    plainToggle(es, "Aura (outros com o hub também veem)", nil, function(v) ex.createAura(v) end,
        "Partículas, anéis, rochas, raios e ondas de choque que vazam para fora do corpo", "sparkles")
    local sx = ExecTab:Section({Title = T("Surreal", "Surreal"), Opened = true})
    plainToggle(sx, "Modo Deus (fly + speed + aura + clones)", nil, function(v) ex.godMode(v) end, nil, "crown")
    plainToggle(sx, "Clones de sombra", "Clones", function(v) ex.startClones(v) end, "Rastro de imagens ao correr", "ghost")
    plainToggle(sx, "Chuva de meteoros (visual)", "Meteors", function(v) ex.startMeteors(v) end, "Só você vê", "flame")
    plainToggle(sx, "Corpo arco-íris (visual)", "Rainbow", function(v) ex.startRainbow(v) end, "Só você vê", "palette")
    plainToggle(es, "Trail", nil, function(v) ex.createTrail(v) end)
    plainToggle(es, "Invisibilidade (só no seu cliente)", nil, function(v) ex.startRealInvis(v) end, "Esconde seu corpo na SUA tela. O Roblox não deixa o cliente se esconder dos outros jogadores.", "eye-off")
    es:Button({Title = T("ESP permanente", "Permanent ESP"), Icon = "eye", Callback = function() ex.enablePermanentInstinct() end})
    plainToggle(es, "Cortes Sukuna nos M1", "SukunaM1", function(v)
        if v then mods.sukuna.startBroadcast() else mods.sukuna.stopBroadcast() end
    end, "Quem tem o hub vê os cortes no seu personagem", "flame", CFG.SukunaM1)
    plainToggle(es, "Ver VFX de outros", "SukunaVFX", function() end, nil, nil, CFG.SukunaVFX)
else
    lockedSection(ExecTab, "Executor", "EXECUTOR")
end


-- ===================== Calibração =====================

do
    local intro = CalTab:Section({Title = T("Ensine o hub a jogar no seu celular", "Teach the hub to play on your phone"), Opened = true})
    intro:Paragraph({
        Title = T("Como funciona", "How it works"),
        Desc = T("Toque em Gravar e faça a ação no jogo dentro do tempo. O hub guarda exatamente o que o jogo envia ao servidor e reproduz depois. Isso faz Block, Counter, Dash, M1 e Techs funcionarem no celular, sem teclado.", "Tap Record and perform the action in-game within the time. The hub stores exactly what the game sends to the server and replays it. This makes Block, Counter, Dash, M1 and Techs work on mobile, without a keyboard."),
    })
    if not K.CAN_RECORD then
        intro:Paragraph({
            Title = T("⚠ Executor sem suporte", "⚠ Unsupported executor"),
            Desc = T("Seu executor não expõe hookmetamethod/getnamecallmethod, então não consigo gravar. As funções só usarão teclado (PC).", "Your executor does not expose hookmetamethod/getnamecallmethod, so I cannot record. Functions will only use the keyboard (PC)."),
        })
    end

    local rs = CalTab:Section({Title = T("Comandos", "Commands"), Opened = true})
    local slotButtons = {}
    local function slotDesc(def)
        local s = K.Slots[def.id]
        local state = K.hasSlot(def.id) and ("✅ gravado (" .. #s.calls .. ")") or "❌ não gravado"
        return state .. " • " .. def.hint
    end
    for _, def in ipairs(K.SLOT_DEFS) do
        slotButtons[def.id] = rs:Button({
            Title = T("Gravar: ", "Record: ") .. def.label, Desc = slotDesc(def), Icon = "video",
            Callback = function() K.recordSlot(def.id) end,
        })
    end
    local function onSlotChanged(id)
        for _, def in ipairs(K.SLOT_DEFS) do
            if def.id == id and slotButtons[id] then setDesc(slotButtons[id], slotDesc(def)) end
        end
    end
    K.on("SLOT_CHANGED", onSlotChanged)
    table.insert(slotHandlers, onSlotChanged)

    local an = CalTab:Section({Title = T("Animações de ataque", "Attack animations"), Opened = false})
    local animPara = an:Paragraph({
        Title = T("Aprendidas", "Learned"),
        Desc = K.countSet(K.ATTACK_ANIMS) .. " de ataque • " .. K.countSet(K.UPPERCUT_ANIMS) .. " de uppercut",
    })
    local function onAnims()
        setDesc(animPara, K.countSet(K.ATTACK_ANIMS) .. " de ataque • " .. K.countSet(K.UPPERCUT_ANIMS) .. " de uppercut")
    end
    K.on("ANIMS_CHANGED", onAnims)
    table.insert(animHandlers, onAnims)
    an:Paragraph({
        Title = T("Para que serve", "What it is for"),
        Desc = T("O hub passa a reconhecer esses ataques nos inimigos (mesmo personagem = mesmas animações). Faça SÓ os ataques durante a janela, sem andar ou dar dash.", "The hub learns to recognize these attacks on enemies (same character = same animations). Do ONLY the attacks during the window, no walking or dashing."),
    })
    an:Button({Title = T("Aprender meus ataques (8s)", "Learn my attacks (8s)"), Icon = "brain", Callback = function() K.learnAnimations("attack", 8) end})
    an:Button({Title = T("Aprender meu uppercut (5s)", "Learn my uppercut (5s)"), Icon = "arrow-up", Callback = function() K.learnAnimations("uppercut", 5) end})
    an:Button({Title = T("Esquecer ataques aprendidos", "Forget learned attacks"), Icon = "trash-2", Callback = function() K.clearLearned("attack") end})
    an:Button({Title = T("Esquecer uppercut aprendido", "Forget learned uppercut"), Icon = "trash-2", Callback = function() K.clearLearned("uppercut") end})

    local dg = CalTab:Section({Title = T("Diagnóstico", "Diagnostics"), Opened = false})
    dg:Button({Title = T("Relatório no console", "Console report"), Icon = "list-checks", Callback = function() K.reportUnset() end})
    dg:Button({Title = T("Salvar calibração", "Save calibration"), Icon = "save", Callback = function()
        K.notify("Kovak", K.saveConfig() and "Salvo." or "Falha ao salvar (writefile).", 3)
    end})
    dg:Button({Title = T("Apagar TODA a calibração", "Delete ALL calibration"), Icon = "trash-2", Callback = function()
        confirm("Apagar calibração", "Remove comandos gravados, techs, animações e a lixeira registrada.", function()
            for id in pairs(K.Slots) do K.Slots[id] = nil end
            for id in pairs(K.ATTACK_ANIMS) do K.ATTACK_ANIMS[id] = nil end
            for id in pairs(K.UPPERCUT_ANIMS) do K.UPPERCUT_ANIMS[id] = nil end
            K.TRASH.name = nil
            K.saveConfig()
            K.fire("SLOT_CHANGED", "*")
            K.fire("ANIMS_CHANGED", "attack")
            K.notify("Kovak", "Calibração apagada.", 4)
            for _, def in ipairs(K.SLOT_DEFS) do onSlotChanged(def.id) end
        end)
    end})
end

-- ===================== Conta =====================

local reloadUI
-- ===================== Ultra =====================

local UltraTab = (MODE == "ultra") and Window:Tab({Title = "Ultra", Icon = "rocket"}) or NULL
if MODE == "ultra" and mods.ultra then
    local ul = mods.ultra
    local groups, order = {}, {}
    for _, f in ipairs(ul.FEATURES) do
        if not groups[f[1]] then groups[f[1]] = {} table.insert(order, f[1]) end
        table.insert(groups[f[1]], f)
    end
    for _, g in ipairs(order) do
        local sec = UltraTab:Section({Title = g, Opened = true})
        for _, f in ipairs(groups[g]) do
            plainToggle(sec, T(f[3], f[4]), f[2], function(v) f[5](v) end, f[6], nil, CFG[f[2]])
        end
    end
    local sl = UltraTab:Section({Title = T("Ajustes", "Tuning"), Opened = true})
    for _, d in ipairs(ul.SLIDERS) do
        addSlider(sl, T(d[2], d[3]), d[1], d[4], d[5], d[6])
    end
    sl:Slider({Title = "FPS cap (0 = padrão)", Step = 5, Value = {Min = 0, Max = 240, Default = CFG.U_FPSCap or 0}, Callback = function(v) ul.setFPSCap(v) end})
    local tools = UltraTab:Section({Title = T("Ferramentas", "Tools"), Opened = true})
    tools:Input({Title = T("Alt farm: nome da conta principal", "Alt farm: main account name"), Placeholder = T("Usuario", "User"), Callback = function(v) CFG.U_AltMain = tostring(v or "") end})
    tools:Input({Title = T("Alt farm: nomes das alts (vírgula)", "Alt farm: alt names (comma)"), Placeholder = "alt1, alt2", Callback = function(v) CFG.U_AltNames = tostring(v or "") end})
    tools:Button({Title = T("Copiar IDs de animação registrados", "Copy logged animation IDs"), Icon = "copy", Callback = ul.copyAnimLog})
    tools:Button({Title = T("Salvar local", "Save spot"), Icon = "map-pin", Callback = ul.saveSpot})
    tools:Button({Title = T("Voltar ao local salvo", "Go to saved spot"), Icon = "navigation", Callback = ul.goSpot})
    tools:Button({Title = T("Trocar para servidor vazio", "Hop to a small server"), Icon = "server", Callback = ul.hopSmall})
    local prof = ""
    tools:Input({Title = T("Nome do perfil", "Profile name"), Placeholder = "pvp1", Callback = function(v) prof = tostring(v or "") end})
    tools:Button({Title = T("Salvar perfil", "Save profile"), Icon = "save", Callback = function() ul.saveProfile(prof) end})
    tools:Button({Title = T("Carregar perfil", "Load profile"), Icon = "download", Callback = function() ul.loadProfile(prof) end})
    tools:Button({Title = T("Listar perfis", "List profiles"), Icon = "list", Callback = function()
        local l = ul.listProfiles()
        K.notify("Perfis", #l > 0 and table.concat(l, ", ") or T("Nenhum perfil.", "No profiles."), 6)
    end})
    task.defer(function() pcall(ul.reapply) end)
end

-- ===================== Perfil + Copy Avatar =====================
do
    local PL = K.Services.Players
    local me = K.LP
    local ps = ProfTab:Section({Title = T("Seu perfil", "Your profile"), Opened = true})
    local head = ps:Paragraph({
        Title = me.DisplayName .. "  (@" .. me.Name .. ")",
        Desc = "...",
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. me.UserId .. "&w=150&h=150",
        ImageSize = 72,
    })
    local function executorName()
        local ok, n, v = pcall(function() return identifyexecutor() end)
        if ok and n then return tostring(n) .. (v and (" " .. tostring(v)) or "") end
        return T("desconhecido", "unknown")
    end
    local function killsText()
        local out = {}
        local ls = me:FindFirstChild("leaderstats")
        if ls then
            for _, v in ipairs(ls:GetChildren()) do
                if v:IsA("ValueBase") then out[#out + 1] = v.Name .. ": " .. tostring(v.Value) end
            end
        end
        return #out > 0 and table.concat(out, " · ") or T("sem leaderstats neste servidor", "no leaderstats here")
    end
    local function refresh()
        local ping = 0
        pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) end)
        local hum = K.getHum()
        local lines = {
            T("Classe: ", "Class: ") .. tostring(K.getUIClass()) .. " · " .. T("Modo: ", "Mode: ") .. string.upper(MODE or "normal"),
            T("Executor: ", "Executor: ") .. executorName() .. " · " .. (K.IS_MOBILE and T("Celular", "Mobile") or "PC"),
            "UserId: " .. me.UserId .. " · " .. T("Conta: ", "Account: ") .. me.AccountAge .. T(" dias", " days"),
            T("Stats do jogo: ", "Game stats: ") .. killsText(),
            T("Vida: ", "Health: ") .. (hum and (math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth)) or "-"),
            T("Servidor: ", "Server: ") .. #PL:GetPlayers() .. " " .. T("jogadores", "players") .. " · Ping " .. ping .. "ms",
            "PlaceId: " .. game.PlaceId,
        }
        setDesc(head, table.concat(lines, "\n"))
    end
    refresh()
    ps:Button({Title = T("Atualizar informações", "Refresh info"), Icon = "refresh-cw", Callback = refresh})
    ps:Button({Title = T("Copiar meu UserId", "Copy my UserId"), Icon = "copy", Callback = function()
        K.copyText(tostring(me.UserId)) K.notify("Perfil", "UserId copiado.", 3)
    end})

    local av = ProfTab:Section({Title = T("Copiar avatar", "Copy avatar"), Opened = true})
    av:Paragraph({Title = T("Como funciona", "How it works"), Desc = T(
        "Aplica a aparência de outro jogador no SEU personagem (visual no seu cliente; pode resetar ao morrer). Escolha pela lista, pelo mais próximo ou pelo nome de qualquer conta do Roblox.",
        "Applies another player's look to YOUR character (client visual; may reset on respawn). Pick from the list, nearest, or any Roblox username.")})
    local function applyUserId(uid, label)
        local hum = K.getHum()
        if not hum then K.notify("Avatar", "Sem personagem.", 3) return end
        local ok, err = pcall(function()
            local d = PL:GetHumanoidDescriptionFromUserId(uid)
            hum:ApplyDescription(d)
        end)
        K.notify("Avatar", ok and (T("Copiado: ", "Copied: ") .. label) or (T("Falhou: ", "Failed: ") .. tostring(err)), 5)
    end
    local function plist()
        local l = {}
        for _, p in ipairs(PL:GetPlayers()) do if p ~= me then l[#l + 1] = p.Name end end
        table.sort(l)
        return l
    end
    local picked
    local dd = av:Dropdown({Title = T("Jogadores do servidor", "Server players"), Values = plist(), Callback = function(v) picked = v end})
    av:Button({Title = T("Atualizar lista", "Refresh list"), Icon = "refresh-cw", Callback = function()
        pcall(function() dd:Refresh(plist()) end)
    end})
    av:Button({Title = T("Copiar avatar do selecionado", "Copy selected avatar"), Icon = "copy", Callback = function()
        local p = picked and PL:FindFirstChild(picked)
        if p then applyUserId(p.UserId, p.Name) else K.notify("Avatar", T("Escolha um jogador.", "Pick a player."), 3) end
    end})
    av:Button({Title = T("Copiar do mais próximo", "Copy nearest"), Icon = "users", Callback = function()
        local e = K.closestEnemy(80)
        local p = e and e.player
        if p and p.UserId then applyUserId(p.UserId, p.Name) else K.notify("Avatar", T("Ninguém (jogador) por perto.", "No player nearby."), 3) end
    end})
    av:Input({Title = T("Pelo nome (qualquer conta Roblox)", "By username (any Roblox account)"), Placeholder = "Roblox", Callback = function(v)
        if not v or v == "" then return end
        local ok, uid = pcall(function() return PL:GetUserIdFromNameAsync(v) end)
        if ok and uid then applyUserId(uid, v) else K.notify("Avatar", T("Nome não encontrado.", "Name not found."), 4) end
    end})
    av:Button({Title = T("Voltar ao meu avatar", "Restore my avatar"), Icon = "undo-2", Callback = function() applyUserId(me.UserId, me.Name) end})
end

do
    local ms = AccTab:Section({Title = T("Modo do hub", "Hub mode"), Opened = true})
    ms:Paragraph({Title = T("Modo atual: ", "Current mode: ") .. string.upper(MODE),
        Desc = T("Lite = leve; Normal = padrão; Ultra = tudo + pacote extra. Trocar exige executar o loader de novo.", "Lite = light; Normal = default; Ultra = everything + extra pack. Switching needs re-running the loader.")})
    for _, m in ipairs({"lite", "normal", "ultra"}) do
        ms:Button({Title = T("Mudar para ", "Switch to ") .. string.upper(m), Icon = "refresh-cw", Callback = function()
            pcall(writefile, "KovakHUB_Mode.txt", m)
            K.notify("Modo", T("Salvo: ", "Saved: ") .. m .. T(". Execute o loader de novo.", ". Run the loader again."), 6)
        end})
    end
    local as = AccTab:Section({Title = T("Sua classe", "Your class"), Opened = true})
    as:Paragraph({
        Title = tostring(K.KEY_CLASS),
        Desc = T("Key só vale para FREE e EXECUTOR. PREMIUM, VIP e ADMIN são liberados pelo seu nome de usuário: peça no Discord.", "Keys only work for FREE and EXECUTOR. PREMIUM, VIP and ADMIN are unlocked by your username: ask on Discord."),
    })
    if not K.canUseUI("PREMIUM") then
        as:Button({Title = T("Ver a oferta PREMIUM", "See the PREMIUM offer"), Icon = "crown", Callback = function() K.maybeShowPremiumAd(true) end})
    end
    local pending = ""
    as:Input({Title = T("Nova key", "New key"), Placeholder = T("cole aqui", "paste here"), Callback = function(v) pending = tostring(v or "") end})
    as:Button({Title = T("Resgatar key", "Redeem key"), Icon = "check", Callback = function()
        local class = K.setKey(pending)
        if class then
            K.notify("Kovak", "Classe atual: " .. class .. ". Recarregando a interface...", 4)
            K.broadcastTier()
            if mods.sukuna and mods.sukuna.init then mods.sukuna.init() end
            task.delay(0.5, function() if reloadUI then reloadUI() end end)
        else
            K.notify("Kovak", "Key inválida.", 4)
        end
    end})
    as:Button({Title = T("Idioma: Português", "Language: Portuguese"), Icon = "globe", Callback = function()
        pcall(writefile, "KovakHUB_Lang.txt", "pt")
        K.notify("Kovak", "Idioma salvo. Reabra o hub para aplicar.", 4)
    end})
    as:Button({Title = "Language: English", Icon = "globe", Callback = function()
        pcall(writefile, "KovakHUB_Lang.txt", "en")
        K.notify("Kovak", "Language saved. Reopen the hub to apply.", 4)
    end})
    as:Button({Title = T("Perguntar o idioma de novo na próxima vez", "Ask for the language again next time"), Icon = "refresh-cw", Callback = function()
        pcall(function() if isfile("KovakHUB_LangSkip.txt") then delfile("KovakHUB_LangSkip.txt") end end)
        K.notify("Kovak", "Vou perguntar o idioma na próxima execução.", 4)
    end})
    as:Button({Title = T("Sair da conta (apagar key salva)", "Log out (delete saved key)"), Icon = "log-out", Callback = function()
        confirm("Sair da conta", "A key salva será apagada. Na próxima execução o painel de key aparece de novo.", function()
            pcall(writefile, K.KEY_FILE, "")
            K.notify("Kovak", "Key apagada. Execute o hub de novo.", 5)
        end)
    end})
end

-- ===================== Duelos =====================

do
    local D = mods.duel
    if not D then
        DuelTab:Section({Title = T("Duelos", "Duels"), Opened = true}):Paragraph({Title = T("Módulo ausente", "Module missing"),
            Desc = T("Suba duel.lua e chess.lua no GitHub para ativar os duelos.", "Upload duel.lua and chess.lua to GitHub to enable duels.")})
    else
        local how = DuelTab:Section({Title = T("Como funciona", "How it works"), Opened = false})
        how:Paragraph({Title = T("Regras", "Rules"), Desc = D.rulesText()})

        local sv = DuelTab:Section({Title = T("Servidores privados", "Private servers"), Opened = true})
        local stat = sv:Paragraph({Title = T("Situação", "Status"), Desc = D.statusText()})
        local myLink, oppLink = D.getLinks()
        sv:Input({Title = T("Link do SEU servidor privado", "Your private server link"), Placeholder = "https://www.roblox.com/games/...?privateServerLinkCode=...", Value = myLink,
            Callback = function(v) myLink = tostring(v or "") D.setLinks(myLink, oppLink) end})
        sv:Input({Title = T("Link do servidor do OPONENTE", "OPPONENT's server link"), Placeholder = "https://www.roblox.com/games/...?privateServerLinkCode=...", Value = oppLink,
            Callback = function(v) oppLink = tostring(v or "") D.setLinks(myLink, oppLink) end})
        local drawRes = sv:Paragraph({Title = T("Servidor sorteado", "Drawn server"), Desc = T("Toque em Sortear servidor.", "Tap Draw server.")})
        local drawn
        sv:Button({Title = T("Sortear servidor", "Draw server"), Icon = "shuffle", Callback = function()
            local who, why = D.draw(myLink, oppLink)
            drawn = who
            if who == "me" then setDesc(drawRes, T("O duelo será no SEU servidor. Fique nele e espere o oponente entrar.\n", "The duel will be in YOUR server. Stay and wait for the opponent.\n") .. why)
            elseif who == "opp" then setDesc(drawRes, T("O duelo será no servidor do OPONENTE. Toque em Entrar no servidor sorteado.\n", "The duel will be in the OPPONENT's server. Tap Join drawn server.\n") .. why)
            else setDesc(drawRes, why) end
        end})
        sv:Button({Title = T("Entrar no servidor sorteado", "Join drawn server"), Icon = "log-in", Callback = function()
            if drawn == "opp" then D.openServer(oppLink)
            elseif drawn == "me" then D.openServer(myLink)
            else K.notify("Duelos", T("Sorteie primeiro.", "Draw first."), 3) end
        end})
        sv:Button({Title = T("Copiar meu link", "Copy my link"), Icon = "copy", Callback = function()
            if myLink ~= "" and K.copyText(myLink) then K.notify("Duelos", T("Link copiado.", "Link copied."), 3) end
        end})
        sv:Button({Title = T("Atualizar situação", "Refresh status"), Icon = "refresh-cw", Callback = function() setDesc(stat, D.statusText()) end})

        local du = DuelTab:Section({Title = T("Duelo", "Duel"), Opened = true})
        du:Paragraph({Title = T("No servidor do duelo", "In the duel server"), Desc = T(
            "Os dois abrem esta aba e tocam em Entrar no duelo. O hub acha o outro jogador, abre o lobby (modo, funções, xadrez) e só começa quando os dois estiverem prontos.",
            "Both open this tab and tap Enter duel. The hub finds the other player, opens the lobby (mode, functions, chess) and only starts when both are ready.")})
        du:Button({Title = T("Entrar no duelo", "Enter duel"), Icon = "swords", Callback = function()
            D.search() setDesc(stat, D.statusText())
        end})
        du:Button({Title = T("Mostrar painel do duelo", "Show duel panel"), Icon = "panel-top", Callback = function() D.openPanel() end})
        du:Button({Title = T("Sair / cancelar", "Leave / cancel"), Icon = "circle-stop", Callback = function() D.cancel() setDesc(stat, D.statusText()) end})
        du:Toggle({Title = T("Passar do limite = derrota imediata", "Crossing the limit = instant loss"), Default = CFG.D_RingInstant ~= false, Callback = function(v) CFG.D_RingInstant = v end})
        du:Toggle({Title = T("Sincronizar pelo chat (só se o duelo não achar o oponente)", "Sync through chat (only if the duel cannot find the opponent)"), Default = CFG.D_ChatSync == true, Callback = function(v) CFG.D_ChatSync = v end})
        du:Toggle({Title = T("Vigiar o oponente (anti-cheat)", "Watch the opponent (anti-cheat)"), Default = CFG.D_Watch ~= false, Callback = function(v) CFG.D_Watch = v end})
        du:Paragraph({Title = T("As duas opções acima valem para os dois lados", "Both options above matter on both sides"), Desc = T(
            "Combine com o oponente antes: se um desliga a vigilância, o outro continua vigiando.",
            "Agree with the opponent first: if one turns the watch off, the other keeps watching.")})

        local rk = DuelTab:Section({Title = T("Ranking e pontos", "Ranking & points"), Opened = true})
        local rkP = rk:Paragraph({Title = T("Seu ranking", "Your ranking"), Desc = D.rankText()})
        local hiP = rk:Paragraph({Title = T("Últimos duelos", "Recent duels"), Desc = D.historyText()})
        local rvP = rk:Paragraph({Title = T("Rivais", "Rivals"), Desc = D.rivalsText()})
        rk:Button({Title = T("Atualizar", "Refresh"), Icon = "refresh-cw", Callback = function()
            setDesc(rkP, D.rankText()) setDesc(hiP, D.historyText()) setDesc(rvP, D.rivalsText())
        end})
        rk:Paragraph({Title = T("Sobre o ranking", "About the ranking"), Desc = T(
            "Não existe servidor central: o ranking é local (salvo no seu executor) e usa Elo com a pontuação que o oponente declara. Faixas: Bronze, Prata (1100), Ouro (1300), Platina (1500), Diamante (1700), Mestre (1900).",
            "There is no central server: the ranking is local (saved on your executor) and uses Elo with the rating the opponent reports. Tiers: Bronze, Silver (1100), Gold (1300), Platinum (1500), Diamond (1700), Master (1900).")})
        rk:Button({Title = T("Zerar ranking", "Reset ranking"), Icon = "trash-2", Callback = function()
            confirm(T("Zerar ranking?", "Reset ranking?"), T("Pontos, vitórias e histórico serão apagados.", "Points, wins and history will be erased."), function()
                D.resetRanking()
                setDesc(rkP, D.rankText()) setDesc(hiP, D.historyText()) setDesc(rvP, D.rivalsText())
            end)
        end})
    end
end

-- ===================== Discord =====================

do
    local HS = K.Services.HttpService
    local INVITE_IMG = "rbxthumb://type=Asset&id=101891633518497&w=420&h=420"
    local INVITE_IMG_ALT = "rbxassetid://101891633518497"
    local function inviteLink() return tostring(K.DISCORD_INVITE or "") end

    -- mensagem pronta para divulgar a comunidade
    local function promoText()
        return T(
            "Kovak HUB - o hub mais completo para The Strongest Battlegrounds (celular e PC): techs, assistentes, duelos com ranking e muito mais. Entra na comunidade: ",
            "Kovak HUB - the most complete hub for The Strongest Battlegrounds (mobile and PC): techs, assists, ranked duels and much more. Join the community: ") .. inviteLink()
    end
    local function serverLink()
        local pid, jid = game.PlaceId, game.JobId
        if game.PrivateServerId and game.PrivateServerId ~= "" then return nil end
        if not jid or jid == "" then return nil end
        return string.format("roblox://experiences/start?placeId=%d&gameInstanceId=%s", pid, jid)
    end
    local function copyTo(txt, okPt, okEn)
        local ok = K.copyText(txt)
        K.notify("Discord", ok and T(okPt, okEn) or (T("Seu executor não tem área de transferência. Link: ", "Your executor has no clipboard. Link: ") .. inviteLink()), 5)
        return ok
    end
    local function joinDiscord()
        -- PC com o app do Discord aberto: pede para abrir o convite direto
        local joined = false
        pcall(function()
            local req = request or http_request or (syn and syn.request) or (fluxus and fluxus.request)
            if not req or K.IS_MOBILE then return end
            local code = inviteLink():match("[^/]+$")
            local r = req({Url = "http://127.0.0.1:6463/rpc?v=1", Method = "POST",
                Headers = {["Content-Type"] = "application/json", ["Origin"] = "https://discord.com"},
                Body = HS:JSONEncode({cmd = "INVITE_BROWSER", args = {code = code}, nonce = HS:GenerateGUID(false)})})
            if r and (r.StatusCode == 200 or r.Success) then joined = true end
        end)
        if joined then
            K.notify("Discord", T("Abrindo o convite no app do Discord.", "Opening the invite in the Discord app."), 4)
        else
            copyTo(inviteLink(), "Convite copiado. Cole no navegador ou no Discord.", "Invite copied. Paste it in your browser or Discord.")
        end
    end
    local function inviteFriends()
        local done = false
        pcall(function()
            local SS = game:GetService("SocialService")
            local me = Players.LocalPlayer
            if SS:CanSendGameInviteAsync(me) then SS:PromptGameInvite(me) done = true end
        end)
        if not done then
            local l = serverLink()
            if l then
                copyTo(l, "Link do servidor copiado. Mande para os amigos entrarem com você.", "Server link copied. Send it to friends so they can join you.")
            else
                K.notify("Discord", T("O convite do Roblox não abriu aqui. Use 'Copiar mensagem da comunidade'.", "Roblox invite did not open here. Use 'Copy community message'."), 5)
            end
        end
    end

    -- cartão visual do convite (tela própria, fecha tocando no X)
    local inviteGui
    local function closeInviteCard() if inviteGui then pcall(function() inviteGui:Destroy() end) inviteGui = nil end end
    local function openInviteCard()
        closeInviteCard()
        local ok, err = pcall(function()
            local sg = Instance.new("ScreenGui")
            sg.Name = "KovakInvite" sg.ResetOnSpawn = false sg.DisplayOrder = 80 sg.IgnoreGuiInset = true
            pcall(function() sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling end)
            sg.Parent = K.getGuiParent()
            inviteGui = sg
            local dim = Instance.new("TextButton")
            dim.Size = UDim2.fromScale(1, 1) dim.BackgroundColor3 = Color3.new(0, 0, 0) dim.BackgroundTransparency = 0.45
            dim.Text = "" dim.AutoButtonColor = false dim.Parent = sg
            dim.MouseButton1Click:Connect(closeInviteCard)
            local card = Instance.new("Frame")
            card.AnchorPoint = Vector2.new(0.5, 0.5) card.Position = UDim2.fromScale(0.5, 0.5)
            card.Size = UDim2.new(0, 340, 0, 400) card.BackgroundColor3 = Color3.fromRGB(14, 12, 26)
            card.ClipsDescendants = true card.Parent = sg
            local sc = Instance.new("UISizeConstraint") sc.MaxSize = Vector2.new(360, 420) sc.Parent = card
            local cc = Instance.new("UICorner") cc.CornerRadius = UDim.new(0, 18) cc.Parent = card
            local st = Instance.new("UIStroke") st.Color = Color3.fromRGB(114, 137, 218) st.Thickness = 2 st.Parent = card
            local bg = Instance.new("ImageLabel")
            bg.Size = UDim2.new(1, 0, 0, 190) bg.BackgroundColor3 = Color3.fromRGB(40, 30, 90) bg.BorderSizePixel = 0
            bg.Image = INVITE_IMG bg.ScaleType = Enum.ScaleType.Crop bg.Parent = card
            local g = Instance.new("UIGradient")
            g.Color = ColorSequence.new(Color3.fromRGB(88, 101, 242), Color3.fromRGB(170, 60, 200))
            g.Rotation = 35 g.Parent = bg
            task.delay(2.5, function()
                -- se a imagem não carregou, tenta o outro formato de id
                pcall(function() if bg.Parent and not bg.IsLoaded then bg.Image = INVITE_IMG_ALT end end)
            end)
            local fade = Instance.new("Frame")
            fade.Size = UDim2.new(1, 0, 0, 80) fade.Position = UDim2.new(0, 0, 0, 110) fade.BorderSizePixel = 0
            fade.BackgroundColor3 = Color3.fromRGB(14, 12, 26) fade.Parent = card
            local fg = Instance.new("UIGradient")
            fg.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
            fg.Rotation = 90 fg.Parent = fade
            local function lbl(txt, y, h, size, col, bold)
                local l = Instance.new("TextLabel")
                l.BackgroundTransparency = 1 l.Position = UDim2.new(0, 18, 0, y) l.Size = UDim2.new(1, -36, 0, h)
                l.Text = txt l.TextSize = size l.TextColor3 = col l.TextWrapped = true
                l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
                l.TextXAlignment = Enum.TextXAlignment.Left l.Parent = card
                return l
            end
            lbl("Kovak HUB", 150, 30, 26, Color3.fromRGB(255, 255, 255), true)
            lbl(T("Comunidade oficial: novidades, suporte, sugestões e keys.", "Official community: news, support, suggestions and keys."), 184, 40, 14, Color3.fromRGB(190, 190, 215), false)
            local link = lbl(inviteLink(), 226, 22, 15, Color3.fromRGB(125, 150, 255), true)
            local function btn(txt, y, col, fn)
                local b = Instance.new("TextButton")
                b.Position = UDim2.new(0, 18, 0, y) b.Size = UDim2.new(1, -36, 0, 38) b.BackgroundColor3 = col
                b.Text = txt b.TextSize = 15 b.Font = Enum.Font.GothamBold b.TextColor3 = Color3.new(1, 1, 1)
                b.AutoButtonColor = true b.Parent = card
                local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 10) c.Parent = b
                b.MouseButton1Click:Connect(function() pcall(fn) end)
                return b
            end
            btn(T("Entrar no Discord", "Join Discord"), 262, Color3.fromRGB(88, 101, 242), joinDiscord)
            btn(T("Convidar amigos para o jogo", "Invite friends to the game"), 306, Color3.fromRGB(60, 150, 110), inviteFriends)
            btn(T("Copiar mensagem da comunidade", "Copy community message"), 350, Color3.fromRGB(70, 60, 120), function()
                copyTo(promoText(), "Mensagem copiada. Cole onde quiser divulgar.", "Message copied. Paste it wherever you want to share.")
            end)
            local x = Instance.new("TextButton")
            x.AnchorPoint = Vector2.new(1, 0) x.Position = UDim2.new(1, -10, 0, 10) x.Size = UDim2.new(0, 30, 0, 30)
            x.BackgroundColor3 = Color3.fromRGB(0, 0, 0) x.BackgroundTransparency = 0.4 x.Text = "X" x.TextSize = 14
            x.Font = Enum.Font.GothamBold x.TextColor3 = Color3.new(1, 1, 1) x.Parent = card
            local xc = Instance.new("UICorner") xc.CornerRadius = UDim.new(1, 0) xc.Parent = x
            x.MouseButton1Click:Connect(closeInviteCard)
            card.Size = UDim2.new(0, 300, 0, 350) card.BackgroundTransparency = 1
            local TSv = K.Services.TweenService
            TSv:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 340, 0, 400), BackgroundTransparency = 0}):Play()
        end)
        if not ok then K.log("convite: " .. tostring(err)) end
    end

    local hero = DiscordTab:Section({Title = T("Entre na comunidade", "Join the community"), Opened = true})
    hero:Paragraph({
        Title = "Kovak HUB  -  Discord",
        Desc = T("Novidades, suporte, sugestões, keys e duelos. Entre, tire dúvidas e chame os amigos.", "News, support, suggestions, keys and duels. Join, ask questions and bring your friends.") .. "\n" .. inviteLink(),
        Thumbnail = INVITE_IMG, ThumbnailSize = 150,
        Image = "message-circle",
        Buttons = {
            {Title = T("Entrar", "Join"), Icon = "log-in", Callback = joinDiscord},
            {Title = T("Copiar convite", "Copy invite"), Icon = "copy", Callback = function() copyTo(inviteLink(), "Convite copiado.", "Invite copied.") end},
        },
    })
    hero:Button({Title = T("Abrir cartão do convite", "Open invite card"), Icon = "panel-top", Callback = openInviteCard})

    local share = DiscordTab:Section({Title = T("Enviar para amigos e comunidade", "Send to friends and community"), Opened = true})
    share:Paragraph({Title = T("Como divulgar", "How to share"), Desc = T(
        "Convidar amigos abre o convite do Roblox (ou copia o link do seu servidor). A mensagem da comunidade já vem pronta com o convite do Discord.",
        "Invite friends opens the Roblox invite (or copies your server link). The community message comes ready with the Discord invite.")})
    share:Button({Title = T("Convidar amigos para o jogo", "Invite friends to the game"), Icon = "users", Callback = inviteFriends})
    share:Button({Title = T("Copiar link do meu servidor", "Copy my server link"), Icon = "link", Callback = function()
        local l = serverLink()
        if l then copyTo(l, "Link do servidor copiado.", "Server link copied.")
        else K.notify("Discord", T("Servidor privado ou sem id: não dá para gerar link direto.", "Private server or no id: cannot build a direct link."), 4) end
    end})
    share:Button({Title = T("Copiar mensagem da comunidade", "Copy community message"), Icon = "copy", Callback = function()
        copyTo(promoText(), "Mensagem copiada. Cole onde quiser divulgar.", "Message copied. Paste it wherever you want to share.")
    end})

    local ds = DiscordTab:Section({Title = T("Servidor ao vivo", "Live server"), Opened = true})
    local live = ds:Paragraph({Title = T("Membros", "Members"), Desc = T("Toque em Atualizar para ver quantos membros estão online.", "Tap Refresh to see how many members are online.")})
    local function refreshLive()
        task.spawn(function()
            local ok, data = pcall(function()
                return HS:JSONDecode(K.httpGet("https://discord.com/api/v9/invites/" .. inviteLink():match("[^/]+$") .. "?with_counts=true"))
            end)
            if ok and type(data) == "table" and data.approximate_member_count then
                setDesc(live, T("Membros: ", "Members: ") .. tostring(data.approximate_member_count) .. T("  ·  Online: ", "  ·  Online: ") .. tostring(data.approximate_presence_count or "?")
                    .. "\n" .. inviteLink())
            else
                setDesc(live, T("Não consegui consultar o Discord agora. Convite: ", "Could not reach Discord now. Invite: ") .. inviteLink())
            end
        end)
    end
    ds:Button({Title = T("Atualizar contagem", "Refresh count"), Icon = "refresh-cw", Callback = refreshLive})
    task.defer(refreshLive)

    local sup = DiscordTab:Section({Title = T("Suporte rápido", "Quick support"), Opened = true})
    sup:Paragraph({Title = T("Relatório de bug", "Bug report"), Desc = T(
        "Copia um resumo com versão, classe, plataforma, executor, modo, módulos que falharam e a lista de funções ligadas. Cole no canal de suporte.",
        "Copies a summary with version, class, platform, executor, mode, failed modules and the list of enabled features. Paste it in the support channel.")})
    local bugText = ""
    sup:Input({Title = T("O que aconteceu?", "What happened?"), Placeholder = T("ex.: Supa não cola no inimigo", "e.g. Supa does not stick to the enemy"), Callback = function(v) bugText = tostring(v or "") end})
    sup:Button({Title = T("Copiar relatório", "Copy report"), Icon = "bug", Callback = function()
        local exec = "?"
        pcall(function() exec = tostring(identifyexecutor()) end)
        local on = {}
        for k, v in pairs(CFG) do if v == true then on[#on + 1] = k end end
        table.sort(on)
        local failed = K.failedModules and #K.failedModules > 0 and table.concat(K.failedModules, ", ") or T("nenhum", "none")
        local txt = table.concat({
            "**Kovak HUB " .. tostring(K.VERSION) .. " - " .. T("relatório", "report") .. "**",
            T("Problema: ", "Issue: ") .. (bugText ~= "" and bugText or "-"),
            T("Classe: ", "Class: ") .. tostring(K.getUIClass()) .. " | " .. tostring(K.PLATFORM) .. " | " .. tostring(MODE) .. " | " .. exec,
            T("Módulos com falha: ", "Failed modules: ") .. failed,
            T("Funções ligadas: ", "Enabled features: ") .. (#on > 0 and table.concat(on, ", ") or "-"),
            T("Recarga do dash: ", "Dash cooldown: ") .. tostring(CFG.DashCD),
        }, "\n")
        local ok = K.copyText(txt)
        K.notify("Discord", ok and T("Relatório copiado. Cole no suporte.", "Report copied. Paste it in support.") or T("Seu executor não tem área de transferência.", "Your executor has no clipboard."), 4)
    end})
    local sugText = ""
    sup:Input({Title = T("Sugestão de função", "Feature suggestion"), Placeholder = T("ex.: tech nova com dash lateral", "e.g. new tech with side dash"), Callback = function(v) sugText = tostring(v or "") end})
    sup:Button({Title = T("Copiar sugestão", "Copy suggestion"), Icon = "lightbulb", Callback = function()
        if sugText == "" then K.notify("Discord", T("Escreva a sugestão primeiro.", "Write the suggestion first."), 3) return end
        K.copyText("**" .. T("Sugestão para o Kovak HUB ", "Suggestion for Kovak HUB ") .. tostring(K.VERSION) .. "**\n" .. sugText)
        K.notify("Discord", T("Sugestão copiada. Cole no canal de sugestões.", "Suggestion copied. Paste it in the suggestions channel."), 4)
    end})

    local nw = DiscordTab:Section({Title = T("Novidades da V3", "What's new in V3"), Opened = false})
    nw:Paragraph({Title = "V3", Desc = T(
        "• Fantasma: invisível para os outros\n• Techs novos: Tech King, Twisted 4 giros, Solitude, Frog Jump\n• Lethal aceita mais animações\n• Infinite dash dispara na hora\n• Aba Diversão (fling, touch fling, shows)\n• Contador de mortes no ESP\n• Ajudante de tech, side dash curto, dash falso, de cabeça para baixo, atalhos do mapa e voltar onde morreu",
        "• Ghost: invisible to others\n• New techs: Tech King, Twisted 4-spin, Solitude, Frog Jump\n• Lethal accepts more animations\n• Infinite dash fires instantly\n• Fun tab (fling, touch fling, shows)\n• Death counter on ESP\n• Tech helper, short side dash, fake dash, upside down, map shortcuts and respawn where you died")})
    nw:Paragraph({Title = "V2.5", Desc = T(
        "• Aba Duelos (servidor privado, ranking, xadrez na espera)\n• Roda rápida, perfis e avisos animados\n• M1 Reset gruda a mira no oponente\n• Lixeira teleguiada\n• Side dash infinito e alcance do dash lateral\n• Anti-Kick com aviso na tela\n• Tela de carregamento com idioma e key",
        "• Duels tab (private server, ranking, chess while waiting)\n• Quick wheel, profiles and animated toasts\n• M1 Reset sticks the aim on the opponent\n• Homing trashcan\n• Infinite side dash and side dash range\n• Anti-Kick with on-screen alert\n• Loading screen with language and key")})
    nw:Paragraph({Title = "V2", Desc = T(
        "• Mini painel ao ligar cada tech\n• Checagem de dash antes de techs com dash\n• Techs giram só o personagem, sem Shift Lock\n• Gravar tech de verdade e desenhar tech\n• Radar, alerta de perigo e medidor de DPS\n• Auto block segura até o golpe acabar\n• Inglês completo",
        "• Mini panel when you enable each tech\n• Dash check before techs that dash\n• Techs turn only the character, no Shift Lock\n• Real tech recording and tech drawing\n• Radar, danger alerts and DPS meter\n• Auto block holds until the attack ends\n• Full English")})
    local rl = DiscordTab:Section({Title = T("Regras da comunidade", "Community rules"), Opened = false})
    rl:Paragraph({Title = T("Respeito", "Respect"), Desc = T("Sem spam, sem pedir key de graça, sem vazar o hub. Bugs e ideias vão nos canais certos.", "No spam, no begging for free keys, no leaking the hub. Bugs and ideas go in the right channels.")})
end

-- ===================== Preview (FREE) =====================

if K.getUIClass() == "FREE" then
    if MODE ~= "lite" then mods.preview.createPreviewTab(Window, WindUI) end
end

-- ===================== Class Preview (só EXECUTOR real) =====================

local function destroyUI()
    for _, h in ipairs(statusHandlers) do K.off("STATUS", h) end
    for _, h in ipairs(slotHandlers) do K.off("SLOT_CHANGED", h) end
    for _, h in ipairs(animHandlers) do K.off("ANIMS_CHANGED", h) end
    for _, h in ipairs(emoteHandlers) do K.off("EMOTES_CHANGED", h) end
    emoteHandlers = {}
    statusHandlers, slotHandlers, animHandlers = {}, {}, {}
    if hudConn then hudConn:Disconnect() hudConn = nil end
    pcall(function() Window:Destroy() end)
    pcall(function() hudGui:Destroy() end)
    K.WindUI = nil
    K.UI = nil
end

reloadUI = function()
    local src
    local ok = pcall(function() src = game:HttpGet(K.BASE_URL .. "ui.lua") end)
    if not ok or type(src) ~= "string" or #src == 0 then
        K.notify("Kovak", "Falha ao baixar ui.lua para recarregar.", 5)
        return
    end
    destroyUI()
    task.defer(function()
        local fn, err = loadstring(src, "=ui")
        if fn then
            local okRun, runErr = pcall(fn)
            if not okRun then K.log("reload ui: " .. tostring(runErr)) end
        else
            K.log("reload ui: " .. tostring(err))
        end
    end)
end
K.reloadUI = reloadUI
K.UI = {destroy = destroyUI}

mods.preview.onRedeem = function()
    pcall(function() Window:SelectTab(2) end)
    K.notify("Kovak", "Abra a aba Conta e cole sua key.", 5)
end

if K.KEY_CLASS == "EXECUTOR" then
    local PrevTab = Window:Tab({Title = "Class Preview", Icon = "palette"})
    local ps = PrevTab:Section({Title = T("Simular classe (só visual)", "Simulate class (visual only)"), Opened = true})
    ps:Paragraph({Title = T("Aviso", "Notice"), Desc = T("Muda apenas o que a UI mostra. Permissões reais continuam as da sua key.", "Only changes what the UI shows. Real permissions stay those of your key.")})
    local choice = K.getUIClass()
    ps:Dropdown({
        Title = T("Classe", "Class"), Values = {"FREE", "PREMIUM", "VIP", "ADMIN", "EXECUTOR"}, Value = choice,
        Callback = function(v) choice = v end,
    })
    ps:Button({Title = T("Aplicar", "Apply"), Icon = "check", Callback = function()
        if choice == "EXECUTOR" then
            pcall(writefile, K.SIMULATE_FILE, "")
            K.SIMULATED_CLASS = nil
        else
            pcall(writefile, K.SIMULATE_FILE, choice)
            K.SIMULATED_CLASS = choice
        end
        reloadUI()
    end})
    ps:Button({Title = T("Resetar", "Reset"), Icon = "undo", Callback = function()
        pcall(writefile, K.SIMULATE_FILE, "")
        K.SIMULATED_CLASS = nil
        reloadUI()
    end})
end

-- ===================== Boas-vindas (só na primeira vez) =====================

local welcomed = false
pcall(function() welcomed = isfile("KovakHUB_Welcome.txt") end)
if not welcomed then
    pcall(function() writefile("KovakHUB_Welcome.txt", "1") end)
    pcall(function()
        WindUI:Popup({
            Title = "Kovak HUB " .. K.VERSION,
            Icon = "crown",
            Content = T("Classe: ", "Class: ") .. tostring(K.getUIClass()) .. "\nPrimeiro passo: aba Calibração.\nDiscord: " .. K.DISCORD_INVITE,
            Buttons = {
                {Title = T("Copiar Discord", "Copy Discord"), Icon = "copy", Variant = "Primary", Callback = copyDiscord},
                {Title = T("Entendi", "Got it"), Variant = "Tertiary"},
            },
        })
    end)
end

K.notify("Kovak HUB", "Carregado como " .. tostring(K.getUIClass()), 4)
