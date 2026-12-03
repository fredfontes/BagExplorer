# BagExplorer

Addon para **World of Warcraft Forever** que organiza visualmente a bolsa unificada padrão do jogo por categorias e subdivisões de profissão/característica. Quando a janela nativa da bolsa de reagentes (`ContainerFrame6`, bag ID 5) está aberta, seus slots também são incorporados às categorias da mochila unificada. Os botões Blizzard originais permanecem em uso, preservando interações nativas como destaque de itens de missão, busca, arrastar/soltar e cliques.

## Funcionalidades

- **Organização em fluxo por categorias e profissões:**
  - **Equipamentos:** Sets salvos, Ferramentas de Trabalho, Armas, Armaduras e Acessórios.
  - **Missão:** Itens de Missão destacados em grupo próprio.
  - **Materiais de Craft (subdivididos):** Tecidos, Couros, Minérios, Plantas, Gemas, Encantamento, Elementais, Engenharia, Culinária, Inscrição, Reagentes, outros materiais de criação e Receitas.
  - **Consumíveis:** Poções/Elixires/Frascos, Comidas/Bebidas, Bandagens/Pergaminhos e outros consumíveis.
  - **Outros:** Utilidades (Pedra de Regresso, chaves, munição, bolsas), Diversos, Lixo (cinza) e Espaços Vazios.
- **Aproveitamento inteligente de espaço:** Quando sobra espaço no fim de uma linha, o addon busca categorias que caibam por inteiro até o final da linha; se nenhuma categoria restante couber por inteiro, inicia uma nova linha abaixo (categorias maiores que a largura da bolsa quebram normalmente para baixo), usando o espaçamento padrão entre itens, categorias e linhas.
- **Busca padrão do WoW:** Mantém a caixa de pesquisa nativa da bolsa unificada e reorganiza os resultados após a atualização do filtro, sem substituir o comportamento de busca do cliente.
- **Bolsa de reagentes integrada:** Os itens do slot de reagentes entram nas mesmas categorias da mochila unificada; a altura da janela considera também as linhas ocupadas por esses slots.
- **Altura estável:** O frame conserva as métricas originais do WoW; a altura passa a acompanhar as linhas efetivamente ocupadas pelos slots, sem crescer repetidamente ao abrir e fechar a bolsa.
- **Bolsas especiais:** Inclui os slots adicionais presentes no frame unificado e reconhece os IDs de bolsa de reagentes e chaveiro quando expostos pela API do cliente. A bolsa de reagentes é apresentada quando sua janela nativa está aberta pelo cliente.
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

## Bolsa de reagentes

O Forever mantém a bolsa de reagentes em uma janela Blizzard separada. Ao abrir essa janela junto à mochila unificada, o BagExplorer mantém os botões nativos e os reorganiza pelas categorias existentes; a janela separada é reposicionada fora da área visível enquanto a mochila está mesclada. A busca padrão continua sendo a do cliente. Desativar a organização restaura os anchors originais da janela de reagentes.
