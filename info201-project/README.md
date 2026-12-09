# INFO 201 project

The current report is `report.qmd`; open `report.html` to read its rendered version.
Essential preparation and analysis are visible in the report. Raw files in `data/`
are unchanged. Earlier reports and their outputs remain available, including
`sprint4-report.qmd` and `sprint4-report.html` from before the simplification.

## Render

Use R with readr, dplyr, stringr, ggplot2, knitr and rmarkdown, plus Quarto.
From this directory, run `quarto render report.qmd` when R and Quarto are on PATH.
The working setup on this Windows computer is:

```powershell
$env:LC_ALL = 'English_United States.utf8'
$env:LANG = 'English_United States.utf8'
$env:LC_CTYPE = 'English_United States.utf8'
$env:QUARTO_R = 'C:/Program Files/R/R-4.6.1/bin'
& 'C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe' render report.qmd
```

These locale settings apply to that process. The RStudio-bundled `quarto.exe`
works with paths containing spaces. In this agent environment rendering requires
permission to launch R outside the sandbox. The HTML embeds chart and styling
resources, but linked CSVs and archived reports remain separate files.

## Development checks

Run `Rscript verify-simplified-report.R` after edits. It extracts and runs the
report's R chunks, compares the retained records and ZIP counts with the earlier
verified outputs, checks group medians and chart ordering, and writes a short
verification log. These checks are kept out of the submitted report.

The report accepts the local shelter CSV with a `Table 1` preamble and the
header-only version on origin/main. The remote change removes that line without
changing program records. This revision does not merge, overwrite or modify
teammates' remote changes. The older `prepare-sprint2.R` is preserved as historical
preparation and assumes the preamble; the current report does not source it.

## Information still needed

- Course examples, to confirm coverage beyond the basic and intermediate/novel
  tools explicitly listed in the supplied assignment handout.
- Shelter publisher, public download URL and effective snapshot date, plus
  clarification of overlapping program listings and whether addresses are sites.
  Confirm that it was obtained as a public CSV. If it was converted or scraped,
  the assignment requires explicit TA approval; no such approval is documented.
- Confirmation of the group names in the teammate draft, section and TA.
- Individual work descriptions written by each teammate.

The supplied assignment handout and revision request guided the report structure.
Course coverage is provisional until the actual examples are supplied. The
requested [writing guide](https://en.wikipedia.org/wiki/Wikipedia:Signs_of_AI_writing)
was used to remove repetitive framing and unsupported emphasis; factual limits
and missing source information remain explicit.
