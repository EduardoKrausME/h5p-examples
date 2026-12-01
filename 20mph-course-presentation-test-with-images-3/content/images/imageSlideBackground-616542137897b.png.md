# Análise da imagem

- Arquivo: `imageSlideBackground-616542137897b.png`
- Git blob SHA: `fdf3a22f862d6e62aa496202be4b13db47be1cb5`
- Estado: `COMPLETE_VISUAL`
- Classificação: `RECREATE_HTML`
- Idioma do texto identificado: inglês
- Duplicatas binárias: 149: `20mph-hotspots-demo-16/content/images/image-612502ce84890.png`; 158: `20mph-hotspots-demo-v2-2/content/images/image-612502ce84890.png`; 159: `20mph-logic-model-interactive-book-demo-25/content/images/imageSlideBackground-616542137897b.png`. Mesmo Git blob SHA; não presumir equivalência de contexto.

## Descrição visual

Diagrama de 1280 × 720 pixels sobre fotografia desfocada de luzes de tráfego, com oito colunas. Cabeçalhos pretos em chevrons de contorno amarelo e texto branco; o último tem extremidade direita plana. Abaixo há 42 caixas brancas ou creme, com contorno amarelo, texto preto e conexões verticais amarelas por coluna. Na parte inferior, faixa preta com título branco e contorno amarelo. As oito categorias e 42 itens são legíveis.

## Texto original da imagem

Título inferior:

Conceptual model of 20mph (~30km/h) speed limits

Colunas da esquerda para a direita, itens de cima para baixo:

### Background, context and history

- International bodies and their policy statements and guidance
- Background legislation and policy
- Local jurisdictions
- Local histories
- Politics
- Government and local authority officers
- Evidence and data
- Enforcement and the police services
- The public

### Proximal factors

- The political process including opposition
- The use of and non-use of evidence
- Professional advocacy
- Process – what actually happened

### 20mph activities

- Legislation
- Signage and road markings
- Awareness raising and education
- Enforcement

### Intermediate attitudinal and behavioural outcomes

- Self-enforcement of limits
- Awareness of 20mph speed limits
- Changing attitudes to speed limit/speeding

### Intermediate traffic outcomes

- Traffic flow (including volume)
- Reduction in SPEED
- Changes in speed differential (between motorised and non motorised)

### Attitudinal and behavioural outcomes

- Speed limits of others imposed by self-enforcers
- Drivers copy self-enforcers
- Perceptions of journey time and effort
- Perceptions of safety and traffic related dangers
- Changes in judgement of speeds by pedestrians
- Changes in driver attention
- Changes in driving style (e.g. braking and acceleration)

### Traffic outcomes

- Liveability and pleasantness of streets
- Increase in journeys made by public transport
- Increase in journeys made by bike
- Increase in journeys made on foot
- Reduced emissions
- Reductions in car use
- Increase in ease of crossing roads

### Health related outcomes

- Reduction in number and severity of collisions involving cyclists
- Reduction in number and severity of collisions involving pedestrians
- Reduction in number and severity of collisions involving motorists and passengers
- Increase in population levels of physical activity
- Reduction in number of air pollution related respiratory conditions

## Texto alternativo sugerido

Modelo conceitual de limites de velocidade de 20 mph, com oito categorias e 42 tópicos organizados da contextualização aos resultados relacionados à saúde. Fornecer descrição estruturada completa como texto adjacente.

## Finalidade didática

Fundo do primeiro slide de Course Presentation (20mph-course-presentation-test-with-images-3), com 51 slides no total. O content/content.json confirma 50 elementos de navegação goToSlide sobrepostos ao fundo, com títulos e destinos, inclusive categorias e tópicos. Os primeiros destinos são 2 (Background, context and history), 3 (International bodies and their policy statements and guidance) e 4 (Background legislation and policy). O fundo tem licença U registrada; não assumir licença aberta. As imagens 131 e 140 são visualmente muito semelhantes e têm mesma composição e texto, mas hashes distintos; não declarar duplicata binária. Os rótulos individuais 123–130 correspondem às categorias.

## Recomendação para tradução e acessibilidade

Reconstruir como HTML/CSS com oito grupos semânticos, títulos e 42 tópicos traduzíveis, preservando os 50 destinos de navegação e retorno ao índice; validar cada destino, ordem de foco, teclado, toque, contraste, nomes acessíveis, navegação e responsividade. Não depender de coordenadas fixas sobre texto raster nem transformar a imagem inteira em um único alt longo. A foto desfocada pode permanecer como elemento decorativo somente após verificar direitos de uso. Preservar literalmente 20mph (~30km/h) na transcrição; 20 mph corresponde a aproximadamente 32,2 km/h, e a equivalência indicada no original é aproximada, não uma equivalência legal. Manter a distinção entre resultados intermediários e posteriores e a estrutura conceitual, sem inferir causalidade, efetividade ou magnitudes a partir dos rótulos. As conexões verticais agrupam os tópicos; não inventar setas causais adicionais.

## Preservação

Imagem original intacta. Este documento não autoriza a exclusão do arquivo nem altera o H5P. A integração com o conteúdo e as interações deverá ser validada durante a migração.

## Validação complementar do bloco 14

- Inventário original: `ec0aeae207e62a17bbc8a6a2a4e125e5f9de800c`, imagem 131, bloco 14/223.

O JSON original do commit de inventário confirma os 50 destinos distintos, 2 a 51, e um controle de retorno ao slide 1 em cada um dos 50 slides seguintes. A imagem de fundo não possui campo `alt` no objeto `imageSlideBackground`. Há uma inconsistência de rotulagem no slide 1: o controle sobre o terceiro cabeçalho visível `20mph activities` tem `title: Proximal factors`, repetindo o título do destino 12, embora seu `goToSlide: 17` esteja correto. Registrar como possível problema de nome acessível e corrigir somente na futura migração, sem alterar o destino. A exposição efetiva a leitores de tela e a execução dos controles não foram testadas. A composição contém 42 tópicos distribuídos em 9/4/4/3/3/7/7/5 por coluna.
