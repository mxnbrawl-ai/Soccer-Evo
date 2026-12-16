# Registro de validação — Soccer Evo

## Base anterior
A execução #8 do GitHub Actions foi concluída com sucesso para a base anterior: importação Godot 4.8, checagem dos scripts, inicialização headless, exportação Windows x86_64 e APK Android ARM64.

## Atualização de gameplay
Esta versão adiciona:
- câmera de transmissão lateral, com pan suave seguindo a bola;
- controles de movimento reorientados para a nova câmera;
- aceleração/desaceleração com inércia, frenagem de inversão e rotação gradual;
- balanço procedural de braços/pernas e inclinação do tronco;
- distância variável da bola durante a condução.

## Validação desta atualização
A nova versão deve passar novamente pelo workflow antes de considerar os artefatos atualizados como aprovados. O teste headless não substitui a verificação da câmera, controles, resposta da bola e desempenho em um PC e em um aparelho Android reais.
