# Pacotes
library(dplyr)
library(tidyr)
library(stringr)
library(ggplot2)
library(vegan)
library(readxl)

source("exclusoes_qc.R")

# Metadados de 2025
metadata25 <- read.csv("metadados_25.csv", colClasses = "character") %>%
  transmute(
    Ano = 2025L,
    Amostra = str_squish(ID),
    Grupo = str_squish(Grupo),
    Local = str_squish(Local),
    Solo = case_when(
      str_detect(str_squish(Solo), "^Solo Floresta") ~ "Floresta",
      str_detect(str_squish(Solo), "^Solo Jardim") ~ "Jardim",
      str_squish(Solo) == "Mock Community" ~ "Comunidade simulada"
    ),
    Latitude_original = str_squish(Latitude),
    Longitude_original = str_squish(Longitude),
    DNA_ng = NA_integer_,
    Barcode = str_c(str_to_lower(str_squish(Barcode)), "_2025")
  )

# Metadados de 2026
amostragem26 <- read_excel("metadados_26.xlsx", range = "A4:H9") %>%
  transmute(Amostra = str_squish(`Código da Amostra`),
            Grupo = str_c("Grupo ", `Grupo de Trabalho`),
            Local = str_squish(`Local de Amostragem`),
            Solo = str_squish(`Tipo de Solo`),
            Latitude_original = str_squish(as.character(Latitude)),
            Longitude_original = str_squish(as.character(Longitude)))

preparacoes26 <- read_excel("metadados_26.xlsx", range = "A16:D26") %>%
  transmute(
    Ano = 2026L,
    Preparacao = str_squish(`Código da amostra`),
    Amostra = str_remove(Preparacao, " [0-9]+\\s*ng$"),
    DNA_ng = as.integer(str_extract(Preparacao, "[0-9]+(?=\\s*ng$)")),
    Solo_preparacao = str_squish(`Tipo de Solo`),
    Barcode = sprintf("barcode%02d_2026", `Barcode Sequenciação`)
  )

metadata26 <- left_join(preparacoes26, amostragem26, by = "Amostra")
metadata26 <- metadata26 %>%
  filter(!Barcode %in% barcodes_excluidos) %>%
  select(-Preparacao, -Solo_preparacao)

# Coordenadas e tabela conjunta
graus_decimais <- function(coordenada, sinal_local) {
  # Uniformiza o separador decimal e as letras do hemisfério.
  texto <- str_to_upper(str_replace_all(coordenada, ",", "."))

  # Extrai os graus e, quando existem, os minutos e os segundos.
  partes <- str_extract_all(texto, "[0-9]+(?:\\.[0-9]+)?")
  valor <- vapply(partes, function(x) {
    # Mantém as coordenadas em falta como NA.
    if (length(x) == 0L || anyNA(x)) return(NA_real_)
    # Converte minutos e segundos em frações de grau e soma as parcelas.
    sum(as.numeric(x) / c(1, 60, 3600)[seq_along(x)])
  }, numeric(1))

  # Usa o sinal ou o hemisfério indicado. Se faltar, aplica o sinal local.
  sinal <- case_when(
    str_starts(texto, "-") | str_detect(texto, "[SOW]$") ~ -1,
    str_starts(texto, fixed("+")) | str_detect(texto, "[NLE]$") ~ 1,
    TRUE ~ sinal_local
  )
  sinal * valor
}

metadata <- bind_rows(metadata25, metadata26) %>%
  mutate(
    Latitude = graus_decimais(Latitude_original, 1),
    Longitude = graus_decimais(Longitude_original, -1),
    Solo = factor(Solo, levels = c("Floresta", "Jardim", "Comunidade simulada")),
    ID_amostra = str_c(Ano, Amostra, sep = "_"),
    Biblioteca = if_else(is.na(DNA_ng), Amostra, str_c(Amostra, " · ", DNA_ng, " ng"))
  ) %>%
  arrange(Ano, Barcode)

print(knitr::kable(select(metadata, Ano, Barcode, Amostra, Grupo, Local, Solo,
                    DNA_ng, Latitude, Longitude, Biblioteca), digits = 6))

# Correspondência com a tabela de contagens
abundance <- read.delim("epi2me_results/abundance_table_genus_25_26.tsv",
                        check.names = FALSE) %>%
  select(tax, matches("^barcode[0-9]+_(2025|2026)$"), -any_of(barcodes_excluidos))

barcodes <- tibble::tibble(Barcode = names(select(abundance, -tax)))

sem_contagens <- anti_join(metadata, barcodes, by = "Barcode") %>%
  select(Barcode, Amostra) %>%
  mutate(Situacao = "Metadados sem coluna de contagens")

sem_metadados <- anti_join(barcodes, metadata, by = "Barcode") %>%
  mutate(Situacao = "Coluna de contagens sem metadados")

print(knitr::kable(bind_rows(sem_contagens, sem_metadados)))

# Organização e filtragem das contagens
abundance_long <- abundance %>%
  pivot_longer(-tax, names_to = "Barcode", values_to = "Abundance")

contagens <- abundance_long %>%
  group_by(Barcode) %>%
  summarise(Total = sum(Abundance), .groups = "drop")

filtradas <- abundance_long %>%
  filter(Abundance > 1, !str_detect(tax, "^Unclassified(?:;|$)"))

retidas <- filtradas %>%
  group_by(Barcode) %>%
  summarise(Retidas = sum(Abundance), .groups = "drop")

