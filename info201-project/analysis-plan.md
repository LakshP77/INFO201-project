# INFO 201 — Sprint 2 preparation and analysis plan

Prepared December 8, 2026. Research question confirmed by the group:

> How does the number of listed emergency shelter programs relate to the number
> of encampment service requests across Seattle ZIP codes?

This sprint prepares the comparison and plans figures. It does not produce final
graphs, calculate an association, or draw research conclusions. Sprint 1's
`report.qmd`, `report.html`, and `sprint1-audit.R` are preserved.

## 1. Shelter provenance: information needed from Gio

The README is empty. The existing Sprint 1 report records unknown provenance;
the CSV has only a `Table 1` preamble and no provenance/date fields. A search of
the project's documentation and R files found no original source or download URL.

| Item | Current status | Needed from Gio |
|---|---|---|
| Original shelter dataset/source organization | Unavailable in project documentation | Original publisher and dataset/directory title |
| Public download link | Unavailable | Original public dataset page and direct download URL, if offered |
| Snapshot date | Unknown | Directory's effective/as-of date and download/export date, distinguishing them |
| Field and record definitions | Unverified | Whether entries identify operating overnight programs, funding components, sites, or provider offices; how duplicates are represented |

Do not substitute file modification time, Git dates, or this audit date for the
shelter snapshot date. Until Gio supplies provenance, counts describe the local
directory and cannot establish shelter availability during 2025. The directory
has no overnight-hours field: exact `Emergency Shelter` classification is our
documented proxy for overnight emergency programs, not independent verification
of operation or hours. Confirm this interpretation with Gio before final claims.

## 2. Shared geographic scope and ZIP rules

The analysis uses a **fixed 28-ZIP Seattle study area**, saved as text in
`data/processed/sprint2/seattle-zip-scope.csv`:

`98101, 98102, 98103, 98104, 98105, 98106, 98107, 98108, 98109, 98112,
98115, 98116, 98117, 98118, 98119, 98121, 98122, 98125, 98126, 98133,
98134, 98136, 98144, 98146, 98177, 98178, 98195, 98199`.

This is a deliberately enumerated ZIP study scope, not a rule accepting all
`981xx` strings or every address with a Seattle postal city. ZIPs were checked
against the Seattle portions of these publicly available maps on December 8, 2026:

