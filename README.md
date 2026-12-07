# KIANDA

**KIANDA** é um RPG de ação e aventura de fantasia histórica africana, desenvolvido em Godot 4.7.2. Combina Action RPG, Metroidvania, elementos Roguelite e exploração num mundo semiaberto de regiões conectadas. A identidade visual mistura protagonista 2D direcional, cenários 3D e técnicas 2.5D, com uma estética PSX modernizada.

## Direção do mundo

O universo é uma fantasia autoral inspirada sobretudo na história, nos contos, nas tradições orais e nas paisagens de Angola e de outras regiões africanas. Cada região deve possuir identidade geográfica, cultural e visual própria.

A direção artística urbana inclui arquitetura colonial antiga, materiais e técnicas tradicionais africanas, mercados, igrejas, fortificações, casas, ruas, praças públicas e espaços comunitários. O jogo não pretende tratar África como uma cultura homogénea nem reproduzir um lugar histórico sem pesquisa.

## Estado do projeto

### Região ativa — Praça Central

A cena principal do projeto é agora `scenes/regions/central_square.tscn`, construída a partir de `scripts/world/central_square.gd`.

Inclui:
- praça com pavimento, poço, bancos e candeeiros;
- igreja antiga com nave, torre sineira, cruz e degraus;
- fortaleza elevada com muralhas, baluartes, portão e escadaria;
- quatro bancas de mercado com cestos, cerâmica, tecidos e produtos;
- casas coloniais de baixa altura e dois núcleos tradicionais de adobe/palha;
- árvores de silhueta africana, incluindo baobás e acácias;
- NPCs mercadores, oleiro, zelador, guarda e habitantes com pequenas rotas de circulação;
- interações contextuais com a tecla E;
- personagem, câmara e controlos reutilizados do protótipo existente.

A geometria e os habitantes são blockout low-poly procedural. Esta versão estabelece composição, escala, navegação e estrutura da região; ainda não é arte final nem uma demonstração de qualidade AAA.

A antiga zona de treino continua disponível em `scenes/training/training_ground.tscn` para comparar e testar os sistemas de personagem e combate.

## Motor e ferramentas

- Godot 4.7.2 no Windows 11.
- Blender para modelação, blocking e produção de sprites direcionais.
- Git para código, cenas, documentação e testes.
- Renderer Mobile atualmente mantido para compatibilidade com o hardware-alvo do projeto.

Não substituir o Godot por outro motor nem construir um motor próprio sem uma necessidade técnica concreta.

## Executar no Windows 11

1. Abrir Godot 4.7.2.
2. Importar ou abrir a pasta do repositório através de `project.godot`.
3. Executar o projeto com F6/F5. A cena principal é agora a Praça Central.

Controlos principais: WASD para movimentar, J/clique esquerdo para atacar, L para ataque carregado, K para pulso espiritual, Shift para esquivar, Espaço para saltar, E para interagir e 1–4 para alternar modos de câmara.

## Testes

Executar no PowerShell:

```powershell
./tests/run_headless.ps1 -GodotExe "C:/caminho/Godot_v4.7.2-stable_win64.exe"
```

O conjunto inclui orientação 8-way, cena do jogador, smoke tests de gameplay, zona de treino e Praça Central. Também existe `tests/run_headless.sh` para ambientes Linux com Godot instalado.

**Estado da validação nesta alteração:** os ficheiros e os testes foram adicionados ao repositório, mas não foi possível executar o Godot nesta sessão. Por isso, parsing, importação, funcionamento em runtime, colisões e apresentação gráfica continuam por verificar. A validação headless também não substitui a inspeção visual no Windows.

## Estrutura relevante

```text
scenes/
  actors/player/
  regions/central_square.tscn
  training/training_ground.tscn
scripts/
  characters/
  combat/
  camera/
  world/central_square.gd
tests/
  central_square_smoke_test.gd
design/regions/central-square.md
```
