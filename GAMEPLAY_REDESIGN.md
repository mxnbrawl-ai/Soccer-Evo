# Soccer Evo — Plano mestre de gameplay

## Objetivo e critério de qualidade

Criar um jogo de futebol 3D com câmera lateral de transmissão, comandos diretos e partidas legíveis. A referência de experiência é a fluidez e a clareza dos jogos modernos de futebol; não se deve alegar equivalência com PES/FIFA sem a animação, simulação e validação correspondentes.

A ordem importa: primeiro resposta de comando, movimento, posse, bola e ações; depois decisões coletivas e regras; só então animações finais, apresentação e modos de jogo. Não compensar um sistema fraco com mais velocidade, efeitos visuais ou aleatoriedade.

## Princípios de projeto

1. **Intenção antes da assistência:** o analógico determina direção e intensidade; os botões determinam a ação. A assistência pode ajudar a interpretar a intenção, mas não deve escolher uma ação sem relação com o comando.
2. **Uma bola, um estado físico:** a bola livre é simulada pela física. Em posse, existe um controlador de toque; ao soltar, disputar, chutar ou perder o domínio, retorna à simulação física.
3. **Contexto acima do acaso:** passe, chute, desarme, troca de jogador e posicionamento consideram geometria, velocidade, pressão, orientação e situação de jogo.
4. **Falhas legíveis:** passe errado tem causa, domínio ruim cria uma bola disputável, desarme perdido gera recuperação, e chute impreciso não deve parecer loteria.
5. **Mesma lógica em todas as plataformas:** teclado e controles touch chamam as mesmas funções de gameplay; só muda a origem do comando.
6. **Testar antes de expandir:** cada sistema precisa de testes repetíveis e validação em dispositivo antes de ser considerado concluído.

## Arquitetura de sistemas

### 1. Entrada, ações e interface

Separar entrada contínua (analógico, corrida) de ações discretas (passe, enfiada, chute, cruzamento, desarme e troca). Aplicar zona morta pequena, normalizar diagonais, suportar multitoque, evitar repetição involuntária e dar feedback imediato. Passe, enfiada, chute e cruzamento usam pressionar/soltar para determinar força. A camada de interface mostra a carga e deixa claro qual ação está sendo preparada.

**Critérios:** diagonal não pode ser mais rápida que movimento em linha reta; um toque gera uma ação; segurar e soltar gera uma única ação com força diferente; nenhum botão impede o analógico de continuar ativo; pausar cancela ações carregadas.

### 2. Movimento do atleta

Tratar a locomoção no plano do gramado com aceleração, desaceleração, velocidade máxima e taxa de giro explícitas. A resposta muda com velocidade, corrida e posse. A baixa velocidade permite pivô mais rápido; em sprint, inverter a direção exige frenagem; sem input, o corpo conserva a orientação compatível com o movimento residual. A IA e o atleta controlado usam as mesmas regras físicas.

Estados futuros: parado, caminhada, trote, sprint, frenagem, pivô, deslocamento lateral, proteção, recepção, passe, chute, desarme, desequilíbrio e recuperação.

**Critérios:** sem giro instantâneo a 180° durante sprint; sem patinação longa após soltar o stick; sem aceleração diagonal extra; limites do campo respeitados; curva e frenagem reproduzíveis.

### 3. Bola, posse e recepção

A bola deve ter escala realista, massa de referência próxima a 0,43 kg, gravidade, quique moderado, resistência à rolagem, arrasto e rotação. Passe rasteiro, lançamento aéreo, cruzamento e chute têm trajetórias distintas. A posse não é uma atração magnética: exige proximidade, altura e velocidade controláveis, orientação razoável e velocidade relativa compatível. Um curto bloqueio de recaptura impede que a equipe que acabou de tocar na bola a recapture instantaneamente.

