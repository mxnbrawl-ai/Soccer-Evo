# Arquitetura técnica — Soccer Evo

## Cena principal
`scenes/Main.tscn` carrega `scripts/game.gd`. O script cria o estádio, campo, gols, câmera, 22 jogadores, bola e HUD durante `_ready()`.

## Sistemas
- `game.gd`: estado da partida, placar/relógio, input, IA coletiva, reinícios, gols, cenário, câmera e interface.
- `football_player.gd`: corpo físico do jogador, modelo geométrico, locomoção humana/IA, stamina e animação procedural simples das pernas.
- `football_ball.gd`: corpo rígido, domínio, lançamento por impulso e shader procedural.
- `virtual_joystick.gd`: controle multitoque para a versão mobile.

## Física e coordenadas
- Eixo X: largura do campo.
- Eixo Z: comprimento do campo.
- AZUIS começam no lado -Z e atacam +Z.
- VERMELHOS começam no lado +Z e atacam -Z.
- Gramado é um StaticBody3D, jogadores são CharacterBody3D e a bola é RigidBody3D.

## Desempenho
O protótipo usa renderizador GL Compatibility, geometria procedural simples, sem texturas externas pesadas e limite inicial de 60 FPS. A IA usa regras e formações simples, sem navegação avançada.

## Evolução planejada
1. Ajustar domínio, aceleração e força dos passes com testes reais.
2. Criar animações dedicadas para corrida, passe, chute, desarme e defesa.
3. Melhorar marcação, compactação e movimentação sem bola.
4. Implementar faltas, laterais, escanteios, tiros de meta e impedimento.
5. Substituir os modelos geométricos por personagens e estádio artísticos otimizados.
