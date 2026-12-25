# SUA MARCA FC — projeto Godot

Base inicial preparada para Godot 4, usando renderizador Compatibility para priorizar navegadores e celulares.

## Abrir
1. Baixe/instale Godot 4.x.
2. No Project Manager, escolha Importar.
3. Selecione esta pasta `godot` e abra `project.godot`.
4. Aguarde a importação dos recursos.

## Recursos já referenciados
- `res://assets/player.glb`: modelo GLB convertido do arquivo base64 original.
- `res://assets/mocap/iclone/`: 21 animações FBX originais, mantidas no repositório na pasta irmã `assets`.

**Importante:** para abrir este projeto como está, copie a pasta `assets` da raiz do repositório para dentro de `godot/assets`. A conversão do modelo GLB está dentro de `godot/assets/player.glb`. Os FBX continuam na pasta original da raiz e precisam ser copiados para `godot/assets/mocap/iclone/` antes de importar e validar os esqueletos no editor.

## Controles iniciais
- WASD / setas: movimentar
- Shift: correr
- Espaço: chute
- F: chute potente

Esta é uma estrutura inicial executável, não uma versão final: os FBX ainda precisam ser importados e mapeados no AnimationTree/AnimationPlayer, e o comportamento precisa ser validado no editor Godot e em exportação Web.
