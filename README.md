# Sequenciação de genomes e metagenomas

## Aula prática — Análise de microbiomas do solo

Nesta aula usamos resultados de sequenciação 16S de 2025 e 2026 para explorar a diversidade e a composição taxonómica das amostras.

### Parte I — Upstream

- Leitura e discussão do [relatório do EPI2ME](epi2me_results/SGM_resultados_25_26.html).

### Parte II — Downstream (em R)

- Importação e limpeza dos dados.
- Diversidade alfa.
- Diversidade beta.
- Análise taxonómica.
- Análise das comunidades simuladas (*mock communities*).

## Materiais da aula

- [Guião de 2025–2026 em HTML](sgm_25_26.html)
- [Código R para executar durante a aula](sgm_25_26.R)
- [Ficheiro R Markdown do guião](sgm_25_26.Rmd)
- [Metadados de 2025](metadados_25.csv) e [metadados de 2026](metadados_26.xlsx)
- [Tabela de contagens por género](epi2me_results/abundance_table_genus_25_26.tsv)

## Obter o repositório

O repositório é público. Na página do projeto, seleciona **Code → Download ZIP** e extrai o ZIP completo. Mantém os ficheiros nas pastas em que vêm, porque o código usa caminhos relativos. [Repositório SGM_26 no GitHub](https://github.com/pascoalf/SGM_26)

Se já tiveres o Git instalado, podes clonar o repositório a partir do terminal. [Guia de clonagem do GitHub](https://docs.github.com/en/get-started/using-git/getting-changes-from-a-remote-repository#cloning-a-repository)

```bash
git clone https://github.com/pascoalf/SGM_26.git
cd SGM_26
```

Para consultar o guião e o relatório, abre os ficheiros HTML da cópia local no navegador.

## Instalar o R e preparar a análise

1. Instala primeiro o **R**. No Windows, escolhe **Download R for Windows → base**. No macOS, escolhe o instalador para o teu processador (Apple Silicon ou Intel). Em Linux, segue as instruções para a tua distribuição. [Instaladores do R no CRAN](https://cran.r-project.org/)
2. Instala o **RStudio Desktop** para correr o código por blocos. Escolhe o instalador para o teu sistema operativo. [Transferir o RStudio Desktop](https://posit.co/download/rstudio-desktop/)
3. Abre o RStudio e executa este comando uma vez na consola para instalar os pacotes usados na aula.

   ```r
   install.packages(c("dplyr", "tidyr", "stringr", "ggplot2", "vegan",
                      "readxl", "knitr", "tibble"))
   ```

4. No RStudio, seleciona **Session → Set Working Directory → Choose Directory…** e escolhe a pasta que contém `sgm_25_26.R` e os ficheiros de metadados. Abre `sgm_25_26.R` e executa os blocos pela ordem em que aparecem.

Para voltar a gerar o HTML a partir de `sgm_25_26.Rmd`, instala também `rmarkdown` com `install.packages("rmarkdown")`, abre o ficheiro no RStudio e clica em **Knit**.

## Instalar o EPI2ME Desktop (opcional)

O relatório e a tabela de contagens incluídos no repositório são suficientes para a aula. Para repetir o processamento inicial, precisas de obter separadamente os ficheiros FASTQ das amostras.

1. Descarrega e instala o **EPI2ME Desktop** para o teu sistema operativo. [Instaladores oficiais do EPI2ME](https://epi2me.nanoporetech.com/downloads/)
2. Abre a aplicação e segue a configuração indicada para o teu sistema. Em Windows, o EPI2ME usa WSL 2. Em macOS, o guia indica Docker Desktop. Em Linux, segue as instruções do guia para instalar e configurar o Docker. [Guia de instalação do EPI2ME Desktop](https://epi2me.nanoporetech.com/epi2me-docs/installation/)
3. Na aplicação, procura o workflow **wf-16s** e seleciona a pasta com os ficheiros FASTQ para iniciar a análise. A primeira execução precisa de Internet para descarregar o workflow e as dependências. No fim, usa o relatório gerado na pasta de resultados para explorar as amostras. [Documentação do workflow wf-16s](https://epi2me.nanoporetech.com/workflows/wf-16s/)
