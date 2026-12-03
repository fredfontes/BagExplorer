# BagExplorer

Addon para **World of Warcraft Forever** que organiza visualmente a bolsa unificada padrão do jogo por categorias e subdivisões de profissão/característica. Com a bolsa unificada ativa, **B** e **Shift+B** convergem para a mesma janela categorizada do BagExplorer. Quando a janela nativa da bolsa de reagentes (`ContainerFrame6`, bag ID 5) fica visível, seus slots são incorporados às categorias da mochila unificada e a janela separada é recolhida; os botões Blizzard originais permanecem em uso, preservando interações nativas como destaque de itens de missão, busca, arrastar/soltar e cliques.

## Funcionalidades

- **Organização em fluxo por categorias e profissões:**
  - **Equipamentos:** Sets salvos, Ferramentas de Trabalho, Armas, Armaduras e Acessórios.
  - **Missão:** Itens de Missão destacados em grupo próprio.
  - **Materiais de Craft (subdivididos):** Tecidos, Couros, Minérios, Plantas, Gemas, Encantamento, Elementais, Engenharia, Culinária, Inscrição, Reagentes, outros materiais de criação e Receitas.
  - **Consumíveis:** Poções/Elixires/Frascos, Comidas/Bebidas, Bandagens/Pergaminhos e outros consumíveis.
  - **Outros:** Utilidades (Pedra de Regresso, chaves, munição, bolsas), Diversos, Lixo (cinza) e Espaços Vazios.
- **Aproveitamento inteligente de espaço:** Quando sobra espaço no fim de uma linha, o addon busca categorias que caibam por inteiro até o final da linha; se nenhuma categoria restante couber por inteiro, inicia uma nova linha abaixo (categorias maiores que a largura da bolsa quebram normalmente para baixo), usando o espaçamento padrão entre itens, categorias e linhas.
- **Busca padrão do WoW:** Mantém a caixa de pesquisa nativa da bolsa unificada e reorganiza os resultados após a atualização do filtro, sem substituir o comportamento de busca do cliente.
- **Bolsa de reagentes integrada:** O addon solicita a atualização nativa do frame de reagentes ao abrir e reorganiza novamente os botões quando o cliente termina a atualização; os slots entram nas mesmas categorias da mochila unificada.
- **Moedas acompanhadas:** Preserva os contadores nativos da mochila para moedas escolhidas no cliente, como pontos de honra, e reserva no rodapé o espaço necessário para o quadro visível.
- **Altura estável:** O frame conserva as métricas originais do WoW; a altura passa a acompanhar as linhas efetivamente ocupadas pelos slots, sem crescer repetidamente ao abrir e fechar a bolsa.
- **Bolsas especiais:** Inclui os slots adicionais presentes no frame unificado e reconhece os IDs de bolsa de reagentes e chaveiro quando expostos pela API do cliente. A bolsa de reagentes é incorporada quando a mochila unificada está aberta, seja acionada por B ou por Shift+B.
- **Botão rápido (`BE`):** No canto superior direito da bolsa unificada:
  - **Clique esquerdo:** Liga ou desliga a organização.
  - **Clique direito:** Mostra ou oculta os títulos das categorias.
- **Contagem no Banco:** Ao abrir o banco, memoriza as quantidades por personagem e exibe `No banco: X` no tooltip dos itens.
- **Último menor preço da Auction House:** Ao abrir a Auction House, realiza uma pesquisa rápida pelos itens negociáveis da sua bolsa e exibe no tooltip `Menor preço AH:` com o menor valor unitário registrado.

---

## Comandos no jogo (`/be` ou `/bagexplorer`)

| Comando | Descrição |
| --- | --- |
| `/be` ou `/be help` | Lista todos os comandos disponíveis e o estado atual das opções. |
| `/be toggle` (ou `/be on` / `/be off`) | Liga ou desliga a organização na bolsa unificada (restaura o layout padrão do WoW instantaneamente ao desligar). |
| `/be labels` | Mostra ou oculta os títulos discretos acima das categorias. |
| `/be cols <auto\|8..20>` | Define a largura da bolsa em colunas (`auto` respeita a largura padrão do WoW). Ex.: `/be cols 12`. |
| `/be gap <2..14>` | Define o espaçamento em pixels entre itens e categorias (padrão `5`). |
| `/be compact` | Alterna o modo compacto de espaços vazios (mostra apenas 1 slot livre por tipo de bolsa). |
| `/be ah` | Liga ou desliga o scan automático dos itens da bolsa ao abrir a Auction House. |
| `/be scan` | Executa manualmente o scan rápido dos itens da bolsa (com a Auction House aberta). |
| `/be quiet` | Silencia ou reativa as mensagens de status do scan da AH no chat. |
| `/be combine` | Ativa a bolsa unificada padrão do WoW (`combinedBags`), caso esteja desativada. |
| `/be reset` | Restaura as opções visuais e de scan para o padrão (mantém o histórico salvo do banco e da AH). |

## Bolsa única e reagentes

O Forever mantém a bolsa de reagentes em uma janela Blizzard separada. Com a bolsa unificada ativa, abrir a mochila com **B** faz o BagExplorer abrir a janela nativa de reagentes, solicitar a atualização dos botões e reaplicar o layout após a atualização do cliente. **Shift+B** pode abrir as janelas nativas do cliente; nesse caso, o addon também atualiza e integra o frame já visível. Ao fechar a mochila unificada, a janela associada de reagentes é fechada. A busca continua sendo a caixa nativa do WoW, e desativar a organização restaura os anchors originais da janela de reagentes.

Os contadores de moedas continuam sendo os widgets nativos do cliente. Ao acompanhar moedas nas opções do WoW (por exemplo, pontos de honra), a bolsa reserva o rodapé de acordo com a altura atual do quadro nativo, sem substituir os contadores nem misturá-los às categorias de itens.
