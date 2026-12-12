# data-raw

Raw material used to produce the numbers reported in the manuscript. Not
shipped with the package (`data-raw/` is listed in `.Rbuildignore`), but kept
in the repository so that every number can be regenerated.

## national_20261109.csv

Snapshot of the national surface-water automatic monitoring record, taken on
2026-11-09 between 00:00 and 12:00 local time. 1,543 records covering 31
provincial-level administrative regions. One row per station. The columns that
matter here are the station name, the officially published class, and eleven
measured parameters:

    pH, dissolved oxygen, permanganate index, ammonia nitrogen,
    total phosphorus, total nitrogen, water temperature, conductivity,
    turbidity, chlorophyll-a, algal density

SHA-256: `da2afa3838a33949247635ff86ea8f08f10c7fd09d2b900e40dfee6ec3b15dbe`
(also in `national_20261109.sha256`).

### Cleaning applied before analysis

1. Records whose officially published class is missing or marked invalid are
   dropped (3 records). 1,540 remain and are the denominator of every rate in
   the manuscript.
2. Cells flagged as failing quality control, or reported as "no data", are
   treated as missing and do not take part in classification for that record.
3. Chlorophyll-a and algal density are missing for more than 90% of records.
   They are never used in classification; they are used only as evidence that
   a station is a lake or reservoir station.
4. Missing rates among the participating parameters: pH 0.8%, dissolved oxygen
   0.4%, permanganate index 3.5%, total phosphorus 2.8%, ammonia nitrogen
   13.9%.

### Provenance of the fields

The record is a public real-time release by the national automatic
surface-water monitoring platform; the snapshot was captured through that
platform's public interface and archived unchanged. Station coordinates are
not included in the release, so nothing in the manuscript depends on
geographic position.

If the data are deposited in a repository for the submission, the deposit must
carry the same SHA-256 so that the archive and the manuscript can be tied
together. The deposit should state the capture timestamp, not just the date.