A V4 já introduz controle de bola modulado pela passada, herança parcial do momento do portador e critérios mais rigorosos de recolha. Isso melhora a base, mas ainda é uma aproximação procedural: não há contatos alternados e reais dos pés.

Próxima implementação: estados **livre, conduzida, preparação de recepção, primeiro toque, dividida, aérea e em recuperação**; ponto de contato por pé; toque separado de corrida; primeira recepção influenciada pela velocidade, orientação, pressão e comando do jogador.

**Critérios:** bola desacelera naturalmente; passe baixo permanece baixo; bola aérea não é capturada como se estivesse no chão; posse não é concedida à distância; colisões e desarmes podem soltar a bola; o portador não deixa a bola congelada ao ser removido.

### 4. Passe, enfiada e cruzamento

Escolher recebedor por alinhamento com a direção pretendida, distância útil, movimento do companheiro, espaço previsto no ponto de chegada, progressão e pressão no corredor. O passe curto deve priorizar opções próximas e seguras, permitindo passes laterais e para trás. A enfiada procura espaço à frente do corredor de corrida, com limite para não se transformar em passe automático ao goleiro. O cruzamento tem seleção própria, priorizando atacantes em zona avançada e considerando a chegada prevista.

A V4 acrescenta carga por tempo pressionado, cálculo do espaço no ponto de recepção e seleção dedicada para cruzamentos.

**Critérios:** opções bloqueadas perdem prioridade; intenção para esquerda/direita orienta a seleção; enfiadas antecipam corridas; cruzamentos procuram a área; recebedor escolhido não significa passe garantido; a bola pode ser interceptada.

### 5. Chute

A potência depende da distância e da carga. O alvo considera direção manual, posição corporal e pressão; quanto maior a pressão, menos estável a execução. Evoluir para chutes colocados, rasteiros fortes, cavadinhas, perna ruim, voleios, cabeceios, finalizações de primeira, curva e bloqueios.

**Critérios:** distância muda velocidade e trajetória; força segurada muda potência; alvo muda a direção; pressão aumenta a dispersão de maneira limitada e previsível; goleiro pode defender; não é possível chutar quando o adversário tem posse.

### 6. Defesa e duelos

O desarme em pé avalia distância até a bola/portador, orientação, velocidade de aproximação, stamina, recarga e janela de contato. Próximas etapas: interceptação, disputa ombro a ombro, proteção de bola, carrinho com tempo de recuperação, falta, vantagem e colisões. A troca de jogador deve escolher o defensor que chega em melhor tempo para o lance, com penalidade para orientação e aceleração, não simplesmente o mais próximo em linha reta.

**Critérios:** chegar por trás é menos eficiente; desarme perdido tem consequência; cooldown impede spam; a bola dividida pode ser recuperada por qualquer equipe; troca de atleta favorece a cobertura mais útil.

### 7. IA e organização tática

Separar comportamentos por fase: posse, defesa, transição e reinício. Com a equipe em posse, os atletas oferecem largura, profundidade, apoio e linhas de passe, sem se amontoar no portador. Sem posse, um defensor pressiona enquanto os demais protegem o centro, a profundidade e as zonas. A IA da bola considera pressão, distância ao gol e qualidade de opções.

A V4 melhora a compactação e preserva referências por função, mas ainda não é um motor tático completo. Próximas etapas: formações selecionáveis, funções por atleta, marcação individual/zonal, linha defensiva, cobertura, ultrapassagens, contra-ataque, pressão alta e transições mais coerentes.

**Critérios:** no máximo um ou dois jogadores pressionam diretamente; a linha defensiva não abandona o centro; pontas preservam largura; atacante dá profundidade; companheiros não ocupam o mesmo espaço; transições não teleportam jogadores.

### 8. Regras, reinícios e fluxo da partida

Separar gol, lateral, escanteio, tiro de meta, saída, falta, pênalti e bola ao chão. Registrar último toque para determinar reinício. Próximas fases incluem impedimento, faltas, cartões, vantagem, árbitro, substituições, acréscimos, intervalo, prorrogação e pênaltis.

