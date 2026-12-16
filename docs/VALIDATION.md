# Registro de validação — Soccer Evo

## Situação herdada da V1
A estrutura e a integridade do ZIP original foram verificadas. A versão anterior não foi executada em runtime e não tinha executáveis Windows ou APK Android validados.

## Validação automatizada
O workflow `.github/workflows/build.yml` foi adicionado para:
- importar o projeto com Godot 4.8 em modo headless;
- verificar os quatro scripts GDScript;
- executar uma inicialização curta sem interface;
- tentar exportar uma build Windows x86_64 e um APK Android ARM64 de depuração;
- publicar os arquivos gerados como artefatos do GitHub Actions.

**Status inicial:** pendente. Este documento deve ser atualizado com o resultado real da primeira execução. Nenhuma compilação é considerada aprovada antes do término bem-sucedido do workflow e de testes em dispositivos reais.
