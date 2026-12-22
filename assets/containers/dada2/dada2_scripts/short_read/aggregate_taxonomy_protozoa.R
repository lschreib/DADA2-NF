#!/usr/bin/env Rscript

# Load necessary libraries
suppressMessages(library(optparse))
suppressMessages(library(readr))
suppressMessages(library(phyloseq))
suppressMessages(library(dplyr))
suppressMessages(library(tidyr))


########################################
# Define command-line options
########################################
option_list <- list(
    make_option(c("-i", "--feature_table"),
        type = "character", default = NULL,
        help = "Path to feature table file in TSV format", metavar = "character"
    ),
    make_option(c("-l", "--level"),
        type = "integer", default = 8,
        help = "Level of taxonomy to aggregate (1-9). 1=Domain, 2=Supergroup, 3=Division, 4=Subdivison, 5=Class, 6=Order, 7=Family, 8=Genus (DEFAULT), 9=Species", metavar = "integer"
    ),
    make_option(c("-n", "--na_remove"),
        type = "character", default = "FALSE", metavar = "character",
        help = "Add this option to remove NA values during the aggregation ('TRUE'| 'FALSE')(DEFAULT: 'FALSE')"
    ),
    make_option(c("-o", "--output_prefix"),
        type = "character", default = "aggregated_taxonomy",
        help = "Prefix of the generated output files for aggregated taxonomy (DEFAULT: 'aggregated_taxonomy')", metavar = "character"
    )
)


########################################
# Define support functions
########################################

## Function to parse taxonomy; function from qiime2r but adapted to 9-level taxonomy used for PR2 
parse_taxonomy <- function(taxonomy, tax_sep, trim_extra){
  if(missing(taxonomy)){stop("Taxonomy Table not supplied.")}
  if(missing(trim_extra)){trim_extra=TRUE}
  if(missing(tax_sep)){tax_sep="; |;"}
  if(sum(colnames(taxonomy) %in% c("Feature.ID","Taxon"))!=2){stop("Table does not match expected format. ie does not have columns Feature.ID and Taxon.")}
  
  taxonomy<-taxonomy[,c("Feature.ID","Taxon")]
  if(trim_extra){
    taxonomy$Taxon <- gsub("(^|;\\s*)(sg|di|sd|[kpcofgs])__", "\\1", taxonomy$Taxon)
    taxonomy$Taxon <- gsub("(^|;\\s*)D_\\d+__", "\\1", taxonomy$Taxon)
  }
  taxonomy<-suppressWarnings(taxonomy %>% separate(Taxon, c("Domain", "Supergroup", "Division", "Subdivison", "Class", "Order", "Family", "Genus", "Species"), sep=tax_sep))
  taxonomy<-apply(taxonomy, 2, function(x) if_else(x=="", NA_character_, x)) 
  taxonomy<-as.data.frame(taxonomy)
  rownames(taxonomy)<-taxonomy$Feature.ID
  taxonomy$Feature.ID<-NULL
  return(taxonomy)  
}

turn_to_legacy_from_clean <- function(taxa) {
  otu <- taxa$OTU_id
  
  tx_df <- taxa |> select(-OTU_id)
  
  # Turn all "shaky" classifications into NA
  tx_df[apply(tx_df, c(1, 2), function(x) startsWith(x, "unclassified_"))] <- NA
  tx_df[apply(tx_df, c(1, 2), function(x) startsWith(x, "Unclassified_"))] <- NA
  
  tax_string <- paste0("k__", tx_df[[1]], ";") # Start with the first column (domain)
  tax_string[is.na(tx_df[[1]])] <- "k__Unclassified"
  
  prefix_list <- c("sg__", "di__", "sd__", "c__", "o__", "f__", "g__", "s__")
  
  # Iterate over the remaining columns dynamically
  for (i in 2:length(colnames(tx_df))) { # Skip the first column (domain)
    col_name <- colnames(tx_df)[i]
    tax_string[!(is.na(tx_df[[col_name]]))] <- paste0(
      tax_string[!(is.na(tx_df[[col_name]]))],
      prefix_list[i - 1], # Use the corresponding prefix from the list
      tx_df[[col_name]][!(is.na(tx_df[[col_name]]))],
      ";"
    )
  }
  
  tx_df$taxonomy <- tax_string
  tx_df$OTU_id <- otu
  
  tx_df <- tx_df |> select(OTU_id,taxonomy) 
  
  return(tx_df)
}

