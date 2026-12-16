# Soccer Evo

**Soccer Evo** é um protótipo de futebol 3D para **Godot 4.8 Standard + GDScript**, com câmera de transmissão lateral e foco em controles responsivos.

> **Status:** a compilação automática valida a importação, os scripts, a inicialização headless e as exportações. Ainda é necessário testar a sensação de jogo em dispositivos reais e ajustar os parâmetros de movimento com base nesses testes.

## Gameplay atualizada
- Câmera lateral de transmissão, acompanhando a bola ao longo do campo.
- Campo mostrado de lado: o comprimento corre horizontalmente na tela.
- Analógico reorientado para a câmera: esquerda/direita percorrem o comprimento do campo e cima/baixo percorrem a largura.
- Aceleração e desaceleração com mais inércia, frenagem ao inverter a direção e rotação gradual do jogador.
- Corrida com passada mais marcada, balanço dos braços e inclinação sutil do tronco.
- Bola mais próxima no domínio lento e um pouco mais adiantada durante a corrida.

## Conteúdo da base
- Duas equipes fictícias, com 11 jogadores por lado.
- Controle de um jogador e movimentação da equipe adversária por IA básica.
- Bola com física, quique, atrito, domínio e lançamento.
- Passe curto, passe em profundidade, chute, cruzamento e tentativa de desarme.
- Goleiros, gols, placar, cronômetro, pausa e reinício da partida.
- Campo, estádio geométrico, HUD e controles para PC/Android.

## Abrir no Godot
1. Baixe e extraia `Soccer-Evo-Project.zip`.
2. Abra a pasta no **Godot 4.8 Standard**.
3. Execute a cena principal com **F6/F5**.

O workflow também aplica automaticamente as correções de compatibilidade antes de testar e exportar o projeto.

## Controles de PC

| Tecla | Ação |
|---|---|
| W / S | Movimentar para o lado oposto/próximo da câmera |
| A / D | Correr ao longo do campo (esquerda/direita na tela) |
| Shift | Correr |
| J | Passe curto |
| K | Passe em profundidade |
| L | Chutar |
| U | Cruzar / bola aérea |
| I | Tentar desarme / recuperar a bola |
| Espaço | Trocar para o companheiro mais próximo da bola |
| Esc | Pausar |

## Android
O projeto usa orientação paisagem e está preparado para exportação ARM64. O APK de depuração é destinado a instalação e testes, não é um pacote de lançamento pronto para a Google Play.

## Compilação no GitHub
O workflow em `.github/workflows/build.yml` verifica e tenta exportar:
- `SoccerEvo-Windows.zip`: executável Windows x86_64.
- `SoccerEvo-debug.apk`: APK Android ARM64 de depuração.
- `SoccerEvo-Source.zip`: projeto Godot com as correções aplicadas.
- `SHA256SUMS.txt`: hashes dos arquivos gerados.

Os arquivos aparecem em **Actions → execução → Artifacts** quando o workflow termina com sucesso.

## Limitações
É uma base de protótipo, não um concorrente de PES/FIFA. Os jogadores usam modelos geométricos e animação procedural simples, e a IA é baseada em regras. Ainda faltam animações de qualidade profissional, arte final, áudio, árbitro, impedimentos, faltas/cartões, substituições, clubes/licenças reais, carreira/torneio e multiplayer.

## Próximas etapas
1. Testar câmera e controles em PC e Android.
2. Ajustar aceleração, curva, domínio, passes e finalizações.
3. Melhorar IA coletiva e formações táticas.
4. Adicionar animações e apresentação visual.
