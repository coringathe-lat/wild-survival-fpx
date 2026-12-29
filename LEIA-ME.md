# WILD SURVIVAL FPX (versão 1.0)

## Gerar o APK (grátis, pelo GitHub)
1. Crie um repositório no github.com (pode ser privado).
2. Envie TODO o conteúdo desta pasta, inclusive a pasta `.github`.
   Pelo computador: "Add file > Upload files" e arraste tudo.
   Se a pasta `.github` não aparecer: "Add file > Create new file", nome
   `.github/workflows/apk.yml`, e cole o conteúdo do arquivo.
3. Abra a aba **Actions**, escolha **Gerar APK** e clique em **Run workflow**.
4. Quando ficar verde, baixe **wild-survival-fpx-apk** (em Artifacts), extraia e instale o APK
   (o Android pede para permitir "fontes desconhecidas").

Se ficar vermelho, copie o texto do erro e envie no chat.

## Texturas
A pasta `models/` tem 6 árvores com galhos e 8 rochas em OBJ. A pasta `textures/` tem 13 materiais PBR (cor, relevo e rugosidade) em 2048x2048 e um ramo de folhas
com transparência, gerados por código. Na geração do APK, texturas fotográficas da Poly Haven substituem
algumas delas. No GitHub pelo navegador, envie `textures/` em partes (cada envio aceita até 100 arquivos
de até 25 MB).

## Novidades da 0.6
Pesca (fabrique a vara e toque AÇÃO perto da água, sem cantil vazio na mochila), botão MAPA,
visual e noite corrigidos. O workflow "Fotos do jogo" guarda capturas das cenas no ramo `telas`.

## Novidades da 0.7
Minimapa GPS (toque no MAPA para marcar destino), terceira pessoa (CÂMERA), nível e dias,
ferimento por queda e bandagem, armadilha e carne, tela inicial nova.

## Novidades da 0.8
Música no menu, grilos à noite, trovão, sons de coleta, fabricação e comida; cachoeira nova,
telhado da cabana e paisagem na tela inicial.

## História (0.9)
Ache as 3 peças do rádio (cabana, caverna, acampamento), monte o rádio e use AÇÃO nele. O resgate
chega às 7h do dia seguinte. Lobos aparecem à noite: fogo, abrigo ou lança.

## Novidades da 1.0
Mapa 4x maior (avião, torre, ruínas, lago grande), animais e personagem modelados com pelagem,
arco e flecha, caça, urso, casaco, caixas de suprimentos, mochila em grade e HUD circular.

## Controles
No computador: WASD anda, setas olham, E ação, espaço pula, Tab mochila, Enter constrói, R gira, Esc pausa.
Metade esquerda: andar. Resto da tela: olhar. Botões: ação, pular, agachar, correr, mochila.
AÇÃO coleta; perto da cama, barraca ou cabana construída, dorme; perto da caixa, abre.
Perto da água enche o cantil (ou bebe direto). Água suja: toque USAR perto da fogueira para ferver.
Construções: mochila > escolher > posicionar (verde) > CONSTRUIR.

## Implementado no código
Floresta com rio, lago, cachoeira, caverna, cabana abandonada, acampamentos e trilhas; veados,
coelhos, esquilos e aves; 11 receitas; 7 construções com pré-visualização; mochila com ícones e
ordem por arrastar; caixa; sono; fome, sede, energia, temperatura e saúde; dia e noite; 7 climas;
braços animados; cogumelos para assar; 7 objetivos; bússola; descanso agachado; ajustes de volume e
sensibilidade; salvar/continuar; 4 níveis gráficos.

## Limites conhecidos
- Animais e braços são formas simples feitas por código, não modelos realistas.
- Árvores, rochas e grama são modelos gerados por código; os sons são sintetizados.
- Sem occlusion culling; object pooling não foi necessário (partículas são reaproveitadas).
- O código ainda não foi executado no Godot. O teste automático do GitHub faz isso.
