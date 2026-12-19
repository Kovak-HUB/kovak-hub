-- Kovak HUB V3 - sukuna
-- VFX dos cortes de M1 do EXECUTOR. Nenhuma animação customizada é tocada:
-- o EXECUTOR detecta o M1 do TSB e faz broadcast; cada cliente com o script cria
-- o VFX LOCALMENTE no personagem dele. Quem não tem o script não recebe nada.
--
-- Limitações: depende do canal de mensagens de utils (ver limitações lá) e o
-- remetente é identificado por K.DETECTED_TIERS (autodeclarado, forjável).
-- O "ângulo" por índice é aplicado como inclinação (roll) do plano do corte.

local K = shared.Kovak
local S = {}
K.mods.sukuna = S

local RS = K.Services.RunService
local Players = K.Services.Players
local CFG = K.CFG
local LP = K.LP

local M1_IDS = {
    ["13532562418"] = 1, -- 1º M1
    ["13532600125"] = 2, -- 2º M1
    ["13532604085"] = 3, -- 3º M1
}
local ANGLES = {[1] = -35, [2] = 0, [3] = 35}
local SLASH_TEXTURE = "rbxassetid://258128463"
local SLASH_SOUND = "91610371064289"
local LIFETIME = 0.35
local DESTROY_AFTER = 0.55
local BROADCAST_GAP = 0.15

local animConn
local charConn
local lastBroadcast = 0
local registered = false
local broadcasting = false

-- Cortes finos e rápidos: lâminas de luz (núcleo branco + borda vermelha) que riscam o ar na frente do personagem
-- e somem em seguida, com faíscas e um clarão. Padrão por golpe: 1 = \\ , 2 = / e / , 3 = X + riscos extras.
local PATTERNS = {
    [1] = {{-38, 0, 0, 12}, {-34, 0.7, 0.5, 8}},
    [2] = {{35, 0, 0, 12}, {40, -0.8, -0.4, 8}, {32, 0.6, 0.8, 7}},
    [3] = {{-40, 0, 0, 13}, {40, 0, 0, 13}, {0, 0, 0, 10}, {-70, 0.5, 0, 7}, {70, -0.5, 0, 7}},
}
local TweenService = game:GetService("TweenService")

local function blade(cf, len, delay)
    local function mk(thick, color, transp)
        local p = Instance.new("Part")
        p.Name = "KovakSlash"
        p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false
        p.Material = Enum.Material.Neon
        p.Color = color
        p.Transparency = 1
        p.Size = Vector3.new(0.4, thick, thick)
        p.CFrame = cf
        p.Parent = workspace
        return p
    end
    local outer = mk(0.34, Color3.fromRGB(255, 20, 40), 0.15)
    local core = mk(0.11, Color3.fromRGB(255, 255, 255), 0)
    task.delay(delay, function()
        if not outer.Parent then return end
        outer.Transparency, core.Transparency = 0.15, 0
        local grow = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(outer, grow, {Size = Vector3.new(len, 0.34, 0.34)}):Play()
        TweenService:Create(core, grow, {Size = Vector3.new(len, 0.11, 0.11)}):Play()
        task.delay(0.09, function()
            local fade = TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            TweenService:Create(outer, fade, {Transparency = 1, Size = Vector3.new(len, 0.02, 0.02)}):Play()
            TweenService:Create(core, fade, {Transparency = 1, Size = Vector3.new(len, 0.01, 0.01)}):Play()
        end)
    end)
    K.Services.Debris:AddItem(outer, 0.7)
    K.Services.Debris:AddItem(core, 0.7)
    return outer
end

function S.spawnSlashVFX(char, index)
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    local pattern = PATTERNS[index] or PATTERNS[1]
    local base = root.CFrame * CFrame.new(0, 0.6, -5)
    local first
    for i, d in ipairs(pattern) do
        local tilt, ox, oy, len = d[1], d[2], d[3], d[4]
        local cf = base * CFrame.new(ox, oy, 0) * CFrame.Angles(0, 0, math.rad(tilt))
        local b = blade(cf, len, (i - 1) * 0.04)
        first = first or b
    end
    if first then
        local flash = Instance.new("PointLight")
        flash.Color = Color3.fromRGB(255, 40, 60)
        flash.Brightness = 6
        flash.Range = 16
        flash.Parent = first
        TweenService:Create(flash, TweenInfo.new(0.3), {Brightness = 0}):Play()
        local em = K.createParticle(first, {
            Texture = SLASH_TEXTURE,
            Color = ColorSequence.new(Color3.fromRGB(255, 30, 50)),
            Lifetime = NumberRange.new(0.2, 0.4),
            Speed = NumberRange.new(8, 18),
            SpreadAngle = Vector2.new(360, 360),
            Size = NumberSequence.new(0.35, 0),
            LightEmission = 1,
            Rate = 0,
        })
        if em then em:Emit(18) end
    end
    K.playSound(SLASH_SOUND, root, 1)
end

-- Handler de mensagem: só aceita remetente detectado como EXECUTOR
function S.handleSukunaMessage(sender, index)
    if not CFG.SukunaVFX then return end
    if K.DETECTED_TIERS[sender] ~= "EXECUTOR" then return end
    local i = tonumber(index)
    if not i or i < 1 or i > 3 then return end
    local plr = Players:FindFirstChild(sender)
    if not plr or not plr.Character then return end
    S.spawnSlashVFX(plr.Character, math.floor(i))
end

local function hookCharacter(char)
    if animConn then animConn:Disconnect() animConn = nil end
    task.spawn(function()
        local hum = char:WaitForChild("Humanoid", 10)
        if not hum then return end
        local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 10)
        if not animator then return end
        animConn = animator.AnimationPlayed:Connect(function(track)
            if not broadcasting then return end
            local id = K.animIdOf(track)
            local index = id and M1_IDS[id]
            if not index then return end
            local now = tick()
            if now - lastBroadcast < BROADCAST_GAP then return end
            lastBroadcast = now
            if CFG.SukunaVFX then S.spawnSlashVFX(char, index) end -- o remetente não recebe a própria mensagem
            K.broadcastMessage("SUKUNA:" .. index)
        end)
    end)
end

function S.startBroadcast()
    if not K.canUse("EXECUTOR") then return end
    S.stopBroadcast()
    broadcasting = true
    if LP.Character then hookCharacter(LP.Character) end
    charConn = LP.CharacterAdded:Connect(hookCharacter)
end

function S.stopBroadcast()
    broadcasting = false
    if animConn then animConn:Disconnect() animConn = nil end
    if charConn then charConn:Disconnect() charConn = nil end
end

-- Idempotente: pode ser chamado de novo depois que a key for validada
function S.init()
    if not registered then
        registered = true
        K.on("SUKUNA", S.handleSukunaMessage)
    end
    if K.canUse("EXECUTOR") and CFG.SukunaM1 then
        S.startBroadcast()
    end
end

function S.stopAll()
    S.stopBroadcast()
end

S.init()

return S
