cat(R.version.string, "\n")
for (p in c("knitr", "rmarkdown", "readr", "dplyr", "ggplot2")) {
  available <- requireNamespace(p, quietly = TRUE)
  cat(p, available, if (available) as.character(packageVersion(p)) else "", "\n")
}
