# Terra Viva — protótipo cooperativo de quinta

Novo protótipo web de farming sim cooperativo, com identidade visual própria. A referência é o género de simulação acolhedora de quinta; não reutiliza personagens, arte, nomes ou conteúdo de Stardew Valley.

## Executar

Em dois terminais, a partir desta pasta:

```sh
npm install
npm run coop      # sala WebSocket partilhada, porta 3001
npm run dev       # preview Vite, porta 5173
```

O Vite encaminha `/multiplayer` para o servidor da sala; o cliente usa URL relativa e não tenta contactar `localhost`. Vários clientes que abram o mesmo endereço partilham presenças, chat e estado dos talhões. Esta sala é um protótipo volátil em memória: não tem autenticação, persistência, matchmaking ou proteção de produção.

## Controlos

- WASD / setas: deslocar-se pela quinta.
- 1–4: enxada, sementes, regador, colheita.
- Clique esquerdo num talhão próximo: usar a ferramenta selecionada.
- Espaço: colher um canteiro maduro próximo.
- Enter: abrir o chat cooperativo.

## WebGPU e assets

Three.js tenta inicializar `WebGPURenderer`; se o browser não suportar WebGPU, usa `WebGLRenderer` e indica isso na interface. O cliente cria um espaço 3D com billboards 2D pixel-art e câmara orientada para o jogador. `public/farm-assets/` contém agricultora e baobá ilustrados, texturas para relva/terra e estados de cultivo. A relva cobre o chão da quinta e a textura de terra lavrada é aplicada aos talhões preparados. Os billboards de baobá e cultivo usam um shader de vértice TSL: a base fica ancorada e o topo balança com rajadas de fases diferentes; funciona no caminho WebGPU e no fallback WebGL. Sprites têm alpha transparente.

## Estado

- Implementado: movimento, seleção de ferramenta, preparar/semeiar/regar/colher, crescimento temporizado no servidor, sincronização de talhões e jogadores, chat de sala.
- Persistência: nenhuma; reiniciar o servidor reinicia a quinta.
- NOT TESTED: renderização WebGPU num browser real, experiência visual de hardware alvo, e testes de rede através da internet pública. A build Vite e sincronização WebSocket local foram verificadas.
