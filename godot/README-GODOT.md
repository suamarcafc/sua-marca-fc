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

## Integração dos 21 movimentos FBX
Ao iniciar o jogador, `scripts/mocap_retargeter.gd` carrega os FBX de `assets/mocap/iclone`, encontra o AnimationPlayer e o Skeleton3D de cada arquivo e transfere as trilhas para o esqueleto do jogador por caminho/nome de osso. Os clipes compatíveis são registrados na biblioteca `mocap` e o controlador seleciona automaticamente dribles, corrida e chutes pelos nomes dos arquivos. A quantidade efetivamente ligada aparece no Output do Godot. Se algum FBX usar nomes ou hierarquia de ossos diferentes, ele será ignorado e listado como incompatível; nesse caso é necessário ajustar o mapeamento desse esqueleto.

## Exportação
O projeto está configurado com Compatibility para facilitar testes em dispositivos modestos. A exportação Web depende de instalar os templates de exportação correspondentes no Godot e ainda precisa ser validada; este repositório não contém uma publicação Web testada.
