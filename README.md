# KIANDA

**KIANDA** é um RPG de ação e aventura 2D/2.5D de fantasia histórica inspirado em contos de Angola e de outras regiões africanas. O projeto combina exploração metroidvania, progressão RPG e elementos roguelite, num mundo semiaberto feito de regiões conectadas — não um mapa aberto sem limites.

## Visão inicial

- **Personagem:** uma protagonista jogável personalizável, ainda por definir; sprites 2D direcionais (billboards) para o protótipo.
- **Mundo:** geometria e terreno 3D com composição, materiais, iluminação e enquadramento que preservam uma leitura ilustrada/2D. A câmera e o eixo de movimento podem mudar por área.
- **Estrutura:** regiões compactas, densas e ligadas por caminhos, marcos visuais e transições disfarçadas. Atalhos e habilidades abrem ligações novas.
- **Tom:** fantasia autoral inspirada por história e tradição oral, sem tratar povos ou tradições africanas como uma cultura única. A Rainha Njinga é uma figura histórica de referência; a sua representação ficcional exige pesquisa e cuidado.
- **Escopo:** primeiro provar uma única área jogável e um ciclo completo; não começar por 25–30 regiões.

## Stack recomendada

- **Godot 4.x** para o jogo e ferramentas de prototipagem.
- **Blender** para bloquear volumes, criar terreno/props simples e renderizar sprites direcionais quando necessário.
- Git para código, cenas e documentação. Arte-fonte e ficheiros pesados devem ser organizados com cuidado; usar Git LFS se o projeto passar a guardar ficheiros grandes.

Godot 4.7.2 é o motor escolhido. Não o substituir por outro sem uma necessidade técnica concreta; não construir um motor próprio.

## Primeiro marco: fatia vertical inicial

O projeto contém uma base de protótipo destinada à validação da direção (execução no motor ainda não confirmada neste workspace):

- `project.godot`: projeto Godot 4.7, configurado para renderização compatível;
- `scenes/main.tscn`: cena de entrada;
- `scripts/game.gd`: clareira 3D provisória, câmara ortográfica com perspetiva de profundidade, luz, marcos e HUD;
- `scenes/actors/player/player.tscn`: personagem com cápsula de colisão, sombra de contacto e billboard 2D.
- `scripts/characters/player_controller.gd`: movimento relativo à câmara, gravidade, salto e orientação.
- `scripts/characters/direction8.gd`: oito setores com histerese para evitar troca nervosa junto às fronteiras.
- `art/prototype/hero/`: recortes temporários da folha de personagem fornecida pelo proprietário.

Controlos configurados: **WASD** para mover relativamente à câmara e **Espaço** para saltar. O código configura o billboard vertical e a seleção de oito slots; funcionamento visual e comportamento em runtime ainda não foram confirmados neste workspace. A referência fornecida tem quatro poses (frente, costas e dois perfis), por isso as diagonais reutilizam provisoriamente a pose cardinal mais próxima; ainda faltam vistas diagonais únicas e ciclos de caminhada. Isso é uma limitação conhecida, não arte final.

A clareira, caixas de referência, terreno, colisões e HUD continuam provisórios. Os próximos sistemas só devem ser adicionados depois da validação visual do movimento e da orientação no Windows.

### Abrir no Windows 11

No Windows 11, abre o Godot 4.7.2, importa/abre a pasta deste repositório (`project.godot`) e carrega em **Executar Projeto** (F6/F5). O ambiente Linux desta sessão não tem atualmente um executável Godot local.

## Organização sugerida no Godot

```text
project.godot
scenes/
  areas/                 # cenas compostas por região
  actors/player/         # personagem e controlos
  actors/enemies/
  props/
scripts/
  player/                # movimento, combate, estado
  world/                 # portas, transições, checkpoints
art/
  source/                # fontes editáveis e placeholders próprios
  materials/
audio/
data/                   # recursos e definições simples
design/
  direction.md
```

Manter cada região como uma cena independente. Portas/saídas usam identificadores de destino e pontos de entrada; um gestor pequeno trata da transição e do estado persistente. A lógica do jogador não deve depender de nomes ou nós específicos de uma região. Usar recursos tipados para dados de inimigos, itens e habilidades quando isso reduzir acoplamento — não criar um sistema genérico antes de haver dois casos reais.

## Produção sem depender de saber desenhar já

1. Começar com formas primitivas e silhuetas próprias; testar leitura em escala de jogo.
2. Fazer um modelo simples no Blender como referência de volume/pose, não como obrigação de converter tudo em 3D.
3. Para sprites direcionais, fixar primeiro uma vista e poucas direções; renderizar poses consistentes com iluminação e escala constantes. A IA pode ajudar em referências e tarefas repetitivas, mas a seleção, edição e consistência visual ficam sob direção do autor. Não usar imagens geradas como arte final sem revisão de direitos, anatomia e coerência.
4. Criar uma pequena “bíblia visual”: paleta, formas, materiais, silhuetas, escala e regras de luz antes de multiplicar assets.

## Ambiente e validação

- O proprietário informou que desenvolve no Windows 11 com Godot 4.7.2 e Blender.
- O executável Godot não está disponível neste workspace (verificado em 2026-12-06). Uma tentativa de obter a release oficial falhou durante o download; não foi possível executar o motor.
- Blender não está funcionalmente disponível no ambiente Linux do agente; o módulo `bpy` também não carrega por dependências nativas ausentes.
- Testes headless previstos: `tests/run_headless.sh` (ou define `GODOT_BIN`). Executado em 2026-12-06: terminou com código 2 porque não encontrou o executável; os testes Godot não foram executados.
- Testes no Windows (PowerShell): `./tests/run_headless.ps1 -GodotExe "C:/caminho/Godot_v4.7.2-stable_win64.exe"`.

Uma anotação anterior de execução bem-sucedida e de um binário local não corresponde ao estado deste workspace. Não considerar qualquer teste do motor aprovado até ser repetido com Godot disponível. Mesmo os testes headless não substituem a inspeção visual no Godot gráfico do Windows.

## Preview de browser (não é a build Godot)

`preview/` contém uma pré-visualização jogável simplificada em Three.js para inspeção rápida no browser. Inicia com `cd preview && npm install && npm run dev`; usa WASD, J/ratinho esquerdo, segurar L, K, Shift e botão direito + arrastar. É um espelho de protótipo, não executa as cenas nem scripts do Godot e não substitui os testes do motor. Reutiliza os sprites do projeto, incluindo ciclos procedurais provisórios.

## Próxima validação

Abre `project.godot` no Windows 11, executa a cena e confirma leitura do recorte, comportamento do billboard nas oito direções e controlos. As quatro poses existentes não validam ainda os ângulos diagonais nem uma animação de caminhada.
