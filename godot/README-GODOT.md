# SUA MARCA FC — projeto Godot

Projeto inicial em Godot 4, com renderizador Compatibility para priorizar celulares e navegadores.

## Abrir
1. Baixe o Godot 4 no site oficial.
2. No Project Manager, clique em Importar.
3. Selecione a pasta `godot` deste repositório e abra `project.godot`.
4. Aguarde a importação automática do modelo e dos FBX.

## Conteúdo incluído nesta pasta
- `assets/player.glb`: modelo do jogador convertido do GLB original.
- `assets/mocap/iclone/`: os 21 arquivos FBX de movimentos enviados.
- `scenes/main.tscn` e scripts iniciais de campo, jogador e bola.

## Controles de teclado
- WASD ou setas: movimentar
- Shift: correr
- Espaço: chute
- F: chute potente

## Estado real
Esta é a base inicial para abrir e desenvolver no Godot. Os arquivos FBX estão copiados para dentro do projeto, mas ainda precisam ser importados e inspecionados pelo editor; a associação dos esqueletos e a reprodução dos 21 movimentos ainda não foram validadas. O controle inicial usa uma representação visual do modelo e física básica da bola. Exportação Web e teste em celular ainda precisam ser feitos no Godot.