- City of Seattle, [2010 Census Tracts and ZIP Code Boundaries](https://www.seattle.gov/Documents/Departments/OPCD/Demographics/GeographicFilesandMaps/2010CensusTractsandZipCodeBoundaries.pdf).
- City-hosted [Seattle relatives residency by ZIP map, STP Appendix B, PDF page 183](https://www.seattle.gov/documents/Departments/SDOT/STP/Feb2024/STP_Appendix_B_FINAL_v2.pdf#page=183),
  which includes the University of Washington ZIP `98195`.
- City of Seattle, [Priority Hire ZIP map, November 2024](https://www.seattle.gov/documents/departments/fas/purchasingandcontracting/labor/zip_codes.pdf),
  used to cross-check the city outline and surrounding ZIPs, not to restrict the
  analysis to Priority Hire tiers.

These mapped references support the chosen study area; they are not a current
USPS address-validation service or a complete list of every special-use Seattle
postal code. Seattle's [planning guidance](https://www.seattle.gov/planning-and-community-development/population-and-demographics)
also distinguishes Census ZIP approximations (ZCTAs) from postal ZIPs.

**Boundary limitation:** ZIP regions cross municipal boundaries. King County
explicitly documents that [98133 and 98177 span its Seattle/North regional boundary](https://kingcounty.gov/en/dept/dph/about-king-county/about-public-health/data-reports/population-health-data/community-health-indicators/definitions).
The shared scope is the listed ZIPs, not an exact GIS clipping of each request
point to city limits. Shelter entries additionally need an explicit Seattle city
in their address and `Seattle Metro` subregion. A street-level point-in-city
verification is outside this introductory ZIP preparation; do not label the
result as a census of all programs/requests within Seattle municipal limits.

`98155` is a peripheral ZIP not included in our mapped study scope; all 22
otherwise-eligible requests in it are logged and excluded. We do not claim that
every location with that ZIP lies outside Seattle. Similarly, the shelter entry
for Men's Recovery Program says Seattle/98168 but `South King County`: it fails
the consistent-location rule. This prevents a postal Seattle label alone from
expanding the scope to surrounding communities. Other ZIPs outside the saved
allowlist would be excluded identically in both datasets.

### Shelter address processing

- Require `Project Type`, after trimming whitespace, to equal `Emergency Shelter`.
  Exclude day centers, severe-weather shelters, safe havens, tiny house villages,
  transitional housing, and every other type, even if they might offer related services.
- Require an explicit `Seattle, WA` city/state address and an agreeing
  `Seattle Metro` subregion. Subregion alone is not sufficient.
- Extract one unambiguous terminal five-digit ZIP after `WA`, optionally followed
  by ZIP+4. Count ZIP-shaped tokens in the state/ZIP part, so a five-digit street
  number cannot be mistaken for a second ZIP. Exclude missing/ambiguous or
  out-of-scope ZIPs. All 50 city-eligible entries pass this ZIP check.
- A city/state/ZIP-only address is sufficient for a ZIP-level listing count;
  a street is not required. Six retained entries have only that resolution:
  Angelines Enhanced Night Shelter, The Adolescent Shelter, Women's Emergency
  Shelter, ULMS Young Adult Shelter, Shell (City of Seattle), and The Bungalow.
  Their stated ZIPs are usable, but the file does not verify physical service
  locations. Ask Gio whether these represent program locations or provider contacts.
- Keep ZIPs as character strings throughout import, preparation, output and reload.
  CSV has no type metadata; future readers must explicitly import `zip` as text.
- Count listed **program entries**, never `Unit Number`, beds, occupancy, capacity,
  agencies, buildings, or individual people.

## 3. Program-name and shared-site review

The full directory contains no exact duplicate rows. Review used program name,
agency, project type, address, subregion, eligibility, services and other supplied
attributes; no name-only or address-only deduplication was applied.

| Candidate | Evidence and decision |
|---|---|
| `Shell` (two entries) | Different agencies (City of SeaTac vs City of Seattle), cities, ZIPs, and subregions. They are not established duplicates. Retain the Seattle listing; exclude SeaTac through the location rule. Generic naming remains a quality caveat for Gio. |
| `Safe Parking` (three entries) | Different agencies/addresses. All three are non-emergency project types and excluded before program counting. |
| William Booth Shelter and William Booth Shelter – HSD City of Seattle | Same agency/address/ZIP, but distinct program labels and differing eligibility. Retain as separate listed program entries; whether they are separate funded programs or overlapping listings needs Gio's confirmation. The similarly named William Booth Center is Transitional Housing and excluded. |
| Otto's Place and Otto's Place – King County Veterans | Same agency and 210 Alaskan Way S address, but different program labels suggesting a funding/target-group component. Retain as distinct listings, pending Gio's clarification; Otto's Place – VA Veterans also has a different address (77 S Washington St). |
| Hope Place and KentHope Womens Shelter | Same agency and supplied Seattle address, but different names and eligibility fields. Retain distinct listings using the stated location. The KentHope name/location combination is flagged for Gio rather than silently reassigned to Kent. |

The shared-site export also records other repeated agency/address combinations
outside Seattle (for example Porchlight and New Bethlehem); they are excluded by
geography. Distinct names at one site are not proof of distinct physical shelters.
**Zero program rows were removed as confirmed duplicates.** The final 50 retained
entries have distinct normalized names. If Gio confirms an overlapping listing or
incorrect location, update the explicit decisions and rerun; do not silently change
counts. The measure remains listed directory programs, with possible overlapping
program components acknowledged.

Review evidence is saved in `repeated-program-name-review.csv` and
`same-site-program-review.csv`; both retain all original fields for those candidates.

## 4. Sequential filtering counts

Rows below give the first failing reason; exclusions are mutually exclusive and
sum back to the raw row counts. Shelter row numbering starts after the preamble
and header. It is a CSV-record index, not a physical line number.

| Dataset and step | Entering | Excluded | Retained |
|---|---:|---:|---:|
| Shelters: explicitly Emergency Shelter | 396 | 317 | 79 |
| Shelters: explicit, consistent Seattle location | 79 | 29 | 50 |
| Shelters: usable, unambiguous five-digit ZIP | 50 | 0 | 50 |
| Shelters: ZIP in shared study scope | 50 | 0 | 50 |
| Shelters: confirmed duplicate programs removed after review | 50 | 0 | 50 |
| Requests: parseable Created Date | 326,083 | 0 | 326,083 |
| Requests: January 1–December 31, 2025, inclusive | 326,083 | 249,293 | 76,790 |
| Requests: exclude duplicate statuses | 76,790 | 10 | 76,780 |
| Requests: usable five-digit ZIP | 76,780 | 731 | 76,049 |
| Requests: ZIP in shared study scope | 76,049 | 22 | 76,027 |

The 317 excluded project-type entries include all 33 Day Center rows. The complete
13-category inventory is in `shelter-project-types.csv`. Of the 29 location
exclusions among emergency entries, 28 have non-Seattle city addresses and one
has the Seattle/South King County conflict described above.

Created Date is parsed as month/day/year plus 12-hour time with AM/PM. UTC is a
parsing convention only: the supplied calendar date determines the year, with no
local-to-UTC shift. Missing or unparseable dates are excluded and logged separately.
The 2025 raw subset has 10 `Closed as Duplicate` records and zero `Duplicate
(Closed)` records; the code excludes both exact status labels after trimming.
Unknown statuses would be retained unless explicitly duplicate; none are missing
in this input's 2025 subset. This is not an assertion that all other statuses are
verified distinct incidents.

### Month coverage

| 2025 month | Before status/ZIP filters | Retained |
|---|---:|---:|
| January | 4,198 | 4,165 |
| February | 4,317 | 4,288 |
| March | 5,877 | 5,838 |
| April | 5,677 | 5,637 |
| May | 6,855 | 6,797 |
| June | 6,615 | 6,565 |
| July | 7,770 | 7,650 |
| August | 8,962 | 8,864 |
| September | 8,332 | 8,233 |
| October | 7,317 | 7,234 |
| November | 5,728 | 5,669 |
| December | 5,142 | 5,087 |
| **Total** | **76,790** | **76,027** |

All months have records before and after filtering. This verifies month presence,
not complete reporting of all events or uninterrupted system operation. Remaining
requests have distinct request IDs but can still concern the same encampment,
site, or repeated conditions. Counts measure reporting activity, not people or
unique encampments.

## 5. ZIP aggregation and comparison table

`shelter-counts-by-zip.csv` has 13 ZIPs totaling 50 listed programs.
`request-counts-by-zip.csv` has 28 ZIPs totaling 76,027 retained requests.
`zip-comparison.csv` is a full join of these summaries on text `zip`, with one
row per ZIP (28 rows). All 13 shelter ZIPs match requests; no shelter-only ZIPs exist.

The 15 request-only ZIPs are `98102, 98106, 98107, 98108, 98115, 98116, 98117,
98119, 98125, 98136, 98146, 98177, 98178, 98195, 98199`. Review found them in the
shared mapped scope, so they remain in the comparison. The `unmatched-zips.csv`
file preserves their counts and original join presence.

For these valid study ZIPs, a shelter zero means **zero listed emergency shelter
programs in our filtered directory**, never proof that no shelters exist there.
The table includes `zip_presence` and `shelter_zero_meaning` to preserve that
distinction. A missing request summary would similarly become zero retained
requests in this extract, not zero encampments; no such case occurred. Do not
fabricate observations for ZIPs absent from both inputs. All 28 study ZIPs happen
to have retained requests in this run.

## 6. Planned figures — next sprints

Use the saved ZIP comparison for a consistent 28-ZIP display. These are plans,
not graphs produced in Sprint 2.

1. **Bar chart: retained encampment requests by ZIP.** Horizontal bars;
   ZIP on the categorical y-axis, retained 2025 request count on x, sorted by
   count. Start the count axis at zero. State year, scope and excluded statuses.
2. **Bar chart: listed emergency shelter programs by ZIP.** Horizontal bars;
   same ZIP universe, program count on x with integer ticks and zero baseline.
   Display zero-listing ZIPs explicitly and label the measure as listed programs,
   not capacity. Footnote unknown directory date and directory-zero meaning.
3. **Scatterplot:** listed emergency shelter program count on x and retained
   2025 request count on y, **one point per ZIP**. Label each ZIP, including the
   many x = 0 points, using careful text placement. Keep points at their actual
   counts; any later label adjustment should not move data points. Integer x ticks,
   readable axes and a caption explaining both measures and snapshot limitations.
   No trend line, correlation or causal interpretation is chosen in this sprint.

For later interpretation, reporting propensity, population, land use, program
co-location and uncertain time alignment can affect patterns. Neither a visual
association nor a ZIP aggregate would establish a program-level or causal effect.

## 7. Course tools

Qualifying basic tools used in readable tidyverse preparation:

- `filter()`: select exact emergency type, consistent Seattle locations, the 2025
  window, acceptable statuses and usable ZIPs.
- `mutate()`: derive text ZIPs, parsed dates, geographic flags and exclusion reasons.
- `group_by()` with `summarize(n())`: count retained program entries and requests
  within each ZIP. `count()` provides category and monthly quality inventories.
- `select()` and `arrange()`: produce readable audit fields and ordered summaries.

**Intermediate tool — join:** `full_join()` combines the two already aggregated
tables by ZIP, preserves unmatched ZIPs for inspection, and creates one observation
per ZIP for the scatterplot. A one-to-one relationship check prevents accidental
many-to-many joins. Joining raw records instead could multiply requests by shelter
entries and inflate counts. `left_join()` also completes monthly/attrition audits.

## 8. Reproduction, outputs and verification

From the `info201-project` directory, run `Rscript prepare-sprint2.R` with R and
the tidyverse packages **readr, dplyr, stringr, tidyr**. Verified here with R 4.6.1,
readr 2.2.0, dplyr 1.2.1, stringr 1.6.0 and tidyr 1.3.2. The full tidyverse
metapackage is not needed. On this Windows machine:

```powershell
$env:LC_ALL = 'English_United States.utf8'
$env:LANG = 'English_United States.utf8'
$env:LC_CTYPE = 'English_United States.utf8'
& 'C:/Program Files/R/R-4.6.1/bin/Rscript.exe' prepare-sprint2.R
```

These are process-local locale settings, as in Sprint 1. Quarto rendering is
unnecessary for this script and Markdown plan; the existing Sprint 1 HTML is preserved.

All derived CSVs and logs are in `data/processed/sprint2/`:

- Filtered shelter/request records and separate ZIP count summaries.
- `zip-comparison.csv`, `unmatched-zips.csv`, and `seattle-zip-scope.csv`.
- `filtering-counts.csv`, `monthly-coverage-2025.csv`, `shelter-project-types.csv`.
- `shelter-row-dispositions.csv` and `request-row-dispositions.csv`: one disposition
  for every raw row, identified by source-row index plus program/request fields.
  First-failing exclusion reasons make the pipeline reproducible without altering
  raw data. `disposition-totals.csv` supplies a compact accounting.
- Repeated-name and same-site review exports containing the original candidate fields.
- `input-integrity.csv`, `session-info.txt` and `verification.txt`.

Execution passed: no import parsing problems, no duplicate retained request IDs,
12 months present, unique joined ZIP keys, and exact reconciliation of retained
counts to both summaries and the joined table **overall and for every ZIP**.
Every raw row is accounted for as retained or excluded. Reloading the saved
comparison with explicit character ZIPs preserves its keys and counts. MD5 hashes
of both raw inputs and the three existing Sprint 1 artifacts match before and
after execution. The code does not use Unit Number for any count or measure.

No final graphs or research conclusions are included. Provenance, program-component
overlap and address meaning remain questions for Gio before interpreting results.
