# Arquitetura técnica — Soccer Evo

## Cena principal
`scenes/Main.tscn` carrega `scripts/game.gd`. O script cria estádio, campo, gols, câmera, 22 jogadores, bola e HUD durante `_ready()`.

## Sistemas
- `game.gd`: estado da partida, placar/relógio, input, IA coletiva, reinícios, gols, cenário, câmera lateral e interface.
- `football_player.gd`: corpo físico, modelo geométrico, controle humano/IA, stamina, aceleração, frenagem, direção gradual e animação procedural das pernas e braços.
- `football_ball.gd`: corpo rígido, domínio, lançamento por impulso e distância variável da bola durante a condução.
- `virtual_joystick.gd`: analógico multitoque para a versão mobile.

## Câmera e coordenadas
- Eixo X: largura do campo, da linha lateral próxima à distante.
- Eixo Z: comprimento do campo, entre os gols.
- A câmera fica do lado negativo do eixo X e olha transversalmente para o gramado.
- O comprimento do campo (Z) aparece na horizontal da tela; a largura do campo (X) aparece em profundidade.
- A câmera acompanha a posição Z da bola com amortecimento exponencial e leve antecipação quando a bola está solta.
- O analógico mapeia esquerda/direita para Z e cima/baixo para X.

## Movimento
- Aceleração progressiva, desaceleração com inércia e frenagem adicional ao inverter o sentido.
- A rotação do corpo tem taxa própria; correr reduz um pouco a velocidade de giro para evitar mudanças instantâneas.
- A animação procedural contrabalança braços e pernas e inclina levemente o tronco em deslocamento.
- A bola fica mais próxima nos deslocamentos lentos e avança um pouco mais durante a corrida.

## Desempenho
O protótipo usa renderizador GL Compatibility, geometria procedural simples e sem texturas externas pesadas. A IA usa regras e formações simples, sem navegação avançada.

## Evolução planejada
1. Ajustar domínio, aceleração e força dos passes com testes reais.
2. Criar animações dedicadas para corrida, passe, chute, desarme e defesa.
3. Melhorar marcação, compactação e movimentação sem bola.
4. Implementar faltas, laterais, escanteios, tiros de meta e impedimento.
5. Substituir os modelos geométricos por personagens e estádio artísticos otimizados.
