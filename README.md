# Sete Reinos

Jogo 3D para celular e navegador. Você explora um continente com 7 reinos, recolhe cristais, itens e cria ferramentas.

Reinos: Guilherme, Lincoln, Silas, Isaac, Tadeu, Taracha e Matheus.

Jogar agora: https://eu-queria-criar-um-sion7g.freebuff.site

## Baixar o APK

O arquivo fica na página de versões: https://github.com/ideiaslab/sete-reinos/releases/latest

O APK é assinado e funciona no Android 7 (API 24) ou mais novo. Instale o arquivo e abra
"Sete Reinos".

## Como jogar

- O jogo começa em primeira pessoa. Toque em **1ª pessoa / 3ª pessoa** para trocar a câmera.
- Ande com o direcional (celular) ou WASD (computador). Salte no botão ou na barra de espaço.
- Arraste a tela para olhar em volta.
- Recolha madeira, pedra e fibra perto das árvores e das pedras.
- Abra a **Mochila** e crie Botas de corredor, Cajado de pedra e Tocha.
- Fale com o guardião de cada reino (botão Falar ou tecla E).
- Perto dos moradores, escolha uma pergunta. A conversa tem resposta e tréplica.
- Cada reino tem três vilarejos (grande, médio e pequeno), com casas iluminadas e mobília.
- Galinhas, vacas e ovelhas andam pelo mundo e olham para você quando passa.
- O sol nasce a leste e se põe a oeste; a lua faz o caminho contrário.
- O jogo sempre aparece na horizontal, no navegador e no APK.
- Junte os 7 cristais e fale com os 7 guardiões para vencer. Os 21 fragmentos são bônus.

## Como o APK é montado

O jogo é um site feito com Three.js. O APK é um aplicativo Android mínimo com uma
WebView, montado sem Gradle:

1. `scripts/fetch-site.sh` baixa o build publicado do jogo.
2. `scripts/assemble.mjs` junta o JavaScript e o CSS em um único `index.html`,
   porque o aplicativo abre o jogo direto de `file:///android_asset`.
3. `scripts/build-apk-ci.sh` compila com aapt2, javac, d8, zipalign e apksigner.

O GitHub Actions roda esses passos a cada envio para `main` e anexa o APK na versão v4.5 (arquivo `SeteReinos-v4.5.apk`).

## Estrutura

- `android/` — projeto Android mínimo (WebView, tela cheia, ícone).
- `scripts/` — download do site, juntada dos arquivos e montagem do APK.
- `.github/workflows/apk.yml` — montagem automática do APK.
