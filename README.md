# Sete Reinos

Jogo 3D para celular e navegador. Você explora um continente com 7 reinos, recolhe cristais, itens e cria ferramentas.

Reinos: Guilherme (Montanhas), Lincoln (Nuvens Divinas), Silas (Tecnologia e Riqueza), Isaac (Filosofia e História), Tadeu (Imensidão), Taracha (Oásis Rúnico) e Matheus (Centro Urbano).

Jogar agora: https://eu-queria-criar-um-sion7g.freebuff.site

## Baixar o APK

O arquivo fica na página de versões: https://github.com/ideiaslab/sete-reinos/releases/latest

O APK é assinado e funciona no Android 7 (API 24) ou mais novo. Instale o arquivo e abra "Sete Reinos".

## Novidades da versão 2.1

- Mapa 3x maior, com relevo mais forte: montanhas em Guilherme, planalto em Lincoln e planície em Tadeu.
- Estradinhas de terra ligando os reinos, com cercas caídas, quebradas ou incompletas, pedras e lamparinas acesas.
- Céu em degradê, sol baixo e quente, sombra suave e luz fria de preenchimento.
- As divisas entre reinos saíram do chão. Elas ficam só no minimapa.
- Toque no minimapa e ele abre grande, com o nome de cada reino.
- Cada reino tem seus enfeites: picos com neve, nuvens divinas, capim alto, oásis com palmeira e runa, prédios com aura, ruínas e torres de metal.
- Botões de toque maiores e arrastar mais sensível.

## Como jogar

- O jogo começa em primeira pessoa. Toque em **1ª pessoa / 3ª pessoa** para trocar a câmera.
- Ande com o direcional (celular) ou WASD (computador). Salte no botão ou na barra de espaço.
- Arraste a tela para olhar em volta.
- Recolha madeira, pedra e fibra perto das árvores e das pedras.
- Abra a **Mochila** e crie Botas de corredor, Cajado de pedra e Tocha.
- Fale com o guardião de cada reino (botão Falar ou tecla E).
- Junte os 7 cristais e fale com os 7 guardiões para vencer. Os 21 fragmentos são bônus.

## Desempenho

As árvores e as pedras de cada reino são juntadas em uma só malha, o que reduz muito o trabalho da placa de vídeo. Se o aparelho ficar abaixo de 26 quadros por segundo, o jogo baixa a resolução e desliga as sombras sozinho.

## Como o APK é montado

O jogo é um site feito com Three.js. O APK é um aplicativo Android mínimo com uma WebView, montado sem Gradle:

1. `scripts/fetch-site.sh` baixa o build publicado do jogo.
2. `scripts/assemble.mjs` junta o JavaScript e o CSS em um único `index.html`, porque o aplicativo abre o jogo direto de `file:///android_asset`.
3. `scripts/build-apk-ci.sh` compila com aapt2, javac, d8, zipalign e apksigner.

O GitHub Actions roda esses passos a cada envio para `main` e anexa o APK na versão v2.1.

## Estrutura

- `android/` — projeto Android mínimo (WebView, tela cheia, ícone).
- `scripts/` — download do site, juntada dos arquivos e montagem do APK.
- `.github/workflows/apk.yml` — montagem automática do APK.