total_reads <- full_join(metadata, contagens, by = "Barcode") %>%
  left_join(retidas, by = "Barcode") %>%
  mutate(Ano = as.integer(str_sub(Barcode, -4)),
         Retidas = if_else(is.na(Total), NA_real_, replace_na(Retidas, 0))) %>%
  arrange(Ano, Barcode)

solos <- metadata %>%
  semi_join(barcodes, by = "Barcode") %>%
  filter(Solo %in% c("Floresta", "Jardim"))

full_table <- inner_join(filtradas, solos, by = "Barcode")

# Profundidade de sequenciação
print(knitr::kable(select(total_reads, Ano, Barcode, Biblioteca, Solo, Total, Retidas)))

print(
  total_reads %>%
    filter(!is.na(Total)) %>%
    pivot_longer(c(Total, Retidas), names_to = "Etapa", values_to = "Leituras") %>%
    ggplot(aes(Barcode, Leituras, fill = Etapa)) +
    geom_col(position = "dodge") +
    facet_wrap(~Ano, scales = "free_y") +
    coord_flip() +
    theme_classic() +
    labs(x = "Barcode", y = "Número de leituras", fill = NULL)
)

# Rarefação opcional
# matriz_bruta <- t(as.matrix(select(abundance, all_of(solos$Barcode))))
# colnames(matriz_bruta) <- abundance$tax
# set.seed(2026)
# rrarefy(matriz_bruta, sample = min(rowSums(matriz_bruta)))

# Diversidade alfa
cobertura <- solos %>%
  left_join(select(total_reads, Barcode, Retidas), by = "Barcode") %>%
  group_by(Ano) %>%
  summarise(Bibliotecas = n(), Com_leituras_retidas = sum(Retidas > 0),
            .groups = "drop")
print(knitr::kable(cobertura))

diversidade <- full_table %>%
  group_by(Barcode, Ano, ID_amostra, Biblioteca, Solo, DNA_ng) %>%
  summarise(Riqueza = specnumber(Abundance),
            Shannon = diversity(Abundance, index = "shannon"),
            .groups = "drop")

print(knitr::kable(select(diversidade, Ano, Biblioteca, Solo, Riqueza, Shannon), digits = 2))

  diversidade %>%
    pivot_longer(c(Riqueza, Shannon), names_to = "Metrica", values_to = "Valor") %>%
    ggplot(aes(Biblioteca, Valor, fill = Solo)) +
    geom_col(size = 2) +
    facet_grid(Metrica ~ Ano, scales = "free", space = "free_x") +
    theme_bw() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
    labs(x = "Biblioteca", y = NULL)

# Diversidade beta
matriz_comunidades <- full_table %>%
  select(Barcode, tax, Abundance) %>%
  pivot_wider(names_from = tax, values_from = Abundance, values_fill = 0)

nova_matriz <- as.matrix(select(matriz_comunidades, -Barcode))
rownames(nova_matriz) <- matriz_comunidades$Barcode
bray <- vegdist(decostand(nova_matriz, method = "total"), method = "bray")
print(knitr::kable(as.matrix(bray), digits = 3))

set.seed(2026)
nmds <- metaMDS(bray, k = 2, trace = 0, halfchange = FALSE)
print(round(nmds$stress, 3))

ordenacao <- as.data.frame(scores(nmds, display = "sites")) %>%
  tibble::rownames_to_column("Barcode") %>%
  left_join(solos, by = "Barcode")

pares26 <- ordenacao %>%
  filter(Ano == 2026) %>%
  group_by(ID_amostra) %>%
  filter(n() == 2) %>%
  ungroup()

print(
  ggplot(ordenacao, aes(NMDS1, NMDS2, colour = Solo)) +
    geom_line(data = pares26, aes(group = ID_amostra), alpha = 0.5) +
    geom_point(aes(shape = factor(Ano)), size = 3) +
    theme_classic() +
    labs(shape = "Ano", title = "Ordenação NMDS das bibliotecas de solo")
)

# Composição taxonómica
full_table_taxa <- full_table %>%
  separate(tax, into = c("Dominio", "SuperReino", "Filo", "Classe",
                         "Ordem", "Familia", "Genero"), sep = ";") %>%
  group_by(Barcode) %>%
  mutate(Percentagem = 100 * Abundance / sum(Abundance)) %>%
  ungroup()

for (nivel in c("SuperReino", "Filo", "Genero")) {
  principais <- full_table_taxa %>%
    group_by(Taxon = .data[[nivel]]) %>%
    summarise(Media = sum(Percentagem) / n_distinct(full_table_taxa$Barcode),
              .groups = "drop") %>%
    slice_max(Media, n = 5, with_ties = FALSE) %>%
    pull(Taxon)

  grafico <- full_table_taxa %>%
    mutate(Taxon = if_else(.data[[nivel]] %in% principais, .data[[nivel]], "Outros")) %>%
    group_by(Ano, Solo, Biblioteca, Taxon) %>%
    summarise(Percentagem = sum(Percentagem), .groups = "drop") %>%
    ggplot(aes(Biblioteca, Percentagem, fill = Taxon)) +
    geom_col() +
    facet_grid(~Ano + Solo, scales = "free_x", space = "free_x") +
    theme_classic() +
    theme(axis.text.x = element_text(angle = 45, hjust = 1)) +
    labs(x = "Biblioteca", y = "Abundância relativa (%)", fill = NULL,
         title = recode(nivel, SuperReino = "Super-reino", Filo = "Filo", Genero = "Género"))

  print(grafico)
}
