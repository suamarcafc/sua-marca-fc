# SUA MARCA FC — projeto Godot 4

## Abrir para testar
1. Baixe e instale Godot 4.3 ou superior.
2. Extraia/clone o repositório e abra o **Project Manager**.
3. Escolha **Importar** e selecione a pasta `godot` (o arquivo `project.godot` fica dentro dela).
4. Aguarde o Godot importar o jogador GLB e os 21 FBX.
5. Abra a cena principal e pressione **F6** (ou use Executar projeto/F5).

## O que já está preparado nesta pasta
- Projeto Godot 4 com renderizador Compatibility.
- Modelo 3D do jogador em `assets/player.glb`.
- Os 21 FBX originais em `assets/mocap/iclone/`, preservados com os nomes enviados.
- Campo 3D com linhas, círculo central, áreas e traves.
- Jogador controlável, bola com física, condução próxima e dois tipos de chute.
- Controles de toque na tela para celular e teclado para computador.

## Controles
- WASD/setas: movimentar.
- Shift: correr.
- Espaço: chute normal.
- F: chute forte.
- No celular: setas direcionais, CORRER, CHUTE e FORTE na tela.

## Importante sobre as animações FBX
Os 21 arquivos estão dentro do projeto para importação automática pelo Godot. O jogador GLB está ligado à cena e o controlador procura animações que já estejam no AnimationPlayer do modelo. Os FBX de mocap ainda não foram retargeteados para o esqueleto do jogador: isso exige conferir os esqueletos e os nomes de trilhas no editor Godot. Portanto, não afirmamos que os 21 movimentos já estejam reproduzindo no personagem.

## Exportação
O projeto está configurado com Compatibility para facilitar testes em dispositivos modestos. A exportação Web depende de instalar os templates de exportação correspondentes no Godot e ainda precisa ser validada; este repositório não contém uma publicação Web testada.
