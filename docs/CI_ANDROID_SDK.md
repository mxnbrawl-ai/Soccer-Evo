# Correção do pipeline Android

A primeira execução falhou durante a preparação do SDK, antes da importação do projeto.

Causa observada no log: a ação `android-actions/setup-android@v3` chamou `sdkmanager tools`, mas o pacote legado `tools` não está mais disponível no repositório atual do Android SDK.

Correção aplicada em `.github/workflows/build.yml`:
- removida a ação que tentava instalar o pacote legado;
- uso direto do `sdkmanager` já presente no runner;
- aceite automático das licenças do SDK;
- instalação dos pacotes recomendados pela documentação do Godot 4.8: Platform Tools, Android Platform 36, Build Tools 36.1.0, NDK 29.0.14206865 e CMake 3.22.1;
- Java 17 mantido para exportação Android.

Referência: https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_android.html

A correção ainda precisa ser confirmada pela execução do GitHub Actions.
