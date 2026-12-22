#!/usr/bin/env Rscript

# Load necessary libraries
suppressMessages(library(optparse))
suppressMessages(library(readr))
suppressMessages(library(EukFunc))
suppressMessages(library(tidyr))
suppressMessages(library(dplyr))

########################################
# Define command-line options
########################################
option_list <- list(
    make_option(c("-i", "--feature_table"),
        type = "character", default = NULL,
        help = "Path to feature table file in TSV format", metavar = "character"
    ),
    make_option(c("-o", "--output_file_name"),
        type = "character", default = "eukfunc_assign.tsv",
        help = "Prefix of the generated output files for aggregated taxonomy (DEFAULT: 'eukfunc_assign.tsv')", metavar = "character"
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

turn_to_legacy_from_eukfunc <- function(euk_func_df) {
  otu <- euk_func_df$OTU_id

  tx_df <- euk_func_df[,c("Domain", "Supergroup", "Division", "Subdivison", "Class", "Order", "Family", "Genus", "Species")]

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
  tx_df$OTU_id <- euk_func_df$OTU_id
  
  feature_table <- tx_df[,c("OTU_id","taxonomy")]
    
  return(feature_table)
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

# Turn input data frame into something Eukfunc can use
eukfunc_input_df <- parse_taxonomy(data.frame("Feature.ID" = feature_table$OTU_id,
                                     "Taxon"      = feature_table$taxonomy))

# Assign function w/ Eukfunc
eukfunc_assign_df <- assign_func(eukfunc_input_df)
eukfunc_assign_df$OTU_id <- feature_table$OTU_id

# Generate taxonomy string from eukfunc output
tax_string_df <- turn_to_legacy_from_eukfunc(eukfunc_assign_df)

# Merge results
eukfunc_ouptut_df <- merge(eukfunc_assign_df, tax_string_df, by = "OTU_id", all.x = TRUE)

# Turn all empty cells into NA for consistency
eukfunc_ouptut_df[eukfunc_ouptut_df == ""] <- NA
  
# Restrict to wanted columns
eukfunc_ouptut_df <- eukfunc_ouptut_df[,c("OTU_id",
                                          "assigned_from_taxa",
                                          "assigned_at_rank",
                                          "potential_human_pathogen",
                                          "environment",
                                          "associated_material",
                                          "associated_organism",
                                          "detailed_secondary_functional_class",
                                          "secondary_functional_class",
                                          "detailed_functional_class",
                                          "main_functional_class",
                                          "assigned_from",
                                          "taxonomy")]

write_tsv(eukfunc_ouptut_df, file = opt$output_file_name)