**Critérios:** cada saída produz reinício coerente; o time que toca por último influencia a decisão; a posse no reinício pertence à equipe correta; a partida não continua durante animações ou pausas de reinício.

### 9. Controles mobile e desempenho

Paisagem, analógico à esquerda e agrupamento de ações à direita, com botão de corrida e troca. Garantir multi-toque, áreas de toque adequadas, realimentação visual e ausência de sobreposição em telas menores. Otimizar física, número de nós, sombras e processamento de IA por distância, sem reduzir a resposta dos controles.

**Critérios:** toda ação pode ser executada no telefone; analógico e ações simultâneas funcionam; latência de input é medida; FPS e frametime são registrados em hardware real.

## Implementação V4 integrada

- Passe/segurar/soltar para passe curto, enfiada, chute e cruzamento, com medidor de carga.
- Aceleração e frenagem mais progressivas e orientação coerente com o movimento residual.
- Controle de bola com distância e oscilação laterais variáveis pela passada, sem fingir que isso já é animação real de drible.
- Transferência parcial do momento do portador para a bola no lançamento e breve bloqueio de recaptura.
- Recuperação de bola baseada em distância, altura, velocidade, orientação e movimento relativo.
- Passe com previsão de recebedor e espaço no destino; seleção separada de alvo para cruzamento.
- Chute com potência pela carga, direção manual assistida e dispersão que considera pressão.
- Desarme com alcance, ângulo, aproximação, stamina e recarga.
- Troca de atleta por tempo estimado de chegada.
- IA com largura, profundidade e bloco defensivo mais coerentes.
- Reinícios distintos para lateral, escanteio e tiro de meta, usando último toque.

## Roteiro priorizado após V4

**P0 — Validar a fundação:** executar os cenários automáticos de posse, passe, anti-recaptura, recepção, reinício, carga e movimento; corrigir falhas do Godot; depois validar em Android e PC.

**P1 — Domínio verdadeiro:** implementar recepção, primeiro toque contextual, pés alternados, proteção, colisão e bolas divididas. Este é o maior salto de sensação de futebol que falta.

**P2 — Animação e contato:** máquina de estados de animação, ciclos de passada baseados em velocidade, animações próprias de passe/chute/desarme, contato visual pé-bola e recuperação de equilíbrio. Modelos melhores depois de estabilizar a jogabilidade.

**P3 — Tática e goleiro:** funções, formações, marcação e transição; goleiro com posicionamento, tempo de saída, defesa baixa/alta, rebote e reposição.

**P4 — Regras e partida completa:** faltas, impedimento, árbitro, escanteio/lateral/tiro de meta com fluxo próprio, substituições, cartões e estatísticas.

**P5 — Apresentação e conteúdo:** atletas, kits, clubes, estádios, torcida, áudio, câmera, replay, menus, torneios e carreira.

## Portões de qualidade obrigatórios

1. **Verificação estática:** contratos essenciais presentes, sem funções duplicadas e sem rotas de input conflitantes.
2. **Validação do motor:** importação Godot, análise GDScript e inicialização headless.
3. **Teste funcional:** cenários repetíveis cobrem posse, passe, bloqueio de recaptura, recepção, carga, troca, desarme e reinícios.
4. **Teste em dispositivo:** instalação no Android físico e teste no PC, controle touch, frame pacing, escala da bola, colisões e resposta de input.
5. **Balanceamento:** mudar parâmetros a partir de observações registradas, repetir os mesmos cenários e verificar regressões.

Uma exportação bem-sucedida prova que o projeto pode ser empacotado. Um smoke test headless prova inicialização automatizada. Nenhum deles, isoladamente, prova que a partida é divertida, fluida, equilibrada ou equivalente a um título comercial.
