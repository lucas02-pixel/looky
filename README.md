# Looky

O Looky é um editor de apresentações para criar slides de forma simples e personalizar seus elementos diretamente na tela. Esta é a primeira versão do projeto.

## Recursos

- Crie, duplique, navegue entre e remova slides.
- Adicione textos, retângulos, imagens e desenhos à mão livre.
- Selecione elementos no slide para movê-los e redimensioná-los.
- Ajuste posição, tamanho, conteúdo e cor no painel de propriedades.
- Organize camadas, altere sua ordem e mostre ou oculte elementos.
- Exporte apresentações para PowerPoint (`.pptx`) ou para o formato editável do Looky (`.looky`).
- Abra arquivos `.looky` arrastando-os para a janela do editor.

## Requisitos

- Windows
- [LÖVE 11.x](https://love2d.org/)

O Looky não requer dependências Lua adicionais.

## Executar

Instale o LÖVE e abra a pasta do projeto com ele. Se o comando `love` estiver disponível no terminal, também é possível executar:

```powershell
love .
```

O projeto também inclui o arquivo `jogo.love`, que pode ser aberto com o LÖVE.

## Guia rápido

1. Abra o Looky e escolha **Criar apresentação**.
2. Use a barra lateral para selecionar uma ferramenta: selecionar, desenhar, retângulo, texto ou imagem.
3. Clique no slide para adicionar um elemento. Para inserir uma imagem, selecione a ferramenta de imagem e arraste o arquivo para a janela.
4. Selecione um elemento para movê-lo ou redimensioná-lo. Use as abas de propriedades e camadas no painel à direita para personalizar e organizar o slide.
5. Use os controles de navegação e o botão **+** para gerenciar os slides.
6. Clique no ícone de exportação para salvar em `.looky` ou `.pptx`.

### Atalhos

- `Ctrl+D`: duplicar o elemento selecionado.
- `Ctrl+N` ou `Ctrl+Enter`: adicionar um slide.
- `Delete` ou `Backspace`: remover o elemento selecionado.
- `Enter`: confirmar a criação ou continuação de uma apresentação na página inicial.

## Arquivos e exportação

Os arquivos exportados são salvos na pasta de dados do Looky. Use **Abrir pasta** na janela de exportação para acessá-la.

O formato `.looky` preserva os elementos para continuar editando no Looky, incluindo imagens incorporadas. O `.pptx` pode ser aberto em aplicativos compatíveis com PowerPoint e inclui textos, retângulos, imagens e desenhos; camadas ocultas não são exportadas.

## Estado do projeto

O Looky está em desenvolvimento. A primeira versão oferece as ferramentas essenciais de criação e exportação; recursos como salvar automaticamente ou desfazer/refazer ainda não estão disponíveis.
