-- Kovak HUB V3 - i18n
-- Dicionário PT -> EN usado quando o idioma do hub é inglês. Textos que já têm versão em inglês (T/pt,en) não passam por aqui.
local K = shared.Kovak
local S = {}
K.mods.i18n = S

local RAW = [=[
(nenhum alvo permitido)	(no allowed target)
(ninguém)	(nobody)
(faça a sequência ou toque nos botões)	(do the sequence or tap the buttons)
^. Você tem 	. You have 
: grave primeiro (botão Gravar).	: record it first (Record button).
: o alvo tem classe igual ou superior.	: the target has an equal or higher class.
A key salva será apagada. Na próxima execução o painel de key aparece de novo.	The saved key will be erased. The key panel will show again on the next run.
ALVO	TARGET
Abra a aba Conta e cole sua key.	Open the Account tab and paste your key.
Acompanha cada movimento do alvo	Follows every move of the target
Aimbot de câmera	Camera aimbot
Alcance da aura	Aura range
Alcance de busca	Search range
Alcance de reação	Reaction range
Alcance do ESP	ESP range
Alcance	Range
Altura sobre o alvo	Height over target
Alvo de menos vida, fica atrás e ataca; troca ao matar	Lowest-health target: stays behind and attacks; switches on kill
^Alvo eliminado (	Target eliminated (
^Alvo mais perto: 	Nearest target: 
Alvo sem personagem.	Target has no character.
Animações próprias	Custom animations
Animações	Animations
Antecedência do block (s) — perfect block ~0.2	Block lead time (s) — perfect block ~0.2
Antecipação da mira (s)	Aim lead (s)
Anti Fling (limites não calibrados)	Anti Fling (limits not calibrated)
Anti-Void (volta ao último chão seguro)	Anti-Void (returns to the last safe ground)
Apagar calibração	Erase calibration
Calibração apagada.	Calibration erased.
Aperte T para teleportar para onde a câmera olha.	Press T to teleport where the camera looks.
Aprenda a animação do uppercut na aba Calibração, senão a auto-tech nunca dispara.	Learn your uppercut animation in the Calibration tab, otherwise the auto tech never fires.
Aprenda seu uppercut na aba Calibração, senão a Supa Tech nunca dispara.	Learn your uppercut in the Calibration tab, otherwise Supa Tech never fires.
Aprendendo animações	Learning animations
Após a animação do golpe: teleporta em cima do alvo, zera o dash e puxa por 0,2s.	After the move animation: teleports on top of the target, resets the dash and pulls for 0.2s.
Após o 4º M1: pequeno passo atrás opcional e dash frontal (atinge quando o inimigo começa a cair).	After the 4th M1: optional small step back and a front dash (hits when the enemy starts to fall).
Após o uppercut (0,32s): dash e fica deitado 85° sobre o alvo por 0,5s.	After the uppercut (0.32s): dash and lie 85° over the target for 0.5s.
Após o uppercut: dash, trava o personagem e cola deitado nas costas do alvo por ~0,2s.	After the uppercut: dash, lock the character and stick lying on the target's back for ~0.2s.
Após o uppercut: pulo, dash, espiral fechando no alvo, cancela ao colar e dá 3 dashes extras.	After the uppercut: jump, dash, closing spiral onto the target, cancels on stick and does 3 extra dashes.
Assumir que peguei após socar	Assume I grabbed it after punching
Ataca o inimigo mais próximo	Attacks the nearest enemy
Ativar Auto Trashcan	Enable Auto Trashcan
Atraso até o golpe prender (s)	Delay until the move grabs (s)
Aumenta o alcance quando o inimigo vem correndo na sua direção	Increases range when the enemy runs toward you
Aura (outros com o hub também veem)	Aura (others with the hub see it too)
Auto Kill: sem alvo	Auto Kill: no target
Auto Kyoto (animação)	Auto Kyoto (animation)
Auto Skills (rodízio dos golpes gravados)	Auto Skills (rotates recorded moves)
Auto Twisted (animação)	Auto Twisted (animation)
Block desligado	Block off
Block ligado	Block on
Block preditivo (soma a velocidade do inimigo)	Predictive block (adds enemy velocity)
Campo de visão (FOV)	Field of view (FOV)
Click TP (Ctrl + clique, só PC)	Click TP (Ctrl + click, PC only)
Colar no inimigo	Stick to enemy
Corpo arco-íris (visual)	Rainbow body (visual)
Câmera: girar %d° em %.2fs	Camera: turn %d° in %.2fs
Câmera: olhar inimigo %.2fs	Camera: look at enemy %.2fs
%.1fs atrás	%.1fs ago
Câmera: soltar	Camera: release
Dash Q, leve ajuste vertical, flick horizontal linear, correção.	Q dash, slight vertical adjust, linear horizontal flick, correction.
Dash com giro e velocidade guiada até o inimigo (homing).	Dash with spin and guided speed to the enemy (homing).
Dash curvo para alcançar inimigo no ar. Segura frente, dash e gira a câmera em passos.	Curved dash to reach an airborne enemy. Holds forward, dashes and turns the camera in steps.
Dash lateral + giro e dash frontal no alvo.	Side dash + turn and front dash onto the target.
Dash lateral cancelado por uma skill (M1 sozinho não cancela).	Side dash canceled by a skill (M1 alone does not cancel).
Dash para trás ao ser atacado	Dash backward when attacked
^Dash para trás cancelado pela skill 	Back dash canceled by skill 
Dash trás	Back dash
Dash ~0.1s antes de tocar o chão quando você é lançado (precisa do Dash gravado)	Dash ~0.1s before touching the ground when you are launched (needs a recorded Dash)
Deslize lateral rápido com a animação do side dash e dash no fim, para resetar o M1.	Quick side slide with the side dash animation and a dash at the end, to reset M1.
Detecta ataques sem calibrar (animação de ação não repetitiva). Pode dar falso positivo.	Detects attacks without calibration (non-repeating action animation). May give false positives.
^Disparar no Golpe 	Trigger on Move 
^Disponível a partir da classe 	Available from class 
Distância atrás do alvo (studs)	Distance behind target (studs)
Distância atrás do alvo	Distance behind target
Distância do magnet	Magnet distance
Distância	Distance
Duração (s)	Duration (s)
Duração do giro (s)	Turn duration (s)
ESP (nome, vida, distância)	ESP (name, health, distance)
Escolhe teu modo! Dá pra trocar depois (｡♥‿♥｡)	Pick your mode! You can change it later (｡♥‿♥｡)
Esconde seu corpo na SUA tela. O Roblox não deixa o cliente se esconder dos outros jogadores.	Hides your body on YOUR screen. Roblox does not let the client hide from other players.
Espera após jogar (s)	Wait after throwing (s)
Espera após o golpe (s)	Wait after the move (s)
Espera para o golpe prender (s)	Wait for the move to grab (s)
Executor sem hookmetamethod: assistentes por ação indisponíveis.	Executor has no hookmetamethod: per-action assistants unavailable.
Executor sem hookmetamethod: indisponível.	Executor has no hookmetamethod: unavailable.
Executor sem hookmetamethod: não dá para interceptar o dash.	Executor has no hookmetamethod: cannot intercept the dash.
Executor sem hookmetamethod: use o botão manual.	Executor has no hookmetamethod: use the manual button.
Exigir botão direito (PC)	Require right click (PC)
Falha ao baixar ui.lua para recarregar.	Failed to download ui.lua to reload.
^Falha ao carregar o WindUI: 	Failed to load WindUI: 
Falha ao gerar o código.	Failed to generate the code.
Falha ao instalar o hook de remotes.	Failed to install the remote hook.
Falha ao listar servidores.	Failed to list servers.
Falha ao salvar (writefile).	Failed to save (writefile).
Falha ao salvar.	Failed to save.
Farm: sem alvo	Farm: no target
Faz Kill Aura, Supa Tech, Auto Kill, ESP etc. enxergarem os dummies, para você testar	Makes Kill Aura, Supa Tech, Auto Kill, ESP etc. see the dummies so you can test
^Faça SÓ o ataque agora (	Do ONLY the attack now (
Faça a ação	Do the action
Faça a tech inteira, do começo ao fim	Do the whole tech, start to finish
Fica de bruços sobre a cabeça do alvo, rosto virado para ele	Lies face down on the target's head, facing it
Fica vermelho forte quando o inimigo ataca	Turns bright red when the enemy attacks
Fim. Veja os candidatos na aba Emotes.	Done. See the candidates in the Emotes tab.
Flick segmentado de câmera (linear) após 4 M1 e dash; correção no fim.	Segmented (linear) camera flick after 4 M1 and a dash; correction at the end.
Foge para uma plataforma com vida baixa	Escapes to a platform when health is low
Força do pulo	Jump power
Gatilho pela animação que pode ser a do dash (não confirmada).	Triggered by the animation that may be the dash one (unconfirmed).
Gira em volta do inimigo mais próximo olhando para ele	Circles the nearest enemy while facing it
Golpe 	Move 
Golpe	Move
Grave "	Record "
Heurística de ataque	Attack heuristic
ID inválido ou já existe.	Invalid ID or it already exists.
Idioma salvo. Reabra o hub para aplicar.	Language saved. Reopen the hub to apply.
Igual ao Linear, porém com curva ease-out.	Same as Linear, but with an ease-out curve.
^Indo para servidor com 	Going to a server with 
^Indo para um servidor com 	Going to a server with 
^Infinite Side Dash: botão de dash encontrado: 	Infinite Side Dash: dash button found: 
Intervalo por golpe (s)	Interval per move (s)
Invisibilidade (só no seu cliente)	Invisibility (your client only)
Já em andamento ou sem personagem.	Already running or no character.
Já existe uma gravação em andamento.	A recording is already in progress.
Kakyo (pulo + câmera rápida)	Kakyo (jump + fast camera)
Key inválida.	Invalid key.
Lee (twisted: câmera gira)	Lee (twisted: camera spins)
Leva você a uma plataforma no alto e volta ao desligar	Takes you to a high platform and returns when turned off
Ligue se o hub não conseguir confirmar que você está segurando a lixeira	Turn on if the hub cannot confirm you are holding the trash can
LoopDash de vários giros.	Multi-spin LoopDash.
M1 inicial, flick, dash, contra-flick. Preset Boomy/Flick via parâmetros.	Opening M1, flick, dash, counter-flick. Boomy/Flick preset via parameters.
M1 logo após o ataque inimigo acabar	M1 right after the enemy attack ends
Magnet (colado atrás do inimigo)	Magnet (stuck behind the enemy)
Mesma lógica, mas manual (botão/hotkey): pula e dash na hora, sem esperar animação.	Same logic, but manual (button/hotkey): jumps and dashes right away, without waiting for an animation.
Mini-uppercut e dash curvo para frente.	Mini uppercut and a curved forward dash.
Modo Multi-Turn (vários giros).	Multi-Turn mode (several spins).
Momento do impacto na animação (s)	Impact moment in the animation (s)
Máximo com block aberto (s)	Max time with block held (s)
Na animação do Twisted: mira com previsão de ping, recua suave 6 studs, atravessa jogadores, dash e giro em 4 etapas.	On the Twisted animation: aims with ping prediction, backs off 6 studs smoothly, passes through players, dash and 4-step spin.
Na animação do golpe: espera 0,318s, pula, dash direto e gira o personagem até o alvo (sem câmera). Cancela ao colar.	On the move animation: waits 0.318s, jumps, dashes straight and turns the character to the target (no camera). Cancels on stick.
^Nada capturado para 	Nothing captured for 
Nenhum alvo permitido no servidor.	No allowed target in the server.
Nenhum alvo/dummy por perto.	No target/dummy nearby.
Nenhum local salvo.	No saved location.
Nenhum servidor adequado.	No suitable server.
Nenhum servidor disponível.	No server available.
Nenhum servidor livre.	No free server.
Nenhuma flag de cooldown de dash encontrada no personagem/jogador.	No dash cooldown flag found on the character/player.
Nenhuma lixeira encontrada. Fique perto de uma e registre na aba Trashcan.	No trash can found. Stand near one and register it in the Trashcan tab.
Nenhuma registrada: usando busca genérica por nome (trash/garbage/dumpster).	None registered: using generic name search (trash/garbage/dumpster).
Nenhuma registrada: usando busca genérica por nome.	None registered: using generic name search.
Nenhuma tech própria com esse nome.	No custom tech with that name.
Ninguém perto	Nobody nearby
Ninguém por perto.	Nobody nearby.
Não achei contador de kills no leaderstats.	Could not find a kill counter in leaderstats.
^Não consegui carregar a animação 	Could not load the animation 
Não consegui listar servidores (executor sem acesso).	Could not list servers (executor has no access).
Não deu para tocar.	Could not play it.
^Não encontrado: 	Not found: 
^Não existe: 	Does not exist: 
^Não gravados: 	Not recorded: 
Não identificado: escolha abaixo ou marque os golpes manualmente.	Not identified: pick below or mark the moves manually.
O jogo reseta o WalkSpeed; este modo soma deslocamento por frame. Desligue para usar WalkSpeed direto.	The game resets WalkSpeed; this mode adds displacement per frame. Turn off to use WalkSpeed directly.
Olhar para o inimigo mais próximo	Look at the nearest enemy
Orbit Strafe (circular o inimigo)	Orbit Strafe (circle the enemy)
Orbitar o alvo	Orbit the target
Oreo (pulo + câmera segue)	Oreo (jump + camera follows)
Parry perfeito no M1 inimigo, depois 2 M1 seguidos (Critical -> Black Flash, janela de 4s)	Perfect parry on the enemy M1, then 2 M1 in a row (Critical -> Black Flash, 4s window)
Partículas, anéis, rochas, raios e ondas de choque que vazam para fora do corpo	Particles, rings, rocks, lightning and shockwaves that leak out of the body
Personagem não encontrado.	Character not found.
Personagem não identificado: marque os golpes manualmente ou escolha o personagem.	Character not identified: mark the moves manually or pick the character.
Português	Portuguese
Posição guardada.	Position saved.
Pula, dash para trás e cancela com skill (aéreo).	Jumps, dashes backward and cancels with a skill (aerial).
Puxar até o alvo (s)	Pull to target (s)
PÂNICO: tudo parado e você foi para a zona segura.	PANIC: everything stopped and you went to the safe zone.
Pós-dash (anim 10491993682)	Post-dash (anim 10491993682)
Qualquer alvo (ignorar limite de vida)	Any target (ignore health limit)
Quando a animação do Twisted toca: espera 0,23s, dá um passo atrás e dash.	When the Twisted animation plays: waits 0.23s, steps back and dashes.
Quando toca a animação 12273188754: espera 1,6s, usa a skill 2 e avança 22 studs.	When animation 12273188754 plays: waits 1.6s, uses skill 2 and advances 22 studs.
Quem tem o hub vê os cortes no seu personagem	Anyone with the hub sees the cuts on your character
Reduz qualidade e partículas	Reduces quality and particles
Remove comandos gravados, techs, animações e a lixeira registrada.	Removes recorded commands, techs, animations and the registered trash can.
Repete o fling até o alvo morrer ou sair	Repeats the fling until the target dies or leaves
Requer aprender o uppercut na aba Calibração e gravar a tech Oreo	Requires learning the uppercut in the Calibration tab and recording the Oreo tech
Resgatado para a última posição segura.	Rescued to the last safe position.
Resposta inválida.	Invalid response.
Seguir alvo depois de (s)	Follow target after (s)
Segunda versão do flick: duplo giro curto.	Second flick version: short double spin.
Segura o block quando um inimigo de frente ataca	Holds block when an enemy in front attacks
Segurar depois do golpe (s)	Hold after the hit (s)
Selecione um alvo.	Select a target.
Sem clipboard no executor.	Executor has no clipboard.
Sem efeitos (blur, bloom, cor)	No effects (blur, bloom, color)
Sem neblina	No fog
^Sem permissão para 	No permission for 
Sem personagem.	No character.
^Sem setclipboard no executor. Link: 	Executor has no setclipboard. Link: 
Sem setclipboard: código salvo em KovakHUB_Share.txt	No setclipboard: code saved to KovakHUB_Share.txt
Sentar na cabeça	Sit on head
Server hop indisponível.	Server hop unavailable.
Seu executor não tem hookfunction.	Your executor has no hookfunction.
Seu executor não tem hookmetamethod/getnamecallmethod: não dá para gravar.	Your executor has no hookmetamethod/getnamecallmethod: cannot record.
^Seu executor não tem setclipboard. Link: 	Your executor has no setclipboard. Link: 
Shift Lock off, pula, dash no ar, gira 360° e cai no alvo; religa o Shift Lock.	Shift Lock off, jumps, air dash, spins 360° and lands on the target; turns Shift Lock back on.
Skill 4, dash, vira 180° e skill 1 (sequência do XCZ). Dispara após 4 M1.	Skill 4, dash, turn 180° and skill 1 (XCZ sequence). Fires after 4 M1.
Solitude (TP + ímã)	Solitude (TP + magnet)
Soltar do inimigo	Release from enemy
Speed por CFrame (não reseta)	CFrame speed (does not reset)
Spin Dash Aéreo	Aerial Spin Dash
Suavização	Smoothing
Só para admin/executor.	Admin/executor only.
Só você vê	Only you see it
TP Behind (teleporta atrás do inimigo)	TP Behind (teleports behind the enemy)
TP atrás do inimigo	TP behind enemy
Tech criada por você.	Tech created by you.
Teclado não detectado (mobile?): input virtual pode não chegar ao jogo.	Keyboard not detected (mobile?): virtual input may not reach the game.
Tempo colado (s)	Stick time (s)
Tempo máximo no void (s)	Max time in the void (s)
^Tempo: 	Time: 
Tenta a ultimate com inimigo perto (grave a Ultimate)	Tries the ultimate with an enemy nearby (record the Ultimate)
Tira o Shift Lock, dash, gira o personagem 360° (sem mexer a câmera), mira no alvo e religa o Shift Lock.	Removes Shift Lock, dashes, spins the character 360° (camera untouched), aims at the target and restores Shift Lock.
Top Lay (deitado em cima do inimigo)	Top Lay (lying on the enemy)
Toque curto de block no golpe	Short block tap on the hit
Toque em Continuar para entrar no hub	Tap Continue to enter the hub
Trajetória	Trajectory
Trashcan: nenhuma lixeira encontrada (registre uma na aba Trashcan)	Trashcan: no trash can found (register one in the Trashcan tab)
Trashcan: ninguém abaixo de %d%% de vida	Trashcan: nobody below %d%% health
Trashcan: não consegui confirmar que peguei; tentando outra	Trashcan: could not confirm the grab; trying another
Trashcan: pegando lixeira (alvo %s %d%%)	Trashcan: grabbing a can (target %s %d%%)
Trava a câmera no inimigo dentro do FOV	Locks the camera on the enemy inside the FOV
Uppercut + dash colando no alvo (versão Supa).	Uppercut + dash sticking to the target (Supa version).
Uppercut com empurrão (M1 após o golpe).	Uppercut with a push (M1 after the hit).
Uppercut seguido de flick de câmera e dash.	Uppercut followed by a camera flick and a dash.
Usa Golpe 1-4 gravados no inimigo mais próximo	Uses recorded Moves 1-4 on the nearest enemy
Variante Draconic: vira ~45° e solta o golpe com frente segurada.	Draconic variant: turns ~45° and releases the move while holding forward.
Vida baixa: fugindo para a plataforma.	Low health: escaping to the platform.
Vira seu personagem para o alvo (30 studs)	Turns your character toward the target (30 studs)
Virar para trás em (s)	Turn around at (s)
Void Trap automático	Automatic Void Trap
Void Trap: indo para o void	Void Trap: going to the void
Vou perguntar o idioma na próxima execução.	I will ask for the language on the next run.
^WindUI não carregou: 	WindUI did not load: 
WindUI não criou a janela (já existe uma aberta?).	WindUI did not create the window (is one already open?).
XCZ Tech (botão)	XCZ Tech (button)
Zoom da câmera ilimitado	Unlimited camera zoom
❌ não gravado	❌ not recorded
❌ não gravada	❌ not recorded
a regra não faz nada: coloque animação, texto, cor, som ou empurrão	the rule does nothing: add an animation, text, color, sound or push
alvo	target
código corrompido	corrupted code
código inválido (precisa começar com KOVAK1:)	invalid code (must start with KOVAK1:)
código vazio	empty code
dê um nome	give it a name
^erro ao iniciar 	error starting 
essa tech não tem passos de deslocamento	this tech has no movement steps
^função ausente: 	missing function: 
informe o ID da animação gatilho	enter the trigger animation ID
já executando	already running
lançar para cima	launch upward
módulo arena ausente	arena module missing
nenhum	none
nome já usado por uma tech padrão	name already used by a default tech
não confirmada	unconfirmed
não registrada	not registered
própria	custom
sem personagem	no character
sentar na cabeça	sit on head
só admin/executor	admin/executor only
Atenção: o comando carrega posição/direção gravada.	Warning: the command loads the recorded position/direction.
Câmera: olhar inimigo	Camera: look at enemy
Faça SÓ o ataque agora	Do ONLY the attack now
Tempo colado	Stick time
Gatilho	Trigger
Giro só do personagem	Character-only turn
Defesa	Defense
Combate	Combat
Tempo	Time
Ajuste	Tuning
Executar	Run
Cancelar	Cancel
Parar	Stop
" na aba Calibração. Sem isso a função só funciona com teclado (PC).	" in the Calibration tab. Without it the function only works with a keyboard (PC).
. Faça a ação logo depois de tocar em Gravar.	. Do the action right after tapping Record.
 Atenção: o comando carrega posição/direção gravada.	 Warning: the command loads the recorded position/direction.
 gravado (	 recorded (
 chamada(s)).	 call(s)).
 animação(ões) nova(s) aprendida(s).	 new animation(s) learned.
^Animação 	Animation 
^duração 	duration 
Calibração	Calibration
Todas	All
Logo depois do uppercut: dash para frente, espera e flick de 180° (só o personagem), com golpe no melhor momento.	Right after the uppercut: forward dash, wait and a 180° flick (character only), hitting at the best moment.
Quando toca a animação do Lethal: espera 1,7s, pula, sobe 10 studs, dá o dash, vira 180° e volta 180° (só o personagem).	When the Lethal animation plays: waits 1.7s, jumps, rises 10 studs, dashes, turns 180° and back 180° (character only).
Lethal Salto (animação)	Lethal Hop (animation)
Minhas techs	My techs
Outros	Others
Direita	Right
Esquerda	Left
Curva	Curve
azul	blue
vermelho	red
roxo	purple
verde	green
dourado	gold
branco	white
Vermelho	Red
Azul	Blue
Roxo Oco	Hollow Purple
Vazio	Void
Vazio Infinito	Infinite Void
Domínio	Domain
Investida	Charge
Golpe do Infinito	Infinity Strike
Força Infinita	Infinite Power
Dash do Infinito	Infinity Dash
Habilidade A	Ability A
Habilidade B	Ability B
Habilidade C	Ability C
Modelo: M4 estilo Twisted	Template: Twisted-style M4
Modelo: M3 estilo queda	Template: drop-style M3
Modelo em branco	Blank template
]=]

local EXACT, PREFIX, TEMPLATES = {}, {}, {}
local function esc(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

for line in RAW:gmatch("[^\n]+") do
    local a, b = line:match("^(.-)\t(.+)$")
    if a and b then
        if a:sub(1, 1) == "^" then
            PREFIX[#PREFIX + 1] = {a:sub(2), b}
        elseif a:find("%%[%%%.%d]*[dsf]") and a:find("%%[%.%d]*[dsf]") then
            -- molde com %d / %s: vira um padrão
            local parts, pos = {}, 1
            local pat = "^"
            local reps = {}
            while true do
                local s, e = a:find("%%[%.%d]*[dsf]", pos)
                local lit = a:sub(pos, (s or #a + 1) - 1)
                lit = (lit:gsub("%%%%", "%%"))
                pat = pat .. esc(lit)
                if not s then break end
                pat = pat .. "(.-)"
                pos = e + 1
            end
            pat = pat .. "$"
            local n = 0
            local en = b:gsub("%%[%.%d]*[dsf]", function() n = n + 1 return "\1" .. n .. "\2" end)
            en = (en:gsub("%%%%", "%%"))
            TEMPLATES[#TEMPLATES + 1] = {pat, en}
        else
            EXACT[a] = b
        end
    end
end
table.sort(PREFIX, function(x, y) return #x[1] > #y[1] end)

function S.tr(s)
    if type(s) ~= "string" or s == "" then return s end
    local e = EXACT[s]
    if e then return e end
    for _, t in ipairs(TEMPLATES) do
        local caps = {s:match(t[1])}
        if #caps > 0 then
            return (t[2]:gsub("\1(%d+)\2", function(i) return tostring(caps[tonumber(i)] or "") end))
        end
    end
    for _, p in ipairs(PREFIX) do
        if s:sub(1, #p[1]) == p[1] then return p[2] .. s:sub(#p[1] + 1) end
    end
    return s
end

-- traduz só quando o hub está em inglês
function K.tr(s)
    if K.getLang and K.getLang() == "en" then return S.tr(s) end
    return s
end

-- dropdown com valores internos em português: mostra em inglês e devolve o valor original no callback
function K.trDD(p)
    if not (K.getLang and K.getLang() == "en") or type(p) ~= "table" then return p end
    local rev, vals = {}, {}
    for i, v in ipairs(p.Values or {}) do
        local d = S.tr(v)
        vals[i] = d
        rev[d] = v
    end
    p.Values = vals
    if type(p.Value) == "string" then p.Value = S.tr(p.Value) end
    local cb = p.Callback
    p.Callback = function(v)
        if cb then return cb(rev[v] or v) end
    end
    return p
end

return S
