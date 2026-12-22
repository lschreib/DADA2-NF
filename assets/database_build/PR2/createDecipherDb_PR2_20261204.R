# 1)  Download latest release of DADA2-formated PR2 database (e.g. pr2_version_5.1.1_SSU_dada2.fasta) from here: https://github.com/pr2database/pr2database/releasesSILVA_144_SSURef_NR99_tax_silva_trunc.fasta from SILVA website
# 2)  Run script below to generate DECIPHER reference file

#Update to latest DECIPHER version
#BiocManager::install("DECIPHER")
library("DECIPHER"); packageVersion("DECIPHER")
library(dplyr)
library(tidyr)
library(stringr)
library(purrr)

#Load SILVA sequences into R
PR2_db <- readDNAStringSet("PR2_v5.1.1/pr2_version_5.1.1_SSU_dada2.fasta")

#Remove possible gaps in the seqs
PR2_db <- RemoveGaps(PR2_db)

#Get the sequence names so that we can extract the taxonomic classification from it
seq_names <- names(PR2_db)

# Manually remove identified problematic sequences
# e.g. Rhizoctonia solani is mis-assigned to the genus Pseudomonas in the dataset
exclusion_list <- c("dummy")

pattern_regex <- paste(exclusion_list, collapse = "|")
seqnames_filter <- str_detect(string = seq_names, pattern = pattern_regex, negate = TRUE)
PR2_db <- PR2_db[seqnames_filter]
seq_names <- names(PR2_db)


#Train the classifier iteratively

seq_names <- paste0("Root;",seq_names)
names(PR2_db) <- seq_names

# obtain the taxonomic assignments
groups <- names(PR2_db) # sequence names
groupCounts <- table(groups)
u_groups <- names(groupCounts) # unique groups
length(u_groups) # number of groups


# Check for duplicates in the dataset
sum(duplicated(names(PR2_db)))
# ... uniques
length(unique(names(PR2_db)))


maxIterations <- 10 # must be >= 1; make it >= 2 if removal of "problematic" sequences is desired
allowGroupRemoval <- FALSE #Don't allow removal of whole taxonomic groups
remove <- logical(length(PR2_db)) #initialize new removal vector
probSeqsPrev <- integer() # suspected problem sequences from prior iteration

for (i in seq_len(maxIterations)) {
  cat("Training iteration: ", i, "\n", sep="")
  # train the classifier
  trainingSet <- LearnTaxa(PR2_db[!remove],
                           names(PR2_db)[!remove]) #Here is where we actually remove the sequences from the dataset
  # look for problem sequences
  probSeqs <- trainingSet$problemSequences$Index
  if (length(probSeqs)==0) {
    cat("No problem sequences remaining.\n")
    break
  } else if (length(probSeqs)==length(probSeqsPrev) &&
             all(probSeqsPrev==probSeqs)) {
    cat("Iterations converged.\n")
    break
  }
  if (i==maxIterations)
    break
  probSeqsPrev <- probSeqs
  # remove any problem sequences
  index <- which(!remove)[probSeqs]
  remove[index] <- TRUE # remove all problem sequences
  
  if (!allowGroupRemoval) {
    # In case procedure removes all reps of a taxon, put it back in
    missing <- !(u_groups %in% groups[!remove])
    missing <- u_groups[missing]
    if (length(missing) > 0) {
      index <- index[groups[index] %in% missing]
      remove[index] <- FALSE # don't remove
    }
  }
}
sum(remove) # total number of sequences eliminated
length(probSeqs) # number of remaining problem sequences

# Document removed taxa
removed_taxa <- names(PR2_db)[remove]
writeLines(removed_taxa, "PR2_v5.1.1/removed_sequences.txt")

saveRDS(trainingSet, file = "PR2_v5.1.1/DECIPHER_PR2_20261207.RData")

