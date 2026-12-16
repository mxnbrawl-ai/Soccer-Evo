# Soccer Evo

**Soccer Evo** é um protótipo de futebol 3D para **Godot 4.8 Standard + GDScript**, com câmera lateral de transmissão e foco em controles responsivos.

> **Status:** a base de gameplay v3 foi implementada no pipeline, mas ainda depende da validação da nova build e de testes reais em PC/Android. Uma exportação bem-sucedida não significa que a sensação de jogo esteja finalizada.

## Gameplay v3

- Câmera lateral de transmissão, acompanhando a bola ao longo do campo.
- Controles reorientados para a câmera e analógico com zona morta para evitar ruído.
- Movimento com aceleração, frenagem e rotação adaptadas à direção, velocidade, corrida e posse.
- Inclinação procedural do tronco durante arrancadas e curvas.
- Bola redimensionada para aproximadamente 23 cm de diâmetro, com massa de 0,43 kg.
- Física da bola com quique e amortecimento ajustados, resistência à rolagem e impulso de giro.
- Domínio com a bola mais próxima dos pés e acompanhamento suavizado.
- Passe contextual: direção desejada, distância, espaço do recebedor, progressão e pressão de adversários no corredor.
- Enfiada com previsão do movimento do companheiro e passe para o espaço à frente.
- Cruzamento aéreo separado do passe rasteiro; potência do chute varia com a distância do gol.
- Desarme contextualizado por distância, orientação, velocidade relativa, stamina e tempo de recarga.
- Botão de desarme disponível nos controles Android.
- IA com melhor manutenção de largura/profundidade e decisões de passe baseadas na orientação do próprio jogador.

## O que ainda não está pronto

O jogo continua sendo um protótipo. Ainda faltam domínio com toques alternados dos pés, primeiro toque, proteção de bola, animações profissionais, modelos finais, IA tática completa, goleiros avançados, faltas/cartões/impedimento, áudio, conteúdo de clubes, modos de jogo e testes de desempenho em hardware real.

O plano técnico completo e os critérios de aceitação estão em [GAMEPLAY_REDESIGN.md](GAMEPLAY_REDESIGN.md).

## Controles de PC

| Tecla | Ação |
|---|---|
| W / S | Movimentar para longe/perto da câmera |
| A / D | Correr ao longo do campo |
| Shift | Correr |
| J | Passe curto |
| K | Enfiada |
| L | Chutar |
| U | Cruzar |
| I | Desarmar |
| Espaço | Trocar para o companheiro mais próximo da bola |
| Esc | Pausar |

## Android

O projeto usa orientação paisagem e exportação ARM64. Os botões de passe, enfiada, chute, cruzamento, desarme e troca de jogador acompanham o analógico e o botão de corrida. O APK debug é destinado a testes, não a lançamento na Google Play.

## Compilação

O workflow em .github/workflows/build.yml aplica as correções Godot 4.8, depois gameplay v2 e v3, valida os scripts, executa um smoke test headless e exporta:

- SoccerEvo-Windows.zip
- SoccerEvo-debug.apk
- SoccerEvo-Source.zip
- SHA256SUMS.txt

Os arquivos são publicados em **Actions → execução → Artifacts** quando o workflow termina com sucesso.

## Critério de qualidade

Nenhuma feature será considerada final apenas por compilar. Cada sistema precisa passar por validação de lógica, teste funcional repetível e playtest no dispositivo. Não afirmar equivalência com PES/FIFA sem animações, comportamento e testes que sustentem isso.
