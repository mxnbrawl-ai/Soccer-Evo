# Soccer Evo — Plano mestre da reconstrução

## 1. Direção do produto

Criar um jogo de futebol 3D com leitura lateral de transmissão, controles previsíveis, domínio legível e disputas naturais. A referência é a clareza de controle e o ritmo dos jogos modernos de futebol; a meta não é prometer equivalência com PES/FIFA antes de existir animação, simulação e conteúdo comparáveis.

O projeto será desenvolvido como uma sequência de sistemas verificáveis. Não vamos acrescentar ligas, carreira, menus complexos ou muitos jogadores antes de a bola e o atleta responderem bem.

### Primeiro marco: vertical slice 5v5

A primeira versão de jogo terá cinco atletas por equipe, incluindo goleiro e quatro jogadores de linha. Isso é intencional: com menos agentes podemos testar a física, a interação, a decisão e a resposta da IA sem esconder problemas em meio a 22 jogadores. A arquitetura será baseada em elenco, função e formação, de modo que possa crescer para 11v11 quando o núcleo passar nos testes.

## 2. Princípios inegociáveis

1. **Input é intenção:** o stick define deslocamento e ajuda a orientar a ação; botões definem passe, enfiada, chute, cruzamento, desarme ou troca.
2. **Sem teleporte de bola:** a bola permanece um corpo físico. A posse é uma condição de controle, não um segundo objeto visual.
3. **Assistência contextual, não aleatória:** o passe procura uma opção coerente com a intenção, espaço e risco. O sistema não pode mandar a bola para um companheiro aleatório.
4. **Consequência física:** correr, girar, frear, bater na bola e disputar têm aceleração, tempo e recuperação.
5. **Falha legível:** um passe interceptado, uma recepção ruim ou um desarme perdido precisam ter uma causa observável.
6. **Uma camada de ação compartilhada:** teclado, controle e toque usam as mesmas funções do jogo.
7. **Testes antes de expansão:** nenhuma feature é considerada pronta só porque o projeto exporta.

## 3. Arquitetura técnica

### 3.1 Simulação e ciclo de atualização

A simulação roda em _physics_process com física a 60 Hz. A entrada é lida e armazenada, a intenção é atualizada no ciclo do jogo e os corpos se movem no passo físico. A câmera, HUD e feedback visual podem atualizar em _process.

A partida não deve depender de delta de renderização para forças ou movimento. Valores físicos são ajustados por observação em testes e mantidos em um único lugar quando possível.

### 3.2 Atleta

Cada atleta é um CharacterBody3D, apropriado para personagens dirigidos por código que precisam de colisão e resposta controlada. O motor do atleta contém:
- aceleração, velocidade máxima, frenagem e rotação;
- orientação e movimento residual;
- stamina e estados de corrida;
- posição de referência e função tática;
- área de corpo para disputar espaço.

Estados desejados: parado, caminhada, corrida, sprint, frenagem, pivô, deslocamento lateral, recebendo, conduzindo, passe, chute, desarme, desequilíbrio e recuperação.

O primeiro marco usa modelos geométricos simples e movimento procedural. Isso serve para testar o sistema, não é a animação final.

### 3.3 Bola

A bola é um único RigidBody3D, com escala aproximada de 23 cm e massa próxima de 0,43 kg. Sua simulação inclui gravidade, colisão com o gramado, atrito e amortecimento, quique moderado, impulso linear e torque nos contatos e estados lógicos de posse sem substituir a física.

Quando conduzida, a bola continua dinâmica. O atleta cria uma referência de contato na frente e alterna o lado do toque; um controlador de mola/amortecimento exerce força limitada e impulsos curtos. Se a bola sai da distância de controle, fica alta demais ou recebe contato forte, a posse é liberada. Não se reposiciona a bola para a posição desejada a cada frame.

Estados lógicos futuros: livre, conduzida, recebida, dividida, aérea e em recuperação.

### 3.4 Movimento do jogador

A direção de entrada é normalizada para que diagonal não tenha vantagem de velocidade. A velocidade atual é movida em direção à velocidade desejada por aceleração limitada. Ao inverter, há frenagem antes de acelerar no sentido oposto. A taxa de giro cai com velocidade e sprint.

A bola afeta a capacidade de aceleração e giro sem tornar o atleta lento artificialmente. Stamina reduz a velocidade disponível gradualmente, sem saltos.

### 3.5 Passe

O algoritmo classifica companheiros por alinhamento com a direção pretendida, distância e velocidade de chegada, espaço ao redor do destino, risco no corredor entre passador e recebedor, e progressão com pesos diferentes para passe curto e enfiada.

A enfiada estima o ponto futuro do companheiro em vez de apontar sempre para a posição atual. A seleção de alvo é uma assistência; o passe continua físico e interceptável. A força muda com o tempo de pressão do botão.

Próximas melhorias: passe de primeira, passe alto, passe manual, tabela, corrida em profundidade, perna dominante e recepção orientada.

### 3.6 Chute e cruzamento

O chute considera carga, distância até o gol, direção de mira, velocidade corporal e pressão. O alvo não é uma coordenada garantida: a trajetória resulta da direção e do impulso. O cruzamento seleciona jogadores em zonas avançadas e aplica uma trajetória aérea própria.

