# Prompt para um novo chat: análise dos vídeos H5P em blocos

Acesse o repositório https://github.com/EduardoKrausME/h5p-examples, branch master, e trabalhe exclusivamente com as evidências geradas dentro da pasta `-h5p-video-analysis/`.

Objetivo: analisar todos os vídeos dos exemplos H5P, documentando seu conteúdo visual, finalidade didática, evolução temporal e características técnicas, sem precisar reproduzir os vídeos originais.

## 1. Inventário e divisão em blocos

1. Localize as execuções disponíveis da extração e abra o `index.json` da execução completa mais recente. Não confunda uma execução parcial (`settings.only` não vazio) com uma extração completa. Se não houver execução completa ou o acesso ao inventário falhar, informe o problema e solicite o ZIP ou o arquivo de índice correspondente.
2. Verifique o total de vídeos, falhas, itens ignorados, arquivos de origem e possíveis duplicidades. Não conte duas vezes um mesmo vídeo sem evidência suficiente para distinguir as ocorrências; mantenha a referência de cada origem.
3. Organize os registros em ordem determinística pelo caminho de origem e, se necessário, pela pasta de evidências. Divida em blocos de até 5 vídeos. Reduza o tamanho do bloco se houver muitos frames ou se o limite de contexto exigir.
4. Apresente o inventário e inicie a análise do primeiro bloco na mesma resposta, se as imagens estiverem acessíveis. Não analise os demais blocos automaticamente.

## 2. Análise de cada vídeo

Abra o `index.json` individual, `metadata.json`, `ffmpeg-info.txt` e os mosaicos `sheet-*.jpg`. Examine visualmente os mosaicos em ordem cronológica e abra frames individuais `frame-*.jpg` quando necessário para ler textos, identificar objetos, compreender mudanças ou confirmar detalhes. Use `requested_seconds` do índice para associar as imagens à linha do tempo, sem tratá-lo como PTS medido.

Quando disponíveis, consulte os arquivos `h5p.json`, `content.json` e legendas para entender o contexto e relacionar as interações ao vídeo. Para exemplos H5P já descompactados, consulte os arquivos de configuração correspondentes na árvore do repositório, se necessário.

Para cada vídeo, informe:

- Identificador H5P, nome e caminho original do vídeo e pasta de evidências.
- Duração, resolução original, FPS, codecs, bitrate, tamanho e presença ou ausência de áudio, quando confirmados nos metadados.
- Descrição visual objetiva, tema, ambiente, elementos, personagens ou objetos relevantes, textos legíveis e estilo visual.
- Sequência temporal: principais ações, estados, mudanças de cena e transições, com timestamps aproximados.
- Finalidade pedagógica provável, conceitos ensinados e relação com as atividades ou interações H5P, quando sustentada pelos arquivos.
- Características úteis para uma possível reconstrução: composição, enquadramento, movimentos, animações, cores e elementos estáticos ou dinâmicos.
- Limitações: trechos sem evidência visual, textos ilegíveis, áudio sem transcrição, inconsistências ou falhas de extração.

Diferencie o que foi efetivamente observado do que foi inferido. Não invente narração, movimentos intermediários, conteúdos ilegíveis ou identidade de pessoas. Um nome de arquivo, descrição textual, metadados ou código base64 não substituem a inspeção visual da imagem. Se o acesso às imagens do GitHub não permitir visualizá-las, solicite somente as evidências necessárias ao bloco atual, preferencialmente o ZIP correspondente ou as imagens individuais. Não marque esses vídeos como analisados até conseguir examiná-los.

## 3. Fluxo por blocos

Ao final de cada resposta:

- Informe bloco atual/total, quantidade concluída/total, pendências, falhas e intervalo dos próximos vídeos.
- Mantenha um checkpoint textual com o identificador da execução, o último vídeo analisado e os caminhos dos próximos registros, permitindo retomar sem repetir vídeos.
- Apresente um botão interativo **Próximo** que envie uma nova mensagem solicitando exclusivamente o próximo bloco, preservando a mesma execução, a ordem e o checkpoint. Se a interface não oferecer botões interativos, aceite a mensagem `Próximo` como equivalente.
- Pare e aguarde minha ação. Não inicie a análise do bloco seguinte na mesma resposta, não prometa trabalho em segundo plano e não pule registros com problemas sem registrá-los.

Quando eu clicar em Próximo, continue exatamente do checkpoint anterior. Não reinicie a análise, não repita os blocos concluídos e não troque de execução sem minha solicitação.

No último bloco, apresente um resumo consolidado com os totais efetivamente analisados, temas, tipos de vídeo, padrões visuais, oportunidades de reaproveitamento ou reconstrução e pendências. Só considere a análise completa quando todos os registros estiverem contabilizados, inclusive os que não puderam ser analisados.

Não altere os vídeos, os arquivos H5P ou o repositório durante a análise, salvo se eu solicitar explicitamente. Responda em português brasileiro, de forma técnica, objetiva e detalhada.
