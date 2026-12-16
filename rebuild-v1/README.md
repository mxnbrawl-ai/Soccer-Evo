# Soccer Evo — Recomeço limpo

Este diretório contém a nova base do jogo, independente da implementação anterior. A branch de reconstrução não apaga nem substitui a versão antiga.

**Engine:** Godot 4.8 Standard + GDScript.  
**Primeiro objetivo:** vertical slice 5 contra 5 em câmera lateral, com foco em movimentação, condução, passe, chute, defesa e IA básica.  
**Estado:** fundação jogável em construção; ainda não é uma versão final nem uma build de lançamento.

## Por que recomeçar

A implementação anterior cresceu como um controlador grande e patches aplicados durante a compilação. Isso tornou difícil entender o ciclo de vida da posse, validar contatos da bola e evoluir ações sem criar regressões. A nova base separa jogador, bola, entrada, matemática de gameplay e fluxo da partida.

## Princípios

- O comando do usuário precisa ser previsível e imediato.
- Movimento tem aceleração, frenagem, inércia e giro dependente da velocidade.
- A bola continua sendo um corpo rígido com massa, atrito e colisão. Mesmo conduzida, ela não é teleportada para a frente do jogador.
- A posse depende de proximidade, altura e velocidade; não pode acontecer à distância.
- Passes procuram opções segundo intenção de direção, espaço e risco de interceptação.
- Teclado e toque chamam a mesma camada de ações.
- Cada sistema tem critérios funcionais e testes repetíveis antes de ser expandido.

## Controles

| Tecla | Ação |
|---|---|
| W / A / S / D ou setas | Movimentar |
| Shift | Correr |
| J | Passe (segurar para carregar) |
| K | Enfiada (segurar para carregar) |
| L | Chute (segurar para carregar) |
| U | Cruzamento (segurar para carregar) |
| I | Desarme |
| Espaço | Trocar jogador |
| Esc | Pausar |

No Android, o protótipo usa analógico virtual à esquerda e botões à direita. O layout touch só aparece em dispositivos com tela sensível ao toque.

## Estrutura

- scripts/player_motor.gd: movimento, colisão corporal, velocidade, stamina e ciclo procedural básico.
- scripts/ball_controller.gd: corpo rígido, posse física suave, toque alternado, chute e liberação.
- scripts/gameplay_math.gd: zona morta, carga de ação e avaliação de passe.
- scripts/touch_controls.gd: analógico e botões multi-toque.
- scripts/match_controller.gd: partida, IA de posição, seleção de passe, ações, reinícios, câmera e HUD.
- tests/gameplay_math_test.gd: testes automatizados dos contratos de gameplay.
- REBUILD_PLAN.md: especificação, ordem de implementação e critérios de aceite.

## Validação

O workflow .github/workflows/rebuild-v1.yml valida importação Godot, sintaxe GDScript, testes funcionais básicos e inicialização headless da cena.

Uma execução aprovada não comprova a qualidade do controle em mãos, desempenho real ou animação profissional. Isso exige testes em PC e Android físicos.
