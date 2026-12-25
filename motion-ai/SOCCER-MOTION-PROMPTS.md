# SUA MARCA FC — laboratório gratuito de animações de futebol

Este diretório prepara a geração de movimentos com o modelo aberto HY-Motion 1.0, da Tencent. **Não substitui o jogador nem altera o jogo publicado.** As animações só devem entrar no jogo depois de geradas, convertidas e testadas no esqueleto do personagem atual.

## Gerador gratuito para experimentar

- Código oficial: https://github.com/Tencent-Hunyuan/HY-Motion-1.0
- Demonstração oficial Hugging Face: https://huggingface.co/spaces/tencent/HY-Motion-1.0
- O Space oficial informa execução em ZeroGPU. A disponibilidade gratuita depende da fila e dos limites do serviço.
- O modelo gera movimento humano a partir de texto; ele não gera o modelo 3D do jogador nem simula a bola.

## Prompts de futebol (em inglês, conforme recomendação do projeto)

Gere cada movimento separadamente, inicialmente com 3–4 segundos e uma única amostra. Use o mesmo personagem/rig em todas as saídas.

### 01 — Trote natural
A realistic male football player jogs forward at a relaxed pace. Natural alternating strides, subtle arm swing, stable head, realistic weight transfer, soft foot contact, no exaggerated bouncing.

### 02 — Corrida acelerando
A male football player smoothly accelerates from a jog into a fast sprint. Progressive stride length and cadence, slight forward torso lean, coordinated arm drive, realistic weight transfer, controlled foot strikes.

### 03 — Freada e parada
A male football player running forward gradually decelerates and comes to a balanced stop. Shortening steps, lowering center of mass, natural arm counterbalance, subtle torso stabilization, no sliding.

### 04 — Mudança de direção
A male football player jogs forward, plants one foot, shifts body weight and changes direction smoothly to the left. Natural hip and shoulder rotation, realistic balance recovery, continuous footwork.

### 05 — Condução curta (movimento corporal)
A male football player moves forward with quick controlled steps as if dribbling a football close to his feet. Alternating footwork, subtle torso adjustments, natural arm balance, realistic changes of pace.

### 06 — Proteção e giro
A male football player protects possession, takes two short lateral steps, pivots on the planted foot and turns smoothly. Natural center-of-mass shift, balanced shoulders and hips, controlled foot placement.

### 07 — Chute
A male football player takes a short approach, plants the supporting foot, swings the other leg forward in a powerful soccer kick, follows through and regains balance. Realistic hip rotation and arm counterbalance.

### 08 — Parado / pronto
A male football player stands in a relaxed ready stance, making subtle natural weight shifts and small balance adjustments. Calm breathing motion, loose arms, no exaggerated movement.

## Limitações técnicas que precisam ser respeitadas

1. HY-Motion gera movimento esquelético humano. Não cria a bola, não faz contato físico real com ela e não resolve a física de condução.
2. A saída do modelo usa um esqueleto/formato próprio. O jogo atual usa um personagem GLB com rig Mixamo/Quaternius. **Não conectar a animação diretamente**: é necessário retargeting para o rig do jogador e validação de escala, orientação, pés e root motion.
3. O README oficial informa necessidade mínima de 24 GB de VRAM para a variante Lite e 26 GB para a padrão no uso local. Por isso, não tentar executar inferência em GitHub Actions comum nem no celular.
4. O Space oficial pode oferecer execução ZeroGPU, sujeita à disponibilidade/limites. Se estiver indisponível, não presumir que o GitHub Actions gratuito tenha GPU.
5. A licença Tencent HY-Motion Community License contém restrições territoriais e obrigações de redistribuição/atribuição. Conferir o texto integral antes de distribuir modelo, código ou produto derivado: https://huggingface.co/tencent/HY-Motion-1.0/blob/main/LICENSE.txt

## Critério para integrar ao jogo

- Exportação de cada movimento em FBX/BVH ou formato intermediário suportado.
- Retargeting validado no esqueleto do jogador atual.
- Sem deslocamento inesperado do root, pés atravessando o gramado ou corpo flutuando.
- Transições suaves entre idle, jog, sprint, brake, turn e kick.
- A bola continua como objeto físico independente; animação corporal não pode prendê-la ao pé.

**Estado:** prompts preparados; nenhuma animação foi gerada ou integrada ainda.