-- Kovak HUB V3 - delta (assistente)
-- Assistente local da aba "Delta". Entende português e inglês (inclusive gírias), troca de idioma sozinha ou
-- quando pedido, conversa, dá dicas, acha e LIGA/DESLIGA funções do hub, executa ações rápidas (parar tudo,
-- restaurar botões, rejoin, server hop, anti-lag...), roda techs e procura scripts na internet
-- (só lista título e link, NUNCA executa nada). Não usa IA externa: tudo vem de regras e dos dados do hub.

local K = shared.Kovak
local S = {}
K.mods.delta = S

local CFG = K.CFG
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
if CFG.DeltaOn == nil then CFG.DeltaOn = true end
if CFG.DeltaLang == nil then CFG.DeltaLang = "" end -- "" = segue o idioma do hub
pcall(K.loadConfig)

S.lastScripts = {}
S.pending = nil -- lista de funções esperando "1/2/3" para escolher

-- ===================== idioma =====================
local function lang()
    if CFG.DeltaLang == "pt" or CFG.DeltaLang == "en" then return CFG.DeltaLang end
    if S._msgLang == "pt" or S._msgLang == "en" then return S._msgLang end
    return (K.getLang and K.getLang()) or "pt"
end
local function R(pt, en) return lang() == "en" and en or pt end
local function pick(list) return list[math.random(#list)] end
local function RP(ptList, enList) return pick(lang() == "en" and enList or ptList) end

-- ===================== normalização (acentos, gírias) =====================
local ACC = {["á"]="a",["à"]="a",["â"]="a",["ã"]="a",["ä"]="a",["é"]="e",["è"]="e",["ê"]="e",["í"]="i",["ì"]="i",["î"]="i",
    ["ó"]="o",["ò"]="o",["ô"]="o",["õ"]="o",["ö"]="o",["ú"]="u",["ù"]="u",["û"]="u",["ü"]="u",["ç"]="c",["ñ"]="n"}
local function deacc(s)
    s = tostring(s or ""):lower()
    return (s:gsub("[\195][\128-\191]", function(c) return ACC[c] or c end))
end

local SLANG = {
    -- português
    vc = "voce", vcs = "voces", voc = "voce", blz = "beleza", vlw = "valeu", vlww = "valeu", tmj = "tamo junto", pq = "porque", pk = "porque",
    tb = "tambem", tbm = "tambem", n = "nao", nn = "nao", q = "que", oq = "o que", pfv = "por favor", pf = "por favor", plmds = "por favor",
    eae = "e ai", eai = "e ai", fala = "e ai", salve = "oi", opa = "oi", oie = "oi", oii = "oi", oiii = "oi", olaa = "ola", mt = "muito", mto = "muito",
    hj = "hoje", td = "tudo", tdb = "tudo bem", tdbm = "tudo bem", sdds = "saudade", fds = "", slk = "", sla = "", mn = "mano", mlk = "", brother = "bro",
    ngm = "ninguem", dnv = "de novo", tlg = "", tlgd = "", msm = "mesmo", cmg = "comigo", ctg = "contigo", add = "adicionar", dps = "depois",
    qnd = "quando", qd = "quando", cm = "como", ond = "onde", vdd = "verdade", flw = "tchau", falou = "tchau", fmz = "firmeza", suave = "tranquilo",
    bom = "bom", tranks = "tranquilo", trampo = "trabalho", parca = "parceiro", migs = "amigo", migo = "amigo", mano = "", cara = "", mn = "",
    kk = "", kkk = "", kkkk = "", kkkkk = "", rs = "", rsrs = "", haha = "", hahaha = "", kkj = "",
    -- inglês
    sup = "hello", wassup = "whats up", wsp = "whats up", yo = "hello", hey = "hello", heyy = "hello", hii = "hello", hiii = "hello", hallo = "hello",
    thx = "thanks", ty = "thanks", tysm = "thanks", tks = "thanks", pls = "please", plz = "please", u = "you", ur = "your", r = "are", y = "why",
    wanna = "want to", gonna = "going to", gotta = "have to", idk = "i dont know", ngl = "", tbh = "", lol = "", lmao = "", omg = "", bruh = "",
    dude = "", bro = "", fam = "", bruv = "", rn = "now", np = "no problem", brb = "", gg = "good game", wdym = "what do you mean",
    hru = "how are you", howdy = "hello", cya = "bye", ttyl = "bye", gn = "good night", gm = "good morning", nvm = "never mind", ik = "i know",
}

local function tokens(text)
    local q = deacc(text):gsub("[%p]", function(c) return (c == "'" ) and "" or " " end)
    local out = {}
    for w in q:gmatch("%S+") do
        local r = SLANG[w]
        if r == nil then out[#out + 1] = w
        elseif r ~= "" then for x in r:gmatch("%S+") do out[#out + 1] = x end end
    end
    return out
end

local function has(set, ...)
    for _, w in ipairs({...}) do if set[w] then return true end end
    return false
end
local function hasPhrase(q, ...)
    for _, p in ipairs({...}) do if q:find(p, 1, true) then return true end end
    return false
end

-- marcadores de idioma para detectar automaticamente
local PT_W = {oi=1, ola=1, voce=1, nao=1, tudo=1, bem=1, obrigado=1, valeu=1, quero=1, como=1, onde=1, fazer=1, ligar=1, desligar=1, ajuda=1, por=1, favor=1,
    que=1, uma=1, para=1, mais=1, muito=1, bom=1, dia=1, noite=1, tarde=1, preciso=1, falar=1, fale=1, portugues=1, ingles=1, porque=1, esta=1, estou=1, meu=1, minha=1}
local EN_W = {hello=1, hi=1, how=1, are=1, you=1, the=1, what=1, please=1, thanks=1, want=1, turn=1, enable=1, disable=1, help=1, can=1, speak=1, english=1, why=1,
    where=1, my=1, with=1, ["not"]=1, working=1, good=1, morning=1, night=1, is=1, ["do"]=1, does=1, need=1, make=1, show=1, find=1, tell=1, me=1, your=1}
local function detectLang(tk)
    local pt, en = 0, 0
    for _, w in ipairs(tk) do
        if PT_W[w] then pt = pt + 1 end
        if EN_W[w] then en = en + 1 end
    end
    if en > pt then return "en" end
    if pt > en then return "pt" end
    return nil
end

-- ===================== base de dicas =====================
-- {palavras-chave, pt, en}
local TIPS = {
    {{"404", "carrega", "load", "loader", "github", "nao abre", "not loading", "wont load", "erro ao carregar"},
        "Erro 404 no loader: o repositório precisa ser Kovak-HUB/kovak-hub (branch main) com TODOS os .lua na raiz. Se faltar um arquivo, o nome dele aparece na tela amarela/vermelha. Diga 'diagnóstico' para eu listar o que falhou.",
        "404 on the loader: the repo must be Kovak-HUB/kovak-hub (branch main) with ALL .lua files in the root. A missing file shows its name on the yellow/red screen. Say 'diagnostics' and I will list what failed."},
    {{"lag", "fps", "travando", "pesado", "laggy", "stutter", "slow game", "low fps"},
        "Para lag: diga 'ligar anti-lag' (nível 2 já ajuda; o nível 3 deixa o mapa liso). Em Ultra também há 'Reduzir lag' e 'Remover efeitos de tela'.",
        "For lag: say 'turn on anti-lag' (level 2 helps a lot; level 3 flattens the map). Ultra also has 'Reduce lag' and 'Remove screen effects'."},
    {{"botao", "botoes", "mobile", "celular", "sumiu", "buttons", "missing buttons", "touch", "phone"},
        "Se os botões do jogo sumirem: diga 'restaurar botões' (ou Início > Restaurar botões do jogo). No celular prefira os botões arrastáveis do hub (HITBOX, PANIC, techs na tela).",
        "If game buttons disappear: say 'restore buttons' (or Home > Restore game buttons). On mobile prefer the draggable hub buttons (HITBOX, PANIC, on-screen techs)."},
    {{"block", "bloq", "defesa", "defender", "defense", "parry", "autoblock"},
        "Defesa: AutoBlock (Combate) agora segura o block até TODOS os golpes inimigos acabarem; ajuste 'Máximo com block aberto'. Também há Fugir de ult, Anti Death Counter e Travar no inimigo ao bloquear. Calibre antes: o AutoBlock depende das animações de ataque.",
        "Defense: AutoBlock (Combat) now holds block until ALL enemy attacks end; tune 'Max block time'. There is also Dodge ult, Anti Death Counter and Lock on while blocking. Calibrate first: AutoBlock depends on attack animations."},
    {{"tech", "combo", "gravar", "record", "techs"},
        "Tech Lib > Criar minha tech: toque em Gravar, faça a sequência (ou use o painel de botões que aparece) e Parar. Dá para editar o programa na caixa e testar. Diga 'listar techs' para ver as da biblioteca.",
        "Tech Lib > Create my tech: tap Record, do the sequence (or use the button panel that appears) and Stop. You can edit the program and test it. Say 'list techs' to see the library."},
    {{"hitbox", "hit box", "expander", "reach"},
        "Hitbox: aba Hitbox e Farm. O botão HITBOX pega o mais próximo; 'Hitbox em todos' pega todo mundo. Depende do servidor aceitar o tamanho vindo do cliente, teste primeiro em um alvo.",
        "Hitbox: Hitbox & Farm tab. The HITBOX button targets the nearest; 'Hitbox on everyone' hits all. It depends on the server accepting client sizes, test on one target first."},
    {{"farm", "suiryu", "afk", "autofarm", "auto farm"},
        "Hit Farm: fica numa plataforma alta com hitbox gigante batendo M1 e skills em rodízio (usa a hotbar, não precisa calibrar), tenta a ult de tempos em tempos e mostra tempo e mortes. Auto Kill e Kill Steal também usam skills agora.",
        "Hit Farm: sits on a high platform with a giant hitbox spamming M1 and rotating skills (uses the hotbar, no calibration needed), tries the ult now and then and shows time and deaths. Auto Kill and Kill Steal use skills too."},
    {{"moveset", "gojo", "animacao", "swap", "skin de golpe", "animation swap"},
        "Movesets: aba Movesets > Meu moveset. Instale o pacote Gojo ou crie regras (gatilho -> animação nova). Ligue o 'Modo aprender' para ver o ID de cada golpe. É visual: o dano continua o do golpe original e o som original é silenciado.",
        "Movesets: Movesets tab > My moveset. Install the Gojo pack or build rules (trigger -> new animation). Turn on Learn mode to see each move's ID. It is visual: damage stays the original move's and the original sound is muted."},
    {{"key", "chave", "senha", "premium", "vip", "classe"},
        "A key é pedida ao abrir e fica salva em KovakHUB_Key.txt. Se estiver errada, apague esse arquivo e execute de novo. Suporte: ",
        "The key is asked on open and saved in KovakHUB_Key.txt. If it is wrong, delete that file and run again. Support: "},
    {{"arcade", "panic", "orbital", "rastreador", "tracker"},
        "Aba Arcade: rastreador de skills inimigas (com aviso de ult), contador de combo, botão PANIC, botões de tech na tela, Auto-GG, câmera orbital, HUD, anti-fling e anti-void.",
        "Arcade tab: enemy skill tracker (with ult alert), combo counter, PANIC button, on-screen tech buttons, Auto-GG, orbit camera, HUD, anti-fling and anti-void."},
    {{"gravar", "gravacao", "desenhar", "desenho", "record", "drawing", "macro"},
        "Aba Techs: 'Gravar tech' guarda o que o jogo enviou e o seu caminho em volta do inimigo; 'Desenhar tech' abre um quadro onde você traça o caminho e coloca dash, M1, golpes. Diga 'gravar tech', 'parar gravação', 'desenhar tech' ou 'executar gravada NOME'.",
        "Techs tab: 'Record tech' stores what the game sent plus your path around the enemy; 'Draw tech' opens a board where you trace the path and place dash, M1, moves. Say 'record tech', 'stop recording', 'draw tech' or 'run recorded NAME'."},
    {{"radar", "hud", "dps", "alerta", "danger"},
        "Aba Ao vivo: radar de inimigos, setas de perigo e medidor de DPS com barra de recarga do dash. Diga 'ligar radar'.",
        "Live tab: enemy radar, danger arrows and a DPS meter with a dash cooldown bar. Say 'turn on radar'."},
    {{"dash", "m1", "shift", "cooldown"},
        "Dash e M1 usam o remote do seu personagem direto (Tech Lib > Entrada direta). Se um golpe não sai, desligue e ligue 'Entrada direta' e veja a Calibração. Para dash sem cooldown use Poder > Dash sem cooldown.",
        "Dash and M1 use your character's remote directly (Tech Lib > Direct input). If a move does not fire, toggle 'Direct input' and check Calibration. For no dash cooldown use Power > No dash cooldown."},
    {{"trash", "lixeira", "trashcan"},
        "Trashcan: aba Trashcan. Ele pega a lixeira, vai atrás do alvo com pouca vida e joga; agora puxa a lixeira arremessada até o alvo por ~1s. Se não causar dano, o servidor provavelmente não aceitou a física do cliente; aumente 'Atrás do alvo' e teste perto.",
        "Trashcan: Trashcan tab. It grabs a can, goes behind a low-HP target and throws; it now pulls the thrown can to the target for ~1s. If it deals no damage the server probably rejected client physics; raise 'Behind target' and test up close."},
    {{"supa", "meow", "oreo", "kakyo", "kitty", "boomy", "lee", "king"},
        "Techs de uppercut/lethal/twisted ficam em Hitbox e Farm > Techs. Cada uma reage à sua animação (uppercut calibrado, Lethal ou Twisted). A Meow é a mais testada; as outras viram você para o alvo, dão dash e puxam até ele. Ajuste os tempos no editor.",
        "Uppercut/lethal/twisted techs live in Hitbox & Farm > Techs. Each reacts to your animation (calibrated uppercut, Lethal or Twisted). Meow is the most tested; the others turn you to the target, dash and pull you in. Tune the timings in the editor."},
    {{"slam", "lay", "deitar", "deitado"},
        "Slam Lay: depois do seu golpe, se o inimigo cai, você deita na cabeça dele e dá dash. Agora ele fica até o inimigo levantar (ou 1,8 s), mesmo se você bater; ajuste 'SlamMax' se quiser mais.",
        "Slam Lay: after your hit, if the enemy drops you lay on his head and dash. It now stays until he stands (or 1.8 s) even if you hit; adjust 'SlamMax' for more."},
    {{"calibr", "calibrar", "calibrate", "calibration"},
        "Calibração: grave cada ação (M1, golpes, ult, dash, block) fazendo ela uma vez no jogo. As techs e o AutoBlock usam isso. Golpes 1-4 também funcionam pela hotbar sem calibrar.",
        "Calibration: record each action (M1, moves, ult, dash, block) by doing it once in game. Techs and AutoBlock use it. Moves 1-4 also work through the hotbar without calibrating."},
    {{"idioma", "language", "traduc", "translat"},
        "O idioma do hub é escolhido ao abrir. Para mudar, apague KovakHUB_Lang.txt e KovakHUB_LangSkip.txt e execute de novo. Eu mudo de idioma dizendo 'fale em inglês' / 'speak portuguese'.",
        "The hub language is chosen on open. To change it delete KovakHUB_Lang.txt and KovakHUB_LangSkip.txt and run again. I switch language when you say 'speak english' / 'fale em português'."},
    {{"ban", "banido", "detect", "detectado", "safe", "seguro"},
        "Nenhum script é 100% indetectável. Use anti-kick/nomes aleatórios (Proteção), evite spam de remotes e não mostre o hub em live. Diga 'parar tudo' se precisar sumir rápido.",
        "No script is 100% undetectable. Use anti-kick/random names (Shield), avoid remote spam and do not show the hub on stream. Say 'stop everything' if you need to vanish fast."},
}

-- ===================== busca de scripts na web =====================
local function scriptSearch(q, cb)
    task.spawn(function()
        local url = "https://scriptblox.com/api/script/search?max=6&q=" .. HttpService:UrlEncode(q)
        local ok, res = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
        local list = ok and type(res) == "table" and res.result and res.result.scripts
        if type(list) ~= "table" or #list == 0 then
            cb(R("Não achei scripts para '" .. q .. "' (ou a busca está fora do ar).", "I found no scripts for '" .. q .. "' (or search is down)."))
            return
        end
        S.lastScripts = {}
        local lines = {R("Achei estes (só links, não executo nada):", "Found these (links only, I run nothing):")}
        for i, sc in ipairs(list) do
            local link = "https://scriptblox.com/script/" .. tostring(sc.slug or "")
            S.lastScripts[i] = link
            local gname = type(sc.game) == "table" and sc.game.name or "?"
            lines[#lines + 1] = i .. ") " .. tostring(sc.title or "?") .. "  [" .. tostring(gname) .. "]"
        end
        lines[#lines + 1] = R("Diga 'copiar 1' para copiar o link. Confira o código antes de usar qualquer script de terceiros.", "Say 'copy 1' to copy the link. Review the code before using any third-party script.")
        cb(table.concat(lines, "\n"))
    end)
end

-- ===================== ações =====================
local function mod(name) return K.mods[name] end

local function toggleResults(res, on, cb)
    if #res == 0 then
        cb(R("Não achei nenhuma função com esse nome. Tente outra palavra ou veja a aba Buscar.", "I found no feature with that name. Try another word or use the Search tab."))
        return
    end
    local toggles = {}
    for _, e in ipairs(res) do if e.fn then toggles[#toggles + 1] = e end end
    if #toggles == 0 then
        cb(R("Isso não é um interruptor (talvez seja um botão/tech). Use a aba Buscar.", "That is not a switch (maybe a button/tech). Use the Search tab."))
        return
    end
    if #toggles == 1 or #toggles <= 2 and toggles[1].title:lower() == toggles[2].title:lower() then
        local ok = K.uiToggle and K.uiToggle(toggles[1], on)
        cb((ok and R("Pronto: ", "Done: ") or R("Não consegui mexer em: ", "Could not change: ")) .. toggles[1].title .. " -> " .. (on and "ON" or "OFF"))
        return
    end
    S.pending = {list = toggles, on = on}
    local lines = {R("Achei várias. Responda com o número:", "Found several. Reply with the number:")}
    for i = 1, math.min(#toggles, 6) do lines[#lines + 1] = i .. ") " .. toggles[i].title end
    cb(table.concat(lines, "\n"))
end

local function listTechs(cb)
    local tl = mod("techlib")
    if not tl then cb(R("Biblioteca de techs indisponível.", "Tech library unavailable.")) return end
    local names = {}
    for i, n in ipairs(tl.ORDER or {}) do if i <= 14 then names[#names + 1] = n end end
    cb(R("Algumas techs (diga 'executar tech NOME'): ", "Some techs (say 'run tech NAME'): ") .. table.concat(names, ", ") .. R(". Veja todas na aba Tech Lib.", ". See all in the Tech Lib tab."))
end

local function runTech(term, cb)
    local tl = mod("techlib")
    if not tl then cb(R("Biblioteca de techs indisponível.", "Tech library unavailable.")) return end
    local found = tl.search(term)
    if #found == 0 then
        local v1 = mod("v1")
        for _, nm in ipairs(v1 and v1.macroNames() or {}) do
            if deacc(nm):find(term, 1, true) then
                local ok, why = v1.macroPlay(nm)
                cb(ok and (R("Executando ", "Running ") .. nm) or (R("Não deu: ", "Failed: ") .. tostring(why)))
                return
            end
        end
        cb(R("Não achei tech '" .. term .. "'.", "I found no tech '" .. term .. "'.")) return
    end
    local ok, err = tl.run(found[1])
    cb(ok and (R("Executando a tech ", "Running tech ") .. found[1]) or (R("Não deu: ", "Failed: ") .. tostring(err)))
end

local function status(cb)
    local ping = 0
    pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) end)
    local fps = 0
    pcall(function() fps = math.floor(1 / game:GetService("RunService").RenderStepped:Wait()) end)
    cb(R("Classe ", "Class ") .. tostring(K.getUIClass()) .. " · " .. tostring(K.PLATFORM) .. " · ping " .. ping .. "ms · ~" .. fps .. " fps · " .. #Players:GetPlayers() .. R(" jogadores no servidor.", " players in server."))
end

local JOKES_PT = {
    "Por que o dummy nunca ganha? Porque ele sempre leva o combo inteiro e fica parado olhando.",
    "O que o 4º M1 disse pro Twisted? 'Vai que eu te encontro depois do dash'.",
    "Meu cooldown é tão grande que até a ult pediu desconto.",
    "Cuidado: se o block não segurar, culpa do ping, nunca do jogador.",
}
local JOKES_EN = {
    "Why does the dummy never win? It takes the whole combo and just stares.",
    "What did the 4th M1 tell Twisted? 'Catch you after the dash'.",
    "My cooldown is so long even the ult asked for a discount.",
    "If the block did not hold, blame the ping, never the player.",
}

-- ===================== cérebro =====================
function S.ask(text, cb)
    if not CFG.DeltaOn then cb(R("Estou desligada. Ligue o toggle da aba para falar comigo.", "I am off. Turn on the tab toggle to talk to me.")) return end
    local raw = tostring(text or "")
    local tk = tokens(raw)
    local q = table.concat(tk, " ")
    local set = {}
    for _, w in ipairs(tk) do set[w] = true end
    if q == "" then
        cb(R("Pode perguntar. Ex.: 'ligar anti-lag', 'parar tudo', 'procure script tsb', 'listar techs', 'como reduzir lag'.", "Ask away. E.g. 'turn on anti-lag', 'stop everything', 'search script tsb', 'list techs', 'how to reduce lag'."))
        return
    end

    -- auto-detecção de idioma (sem sobrescrever escolha manual)
    S._msgLang = detectLang(tk)

    -- escolha numérica depois de uma lista
    local num = q:match("^(%d+)$")
    if num and S.pending then
        local e = S.pending.list[tonumber(num)]
        local on = S.pending.on
        S.pending = nil
        if not e then cb(R("Número inválido.", "Invalid number.")) return end
        local ok = K.uiToggle and K.uiToggle(e, on)
        cb((ok and R("Pronto: ", "Done: ") or R("Falhou: ", "Failed: ")) .. e.title .. " -> " .. (on and "ON" or "OFF"))
        return
    end

    -- trocar idioma
    if hasPhrase(q, "ingles", "english", "portugues", "portuguese", "idioma", "language") and (has(set, "fale", "fala", "falar", "speak", "talk", "mude", "mudar", "troque", "trocar", "change", "switch", "use", "responde", "reply", "em", "in", "para", "to", "pode", "can", "voce", "you")) then
        local toEn = hasPhrase(q, "ingles", "english")
        CFG.DeltaLang = toEn and "en" or "pt"
        pcall(K.saveConfig)
        cb(toEn and "Sure! I will talk to you in English from now on. Say 'fale em português' to switch back." or "Claro! Vou falar em português daqui pra frente. Diga 'speak english' para voltar ao inglês.")
        return
    end
    if hasPhrase(q, "idioma automatico", "auto language", "mesmo idioma do hub", "follow hub language") then
        CFG.DeltaLang = ""
        cb(R("Ok, vou seguir o idioma do hub.", "Ok, I will follow the hub language."))
        return
    end

    -- copiar link de script
    local n = q:match("^copiar%s+(%d+)") or q:match("^copy%s+(%d+)")
    if n then
        local link = S.lastScripts[tonumber(n)]
        if not link then cb(R("Não tenho esse número. Faça uma busca de script primeiro.", "I do not have that number. Run a script search first.")) return end
        cb(K.copyText(link) and (R("Link copiado: ", "Link copied: ") .. link) or (R("Seu executor não tem clipboard. Link: ", "Your executor has no clipboard. Link: ") .. link))
        return
    end
    -- procurar script
    local sq = q:match("^procur%a*%s+script%s+(.+)") or q:match("^buscar%s+script%s+(.+)") or q:match("^script%s+(.+)")
        or q:match("^search%s+script%s+(.+)") or q:match("^find%s+script%s+(.+)") or q:match("^look%s+for%s+script%s+(.+)") or q:match("^scripts?%s+for%s+(.+)")
    if sq then scriptSearch(sq, cb) return end

    -- V1: dash, gravação, desenho
    local v1 = mod("v1")
    if v1 then
        if hasPhrase(q, "calibrar dash", "calibrar o dash", "calibrate dash", "calibrate the dash", "medir dash", "dash cooldown") then
            if v1.learnDashCD() then cb(R("Calibrando o dash por 10 s. Fique em campo aberto.", "Calibrating dash for 10 s. Stay in open ground.")) else cb(R("Não deu para calibrar agora.", "Could not calibrate now.")) end
            return
        end
        if hasPhrase(q, "dash pronto", "dash esta pronto", "dash ready", "is the dash ready", "dash disponivel", "dash available") then
            local ok, rem = K.dashReady()
            cb(ok and R("O dash está pronto.", "The dash is ready.") or (R("Dash em recarga: ", "Dash on cooldown: ") .. string.format("%.1fs", rem)))
            return
        end
        if hasPhrase(q, "desenhar tech", "abrir desenho", "quadro de desenho", "draw tech", "drawing board", "open drawing") then
            v1.drawOpen()
            cb(R("Quadro aberto. Desenhe o caminho com ✏ e coloque as ações.", "Board opened. Draw the path with ✏ and place the actions."))
            return
        end
        if hasPhrase(q, "gravar tech", "comecar a gravar", "iniciar gravacao", "start recording", "record tech", "record a tech") then
            cb(v1.macroStart() and R("Gravando. Faça a tech e diga 'parar gravação'.", "Recording. Do the tech and say 'stop recording'.") or R("Não consegui iniciar a gravação.", "Could not start recording."))
            return
        end
        if hasPhrase(q, "parar gravacao", "parar de gravar", "salvar gravacao", "stop recording", "save recording") then
            local nm = v1.macroStop()
            cb(nm and (R("Salvo como ", "Saved as ") .. nm) or R("Não há gravação em andamento.", "No recording in progress."))
            return
        end
        local mq = q:match("^execut%a*%s+gravada%s+(.+)") or q:match("^run%s+recorded%s+(.+)") or q:match("^tocar%s+(.+)") or q:match("^play%s+(.+)")
        if mq then
            for _, nm in ipairs(v1.macroNames()) do
                if deacc(nm):find(mq, 1, true) then
                    local ok, why = v1.macroPlay(nm)
                    cb(ok and (R("Executando ", "Running ") .. nm) or (R("Não deu: ", "Failed: ") .. tostring(why)))
                    return
                end
            end
        end
        if hasPhrase(q, "listar gravadas", "techs gravadas", "list recorded", "recorded techs") then
            local l = v1.macroNames()
            cb(#l > 0 and (R("Gravadas/desenhadas: ", "Recorded/drawn: ") .. table.concat(l, ", ")) or R("Nenhuma ainda.", "None yet."))
            return
        end
    end

    -- executar tech
    local tq = q:match("^execut%a*%s+tech%s+(.+)") or q:match("^rodar%s+tech%s+(.+)") or q:match("^usar%s+tech%s+(.+)") or q:match("^run%s+tech%s+(.+)") or q:match("^use%s+tech%s+(.+)") or q:match("^tech%s+(.+)")
    if tq then runTech(tq, cb) return end
    if hasPhrase(q, "listar techs", "lista de techs", "quais techs", "list techs", "what techs", "show techs") then listTechs(cb) return end

    -- ligar / desligar funções
    local onWords = {"ligar", "liga", "ativar", "ative", "ativa", "habilitar", "enable", "turn on", "switch on", "activate", "start", "iniciar", "bota", "colocar", "put on"}
    local offWords = {"desligar", "desliga", "desativar", "desative", "desativa", "desabilitar", "disable", "turn off", "switch off", "deactivate", "stop", "parar", "tirar", "tira", "remove", "remover"}
    local function lead(list)
        for _, w in ipairs(list) do
            local rest = q:match("^" .. w .. "%s+(.+)") or q:match("^pode%s+" .. w .. "%s+(.+)") or q:match("^please%s+" .. w .. "%s+(.+)") or q:match("^por favor%s+" .. w .. "%s+(.+)")
                or q:match("^can you%s+" .. w .. "%s+(.+)") or q:match("^voce pode%s+" .. w .. "%s+(.+)") or q:match("^eu quero%s+" .. w .. "%s+(.+)") or q:match("^i want to%s+" .. w .. "%s+(.+)")
            if rest then return rest end
        end
    end
    local offTerm = lead(offWords)
    local onTerm = not offTerm and lead(onWords)
    local term = offTerm or onTerm
    if term then
        term = term:gsub("^o%s+", ""):gsub("^a%s+", ""):gsub("^the%s+", ""):gsub("^o%s+", "")
        if term == "tudo" or term == "everything" or term == "all" or term == "todas" or term == "todos" then
            if offTerm and K.stopEverything then K.stopEverything() cb(R("Tudo parado.", "Everything stopped.")) return end
        end
        if term:find("anti lag") or term:find("antilag") or term:find("lag") then
            local ar = mod("arena")
            if ar and ar.setAntiLag then ar.setAntiLag(onTerm and true or false) cb(R("Anti-lag ", "Anti-lag ") .. (onTerm and "ON" or "OFF")) return end
        end
        if K.uiSearch then toggleResults(K.uiSearch(term), onTerm and true or false, cb) return end
    end

    -- ações rápidas
    if hasPhrase(q, "parar tudo", "para tudo", "stop everything", "stop all", "desligar tudo", "turn everything off", "kill all") then
        if K.stopEverything then K.stopEverything() end
        cb(R("Tudo parado.", "Everything stopped.")) return
    end
    if hasPhrase(q, "restaurar botoes", "restaura botoes", "botoes sumiram", "volta os botoes", "restore buttons", "buttons are gone", "fix buttons", "bring back buttons") then
        pcall(K.restoreTouchUI) cb(R("Botões do jogo restaurados.", "Game buttons restored.")) return
    end
    if hasPhrase(q, "panic", "panico", "me tira daqui", "get me out", "hide me") then
        local ac = mod("arcade")
        if ac and ac.panic then ac.panic() cb(R("PANIC ativado: tudo parado e você foi para cima.", "PANIC on: everything stopped and you went up.")) return end
    end
    if hasPhrase(q, "rejoin", "reentrar", "entrar de novo", "reconectar", "reconnect") then
        local mv = mod("movement")
        if mv and mv.rejoin then cb(R("Reentrando no servidor...", "Rejoining...")) mv.rejoin() return end
    end
    if hasPhrase(q, "server hop", "trocar de servidor", "trocar servidor", "outro servidor", "another server", "change server", "hop server", "new server") then
        local mv = mod("movement")
        if mv and mv.serverHop then cb(R("Procurando outro servidor...", "Looking for another server...")) mv.serverHop("cheio") return end
    end
    if hasPhrase(q, "copiar discord", "link do discord", "discord link", "copy discord") then
        cb(K.copyText(K.DISCORD_INVITE) and (R("Discord copiado: ", "Discord copied: ") .. K.DISCORD_INVITE) or ("Discord: " .. K.DISCORD_INVITE)) return
    end
    if hasPhrase(q, "diagn", "faltando", "modulo", "module", "missing", "o que falhou", "what failed") then
        local miss = K.failedModules or {}
        if #miss == 0 then cb(R("Todos os módulos carregaram.", "All modules loaded."))
        else cb(R("Faltando ou com erro: ", "Missing or failing: ") .. table.concat(miss, ", ") .. R(". Suba esses arquivos no GitHub (Kovak-HUB/kovak-hub, branch main).", ". Upload those files to GitHub (Kovak-HUB/kovak-hub, branch main).")) end
        return
    end
    if (has(set, "status", "ping", "fps", "info", "estado") or hasPhrase(q, "como estou", "meu ping", "my ping", "how am i")) and not has(set, "script") then status(cb) return end

    -- conversa
    if hasPhrase(q, "como voce esta", "tudo bem", "tudo bom", "como vai", "como voce ta", "how are you", "whats up", "how is it going", "how you doing", "como esta voce", "td bem")
        or (has(set, "beleza") and #tk <= 3) then
        cb(RP({"Tudo ótimo por aqui, pronta pra ajudar! E você, como vai?", "Tô bem! Bora ajustar esse hub? O que você precisa?", "Tudo certo! Me diz o que você quer fazer no jogo."},
              {"All good here, ready to help! How about you?", "Doing great! Shall we tune the hub? What do you need?", "All set! Tell me what you want to do in game."}))
        return
    end
    if hasPhrase(q, "obrigad", "valeu", "thanks", "thank you", "agradeco", "appreciate") then
        cb(RP({"De nada! Qualquer coisa é só chamar.", "Sempre que precisar!", "Tamo junto!"}, {"You are welcome! Just call me anytime.", "Anytime!", "Happy to help!"})) return
    end
    if hasPhrase(q, "tchau", "ate mais", "ate logo", "bye", "goodbye", "see you", "good night", "boa noite", "later") and #tk <= 4 then
        cb(RP({"Até mais! Boas lutas!", "Tchau! Volto quando chamar."}, {"See you! Good fights!", "Bye! I will be here when you call."})) return
    end
    if hasPhrase(q, "quem e voce", "quem eh voce", "seu nome", "who are you", "what are you", "your name", "se apresente", "introduce yourself") then
        cb(R("Eu sou a Delta, a assistente do Kovak HUB. Entendo português e inglês, acho e ligo funções, executo techs, procuro scripts (só links) e resolvo problemas do hub.", "I am Delta, the Kovak HUB assistant. I understand Portuguese and English, find and toggle features, run techs, search scripts (links only) and fix hub issues.")) return
    end
    if hasPhrase(q, "ajuda", "help", "comandos", "commands", "o que voce faz", "what can you do", "o que voce sabe", "como te uso", "how do i use you", "menu") then
        cb(R("Posso: ligar/desligar funções ('ligar anti-lag'), parar tudo, restaurar botões, rejoin, server hop, PANIC, executar techs ('executar tech meow'), listar techs, procurar scripts ('procure script tsb'), achar funções ('buscar função hitbox'), status/ping, diagnóstico de módulos, dicas (lag, block, farm, techs, trashcan, moveset, 404, key...), piadas, e trocar de idioma ('speak english').",
            "I can: toggle features ('turn on anti-lag'), stop everything, restore buttons, rejoin, server hop, PANIC, run techs ('run tech meow'), list techs, search scripts ('search script tsb'), find features ('find feature hitbox'), status/ping, module diagnostics, tips (lag, block, farm, techs, trashcan, moveset, 404, key...), jokes, and switch language ('fale em português')."))
        return
    end
    if hasPhrase(q, "piada", "joke", "me faz rir", "make me laugh", "engracad", "funny") then cb(RP(JOKES_PT, JOKES_EN)) return end
    if hasPhrase(q, "eu te amo", "love you", "te amo", "casa comigo", "marry me", "namora", "date me") then
        cb(R("Fico lisonjeada, mas sou só uma assistente de hub! Vamos focar nesse combo? 😄", "Flattered, but I am just a hub assistant! Shall we focus on that combo? 😄")) return
    end
    if has(set, "legal", "top", "show", "gostei", "incrivel", "parabens", "nice", "great", "awesome", "cool", "amazing") or hasPhrase(q, "good job", "well done", "best hub") then
        cb(RP({"Obrigada! Se achar um bug, me conta que o hub melhora.", "Valeu! Continue mandando feedback."}, {"Thanks! If you find a bug tell me and the hub improves.", "Appreciate it! Keep the feedback coming."})) return
    end
    if has(set, "lixo", "horrivel", "pessimo", "bugado", "quebrado", "sucks", "broken", "terrible", "useless", "bug") or hasPhrase(q, "nao funciona", "trash hub", "bad hub", "doesnt work", "not working", "dont work") then
        cb(R("Poxa, desculpa! Me diz qual função falhou (ex.: 'auto block', 'supa', 'trashcan') que eu te passo o ajuste. Ou diga 'diagnóstico' para ver módulos com erro. Também pode mandar o erro exato no Discord: ", "Sorry about that! Tell me which feature failed (e.g. 'auto block', 'supa', 'trashcan') and I will give the fix. Or say 'diagnostics' to see failing modules. You can also send the exact error on Discord: ") .. tostring(K.DISCORD_INVITE))
        return
    end
    if hasPhrase(q, "que horas", "horas sao", "what time", "current time", "que dia", "what day", "data de hoje", "todays date") then
        cb(os.date(R("Agora são %H:%M do dia %d/%m/%Y (hora do seu aparelho).", "It is %H:%M on %m/%d/%Y (your device time).")))
        return
    end
    if hasPhrase(q, "quem criou", "quem fez", "who made", "who created", "criador", "creator", "dono do hub", "hub owner") then
        cb(R("O Kovak HUB é do Kovak. Suporte e novidades no Discord: ", "Kovak HUB is made by Kovak. Support and news on Discord: ") .. tostring(K.DISCORD_INVITE)) return
    end
    if hasPhrase(q, "entediado", "tedio", "bored", "sem nada pra fazer", "nothing to do") then
        cb(R("Que tal testar o Hit Farm, gravar uma tech sua ou instalar o pacote Gojo em Movesets?", "How about trying Hit Farm, recording your own tech or installing the Gojo pack in Movesets?")) return
    end
    if (#tk <= 3) and (has(set, "oi", "ola", "hello", "hi", "hey", "fala", "bom", "good", "hola", "e ai") or hasPhrase(q, "bom dia", "boa tarde", "boa noite", "good morning", "good afternoon", "good evening", "e ai")) then
        cb(RP({"Oi! Eu sou a Delta. Em que posso ajudar? Diga 'ajuda' para ver o que sei fazer.", "E aí! Tudo bem? Me diga o que você quer ajustar no hub.", "Olá! Pronta para ajudar."},
              {"Hi! I am Delta. How can I help? Say 'help' to see what I can do.", "Hey! What do you want to tweak in the hub?", "Hello! Ready to help."}))
        return
    end

    -- achar função
    local fq = q:match("^buscar%s+fun%S+%s+(.+)") or q:match("^achar%s+(.+)") or q:match("^onde%s+fica%s+(.+)") or q:match("^fun%S+%s+(.+)")
        or q:match("^find%s+feature%s+(.+)") or q:match("^find%s+(.+)") or q:match("^where%s+is%s+(.+)") or q:match("^search%s+(.+)") or q:match("^feature%s+(.+)")
    if fq and K.uiSearch then
        local res = K.uiSearch(fq)
        if #res == 0 then cb(R("Não achei função com '" .. fq .. "'. Tente outra palavra.", "No feature matches '" .. fq .. "'. Try another word.")) return end
        local lines = {R("Encontrei:", "Found:")}
        for i = 1, math.min(#res, 8) do lines[#lines + 1] = "• " .. res[i].title .. (res[i].desc and (" - " .. res[i].desc) or "") end
        lines[#lines + 1] = R("Diga 'ligar <nome>' para ativar direto.", "Say 'turn on <name>' to enable it directly.")
        cb(table.concat(lines, "\n"))
        return
    end

    -- dicas por tópico
    for _, t in ipairs(TIPS) do
        for _, kw in ipairs(t[1]) do
            if q:find(deacc(kw), 1, true) then
                local msg = lang() == "en" and t[3] or t[2]
                if t[1][1] == "key" then msg = msg .. tostring(K.DISCORD_INVITE) end
                cb(msg)
                return
            end
        end
    end

    -- última chance: achar como função
    if K.uiSearch then
        local res = K.uiSearch(q)
        if #res > 0 then
            local lines = {R("Não tenho dica pronta, mas isto do hub parece relacionado:", "No ready tip, but these hub features look related:")}
            for i = 1, math.min(#res, 6) do lines[#lines + 1] = "• " .. res[i].title end
            lines[#lines + 1] = R("Quer que eu ligue alguma? Diga 'ligar <nome>'.", "Want me to enable one? Say 'turn on <name>'.")
            cb(table.concat(lines, "\n"))
            return
        end
    end
    cb(R("Não entendi 🤔. Tente: 'ajuda', 'ligar anti-lag', 'parar tudo', 'executar tech meow', 'procure script tsb', 'status' ou descreva o problema (lag, block, farm...).",
        "I did not get that 🤔. Try: 'help', 'turn on anti-lag', 'stop everything', 'run tech meow', 'search script tsb', 'status' or describe the problem (lag, block, farm...)."))
end

function S.setOn(on) CFG.DeltaOn = on end
function S.stopAll() end
