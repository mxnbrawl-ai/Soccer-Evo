# Soccer Evo

**Soccer Evo** é um protótipo de futebol 3D feito com **Godot 4.8 Standard e GDScript**. Esta primeira versão reaproveita a base V1 e prepara o projeto para validação e exportação automatizadas.

> **Status:** protótipo em desenvolvimento. A validação de runtime e as exportações só serão consideradas aprovadas depois de uma execução bem-sucedida do GitHub Actions e de testes em dispositivos reais.

## O que já existe
- Duas equipes fictícias, com 11 jogadores por lado.
- Controle de um jogador e movimentação da equipe adversária por IA básica.
- Bola com física, quique, atrito, domínio e lançamento.
- Passe curto, passe em profundidade, chute, cruzamento e tentativa de desarme.
- Goleiros, gols, placar, cronômetro, pausa e reinício da partida.
- Campo e estádio geométricos, câmera de transmissão e HUD.
- Controles de teclado no PC e joystick virtual para Android.

## Abrir no Godot
1. Baixe `Soccer-Evo-Project.zip` deste repositório.
2. Extraia o ZIP para uma pasta.
3. Abra o Godot **4.8 Standard** e importe a pasta extraída, onde está `project.godot`.
4. Aguarde a importação e execute a cena principal com **F6/F5**.

## Controles de PC

| Tecla | Ação |
|---|---|
| W / A / S / D | Movimentar |
| Shift | Correr |
| J | Passe curto |
| K | Passe em profundidade |
| L | Chutar |
| U | Cruzar / bola aérea |
| I | Tentar desarme / recuperar a bola |
| Espaço | Trocar para o companheiro mais próximo da bola |
| Esc | Pausar |

## Android
O projeto está preparado para orientação paisagem e arquitetura **ARM64**. O workflow tenta produzir um **APK de depuração** para instalação e teste; ele não é um pacote de lançamento pronto para a Google Play.

## Compilação no GitHub
O workflow em `.github/workflows/build.yml` executa importação, checagem dos scripts, teste curto de inicialização e tenta exportar:
- `SoccerEvo-Windows.zip`: executável Windows x86_64 com recursos incorporados.
- `SoccerEvo-debug.apk`: APK Android ARM64 de depuração.
- `SHA256SUMS.txt`: hashes dos arquivos exportados.

Os arquivos aparecem em **Actions → execução → Artifacts** somente quando o workflow termina com sucesso.

## Limitações conhecidas desta base
Esta é uma fundação de protótipo, não um concorrente de PES/FIFA. Os jogadores usam modelos geométricos, a IA é baseada em regras simples e a câmera é uma apresentação simplificada. Ainda faltam animações profissionais, arte final, áudio, árbitro, impedimentos, faltas/cartões, substituições, clubes/licenças reais, modos carreira/torneio e multiplayer.

## Próximas etapas
1. Corrigir qualquer erro encontrado pelo primeiro workflow.
2. Testar controles e desempenho no PC e Android.
3. Melhorar física, domínio, colisões, passes e finalizações.
4. Evoluir IA coletiva e formações táticas.
5. Adicionar animações, menus, times e apresentação visual.
