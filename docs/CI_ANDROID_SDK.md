# Pipeline Android — Soccer Evo

O pipeline usa Java 17, Android SDK e Godot 4.8 Standard.

## Correções do ambiente
- Não usa o pacote legado `tools` do Android SDK.
- Instala Platform Tools, Android Platform 36, Build Tools 36.1.0, NDK 29.0.14206865 e CMake 3.22.1 via `sdkmanager`.
- Aceita licenças sem considerar o SIGPIPE esperado do processo `yes` como falha do SDK Manager.
- Configura os caminhos do SDK Android e do Java para o Godot.

## Compatibilidade do projeto
`.github/workflows/build.yml` extrai `Soccer-Evo-Project.zip` e executa `ci-patches/godot-4.8-compatibility.sh`. O script evita colisão com a classe nativa `VirtualJoystick`, habilita ETC2/ASTC e chama `ci-patches/gameplay-v2.py` para aplicar a câmera lateral e os ajustes de movimento.

O pipeline testa importação, scripts GDScript e inicialização headless antes de exportar Windows e Android.