turn_to_legacy_from_prefixed <- function(taxa) {
  otu <- taxa$OTU_id
  
  tx_df <- taxa |> select(-OTU_id)
  
  # Turn all "shaky" classifications into NA
  tx_df[apply(tx_df, c(1, 2), function(x) startsWith(x, "unclassified_"))] <- NA
  tx_df[apply(tx_df, c(1, 2), function(x) startsWith(x, "Unclassified_"))] <- NA
  
  tax_string <- paste0(tx_df[[1]], ";")
  tax_string[is.na(tx_df[[1]])] <- "k__Unclassified"
  
  # Iterate over the remaining columns dynamically
  for (i in 2:length(colnames(tx_df))) { # Skip the first column (domain)
    col_name <- colnames(tx_df)[i]
    tax_string[!(is.na(tx_df[[col_name]]))] <- paste0(
      tax_string[!(is.na(tx_df[[col_name]]))],
      tx_df[[col_name]][!(is.na(tx_df[[col_name]]))],
      ";"
    )
  }
  tx_df$taxonomy <- tax_string
  tx_df$OTU_id <- otu
  
  tx_df <- tx_df |> select(OTU_id,taxonomy) 
  
  return(tx_df)
}

## Test if taxa are prefixed or not
test_taxa_prefix <- function(taxa) {
  any(grepl("^(k|sg|sd|di|c|o|f|g|s|)__", taxa))
}


########################################
# Parse command-line arguments
########################################
opt_parser <- OptionParser(option_list = option_list)
opt <- parse_args(opt_parser)

# Check if required arguments are provided
if (is.null(opt$feature_table)) {
    stop("Error: Feature table is required. Use -i or --feature_table to specify the feature table.")
}


########################################
# Main script logic
########################################

suppressMessages(feature_table <- read_tsv(file = opt$feature_table, col_names = TRUE))

ot <- as.data.frame(feature_table[, !(colnames(feature_table) %in% c("OTU_id", "taxonomy"))])
rownames(ot) <- feature_table$OTU_id
if (is.null(ot) || nrow(ot) == 0) {
    stop("Error: Feature table is empty or not properly formatted.")
}

tt <- as.data.frame(feature_table[, colnames(feature_table) %in% c("OTU_id", "taxonomy")])
colnames(tt) <- c("Feature.ID", "Taxon")
tt_parsed <- as.matrix(parse_taxonomy(tt))
if (is.null(tt_parsed) || nrow(tt_parsed) == 0) {
    stop("Error: Taxonomy table is empty or not properly formatted.")
}

# Load into phyloseq object
ps <- phyloseq(
    otu_table(ot, taxa_are_rows = TRUE),
    tax_table(tt_parsed)
)


levels <- colnames(tt_parsed)

if (opt$level < 1 || opt$level > length(levels)) {
    stop(paste("Error: Invalid level. Please choose a level between 1 and", length(levels)))
}

aggr_level <- levels[opt$level]

# Build output file names
outfile_reads <- paste0(opt$output_prefix, "_", aggr_level, ".reads.tsv")
outfile_abundance <- paste0(opt$output_prefix, "_", aggr_level, ".rel_abund.tsv")

#ps_aggr <- tax_glom(ps, aggr_level, NArm = as.logical(opt$na_remove))
ps_aggr <- tax_glom(ps, aggr_level, NArm = FALSE)

otu <- as.data.frame(otu_table(ps_aggr))
otu$OTU_id <- rownames(otu)

taxa <- as.data.frame(tax_table(ps_aggr))
taxa$OTU_id <- rownames(taxa)

# Now the same again but with relative abundances instead of reads
otu_pc <- otu |> select(-OTU_id) |> as.matrix()
rownames(otu_pc) <- otu$OTU_id
         
otu_pc <- as.data.frame(round(prop.table(otu_pc, margin = 2), digits = 3))

otu_pc$OTU_id <- rownames(otu_pc)

if (test_taxa_prefix(as.matrix(taxa))) {
  # Turn taxa matrix into string
  tax_strings <- turn_to_legacy_from_prefixed(taxa)
  # Merge with count data
  feature_table_reads <- merge(otu, tax_strings, by = "OTU_id", all.x = TRUE)
  feature_table_pc <- merge(otu_pc, tax_strings, by = "OTU_id", all.x = TRUE)
} else {
  # Turn taxa matrix into string
  tax_strings <- turn_to_legacy_from_clean(taxa)
  # Merge with count data
  feature_table_reads <- merge(otu, tax_strings, by = "OTU_id", all.x = TRUE)
  feature_table_pc <- merge(otu_pc, tax_strings, by = "OTU_id", all.x = TRUE)
}

write_tsv(feature_table_reads, file = outfile_reads)
write_tsv(feature_table_pc, file = outfile_abundance)
