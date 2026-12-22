# 1)  Download SILVA_144_SSURef_NR99_tax_silva_trunc.fasta from SILVA website
# 2)  Run script below to generate DECIPHER reference file

#Update to latest DECIPHER version
#BiocManager::install("DECIPHER")
library("DECIPHER"); packageVersion("DECIPHER")
library(dplyr)
library(tidyr)
library(stringr)
library(purrr)

#Load SILVA sequences into R
SILVA_db <- readRNAStringSet("SILVA_144_SSURef_NR99_tax_silva_trunc.fasta")
SILVA_db <- DNAStringSet(SILVA_db)

#Remove possible gaps in the seqs
SILVA_db <- RemoveGaps(SILVA_db)

#Get the sequence names so that we can extract the taxonomic classification from it
seq_names <- names(SILVA_db)

# Check if sequence names follow the legacy format with a space between the seq id and the taxonomic classification
all(str_detect(names(SILVA_db), " ")) ==  TRUE

# Get rid of initial identifier
seq_names <- str_split_fixed(seq_names, pattern = " ", n = 2)[, 2]

#We are only interested in classifying Prokaryotes, so remove all Eukaryotes
seqnames_filter <- str_detect(string = seq_names, pattern = fixed("Eukaryota"), negate = TRUE)
SILVA_db <- SILVA_db[seqnames_filter]
seq_names <- names(SILVA_db)
seq_names <- str_split_fixed(seq_names, pattern = " ", n = 2)[, 2]

# Manually remove identified problematic sequences
# e.g. Rhizoctonia solani is mis-assigned to the genus Pseudomonas in the dataset
exclusion_list <- c("Rhizoctonia solani")

pattern_regex <- paste(exclusion_list, collapse = "|")
seqnames_filter <- str_detect(string = seq_names, pattern = pattern_regex, negate = TRUE)
SILVA_db <- SILVA_db[seqnames_filter]
seq_names <- names(SILVA_db)
seq_names <- str_split_fixed(seq_names, pattern = " ", n = 2)[, 2]


#Train the classifier
#Simple training without removal of problematic sequences
#(only do this if working with a gigantic dataset that does not allow multiple iterations of 'LearnTaxa'
#trainingSet <- LearnTaxa(SILVA_db_reps,names(SILVA_db_reps))
#saveRDS(trainingSet, file = "DECIPHER_SILVA_SSU_R138.2_NR99_20240910.RData")

SILVA_db_reps <- SILVA_db
seq_names <- paste0("Root;",seq_names)
names(SILVA_db_reps) <- seq_names

# obtain the taxonomic assignments
groups <- names(SILVA_db_reps) # sequence names
groupCounts <- table(groups)
u_groups <- names(groupCounts) # unique groups
length(u_groups) # number of groups


# Check for duplicates in the dataset
sum(duplicated(names(SILVA_db_reps)))
# ... uniques
length(unique(names(SILVA_db_reps)))


maxIterations <- 10 # must be >= 1; make it >= 2 if removal of "problematic" sequences is desired
allowGroupRemoval <- FALSE #Don't allow removal of whole taxonomic groups
remove <- logical(length(SILVA_db_reps)) #initialize new removal vector
probSeqsPrev <- integer() # suspected problem sequences from prior iteration

for (i in seq_len(maxIterations)) {
  cat("Training iteration: ", i, "\n", sep="")
  # train the classifier
  trainingSet <- LearnTaxa(SILVA_db_reps[!remove],
                           names(SILVA_db_reps)[!remove]) #Here is where we actually remove the sequences from the dataset
  # look for problem sequences
  probSeqs <- trainingSet$problemSequences$Index
  
  cat("Problematic sequences remaining: ", length(probSeqs), "\n", sep="")
  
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
  
  cat("Total of removed sequences: ", sum(remove), "\n", sep="")
  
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
removed_taxa <- names(SILVA_db_reps)[remove]
writeLines(removed_taxa, "SILVA144_removed_sequences.txt")

saveRDS(trainingSet, file = "DECIPHER_SILVA_SSU_R144_NR99_20261208.RData")