Próximas melhorias: chute colocado, chute rasteiro forte, cavadinha, curva, voleio, cabeceio, perna ruim, bloqueio, rebote e animações específicas.

### 3.7 Defesa e disputa

O desarme em pé exige proximidade, orientação, velocidade relativa e tempo de recuperação. O defensor precisa estar em posição plausível. A bola sai da posse com impulso; não troca de dono por um simples clique quando o adversário está longe.

Próximas melhorias: interceptação, ombro a ombro, proteção, carrinho, colisões, falta e recuperação do equilíbrio.

### 3.8 IA

A IA é dividida em portador, apoio ofensivo, pressão, cobertura e goleiro. Apenas um jogador deve pressionar diretamente e, em situações específicas, um segundo pode dar cobertura. Os demais mantêm largura, profundidade e referência de formação.

A primeira versão usa 5v5 e funções básicas. Depois serão adicionadas formações configuráveis, funções individuais, compactação, pressão alta, contra-ataque e marcação.

### 3.9 Controles mobile

Analógico virtual à esquerda, corrida e botões de ação à direita. Os controles precisam aceitar vários dedos simultaneamente. O stick não pode ser cancelado ao apertar passe ou chute. Cada botão carregável possui estado de pressionado e solto, com um único comando por toque.

O primeiro layout é responsivo e serve para validar o fluxo. A posição, tamanho, opacidade e personalização serão ajustados após playtest no telefone.

### 3.10 Câmera e leitura

A câmera lateral mantém o comprimento do campo no eixo horizontal da tela, acompanha a bola de forma amortecida e evita movimentos nervosos. O jogador controlado, bola, companheiros e linhas do campo devem permanecer legíveis. Zoom e limites de enquadramento serão ajustados a partir de cenas reais de jogo.

## 4. Marcos de desenvolvimento

### Fase 0 — Fundação limpa
- projeto Godot independente;
- cena de partida;
- campo, gols, câmera lateral e HUD provisório;
- atletas e bola com componentes separados;
- entrada compartilhada para PC e Android;
- pipeline próprio.

**Aceite:** projeto abre, jogadores colidem com o chão, bola rola e a câmera não troca de eixo.

### Fase 1 — Núcleo de controle
- aceleração/frenagem;
- giro e movimento com inércia;
- condução com contato alternado;
- posse e liberação;
- passe e chute com força;
- troca de atleta e desarme.

**Aceite:** o jogador pode arrancar, frear, mudar de direção, conduzir, passar, chutar e disputar sem teleporte, velocidade diagonal extra ou captura magnética.

### Fase 2 — Recepção e duelos
- previsão de interceptação;
- primeiro toque orientado;
- amortecimento de bola alta/baixa;
- proteção de bola;
- colisões e disputas;
- perda de equilíbrio e recuperação.

**Aceite:** a qualidade da recepção muda com a velocidade de chegada, orientação, pressão e intenção do comando. A bola pode escapar de maneira controlável.

### Fase 3 — IA tática 5v5
- apoio, largura e profundidade;
- pressão e cobertura;
- movimentação ofensiva;
- posicionamento do goleiro;
- decisões de passe/chute para IA.

**Aceite:** não há aglomeração constante; o time oferece opções; a defesa fecha espaços; goleiro se posiciona em relação à bola e ao gol.

### Fase 4 — Apresentação e fidelidade
- estados de animação dedicados;
- modelos de jogadores e uniformes;
- contato visual de pé e bola;
- efeitos sonoros, rede, gramado e estádio;
- câmera e HUD final.

**Aceite:** cada ação tem antecipação, contato e recuperação visual sincronizados com a física.

### Fase 5 — Jogo completo
- aumentar de 5v5 para 11v11;
- formações e táticas;
- faltas, impedimento, cartões, árbitro;
- lateral, escanteio, tiro de meta e bola ao chão reais;
- substituições, relógio, intervalo, pênaltis;
- times, torneios, menus e modos.

**Aceite:** sequência completa de partida sem reinícios improvisados nem estados travados.

## 5. Plano de testes

### Testes automatizados
- zona morta e normalização diagonal;
- progressão e limite da carga;
- escolha de passe alinhado vs. desalinhado;
- penalidade por corredor bloqueado;
- recolha da bola perto vs. longe;
- bola alta e rápida não pode ser magneticamente capturada;
- passe/chute solta a bola e transfere momento;
- cena de partida inicia em modo headless.

### Testes manuais obrigatórios
- conduzir parado, andando, correndo e sprintando;
- mudar de direção em baixa e alta velocidade;
- passar curto e longo em diferentes direções;
- receber passe vindo de frente, de lado e por trás;
- disputar bola dividida com adversário;
- testar botões touch enquanto o stick está pressionado;
- repetir as cenas em taxa de quadros variável;
- medir FPS, frametime e latência no Android real.

### Gate de aprovação
Uma fase só avança depois de: (1) scripts válidos, (2) teste funcional aprovado, (3) cenário manual repetível documentado, (4) build para dispositivo e (5) observações de balanceamento registradas.

## 6. Limitações assumidas da primeira versão

A primeira base usa geometria procedural, cinco atletas por lado, IA simples e recepção aproximada. Não tem modelos finais, animação profissional, goleiro completo, regras avançadas nem conteúdo de clubes. Essas ausências são intencionais: primeiro vamos provar que controlar o atleta e a bola é agradável.
