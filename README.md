# Soccer Evo

**Soccer Evo** é um jogo de futebol 3D em desenvolvimento com **Godot 4.8 Standard + GDScript**. A proposta é uma partida de leitura lateral, controles diretos e decisões que dependem da situação do campo.

> **Estado atual:** a fundação de gameplay V4 foi integrada ao pipeline. Ela melhora a resposta dos comandos, a condução da bola, o passe, o chute, o cruzamento, o desarme, a troca de jogador e as reposições. A build ainda é um protótipo: exportar e passar em testes headless não substitui jogar partidas em hardware real.

## Direção de gameplay

O jogo está sendo construído em torno de seis regras: resposta previsível aos comandos, movimento com aceleração e inércia, uma única física para a bola, escolhas contextuais em vez de assistência aleatória, resultados legíveis e controles equivalentes entre PC e Android.

## Fundação V4

- **Comandos com duração:** passe, enfiada, chute e cruzamento são ações de pressionar e soltar. O tempo pressionado regula a força e a interface mostra a carga.
- **Locomoção:** aceleração, frenagem e giro levam em conta a direção e velocidade atuais. Ao soltar o analógico, o jogador conserva a orientação coerente com o movimento enquanto desacelera.
- **Condução:** o ponto de acompanhamento varia com a velocidade e com a passada; a bola recebe parte do momento do jogador quando é chutada ou passada.
- **Disputa de bola:** a recuperação considera altura, velocidade, distância, orientação corporal e velocidade relativa. Uma janela curta evita que a equipe que acabou de tocar na bola a recapture instantaneamente.
- **Passe:** a escolha do recebedor considera direção pretendida, distância, progressão, espaço previsto no destino e pressão no corredor. A enfiada mira o espaço à frente do companheiro.
- **Chute e cruzamento:** força de chute varia com a carga; direção recebe influência do movimento; pressão aumenta a dispersão. Cruzamentos procuram atacantes em zonas avançadas.
- **Defesa:** desarmes consideram alcance, orientação, aproximação, stamina e recarga. Troca de jogador avalia tempo estimado de chegada e não apenas distância em linha reta.
- **IA coletiva:** jogadores mantêm melhor largura, profundidade e compactação ao atacar e defender.
- **Reposições:** lateral, tiro de meta e escanteio seguem decisões separadas e consideram quem tocou na bola por último.
- **Android:** os botões de ações carregáveis usam pressionar/soltar, com feedback de carga.

## Controles

| Tecla | Ação |
|---|---|
| W / A / S / D | Movimentar |
| Shift | Correr |
| J | Passe curto (segurar para aumentar a força) |
| K | Enfiada (segurar para aumentar a força) |
| L | Chute (segurar para aumentar a força) |
| U | Cruzamento (segurar para aumentar a força) |
| I | Desarme |
| Espaço | Trocar jogador |
| Esc | Pausar |

No Android, use o analógico virtual, corrida e botões de ação na tela. Passe, enfiada, chute e cruzamento são carregados mantendo o botão pressionado.

## O que ainda precisa ser construído

A V4 não é uma simulação completa de futebol e não deve ser comparada como equivalente a PES/FIFA. Ainda faltam contatos alternados reais entre pé e bola, recepção orientada e primeiro toque, proteção de bola, colisões corporais e recuperação após contato, animações de futebol dedicadas, goleiro completo, faltas/impedimentos/cartões, jogadas ensaiadas, árbitro, formações e atribuições táticas avançadas, modelos/artes de jogadores, estádio, áudio, menus e conteúdo de clubes.

## Compilação e validação

O workflow em `.github/workflows/build.yml` aplica as correções de compatibilidade Godot 4.8, as fundações V2/V3/V4 e executa:

1. verificações estáticas de contratos de gameplay;
2. importação e análise dos scripts GDScript;
3. cenários funcionais headless de início de partida, normalização diagonal, passe, bloqueio de recaptura, recolha de bola, lateral e ação carregada;
4. smoke test da cena;
5. exportação Windows e APK Android ARM64 de depuração.

Uma execução de CI aprovada comprova que o código passou por essas verificações automatizadas e foi exportado. Não comprova sensação de controle, qualidade de animação, estabilidade em todos os aparelhos nem desempenho em uma partida física real. Esses pontos ainda exigem playtest.
