# Somaliland primary examination analysis in R

**Multilevel Beta-Binomial Modelling of Examination Performance**  
*Evidence from the 2026 Somaliland National Primary Examination*

Mukhtar Abdi Hassan and Saralees Nadarajah  
Department of Mathematics, University of Manchester

How do marks vary across seven subjects? How much of that variation is shared by pupils in the same district? This project walks from a spreadsheet to a multilevel model. You can stop after the descriptive analysis and return to the models later.

**The two practice files contain the same fictional records.** They include deliberate data problems so you can see how the checks work. Their results describe the exercise only. The confidential examination workbook is excluded.

## Run the example in RStudio

1. Download and extract the project. Keep the `example` folder next to the R script.
2. Open `SomalilandPrimary.Rproj`. This sets the working folder for you.
3. In the **Console**, run `install.packages("ggplot2")` once.
4. Open `somaliland_primary_analysis.R`. Leave the first two settings unchanged and click **Source**.
5. Open `results/learn/primary_practice/tables/`. Start with Table 2 for the pupil counts and Table 6 for the marks. Open Figure 1 in the neighbouring `figures` folder.

If you already use R from a terminal, run `Rscript somaliland_primary_analysis.R` from the project folder.

## Follow one pupil through the data

Try these lines in the Console **after** running the example. Run one line at a time with Ctrl + Enter on Windows or Cmd + Enter on macOS when working in the script editor.

```r
# First, read the practice CSV with a single command.
practice <- read.csv("example/primary_practice.csv")
dim(practice)
head(practice, 3)

# The last seven rows contain the deliberate examples.
tail(practice, 7)
table(regular$ResultStatus)

# Find the first eligible pupil and inspect the same marks in both layouts.
first_id <- wide$PupilID[1]
wide[1, c("PupilID", subjects, "TotalScore")]
long[long$PupilID == first_id, c("PupilID", "Subject", "Score")]

# Check the numbers you see in Tables 2 and 6.
nrow(wide)
nrow(long)
sum(long$Score == 0)
round(mean(wide$Mathematics), 2)
```

| Check on the fictional data | Expected result |
| --- | ---: |
| Imported rows | 455 |
| Alternative Basic Education (ABE) rows excluded | 1 |
| Primary rows excluded after checking marks, totals and group labels | 6 |
| Pupils retained | 448 |
| Pupilâ€“subject rows, calculated as 448 Ã— 7 | 3,136 |
| Zero marks retained | 3 |
| Mean Mathematics mark | 67.79 |

**Try this next.** Change `Mathematics` to `Science` in the last line. The mean should be 70.86. Use `sd()` to compare the spread of marks in the two subjects.

### Read a cell in Figure 2

Find the **Science** row and the **Arabic** column. Their correlation is **0.68** in the fictional data. Pupils who scored highly in one subject tended to score highly in the other. The value is a correlation, so it does not mean that 68% of pupils passed.

![Subject correlations for 448 fictional pupils. Science and Arabic have a correlation of 0.68.](example/practice_correlations.png)

You can check the cell with `round(cor(wide$Science, wide$Arabic), 2)`.

## Read the script in stages

| Sections | What you will do | Objects to inspect |
| --- | --- | --- |
| 01â€“03 | Read a CSV or Excel file and check the headings | `original` |
| 04â€“06 | Clean text, check whole marks and totals, then decide which rows qualify | `raw`, `regular`, `excluded` |
| 07â€“09 | Save the audit, sample if requested and turn seven columns into seven rows per pupil | `audit_counts`, `wide`, `long` |
| 10â€“12 | Describe marks, plot distributions and compare groups | `subject_summary`, `mark_plot`, `group_tests` |
| 13â€“16 | Compare the binomial and beta-binomial models, then fit Models Aâ€“F | `model_table`, `chosen_model` |
| 17â€“22 | Interpret group differences and compare predictions with the observed marks | Tables 11â€“17, 19â€“24 and Figures 4â€“10 where applicable |
| 23â€“34 | Examine the sensitivity of the results to modelling and data choices | Table 18, Tables A1â€“A5 and Figure A1 |

The section numbers organise the code. Table and figure numbers follow the paper, so gaps are intentional. Sections 13â€“34 form one conditional block. Use **Source** to run it after changing the mode.

## Choose a run mode

Edit the two settings at the top of the script. Save and run the file from the beginning.

| `RUN_MODE` | What runs | What you need |
| --- | --- | --- |
| `"learn"` | Cleaning, checks, summaries, group comparisons and Figures 1â€“2 | `ggplot2` |
| `"pilot"` | The learning steps plus Models Aâ€“F, fitted distributions and shorter simulations | `ggplot2` and `glmmTMB` |
| `"full"` | Study sample checks, Models Aâ€“F, additional fits and simulation diagnostics | The authorised study data, `ggplot2` and `glmmTMB` |

For Excel input in any mode, also install `readxl`. To install everything in one go, run the following in the Console.

```r
install.packages(c("ggplot2", "readxl", "glmmTMB"))
```

The pilot samples about 2,000 pupils in proportion to district size, retaining at least one pupil per district. The 448 eligible practice pupils all enter the pilot. Pilot simulations use 20 datasets of each type and 50 draws for intervals. Full mode uses 200 datasets of each type and 500 draws. Treat pilot intervals as a rehearsal.

## Load a different file

To open the file picker in RStudio, replace the existing `INPUT_FILE` assignment with `INPUT_FILE <- file.choose()`. Keep `RUN_MODE <- "learn"` while checking the import.

For a repeatable run with the study workbook, create a local `data` folder and use its relative path. The Excel sheet must be named `Primary`. The first row must contain the headings. For CSV input, use a comma-separated UTF-8 file with the same headings.

```r
INPUT_FILE <- "data/Primary_Examination_2026.xlsx"
RUN_MODE <- "full"
```

| Column names | Values used in the analysis |
| --- | --- |
| `Type` | `Primary` enters the eligibility check. `ABE` is counted separately. |
| `Maths`, `Islamic`, `Somali`, `Arabic`, `English`, `Science`, `Social` | Whole marks from 0 to 100. The output calls Maths â€œMathematicsâ€. |
| `Finaltotal` | Whole number from 0 to 700, equal to the sum of all seven marks |
| `Sex` | `M` or `F` |
| `Ownershipone` | `Public` or `Private` |
| `Location` | `Urban` or `Rural` |
| `District`, `Region` | Non-missing geographical labels |
| `OwnershipTwo` | Optional for learning and pilot runs. Required to reproduce both ownership checks in the study. |

The script assumes one source row per pupil. It creates a study ID from the row position. Duplicate source records therefore need a separate check. Keep the original row order for the row-block and zero-mark checks.

## Understand the results

- **Eligibility.** An eligible pupil has seven valid marks, a matching total and all required group labels. A recorded zero stays zero in the main analysis. These checks alone cannot establish attendance.
- **Study counts.** The supplied script expects 25,256 regular Primary rows, 62 total mismatches, no missing subject marks, 10 verified rows with unusable group information and 25,184 retained pupils. Full mode stops if the counts differ. Inspect the audit before proceeding.
- **Group comparisons.** Table 8 reports the first group minus the second. Welchâ€™s test compares the means. The Mannâ€“Whitney test compares ranks. Holm adjustment is applied separately to each set of 21 tests. These unadjusted comparisons do not account for clustering.
- **Model choice.** Model A is the binomial baseline. Model B allows extra variation by subject. C adds the group and regional terms. D, E and F add pupil, district and district-by-subject intercepts in sequence. Table 10 identifies valid fits. The lowest AIC among valid beta-binomial fits determines the main output. The additional comparisons use F when that model is valid.
- **Interpretation.** A difference of 2.5 marks means 2.5 points on the 0â€“100 scale. An odds ratio concerns the expected proportion of marks earned. It does not measure the chance of passing. The results describe associations.

The full workflow requests 20 model fits when the original fields are available. An optional school model can run with a school identifier. The original workbook has no such identifier. A row block is an approximation and cannot identify a school.

## Files and privacy

Results go to `results/<mode>/<input file stem>/`. Rerunning the same mode and file name updates that folder. Use a fresh folder for a changed analysis to avoid mixing old and new output.

| Folder | Contents |
| --- | --- |
| `tables/` | Numbered CSV tables and data behind figures |
| `figures/` | PNG graphs |
| `checks/` | Import counts, model logs, run summary, R and package versions |
| `PRIVATE_pupil_level/` | Individual records, audit rows and saved models that may contain pupil data |

Keep the workbook, all results and fitted models private. Review any aggregate release for disclosure risk, including small districts. The included `.gitignore` excludes local inputs and outputs from ordinary Git staging. It cannot protect files already tracked or selected manually for a web upload. Keep the fictional examples separate from any real data.

## Troubleshooting

- **File missing.** Open the project again and check `getwd()`. The `example` folder must be inside the project.
- **Missing columns.** Check spelling, capitalisation, the Excel sheet and the CSV delimiter.
- **Long model run.** Full estimation can take hours. Compatible saved models are reused. See Section 13 for thread and memory settings. Set `REFIT_EXISTING <- TRUE` after changing the cleaning or modelling code.
- **Unexpected fit or warning.** Read `checks/` and the `ValidFit` column before interpreting estimates. If R warns that `glmmTMB` and `TMB` were built against different versions, install a compatible pair and restart R before research use.

# r code

# Multilevel Beta-Binomial Modelling of Examination Performance
# Evidence from the 2026 Somaliland National Primary Examination
#
# Mukhtar Abdi Hassan and Saralees Nadarajah
# Department of Mathematics, University of Manchester
#


# 01. Choose a file and a level of analysis -------------------------------------


# 02. Import the data -----------------------------------------------------------

# A CSV is a text file. An Excel workbook may contain several worksheets.
# We read the cells as text first. This lets us tell a blank cell from an
# invalid entry such as "105" or "absent" when we check the marks.
file_type <- tolower(tools::file_ext(INPUT_FILE))

if (file_type == "csv") {
  original <- read.csv(
    INPUT_FILE, colClasses = "character", check.names = FALSE,
    na.strings = "", fileEncoding = "UTF-8-BOM", fill = FALSE
  )
} else if (file_type %in% c("xlsx", "xls")) {
  if (!requireNamespace("readxl", quietly = TRUE)) {
    stop('To open Excel files, run install.packages("readxl") in the Console.')
  }
  if (!"Primary" %in% readxl::excel_sheets(INPUT_FILE)) {
    stop('Please check the workbook. It needs a sheet called "Primary".')
  }
  original <- readxl::read_excel(
    INPUT_FILE, sheet = "Primary", col_types = "text", .name_repair = "minimal"
  )
  original <- as.data.frame(original, check.names = FALSE)
} else {
  stop("Choose a .csv, .xlsx or .xls file.")
}

# How many rows did we import? Which columns did we find?
print(dim(original))                   # Number of rows, then number of columns
print(names(original))                 # Column names
# View(original)                       # Optional, for private use in RStudio

# 03. Check the column names ---------------------------------------------------

names(original) <- trimws(names(original))
if (nrow(original) == 0) stop("The file has column names but no pupil records.")
if (anyDuplicated(names(original)) || any(names(original) == "")) {
  stop("Each column needs a unique, non-empty name. Check the first row.")
}

# The source calls Mathematics "Maths". We use the full name in tables.
source_subjects <- c("Maths", "Islamic", "Somali", "Arabic", "English", "Science", "Social")
subjects <- c("Mathematics", "Islamic", "Somali", "Arabic", "English", "Science", "Social")
required <- c("Sex", source_subjects, "Finaltotal", "Ownershipone",
              "Location", "Type", "District", "Region")

# setdiff() lists the required names that we did not find in the file.
missing_columns <- setdiff(required, names(original))
if (length(missing_columns) > 0) {
  stop("Missing columns. Check spelling and capital letters for ",
       paste(missing_columns, collapse = ", "))
}

# 04. Clean the text and label the groups --------------------------------------

# Keep 'original' unchanged so we can check any decision later.
# A function is a named set of instructions we can use more than once.
clean_text <- function(values) {
  values <- trimws(values)             # Remove spaces at the start and end
  missing_codes <- c("", "null", "none", "n/a", "na", "nan", "select", "-")
  values[tolower(values) %in% missing_codes] <- NA_character_
  return(values)
}

raw <- original
for (column in names(raw)) {
  raw[[column]] <- clean_text(raw[[column]])
}

# Row 1 holds the headings. The study ID links all seven marks to a row.
# It cannot tell us whether a pupil was recorded on two different rows.
raw$SourceExcelRow <- seq_len(nrow(raw)) + 1L
raw$PupilID <- sprintf("P%07d", raw$SourceExcelRow)

# Read these as small dictionaries. For example, "m" becomes "Male".
# An unknown code becomes NA so we can review it before fitting a model.
track_labels <- c(primary = "Primary", abe = "ABE")
gender_labels <- c(m = "Male", f = "Female")
ownership_labels <- c(public = "Public", private = "Private")
residence_labels <- c(urban = "Urban", rural = "Rural")

raw$SchoolTrack <- unname(track_labels[tolower(raw$Type)])
raw$Gender <- unname(gender_labels[tolower(raw$Sex)])
raw$SchoolType <- unname(ownership_labels[tolower(raw$Ownershipone)])
raw$Residence <- unname(residence_labels[tolower(raw$Location)])

# Combine known spelling variants. "Primary" in the district column
# describes the school track and gives us no district information.
district <- tolower(raw$District)
raw$DistrictClean <- raw$District
raw$DistrictClean[district %in% c("hargaysa", "hargeysa")] <- "Hargeysa"
raw$DistrictClean[district %in% c("boorama", "booram")] <- "Boorama"
raw$DistrictClean[district %in% "primary"] <- NA_character_

raw$RegionClean <- raw$Region
raw$RegionClean[raw$Region %in% "MaroodiJeeh"] <- "Maroodi Jeex"
raw$RegionClean[raw$Region %in% "Dadmadheedh"] <- "Daadmadheedh"

print(table(raw$SchoolTrack, useNA = "ifany"))

# 05. Check the marks and recalculate each total --------------------------------

# A subject mark must be a whole number from 0 to 100. A total can reach 700.
# We keep zero. The marks alone cannot establish whether a pupil was absent.
whole_mark <- function(values, maximum) {
  number <- suppressWarnings(as.numeric(values))
  valid <- is.finite(number) & number == round(number) & number >= 0 & number <= maximum
  number[!valid] <- NA
  return(as.integer(number))
}

# raw[source_subjects] selects the seven mark columns as one data frame.
# Keep the text copy so we can distinguish missing marks from invalid ones.
mark_text <- raw[source_subjects]
marks <- mark_text
for (column in source_subjects) {
  marks[[column]] <- whole_mark(mark_text[[column]], maximum = 100)
}
names(marks) <- subjects

# rowSums() works across the seven subjects for each pupil.
# If one mark is missing, the calculated total stays missing.
raw$MissingSubjects <- rowSums(is.na(mark_text))
invalid_marks <- rowSums(!is.na(mark_text) & is.na(marks))
raw$ReportedTotal <- whole_mark(raw$Finaltotal, maximum = 700)
raw$CalculatedTotal <- as.integer(rowSums(marks))
raw$TotalDifference <- raw$CalculatedTotal - raw$ReportedTotal

# Give each row one result status. Check the total only for complete marks.
complete_marks <- raw$MissingSubjects == 0 & invalid_marks == 0
raw$ResultStatus <- "Verified"
raw$ResultStatus[raw$MissingSubjects > 0] <- "Incomplete: subject marks missing"
raw$ResultStatus[raw$MissingSubjects == 7] <- "Incomplete: seven subject marks missing"
raw$ResultStatus[invalid_marks > 0] <- "Review: invalid subject mark"
raw$ResultStatus[complete_marks & is.na(raw$ReportedTotal)] <- "Review: invalid total"
raw$ResultStatus[complete_marks & is.na(raw$Finaltotal)] <- "Review: missing total"
mismatch <- complete_marks & !is.na(raw$TotalDifference) & raw$TotalDifference != 0
raw$ResultStatus[mismatch] <- "Review: total mismatch"
raw[subjects] <- marks

# A covariate is a characteristic used to explain differences in scores.
covariates <- c("Gender", "SchoolType", "Residence", "DistrictClean", "RegionClean")
raw$InvalidCovariate <- !complete.cases(raw[covariates])

# 06. Decide which pupils enter the study --------------------------------------

# Keep regular Primary records. ABE means Alternative Basic Education.
# In data[rows, columns], leaving the part after the comma empty keeps all columns.
regular <- raw[raw$SchoolTrack %in% "Primary", ]
if (nrow(regular) == 0) stop('No Primary rows found. Check the "Type" column.')
print(table(regular$ResultStatus))

valid_marks <- regular$ResultStatus == "Verified"
valid_covars <- !regular$InvalidCovariate
eligible <- valid_marks & valid_covars
excluded <- regular[!eligible, ]

# The original study has no school ID. For a different file, specify a verified
# column here or leave automatic detection on. Only the optional school model uses it.
SCHOOL_COLUMN <- NA_character_
school_candidates <- c("School", "SchoolName", "SchoolCode", "SchoolID", "Centre",
                       "Center", "CentreCode", "CenterCode", "ExamCentre")
if (is.na(SCHOOL_COLUMN)) {
  SCHOOL_COLUMN <- intersect(school_candidates, names(regular))[1]
}
HAS_SCHOOL <- !is.na(SCHOOL_COLUMN) && SCHOOL_COLUMN %in% names(regular)

# In wide format each row holds all seven marks for one pupil.
keep_columns <- c("PupilID", covariates, subjects)
wide <- regular[eligible, keep_columns]
names(wide)[names(wide) == "DistrictClean"] <- "District"
names(wide)[names(wide) == "RegionClean"] <- "Region"
if (HAS_SCHOOL) wide$School <- regular[[SCHOOL_COLUMN]][eligible]
if (nrow(wide) == 0) stop("No eligible pupils. Check the result statuses and group labels.")

wide$TotalScore <- rowSums(wide[subjects])
eligible_pupils <- nrow(wide)
message(eligible_pupils, " eligible pupils and ", nrow(excluded), " excluded Primary rows.")
# Try this locally to see why some rows were excluded.
# table(excluded$ResultStatus, excluded$InvalidCovariate)

# 07. Create a results folder and save the checks -------------------------------

# A relative path starts in the project folder. Use getwd() to see that folder.
# Keep different files and run modes separate. Repeating a run updates its tables.
OUTDIR <- "results"
dataset_name <- tools::file_path_sans_ext(basename(INPUT_FILE))
RUN_DIR <- file.path(OUTDIR, RUN_MODE, dataset_name)
TAB_DIR <- file.path(RUN_DIR, "tables")
FIG_DIR <- file.path(RUN_DIR, "figures")
CHECK_DIR <- file.path(RUN_DIR, "checks")
PRIVATE_DIR <- file.path(RUN_DIR, "PRIVATE_pupil_level")
MODEL_DIR <- file.path(PRIVATE_DIR, "cached_models")

for (folder in c(TAB_DIR, FIG_DIR, CHECK_DIR, PRIVATE_DIR)) {
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(folder)) stop("Could not create the folder ", folder)
}

# For example, write_csv(wide, "model_ready_wide.csv", PRIVATE_DIR) saves
# the table without adding R's row numbers as an extra column.
write_csv <- function(data, filename, folder = TAB_DIR) {
  write.csv(data, file.path(folder, filename), row.names = FALSE, na = "", fileEncoding = "UTF-8")
}

write_txt <- function(lines, filename, folder = CHECK_DIR) {
  writeLines(as.character(lines), file.path(folder, filename), useBytes = TRUE)
}

# A file fingerprint helps us recognise a changed workbook on the next run.
input_hash <- unname(tools::md5sum(INPUT_FILE))
source_details <- data.frame(
  Filename = basename(INPUT_FILE), MD5 = input_hash, FilesizeBytes = file.size(INPUT_FILE)
)
write_csv(source_details, "source_file_fingerprint.csv", CHECK_DIR)

status_counts <- as.data.frame(table(ResultStatus = regular$ResultStatus))
names(status_counts)[2] <- "N"
write_csv(status_counts, "primary_record_status.csv", CHECK_DIR)

all_status <- as.data.frame(table(
  SchoolTrack = raw$SchoolTrack, ResultStatus = raw$ResultStatus, useNA = "ifany"
))
names(all_status)[3] <- "N"
write_csv(all_status[all_status$N > 0, ], "all_tracks_record_status.csv", CHECK_DIR)

audit_columns <- c("SourceExcelRow", "PupilID", "ResultStatus", "MissingSubjects",
                   "ReportedTotal", "CalculatedTotal", "TotalDifference", "District",
                   "DistrictClean", "RegionClean", "Gender", "SchoolType", "Residence",
                   "InvalidCovariate")
audit <- regular[audit_columns]
write_csv(audit, "audit_all_regular_primary_records.csv", PRIVATE_DIR)
write_csv(audit[!eligible, ], "audit_excluded_records.csv", PRIVATE_DIR)

# which(..., arr.ind = TRUE) gives the row and column of every zero.
zero_cells <- which(as.matrix(regular[subjects]) == 0, arr.ind = TRUE)
zero_rows <- zero_cells[, 1]
zero_audit <- data.frame(
  SourceExcelRow = regular$SourceExcelRow[zero_rows],
  PupilID = regular$PupilID[zero_rows],
  Subject = subjects[zero_cells[, 2]],
  RecordedScore = integer(length(zero_rows)),
  ResultStatus = regular$ResultStatus[zero_rows]
)
write_csv(zero_audit, "audit_recorded_zero_marks.csv", PRIVATE_DIR)

if ("OwnershipTwo" %in% names(regular)) {
  ownership_check <- as.data.frame(table(
    Ownershipone = regular$Ownershipone, OwnershipTwo = regular$OwnershipTwo, useNA = "ifany"
  ))
  write_csv(ownership_check[ownership_check$Freq > 0, ], "ownership_fields_compared.csv", CHECK_DIR)
}

# Table 3 compares the two groups before any pilot sampling.
# A seven-subject mean requires all seven marks, even in the excluded group.
compare_records <- function(data, label) {
  pupil_means <- rowMeans(data[subjects])
  data.frame(
    Group = label,
    Pupils = nrow(data),
    MeanOfSevenMarks = mean(pupil_means, na.rm = TRUE),
    FemalePercent = 100 * mean(data$Gender == "Female", na.rm = TRUE),
    PrivatePercent = 100 * mean(data$SchoolType == "Private", na.rm = TRUE),
    CompleteSevenMarks = sum(!is.na(pupil_means))
  )
}

comparison <- rbind(compare_records(wide, "Retained"), compare_records(excluded, "Excluded"))
write_csv(comparison, "Table_03_retained_and_excluded_records.csv")

# 08. Choose a pilot sample and reshape the marks -------------------------------

SEED <- 20261120L
set.seed(SEED)                       # Reuse the same random sample on another run
PILOT_TARGET <- 2000L

if (RUN_MODE == "pilot") {
  # Give each district a share of the sample proportional to its size.
  # Rounding and keeping at least one pupil per district can change the total.
  district_group <- interaction(wide$Region, wide$District, sep = "::", drop = TRUE)
  district_rows <- split(seq_len(nrow(wide)), district_group)
  selected_rows <- integer()
  for (rows in district_rows) {
    target <- round(PILOT_TARGET * length(rows) / nrow(wide))
    take <- min(length(rows), max(1, target))
    positions <- sample.int(length(rows), take)
    selected_rows <- c(selected_rows, rows[positions])
  }
  wide <- wide[sort(selected_rows), ]
}

row.names(wide) <- NULL
N <- nrow(wide)
write_csv(wide, "model_ready_wide.csv", PRIVATE_DIR)

# In long format, a pupil with seven marks appears seven times.
# Stack all Mathematics rows first, then Islamic, and so on.
# This order also lets us compare subjects for the same pupil later.
pupil_columns <- c("PupilID", "Gender", "SchoolType", "Residence", "District", "Region")
if (HAS_SCHOOL) pupil_columns <- c(pupil_columns, "School")
subject_rows <- list()
for (subject in subjects) {
  one_subject <- wide[pupil_columns]
  one_subject$Subject <- subject
  one_subject$Score <- wide[[subject]]
  subject_rows[[subject]] <- one_subject
}

long <- do.call(rbind, subject_rows)    # rbind stacks the seven tables
row.names(long) <- NULL
long$NonScore <- 100L - long$Score      # A mark of 72 leaves 28 marks unearned

# A factor records categories. Its first level is the comparison baseline.
long$Subject <- factor(long$Subject, levels = subjects)
long$Gender <- factor(long$Gender, levels = c("Male", "Female"))
long$SchoolType <- factor(long$SchoolType, levels = c("Public", "Private"))
long$Residence <- factor(long$Residence, levels = c("Urban", "Rural"))
long$Region <- factor(long$Region)
long$PupilID <- factor(long$PupilID)
if (HAS_SCHOOL) long$School <- factor(long$School)

# Include the region in the ID in case two districts have the same name.
long$DistrictID <- interaction(long$Region, long$District, sep = "::", drop = TRUE)
long$DistrictSubjectID <- interaction(long$DistrictID, long$Subject, sep = "::", drop = TRUE)

# These checks stop the script if we lose a mark or duplicate a pupil.
stopifnot(!anyDuplicated(wide$PupilID), nrow(long) == 7 * N)
stopifnot(all(table(long$PupilID) == 7), all(long$Score + long$NonScore == 100))
if (RUN_MODE != "learn") {
  # Model I uses a 50-point scale. Integer division rounds down.
  long$Score2 <- long$Score %/% 2L
  long$NonScore2 <- 50L - long$Score2
}
write_csv(long, "model_ready_long.csv", PRIVATE_DIR)
message(N, " pupils give ", nrow(long), " pupil-subject rows.")

# Inspect the seven rows for the first pupil on the practice file.
# long[long$PupilID == wide$PupilID[1], c("PupilID", "Subject", "Score")]

# 09. Count pupils at each step -------------------------------------------------

# Table 2 distinguishes a count of marks from a count of pupils.
# The first counts refer to the entire file, even when we draw a pilot sample.
n_zero <- nrow(zero_audit)
counts <- c(
  "Workbook rows" = nrow(raw),
  "Regular Primary rows" = nrow(regular),
  "ABE records excluded" = sum(raw$SchoolTrack %in% "ABE"),
  "Complete marks and matching total" = sum(valid_marks),
  "Reported-total mismatches" = sum(regular$ResultStatus == "Review: total mismatch"),
  "Records with incomplete subject marks" = sum(regular$MissingSubjects > 0),
  "Complete verified marks but missing model covariates" = sum(valid_marks & !valid_covars),
  "Model-ready Primary pupils" = N,
  "Pupil-by-subject observations" = nrow(long),
  "Region labels" = nlevels(long$Region),
  "District-region combinations" = nlevels(long$DistrictID),
  "District-by-subject combinations" = nlevels(long$DistrictSubjectID),
  "Recorded zero marks in regular Primary" = n_zero,
  "Eligible pupils before sampling" = eligible_pupils,
  "Recorded zero marks in the analysis" = sum(long$Score == 0)
)
audit_counts <- data.frame(Item = names(counts), Count = unname(counts))
write_csv(audit_counts, "Table_02_analytical_sample.csv")

# These counts belong to the original study only. A different file can be
# explored with "learn" or "pilot" without changing the study checks.
if (RUN_MODE == "full") {
  expected <- c(regular = 25256, mismatch = 62, missing = 0, badcov = 10, retained = 25184)
  observed <- c(
    regular = nrow(regular),
    mismatch = sum(regular$ResultStatus == "Review: total mismatch"),
    missing = sum(regular$MissingSubjects > 0),
    badcov = sum(valid_marks & !valid_covars),
    retained = N
  )
  if (any(observed != expected)) {
    print(rbind(expected, observed))
    stop('Full mode requires the study data. Check Table 2 or use "learn" or "pilot".')
  }
}

# 10. Describe the marks --------------------------------------------------------

# Start with one subject. The mean is the average. The standard deviation
# (SD) describes how widely individual marks vary around that average.
maths <- wide$Mathematics
print(summary(maths))
print(sd(maths))

# Try changing Mathematics to Science in the line above the two print calls.
# Which subject has the higher average? Which has the greater spread?

# A TRUE value counts as 1 and FALSE as 0. Taking their mean gives a fraction.
# For example, 100 * mean(maths < 50) gives the percentage below 50.
# The %% operator gives the remainder after division. Even marks leave 0.
obs_features <- function(x) {
  c(Zero = 100 * mean(x == 0), Even = 100 * mean(x %% 2 == 0),
    Perfect100 = 100 * mean(x == 100), Below50 = 100 * mean(x < 50))
}

# Repeat the same calculations for each subject, then stack the rows.
summaries <- list()
for (subject in subjects) {
  x <- wide[[subject]]
  summaries[[subject]] <- data.frame(
    Subject = subject, N = length(x), Mean = mean(x), SD = sd(x), Median = median(x),
    P10 = unname(quantile(x, 0.10)), P90 = unname(quantile(x, 0.90)),
    Minimum = min(x), Maximum = max(x), t(obs_features(x))
  )
}

subject_summary <- do.call(rbind, summaries)
print(subject_summary[c("Subject", "N", "Mean", "SD", "Below50")], digits = 4, row.names = FALSE)
write_csv(subject_summary, "Table_06_subject_descriptives.csv")

# Group the marks by subject and gender, then repeat for the other groups.
# With aggregate(), Score ~ Subject + Group means "summarise Score for
# each combination of Subject and Group".
for (variable in c("Gender", "SchoolType", "Residence", "Region", "DistrictID")) {
  grouped <- data.frame(Subject = long$Subject, Group = as.character(long[[variable]]),
                        Score = long$Score)
  group_stats <- aggregate(
    Score ~ Subject + Group, data = grouped,
    FUN = function(x) c(N = length(x), Mean = mean(x), SD = sd(x))
  )
  output <- data.frame(group_stats[c("Subject", "Group")], group_stats$Score)
  write_csv(output, paste0("descriptives_by_", variable, ".csv"), CHECK_DIR)
}

# Are even marks more common in some score ranges? An empty band has no percentage.
bands <- list(Marks_0_49 = 0:49, Marks_50_89 = 50:89, Marks_90_100 = 90:100, All_marks = 0:100)
even_marks <- data.frame(Subject = subjects)
for (band in names(bands)) {
  even_marks[[band]] <- NA_real_
  for (i in seq_along(subjects)) {
    x <- wide[[subjects[i]]]
    in_band <- x[x %in% bands[[band]]]
    if (length(in_band) > 0) even_marks[[band]][i] <- 100 * mean(in_band %% 2 == 0)
  }
}
write_csv(even_marks, "Table_07_even_marks_by_band.csv")

# 11. Plot the marks and explore correlations -----------------------------------

# ggplot() starts a graph. aes() links columns to the axes and colours.
# Each + adds a layer. facet_wrap() draws one panel per subject.
if (!requireNamespace("ggplot2", quietly = TRUE)) {
  stop('The cleaning and summaries are saved. Run install.packages("ggplot2") and try again.')
}
library(ggplot2)

save_figure <- function(plot, filename, width = 7, height = 8) {
  path <- file.path(FIG_DIR, paste0(filename, ".png"))
  ggsave(path, plot = plot, width = width, height = height, dpi = 300, bg = "white")
}

BLUE <- "#0072B2"
AMBER <- "#E69F00"
RED <- "#D55E00"
GREEN <- "#009E73"
GREY <- "#C8C8C8"

theme_paper <- function(base = 11) {
  theme_minimal(base_size = base) +
    theme(panel.grid.minor = element_blank(), strip.text = element_text(face = "bold"),
          legend.position = "bottom", legend.title = element_blank())
}

# A mark could be any whole number from 0 to 100. tabulate() starts at position
# 1, so we add 1 to each mark. Position 1 then counts zeros and 101 counts 100s.
score_grid <- 0:100
distributions <- list()
for (subject in subjects) {
  frequencies <- tabulate(wide[[subject]] + 1L, nbins = 101)
  distributions[[subject]] <- data.frame(
    Subject = subject, Score = score_grid, Percent = 100 * frequencies / N,
    Parity = ifelse(score_grid %% 2 == 0, "Even mark", "Odd mark")
  )
}
mark_pct <- do.call(rbind, distributions)
mark_pct$Subject <- factor(mark_pct$Subject, levels = subjects)

mark_plot <- ggplot(mark_pct, aes(Score, Percent, fill = Parity)) +
  geom_col(width = 0.9) +
  facet_wrap(~ Subject, scales = "free_y", ncol = 2) +
  scale_fill_manual(values = c("Even mark" = BLUE, "Odd mark" = AMBER)) +
  labs(x = "Examination mark (0-100)", y = "Pupils (%)") +
  theme_paper()

if (interactive()) print(mark_plot)
save_figure(mark_plot, "Figure_01_mark_distributions")

# Pearson's correlation measures linear association. A positive value means
# pupils with high marks in one subject tend to score highly in the other.
correlations <- suppressWarnings(cor(wide[subjects]))
write_csv(data.frame(Subject = subjects, correlations), "Figure_02_data_correlations.csv")

# Show each pair once. There are 21 pairs among the seven subjects.
cor_low <- as.data.frame(as.table(correlations))
names(cor_low) <- c("Subject1", "Subject2", "Correlation")
cor_low <- cor_low[match(cor_low$Subject1, subjects) < match(cor_low$Subject2, subjects), ]
cor_low$Subject1 <- factor(cor_low$Subject1, levels = subjects)
cor_low$Subject2 <- factor(cor_low$Subject2, levels = rev(subjects))

if (anyNA(cor_low$Correlation)) {
  message("A correlation is undefined when a subject has no variation or too few scores.")
}
cor_plot <- ggplot(cor_low, aes(Subject1, Subject2, fill = Correlation)) +
  geom_tile(colour = "white", linewidth = 0.5) +
  geom_text(aes(label = sprintf("%.2f", Correlation)), size = 3.6) +
  scale_fill_gradient2(low = RED, mid = "white", high = BLUE, limits = c(-1, 1)) +
  coord_fixed() +
  labs(x = NULL, y = NULL, fill = "Pearson r") +
  theme_paper() +
  theme(axis.text.x = element_text(angle = 40, hjust = 1), legend.title = element_text())
save_figure(cor_plot, "Figure_02_subject_correlations", 5.5, 5)

# 12. Compare two groups at a time ---------------------------------------------

# The order matters. A difference of +3 for Female versus Male means
# the female group averaged three marks more in that subject.
comparisons <- data.frame(
  Variable = c("Gender", "SchoolType", "Residence"),
  Group1 = c("Female", "Private", "Rural"),
  Group2 = c("Male", "Public", "Urban")
)

# Welch's t-test compares means. The Mann-Whitney test compares ranks.
# These are unadjusted comparisons. Neither test accounts for clustering.
# If a group is too small or there is no variation, leave the test blank.
compare_groups <- function(data, subject, variable, first, second) {
  scores <- data[[subject]]
  a <- scores[data[[variable]] == first]
  b <- scores[data[[variable]] == second]
  difference <- mean(a) - mean(b)
  t_value <- t_df <- t_p <- rank_stat <- rank_p <- effect_size <- NA_real_

  if (length(a) >= 2 && length(b) >= 2 && (var(a) > 0 || var(b) > 0)) {
    test <- t.test(a, b)
    t_value <- unname(test$statistic)
    t_df <- unname(test$parameter)
    t_p <- test$p.value

    # Cohen's d expresses the mean gap in units of the pooled SD.
    pooled_variance <- ((length(a) - 1) * var(a) + (length(b) - 1) * var(b)) /
      (length(a) + length(b) - 2)
    effect_size <- difference / sqrt(pooled_variance)
  }
  if (length(a) > 0 && length(b) > 0 && length(unique(c(a, b))) > 1) {
    rank_test <- wilcox.test(a, b, exact = FALSE)
    rank_stat <- unname(rank_test$statistic)
    rank_p <- rank_test$p.value
  }
  data.frame(
    Variable = variable, Subject = subject, Group1 = first, Group2 = second,
    N1 = length(a), N2 = length(b), Mean1 = mean(a), SD1 = sd(a),
    Mean2 = mean(b), SD2 = sd(b), Difference = difference,
    Welch_t = t_value, Welch_df = t_df, Welch_p = t_p,
    MannWhitney_W = rank_stat, MannWhitney_p = rank_p, Cohen_d = effect_size,
    ProbSuperiority = rank_stat / (as.numeric(length(a)) * length(b))
  )
}

group_rows <- list()
for (i in seq_len(nrow(comparisons))) {
  groups <- comparisons[i, ]
  for (subject in subjects) {
    group_rows[[length(group_rows) + 1]] <- compare_groups(
      wide, subject, groups$Variable, groups$Group1, groups$Group2
    )
  }
}

# Seven subjects times three comparisons gives 21 tests of each kind.
# Holm's adjustment reduces the risk of false positives across each set.
group_tests <- do.call(rbind, group_rows)
group_tests$Welch_p_Holm <- p.adjust(group_tests$Welch_p, "holm")
group_tests$MannWhitney_p_Holm <- p.adjust(group_tests$MannWhitney_p, "holm")
write_csv(group_tests, "Table_08_means_SDs_and_tests.csv")

# Keep the precise numbers above and make a shorter table for reading.
mean_sd <- function(avg, spread) {
  ifelse(is.na(avg), "", sprintf("%.2f (%.2f)", avg, spread))
}
format_p <- function(p) {
  ifelse(is.na(p), "", ifelse(p < 0.001, "< .001", sub("^0", "", sprintf("%.3f", p))))
}
formatted <- data.frame(Subject = subjects)
p_columns <- c("p_gender", "p_ownership", "p_residence")
for (i in seq_len(nrow(comparisons))) {
  results <- group_tests[group_tests$Variable == comparisons$Variable[i], ]
  formatted[[comparisons$Group1[i]]] <- mean_sd(results$Mean1, results$SD1)
  formatted[[comparisons$Group2[i]]] <- mean_sd(results$Mean2, results$SD2)
  formatted[[p_columns[i]]] <- format_p(results$Welch_p_Holm)
}
write_csv(formatted, "Table_08_formatted.csv")

# Pause here on a first reading. Can you reproduce the Mathematics mean
# from Table 6 with mean(wide$Mathematics)? How many scores were zero?
# Try sum(long$Score == 0), then check the final line of Table 2.

# 13. Set up the statistical models --------------------------------------------

# Everything in this block runs only for a pilot or the full study.
# This part uses a beta-binomial distribution to describe variation in bounded
# marks. A mark of 72/100 does not imply 100 independent examination questions.
# Each estimate describes an association. The data cannot establish causation.

chosen_model <- "Learning mode finished after the group comparisons"
if (RUN_MODE != "learn") {
  if (!requireNamespace("glmmTMB", quietly = TRUE)) {
    stop('For the models, run install.packages("glmmTMB") in the Console.')
  }
  dir.create(MODEL_DIR, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(MODEL_DIR)) stop("Cannot create the model folder ", MODEL_DIR)

  # Only the full analysis runs the additional models. Pilot simulations
  # use fewer draws for speed. Their intervals are for practice.
  full_study <- RUN_MODE == "full"
  MODELS_TO_FIT <- c("A", "B", "C", "D", "E", "F")
  REFIT_EXISTING <- FALSE      # Use a saved fit if the data and settings match
  THREADS <- 2L               # Use 1L on a machine with limited resources
  MAX_OPT_ITER <- 1200L
  PROFILE_FIXED <- TRUE       # Set FALSE if memory is limited
  RUN_REGION_SENSITIVITY <- full_study
  RUN_REGION_RANDOM <- full_study
  RUN_HALF_SCALE <- full_study
  RUN_SIM_ENVELOPES <- TRUE
  NSIM <- if (full_study) 200L else 20L
  AME_DRAWS <- if (full_study) 500L else 50L
  GH_NODES <- 30L             # Integration points for the population average
  COR_NSIM <- 200L            # Simulated cohorts for the correlation check
  RUN_ADDED_MODELS <- full_study
  RUN_FACTOR_MODEL <- full_study
  ADDED_MODELS <- c(
    "J_common_dispersion", "K_no_Hargeysa", "K2_no_Hargeysa_row_blocks",
    "M_row_blocks", "N1_restored_missing", "N2_restored_implied",
    "P1_suspect_zeros_out", "P2_all_zeros_out", "Q1_conflicts_dropped",
    "Q2_second_ownership"
  )
  if (length(MODELS_TO_FIT) == 0 || !all(MODELS_TO_FIT %in% LETTERS[1:6])) {
    stop("Select model letters A to F and include at least one of B to F.")
  }
  MODELS_TO_FIT <- unique(MODELS_TO_FIT)
  if (!any(MODELS_TO_FIT %in% LETTERS[2:6])) stop("Please include at least one beta-binomial fit.")
  if (any(MODELS_TO_FIT %in% LETTERS[3:6])) {
    for (variable in c("Gender", "SchoolType", "Residence", "Region")) {
      if (length(unique(long[[variable]])) < 2) {
        stop("Models C to F need at least two groups for ", variable, ". Use learn mode.")
      }
    }
  }

  # Progress messages help when a large model takes a long time.

  say <- function(...) {
    cat(format(Sys.time(), "%H:%M:%S"), " | ", ..., "\n", sep = "")
  }

  # 14. Compare the binomial and beta-binomial distributions ---------------------

  # Fit one subject at a time before we account for differences between pupils.
  # mu is the expected fraction of marks earned. phi is a precision parameter.
  # A smaller phi allows more spread. Work on the log scale for stable arithmetic.

  bb_logpmf <- function(y, mu, phi, trials = 100) {
    mu <- pmin(1 - 1e-10, pmax(1e-10, mu))
    phi <- pmax(1e-10, phi)
    lchoose(trials, y) + lbeta(y + mu * phi, trials - y + (1 - mu) * phi) -
      lbeta(mu * phi, (1 - mu) * phi)
  }

  # Each position in p is the probability of one score between 0 and 100.
  # Summarise the same four features we counted in Section 10.
  feature_names <- c("Zero", "Even", "Perfect100", "Below50")

  pmf_features <- function(p) c(Zero = 100 * p[1], Even = 100 * sum(p[score_grid %% 2 == 0]),
    Perfect100 = 100 * p[101], Below50 = 100 * sum(p[score_grid < 50]))

  # Find the parameters that make the observed scores most likely. The optimiser
  # minimises a function, so we give it the negative log-likelihood. Try three
  # starting values for phi and retain the fit with the smallest objective.

  mle_beta_binomial <- function(x) {
    count <- tabulate(x + 1L, nbins = 101L)
    starting_mean <- pmax(1e-5, pmin(1 - 1e-5, mean(x) / 100))

    objective <- function(par) {
      log_probabilities <- bb_logpmf(score_grid, plogis(par[1]), exp(pmax(-17, pmin(17, par[2]))))
      if (!all(is.finite(log_probabilities))) return(1e100)
      -sum(count * log_probabilities)
    }
    attempts <- lapply(c(3, 12, 45),
      function(phi0) stats::optim(c(qlogis(starting_mean), log(phi0)), objective,
      method = "L-BFGS-B", lower = c(-11, -10), upper = c(11, 16), control = list(maxit = 800)))
    best <- attempts[[which.min(vapply(attempts, `[[`, numeric(1), "value"))]]
    list(mu = plogis(best$par[1]), phi = exp(best$par[2]), logLik = -best$value,
      convergence = best$convergence)
  }
  marginal_rows <- list()
  probability_rows <- list()
  heaping_rows <- list()
  for (subject in subjects) {
    x <- wide[[subject]]
    observed <- tabulate(x + 1L, nbins = 101) / length(x)
    bin_mu <- mean(x) / 100
    bb_fit <- mle_beta_binomial(x)
    binomial_p <- stats::dbinom(score_grid, 100, bin_mu)
    beta_binomial_p <- exp(bb_logpmf(score_grid, bb_fit$mu, bb_fit$phi))
    ll_bin <- sum(stats::dbinom(x, 100, bin_mu, log = TRUE))
    marginal_rows[[subject]] <- data.frame(Subject = subject, N = length(x), BinomialMean = bin_mu,
      BetaBinomialMean = bb_fit$mu, Phi = bb_fit$phi, Rho = 1 / (1 + bb_fit$phi),
      BinomialLogLik = ll_bin, BBLogLik = bb_fit$logLik, BinomialAIC = 2 - 2 * ll_bin,
      BBAIC = 4 - 2 * bb_fit$logLik,
        CDF_MaxGap = max(abs(cumsum(observed) - cumsum(beta_binomial_p))),
      OptimizerCode = bb_fit$convergence)
    probability_rows[[subject]] <- data.frame(Subject = subject, Score = score_grid,
      Observed = observed,
      Binomial = binomial_p, BetaBinomial = beta_binomial_p, ECDF = cumsum(observed),
      BinomialCDF = cumsum(binomial_p), BetaBinomialCDF = cumsum(beta_binomial_p))
    heaping_rows[[subject]] <- data.frame(Subject = subject, Feature = feature_names,
      Observed = obs_features(x), MarginalBB = pmf_features(beta_binomial_p), row.names = NULL)
  }
  marginal_tab <- do.call(rbind, marginal_rows)
  prob_tab <- do.call(rbind, probability_rows)
  write_csv(marginal_tab, "Table_09_Binomial_and_BetaBinomial_fits.csv")
  write_csv(prob_tab, "Figure_03_data_marginal_probabilities.csv")
  write_csv(do.call(rbind, heaping_rows), "Table_22_observed_and_implied_percentages.csv")

  # Figure 3 overlays the two fitted distributions on the observed marks.
  prob_tab$Subject <- factor(prob_tab$Subject, levels = subjects)
  fit_lines <- rbind(data.frame(prob_tab[c("Subject", "Score")], P = prob_tab$Binomial,
    Fit = "Binomial"),
    data.frame(prob_tab[c("Subject", "Score")], P = prob_tab$BetaBinomial, Fit = "Beta-Binomial"))
  fit_lines$Fit <- factor(fit_lines$Fit, levels = c("Binomial", "Beta-Binomial"))
  save_figure(ggplot(prob_tab, aes(Score)) +
    geom_col(aes(y = Observed), fill = GREY, width = .9) +
    geom_line(data = fit_lines, aes(y = P, colour = Fit, linetype = Fit), linewidth = .7) +
    facet_wrap(~ Subject, scales = "free_y", ncol = 2) +
    scale_colour_manual(values = c("Binomial" = RED, "Beta-Binomial" = BLUE)) +
    scale_linetype_manual(values = c("Binomial" = "dashed", "Beta-Binomial" = "solid")) +
    labs(x = "Examination mark (0-100)", y = "Probability") + theme_paper(),
  "Figure_03_Binomial_and_BetaBinomial_fits")

  # 15. Compare district means before adjustment ---------------------------------

  # Darker cells show larger average marks. Some districts have few pupils.
  # Keep all district tables and plots private until disclosure checks are complete.
  district_subject <- aggregate(Score ~ DistrictID + Subject, data = long,
    FUN = function(z) c(N = length(z), Mean = mean(z)))
  district_tab <- data.frame(DistrictID = district_subject$DistrictID,
    Subject = district_subject$Subject,
    N = district_subject$Score[, 1], MeanScore = district_subject$Score[, 2])
  write_csv(district_tab, "Figure_06_data_district_subject_means.csv")

  # Figure 6 orders districts by their overall mean.

  place <- function(id) paste0(sub(".*::", "", id), " (", sub("::.*", "", id), ")")
  district_tab$District <- reorder(factor(place(as.character(district_tab$DistrictID))),
    district_tab$MeanScore)
  save_figure(ggplot(district_tab, aes(Subject, District, fill = MeanScore)) +
    geom_tile(colour = "white", linewidth = .3) +
    geom_text(aes(label = sprintf("%.0f", MeanScore), colour = MeanScore > 72),
      size = 2.9, show.legend = FALSE) +
    scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = "black")) +
    scale_fill_gradient(low = "#F7FBFF", high = "#08306B") +
    labs(x = NULL, y = NULL, fill = "Mean mark") + theme_paper() +
    theme(axis.text.x = element_text(angle = 30, hjust = 1), legend.title = element_text()),
    "Figure_06_district_subject_means", 7, 6.5)

  # 16. Build and fit Models A to F ----------------------------------------------

  # cbind(Score, NonScore) pairs each mark with the remaining points.
  # The expression on the right of ~ specifies what can explain the mark.
  # Subject * Gender includes their main effects and a separate gender
  # difference for each subject. The same idea applies to the other two groups.
  #
  # A  Binomial with a separate mean for each subject.
  # B  Same mean model, with beta-binomial dispersion for each subject.
  # C  Add group differences by subject and a fixed effect for region.
  # D  Add a pupil intercept to link a pupil's seven marks.
  # E  Add a district intercept shared by pupils in that district.
  # F  Allow each district to have its own deviation in each subject.
  #
  # update() adds a term to an existing formula. For instance, (1 | PupilID)
  # gives each pupil a random intercept around the overall prediction.
  formula_A <- cbind(Score, NonScore) ~ Subject
  formula_C <- cbind(Score, NonScore) ~ Subject * (Gender + SchoolType + Residence) + Region
  formula_D <- update(formula_C, . ~ . + (1 | PupilID))
  formula_E <- update(formula_D, . ~ . + (1 | DistrictID))
  formula_F <- update(formula_E, . ~ . + (1 | DistrictSubjectID))
  formulas <- list(A = formula_A, B = formula_A, C = formula_C,
    D = formula_D, E = formula_E, F = formula_F)

  # Check the input file, formula and settings before reusing a saved fit.
  # A saved R model can contain the entire dataset. It belongs in PRIVATE_DIR.
  cache_key <- paste(
    input_hash, RUN_MODE, N, SEED, THREADS, MAX_OPT_ITER, PROFILE_FIXED,
    SCHOOL_COLUMN, R.version.string, as.character(packageVersion("glmmTMB")),
    as.character(packageVersion("TMB")), paste(levels(long$Region), collapse = "|"),
    paste(getOption("contrasts"), collapse = "|"), sep = "|"
  )
  control <- glmmTMB::glmmTMBControl(parallel = as.integer(THREADS), profile = PROFILE_FIXED,
    optCtrl = list(iter.max = as.integer(MAX_OPT_ITER), eval.max = as.integer(1.5 * MAX_OPT_ITER)))

  fit_model <- function(stage, label = stage, formula = formulas[[stage]], data = long) {
    fit_path <- file.path(MODEL_DIR, paste0("Model_", label, ".rds"))
    metadata_path <- file.path(MODEL_DIR, paste0("Model_", label, "_meta.rds"))
    signature <- paste(cache_key, stage, paste(deparse(formula), collapse = ""), sep = "|")
    if (!REFIT_EXISTING && file.exists(fit_path) && file.exists(metadata_path)) {
      meta <- tryCatch(readRDS(metadata_path), error = function(e) NULL)
      if (!is.null(meta) && identical(meta$signature, signature)) {
        model <- tryCatch(readRDS(fit_path), error = function(e) NULL)
        if (!is.null(model)) {
          say("Loaded cached Model ", label)
          return(model)
        }
      }
    }
    say("Fitting Model ", label, " on ", nrow(data), " subject records")
    warnings_seen <- character()
    begin <- proc.time()[3]
    # Model A uses an ordinary binomial regression. The other models have
    # one dispersion coefficient per subject through ~ 0 + Subject.
    model <- tryCatch(
      withCallingHandlers({
        if (stage == "A") {
          glm(formula, data = data, family = binomial())
        } else {
          glmmTMB::glmmTMB(
            formula, data = data, family = glmmTMB::betabinomial(link = "logit"),
            dispformula = ~ 0 + Subject, control = control
          )
        }
      }, warning = function(w) {
        warnings_seen <<- c(warnings_seen, conditionMessage(w))
        invokeRestart("muffleWarning")
      }),
      error = function(e) {
        say("Model ", label, " failed. ", conditionMessage(e))
        write_txt(conditionMessage(e), paste0("ERROR_Model_", label, ".txt"))
        NULL
      }
    )
    write_txt(c(paste("Elapsed seconds:", round(proc.time()[3] - begin, 1)),
      if (length(warnings_seen)) c("Warnings:", unique(warnings_seen)) else "Warnings: none"),
      paste0("runtime_Model_", label, ".txt"))
    if (!is.null(model)) {
      saveRDS(model, fit_path)
      saveRDS(list(signature = signature, warnings = unique(warnings_seen)), metadata_path)
      write_txt(capture.output(summary(model)), paste0("Model_", label, "_summary.txt"))
      say("Model ", label, " completed",
        if (length(warnings_seen)) " (see the runtime file for warnings)")
    }
    model
  }

  # An optimiser can return numbers without finding a reliable solution.
  # Check convergence, the curvature of the likelihood and the AIC.

  model_valid <- function(selected_fit) {
    if (is.null(selected_fit)) return(FALSE)
    if (inherits(selected_fit, "glm")) return(isTRUE(selected_fit$converged) && is.finite(
      stats::AIC(selected_fit)))
    convergence_code <- selected_fit$fit$convergence
    length(convergence_code) == 1L && isTRUE(convergence_code == 0L) && isTRUE(
      selected_fit$sdr$pdHess) && is.finite(stats::AIC(selected_fit))
  }

  fit_row <- function(stage, selected_fit) data.frame(Model = stage,
    N = as.integer(stats::nobs(selected_fit)),
    NumParameters = as.integer(attr(stats::logLik(selected_fit), "df")),
      LogLik = as.numeric(stats::logLik(selected_fit)),
    AIC = stats::AIC(selected_fit), BIC = stats::BIC(selected_fit),
    OptimizerCode = if (inherits(selected_fit, "glm")) as.integer(
      !selected_fit$converged) else as.integer(selected_fit$fit$convergence[1]),
    PositiveDefiniteHessian = if (inherits(selected_fit, "glm")) NA else isTRUE(
      selected_fit$sdr$pdHess), ValidFit = model_valid(selected_fit))

  model_fits <- list()
  for (stage in MODELS_TO_FIT) {
    model_fits[[stage]] <- fit_model(stage)
  }
  if (!length(model_fits)) stop("No models were fitted. Review the error files in checks.")

  # Among fits to the same observations, smaller AIC indicates a better
  # trade-off between fit and complexity. Report the baseline A alongside B-F.
  model_table <- do.call(rbind, Map(fit_row, names(model_fits), model_fits))
  valid_aic <- model_table$AIC[model_table$ValidFit]
  model_table$DeltaAIC <- NA_real_
  if (length(valid_aic)) {
    model_table$DeltaAIC <- model_table$AIC - min(valid_aic)
    model_table$DeltaAIC[!model_table$ValidFit] <- NA_real_
  }
  write_csv(model_table, "Table_10_model_sequence.csv")
  print(model_table, row.names = FALSE)

  # A zero variance lies on the boundary of its possible values. We use
  # AIC and BIC to compare these random-intercept models (Self & Liang, 1987).
  # Carry the best eligible beta-binomial fit forward. Later sensitivity
  # comparisons use F as their reference if F passed the checks.
  bb_valid <- model_table[model_table$Model != "A" & model_table$ValidFit, ]
  if (!nrow(bb_valid)) {
    write_txt("No converged Beta-Binomial model. Review runtime files.", "MODEL_NOT_CONVERGED.txt")
    stop("No converged Beta-Binomial model")
  }
  chosen_model <- bb_valid$Model[which.min(bb_valid$AIC)]
  highest <- tail(intersect(c("B", "C", "D", "E", "F"), bb_valid$Model), 1)
  selected_fit <- model_fits[[chosen_model]]
  write_txt(c(paste("Selected model (lowest AIC among converged Beta-Binomial fits):",
    chosen_model),
    paste("Highest-order converged model:", highest),
    if (chosen_model == highest) "These agree." else "The choices differ. Report both."),
  "selected_model_decision.txt")
  say("Selected model: ", chosen_model)
  saveRDS(selected_fit, file.path(MODEL_DIR, "selected_model.rds"))
  has_random_effects <- chosen_model %in% c("D", "E", "F")

  # 17. Estimate subject-specific group differences ------------------------------

  # A contrast compares two groups within one subject. For Mathematics we
  # use the main coefficient. For other subjects add the interaction term.
  # The covariance matrix V lets us find the standard error of this sum.
  # Exponentiating a log odds ratio gives an odds ratio (OR). The odds refer
  # to the expected mark proportion. They do not measure the chance of passing.

  contrast_table <- function(mod) {
    beta <- glmmTMB::fixef(mod)$cond
    V <- stats::vcov(mod)$cond[names(beta), names(beta)]
    out <- list()
    for (subject in subjects) {
      for (effect in c("GenderFemale", "SchoolTypePrivate", "ResidenceRural")) {
        if (!effect %in% names(beta)) stop("Missing coefficient ", effect, ". Check factor levels.")
        weights <- setNames(rep(0, length(beta)), names(beta))
        weights[effect] <- 1
        interaction_name <- paste0("Subject", subject, ":", effect)
        if (interaction_name %in% names(weights)) weights[interaction_name] <- 1
        estimate <- sum(weights * beta)
        se <- sqrt(max(0, drop(t(weights) %*% V %*% weights)))
        out[[length(out) + 1L]] <- data.frame(Subject = subject, Comparison = effect,
          LogOR = estimate, SE = se,
          OR = exp(estimate), Lower95 = exp(estimate - 1.96 * se),
            Upper95 = exp(estimate + 1.96 * se),
          p = 2 * stats::pnorm(-abs(estimate / se)))
      }
    }
    effects_table <- do.call(rbind, out)
    effects_table$p_BH <- stats::p.adjust(effects_table$p, "BH")
    effects_table$p_Holm <- stats::p.adjust(effects_table$p, "holm")
    effects_table
  }
  model_summary <- summary(selected_fit)
  coefficients_table <- model_summary$coefficients$cond
  effects_table <- data.frame(Term = rownames(coefficients_table), coefficients_table,
    check.names = FALSE, row.names = NULL)
  effects_table$OR <- exp(effects_table$Estimate)
  effects_table$OR_Lower95 <- exp(effects_table$Estimate - 1.96 * effects_table[["Std. Error"]])
  effects_table$OR_Upper95 <- exp(effects_table$Estimate + 1.96 * effects_table[["Std. Error"]])
  write_csv(effects_table, "Table_12_fixed_effects.csv")
  dispersion <- model_summary$coefficients$disp
  write_csv(data.frame(Term = rownames(dispersion), LogPhi = dispersion[, 1],
    SE = dispersion[, 2], Phi = exp(dispersion[, 1]),
    Rho = 1 / (1 + exp(dispersion[, 1]))), "dispersion_with_standard_errors.csv", CHECK_DIR)
  if (chosen_model != "B") {
    or_tab <- contrast_table(selected_fit)
  }

  # Table 11 tracks the residual dispersion index for each subject from B to F.

  phi_of <- function(mod) unname(exp(glmmTMB::fixef(mod)$disp[paste0("Subject", subjects)]))
  rho_tab <- data.frame(Subject = subjects)
  for (stage in intersect(c("B", "C", "D", "E", "F"), names(model_fits))) {
    if (model_valid(model_fits[[stage]])) rho_tab[[stage]] <- 1 / (1 + phi_of(model_fits[[stage]]))
  }
  if (all(c("B", "F") %in% names(rho_tab))) {
    rho_tab$Phi_F <- phi_of(model_fits[["F"]])
    rho_tab$Reduction_B_to_F_pct <- 100 * (1 - rho_tab$F / rho_tab$B)
  }
  write_csv(rho_tab, "Table_11_dispersion_across_models.csv")

  # Table 17 compares each region with the first region in levels(long$Region).
  region_rows <- effects_table[grepl("^Region", effects_table$Term), ]
  if (nrow(region_rows)) {
    regions <- sub("^Region", "", region_rows$Term)
    write_csv(data.frame(Region = regions, Districts = vapply(regions,
      function(r) length(unique(wide$District[wide$Region == r])), 0L),
      Pupils = vapply(regions, function(r) sum(wide$Region == r), 0L),
        Estimate = region_rows$Estimate, OR = region_rows$OR,
      OR_Lower95 = region_rows$OR_Lower95, OR_Upper95 = region_rows$OR_Upper95,
        p = region_rows[["Pr(>|z|)"]], row.names = NULL),
    "Table_17_region_effects.csv")
  }

  # 18. Examine variation between pupils and districts ---------------------------

  # Variances are on the logit scale. SharePct divides each variance by
  # the sum of the fitted random-intercept variances. It excludes mark noise.
  # A district mode is its estimated deviation after adjusting for the model terms.
  if (has_random_effects) {
    components <- glmmTMB::VarCorr(selected_fit)$cond
    re_var <- do.call(rbind, lapply(names(components), function(g) data.frame(Group = g,
      Groups = nlevels(long[[g]]), Variance = as.numeric(components[[g]][1, 1]),
        SD = sqrt(as.numeric(components[[g]][1, 1])))))
    re_var$SD_Lower95 <- NA_real_
    re_var$SD_Upper95 <- NA_real_
    intervals <- tryCatch(stats::confint(selected_fit, parm = "theta_", method = "wald"),
      error = function(e) NULL)
    if (!is.null(intervals)) {
      interval_names <- rownames(intervals)
      for (i in seq_len(nrow(re_var))) {
        j <- grep(paste0("\\|", re_var$Group[i], "$"), interval_names)
        if (length(j)) {
          re_var$SD_Lower95[i] <- intervals[j[1], 1]
          re_var$SD_Upper95[i] <- intervals[j[1], 2]
        }
      }
      re_var$Variance_Lower95 <- re_var$SD_Lower95^2
      re_var$Variance_Upper95 <- re_var$SD_Upper95^2
    }
    re_var$SharePct <- 100 * re_var$Variance / sum(re_var$Variance)
    write_csv(re_var, "Table_19_random_intercept_variances.csv")
    random_effects <- as.data.frame(glmmTMB::ranef(selected_fit, condVar = TRUE))
    random_effects <- random_effects[random_effects$component == "cond", ]
    district_effects <- random_effects[random_effects$grpvar == "DistrictID", c("grp",
      "condval", "condsd")]
    if (nrow(district_effects)) {
      names(district_effects) <- c("DistrictID", "Mode", "CondSD")
      district_effects$Pupils <- as.integer(table(wide$Region, wide$District)[cbind(
        sub("::.*", "", district_effects$DistrictID),
          sub(".*::", "", district_effects$DistrictID))])
      district_effects$Lower95 <- district_effects$Mode - 1.96 * district_effects$CondSD
      district_effects$Upper95 <- district_effects$Mode + 1.96 * district_effects$CondSD
      district_effects <- district_effects[order(district_effects$Mode), ]
      write_csv(district_effects, "Table_20_district_deviations.csv")
      # In Figure 7 triangles identify regions with only one district.
      region_of <- sub("::.*", "", as.character(district_effects$DistrictID))
      district_effects$Group <- ifelse(table(region_of)[region_of] == 1L,
        "Only district in its region", "Region has 2+ districts")
      district_effects$Label <- place(as.character(district_effects$DistrictID))
      save_figure(ggplot(district_effects, aes(Mode, reorder(Label, Mode), colour = Group,
        shape = Group)) +
        geom_vline(xintercept = 0, linetype = 2, colour = "grey40") +
        geom_errorbar(aes(xmin = Lower95, xmax = Upper95), width = .35, orientation = "y") +
        geom_point(size = 2.2) +
        scale_colour_manual(values = c("Only district in its region" = RED,
          "Region has 2+ districts" = BLUE)) +
        scale_shape_manual(values = c("Only district in its region" = 17,
          "Region has 2+ districts" = 16)) +
        labs(x = "District effect, logit scale (conditional mode and 95% interval)", y = NULL) +
          theme_paper(),
        "Figure_07_district_deviations", 7, 5.5)
    }
    subject_effects <- random_effects[random_effects$grpvar == "DistrictSubjectID", c("grp",
      "condval", "condsd")]
    if (nrow(subject_effects)) {
      names(subject_effects) <- c("DistrictSubjectID", "Mode", "CondSD")
      subject_effects$DistrictID <- sub("::[^:]+$", "", subject_effects$DistrictSubjectID)
      subject_effects$Subject <- sub(".*::", "", subject_effects$DistrictSubjectID)
      write_csv(subject_effects, "district_by_subject_deviations_with_SD.csv", CHECK_DIR)
      district_wide <- reshape(subject_effects[, c("DistrictID", "Subject", "Mode")],
        idvar = "DistrictID",
        timevar = "Subject", direction = "wide")
      names(district_wide) <- sub("^Mode\\.", "", names(district_wide))
      write_csv(district_wide[, c("DistrictID", intersect(subjects, names(district_wide)))],
        "Table_21_district_by_subject_deviations.csv")
    }
  }

  # 19. Build up the fitted mean one term at a time ------------------------------

  # X holds the predictor columns and beta holds their coefficients.
  # Matrix multiplication (%*%) gives a linear predictor. plogis() converts
  # it to a proportion. Multiply by 100 to return to the mark scale.
  X <- glmmTMB::getME(selected_fit, "X")
  beta <- glmmTMB::fixef(selected_fit)$cond[colnames(X)]
  eta_fixed <- drop(X %*% beta)

  re_term <- function(g) {
    if (!has_random_effects) return(rep(0, nrow(long)))
    r <- glmmTMB::ranef(selected_fit, condVar = FALSE)$cond[[g]]
    if (is.null(r)) return(rep(0, nrow(long)))
    out <- r[as.character(long[[g]]), 1]
    out[is.na(out)] <- 0
    out
  }
  pupil_effect <- re_term("PupilID")
  district_effect <- re_term("DistrictID")
  district_subject_effect <- re_term("DistrictSubjectID")
  eta_cond <- eta_fixed + pupil_effect + district_effect + district_subject_effect
  predicted_link <- stats::predict(selected_fit, type = "link", re.form = NULL)
  if (max(abs(predicted_link - eta_cond)) > 1e-6) warning(
    "Manual linear predictor differs from predict(): check the random-effect labels")
  phi_row <- as.numeric(stats::predict(selected_fit, type = "disp"))
  seq_means <- aggregate(cbind(Observed = long$Score,
    RE0 = 100 * plogis(eta_fixed), PlusPupil = 100 * plogis(eta_fixed + pupil_effect),
    PlusDistrict = 100 * plogis(eta_fixed + pupil_effect + district_effect),
      FullConditional = 100 * plogis(eta_cond)),
    by = list(Subject = long$Subject), FUN = mean)
  seq_means$FullMinusObserved <- seq_means$FullConditional - seq_means$Observed
  write_csv(seq_means, "Table_24_sequential_fitted_means.csv")

  # 20. Check how well the model predicts the distribution of marks --------------

  # The probability mass function (PMF) gives the probability of each mark.
  # Gauss-Hermite quadrature approximates a normal average with a weighted
  # sum. The weights below sum to one.

  gauss_hermite <- function(n) {
    if (n == 1L) return(list(x = 0, w = 1))
    J <- matrix(0, n, n)
    off <- sqrt(seq_len(n - 1))
    J[cbind(1:(n - 1), 2:n)] <- off
    J[cbind(2:n, 1:(n - 1))] <- off
    e <- eigen(J, symmetric = TRUE)
    list(x = e$values, w = e$vectors[1, ]^2)
  }

  # (a) The conditional PMF averages the individual beta-binomial probabilities
  # given all fitted random-effect modes (Figure 10).
  # (b) For a new pupil in a new district, the population PMF integrates the
  # random effects from zero mean. It can differ from the observed mean when large
  # districts have non-zero modes (pupil-weighted modes need not average zero).
  # Integration is by Gauss-Hermite quadrature over the total random-effect
  # variance and the observed covariate profiles, weighted by their frequencies.
  quadrature <- gauss_hermite(GH_NODES)
  total_variance <- if (has_random_effects) sum(re_var$Variance) else 0
  mu_cond <- plogis(eta_cond)
  cond_rows <- list()
  pmf_rows <- list()
  for (subject in subjects) {
    i <- which(long$Subject == subject)
    conditional_p <- vapply(score_grid, function(y) mean(exp(bb_logpmf(y, mu_cond[i], phi_row[i]))),
      numeric(1))
    profiles <- aggregate(list(w = rep(1, length(i))), by = list(eta = round(eta_fixed[i], 10)),
      FUN = sum)
    population_p <- numeric(101)
    for (k in seq_along(quadrature$x)) {
      mu_k <- plogis(profiles$eta + sqrt(total_variance) * quadrature$x[k])
      population_p <- population_p + quadrature$w[k] * vapply(score_grid, function(y)
        sum(profiles$w * exp(bb_logpmf(y, mu_k, phi_row[i][1]))) / sum(profiles$w), numeric(1))
    }
    x <- long$Score[i]
    cond_rows[[subject]] <- data.frame(Subject = subject, Feature = c("Mean", feature_names),
      Observed = c(mean(x), obs_features(x)),
      Conditional = c(sum(score_grid * conditional_p) / sum(conditional_p),
        pmf_features(conditional_p / sum(conditional_p))),
      PopulationMarginal = c(sum(score_grid * population_p) / sum(population_p),
        pmf_features(population_p / sum(population_p))), row.names = NULL)
    pmf_rows[[subject]] <- data.frame(Subject = subject, Score = score_grid,
      Observed = tabulate(x + 1L, 101) / length(x), Conditional = conditional_p,
        PopulationMarginal = population_p)
  }
  cond_tab <- do.call(rbind, cond_rows)
  pmf_full <- do.call(rbind, pmf_rows)
  write_csv(cond_tab, paste0("model_", chosen_model, "_implied_features.csv"), CHECK_DIR)
  write_csv(pmf_full, "Figure_10_data_model_probabilities.csv")

  # Figure 10 compares the marks with their fitted conditional probabilities.
  pmf_full$Subject <- factor(pmf_full$Subject, levels = subjects)
  save_figure(ggplot(pmf_full, aes(Score)) +
    geom_col(aes(y = Observed), fill = GREY, width = .9) +
    geom_line(aes(y = Conditional), colour = BLUE, linewidth = .7) +
    facet_wrap(~ Subject, scales = "free_y", ncol = 2) +
    labs(x = "Examination mark (0-100)", y = "Probability") + theme_paper(),
    paste0("Figure_10_model_", chosen_model, "_probabilities"))

  # 21. Compare observed summaries with simulated cohorts ------------------------

  # An envelope shows the central 95% of a summary across simulated datasets.
  #  * The conditional check redraws responses from Beta-Binomial(mu_ij, phi_s) with the
  #    fitted random-effect modes held fixed. Tests the response distribution for
  #    these pupils in these districts (Table 23 and Figure 8).
  #  * The unconditional check redraws the random effects too. It tests
  #    the model as a data-generating process for new pupils and districts (Figure 9).

  sim_summary <- function(y, sim_id) do.call(rbind, lapply(subjects, function(subject) {
      values <- y[long$Subject == subject]
      data.frame(Sim = sim_id, Subject = subject, Feature = c("Mean", "SD", feature_names),
        Value = c(mean(values), sd(values), obs_features(values)))
    }))

  envelope <- function(simulated, type) {
    intervals <- aggregate(Value ~ Subject + Feature, data = simulated, FUN = function(values)
      c(Lower2.5 = unname(quantile(values, .025)), Median = median(values),
        Upper97.5 = unname(quantile(values, .975))))
    intervals <- data.frame(intervals[, 1:2], intervals$Value)
    observed <- do.call(rbind, lapply(subjects, function(subject) {
        x <- long$Score[long$Subject == subject]
        data.frame(Subject = subject, Feature = c("Mean", "SD", feature_names),
          Observed = c(mean(x), sd(x), obs_features(x)))
      }))
    intervals <- merge(observed, intervals, by = c("Subject", "Feature"))
    intervals$OutsideEnvelope <- intervals$Observed < intervals$Lower2.5 |
      intervals$Observed > intervals$Upper97.5
    intervals$Envelope <- type
    intervals[order(match(intervals$Subject, subjects), intervals$Feature), ]
  }
  if (RUN_SIM_ENVELOPES && inherits(selected_fit, "glmmTMB")) {
    say("Simulating ", NSIM, " conditional and ", NSIM, " unconditional datasets from Model ",
      chosen_model)
    set.seed(SEED + 1L)
    shape1 <- mu_cond * phi_row
    shape2 <- (1 - mu_cond) * phi_row
    conditional_sims <- do.call(rbind, lapply(seq_len(NSIM), function(j)
      sim_summary(stats::rbinom(length(shape1), 100L, stats::rbeta(length(shape1), shape1, shape2)),
        j)))
    unconditional_sims <- list()
    done <- 0L
    while (done < NSIM) {
      k <- min(10L, NSIM - done)
      sims <- stats::simulate(selected_fit, nsim = k, seed = SEED + done)
      for (j in seq_len(k)) {
        y <- sims[[j]]
        y <- if (is.matrix(y)) y[, 1] else y
        unconditional_sims[[done + j]] <- sim_summary(y, done + j)
      }
      done <- done + k
      rm(sims)
      invisible(gc(FALSE))
    }
    intervals <- rbind(envelope(conditional_sims, "Conditional on fitted modes"),
      envelope(do.call(rbind, unconditional_sims), "Unconditional (new random effects)"))
    write_csv(intervals, "Table_23_simulation_envelopes.csv")

    # Figures 8 and 9 compare the observed features with the two envelopes.
    panel <- c(Mean = "Mean mark", SD = "SD of marks", Even = "Even marks (%)",
      Zero = "Zero marks (%)",
      Perfect100 = "Marks of 100 (%)", Below50 = "Marks below 50 (%)")

    envelope_figure <- function(type, filename) {
      d <- intervals[intervals$Envelope == type, ]
      d$Panel <- factor(panel[d$Feature], levels = panel)
      d$Subject <- factor(d$Subject, levels = rev(subjects))
      d$Place <- factor(ifelse(d$OutsideEnvelope, "Outside 95% envelope", "Inside 95% envelope"),
        levels = c("Inside 95% envelope", "Outside 95% envelope"))
      save_figure(ggplot(d, aes(y = Subject)) +
        geom_errorbar(aes(xmin = Lower2.5, xmax = Upper97.5), width = .35, colour = "grey50",
          orientation = "y") +
        geom_point(aes(x = Observed, colour = Place, shape = Place), size = 2.2) +
        facet_wrap(~ Panel, scales = "free_x", ncol = 3) +
        scale_colour_manual(values = c("Inside 95% envelope" = GREEN, "Outside 95% envelope" = RED),
          drop = FALSE) +
        scale_shape_manual(values = c("Inside 95% envelope" = 16, "Outside 95% envelope" = 17),
          drop = FALSE) +
        labs(x = "Observed value (point) and simulated 95% envelope (bar)", y = NULL) +
          theme_paper() +
        theme(panel.spacing.x = unit(1.2, "lines")),
        filename, 7, 5.2)
    }
    envelope_figure("Conditional on fitted modes", "Figure_08_envelopes_fitted_random_effects")
    envelope_figure("Unconditional (new random effects)", "Figure_09_envelopes_new_random_effects")
  }

  # 22. Express adjusted differences in marks ------------------------------------

  # This is an average marginal effect (AME). For example, predict each
  # pupil twice, once with each ownership label, holding other characteristics
  # fixed. Average the differences over pupils. The interval uses draws of
  # the fixed coefficients, holding the fitted random effects fixed.
  #
  # First compute the unadjusted difference for comparison in Table 16.

  raw_diff <- function(data) {
    rows <- list()
    for (i in seq_len(nrow(comparisons))) {
      variable <- comparisons$Variable[i]
      first <- comparisons$Group1[i]
      second <- comparisons$Group2[i]
      means_a <- colMeans(data[data[[variable]] == first, subjects, drop = FALSE])
      means_b <- colMeans(data[data[[variable]] == second, subjects, drop = FALSE])
      rows[[i]] <- data.frame(Comparison = paste0(variable, first), Subject = subjects,
        Unadjusted = unname(means_a - means_b))
    }
    do.call(rbind, rows)
  }

  group_effects <- c("GenderFemale", "SchoolTypePrivate", "ResidenceRural")

  ame_table <- function(mod, data, ndraw = 0L) {
    X <- as.matrix(glmmTMB::getME(mod, "X"))
    estimates <- glmmTMB::fixef(mod)$cond[colnames(X)]
    random_part <- as.numeric(stats::predict(mod, type = "link", re.form = NULL)) -
      drop(X %*% estimates)
    draws <- matrix(estimates, ncol = 1)
    if (ndraw > 0L) {
      L <- t(chol(stats::vcov(mod)$cond[colnames(X), colnames(X)] + diag(1e-12, ncol(X))))
      draws <- cbind(draws, estimates + L %*% matrix(stats::rnorm(ncol(X) * ndraw), ncol(X)))
    }
    out <- list()
    for (effect in group_effects) {
      for (subject in subjects) {
        i <- which(data$Subject == subject)
        X0 <- X1 <- X[i, , drop = FALSE]
        X0[, effect] <- 0
        X1[, effect] <- 1
        interaction_name <- paste0("Subject", subject, ":", effect)
        if (interaction_name %in% colnames(X)) {
          X0[, interaction_name] <- 0
          X1[, interaction_name] <- 1
        }
        gaps <- colMeans(100 * (plogis(X1 %*% draws + random_part[i]) -
          plogis(X0 %*% draws + random_part[i])))
        out[[length(out) + 1L]] <- data.frame(Subject = subject, Comparison = effect, AME = gaps[1],
          AME_Lower95 = if (ndraw) unname(quantile(gaps[-1], .025)) else NA_real_,
          AME_Upper95 = if (ndraw) unname(quantile(gaps[-1], .975)) else NA_real_)
      }
    }
    do.call(rbind, out)
  }

  if (chosen_model != "B") {
    ame <- ame_table(selected_fit, long, AME_DRAWS)

    # Tables 13 to 15 report odds ratios and differences in marks.
    adjusted <- merge(or_tab, setNames(ame, c("Subject", "Comparison", "AME_marks",
      "AME_Lower95", "AME_Upper95")),
      by = c("Subject", "Comparison"))
    adjusted <- adjusted[order(match(adjusted$Comparison,
      c("GenderFemale", "SchoolTypePrivate", "ResidenceRural")),
      match(adjusted$Subject, subjects)), ]
    write_csv(adjusted, "Tables_13_to_15_adjusted_contrasts.csv")

    # Table 16 places the unadjusted and adjusted differences side by side.
    write_csv(merge(raw_diff(wide), adjusted[c("Subject", "Comparison", "AME_marks")],
      by = c("Comparison", "Subject"), sort = FALSE), "Table_16_unadjusted_and_adjusted.csv")

    # Figures 4 and 5
    adjusted$Panel <- factor(adjusted$Comparison, levels = c("GenderFemale",
      "SchoolTypePrivate", "ResidenceRural"),
      labels = c("Female vs male", "Private vs public", "Rural vs urban"))

    contrast_figure <- function(x, lo, hi, ref, xlab, scales, filename) {
      d <- data.frame(adjusted[c("Subject", "Panel")], x = adjusted[[x]], lo = adjusted[[lo]],
        hi = adjusted[[hi]])
      p <- ggplot(d, aes(x, factor(Subject, levels = rev(subjects)))) +
        geom_vline(xintercept = ref, linetype = 2, colour = "grey40") +
        geom_errorbar(aes(xmin = lo, xmax = hi), width = .3, colour = BLUE, orientation = "y") +
        geom_point(colour = BLUE, size = 2.2) + facet_wrap(~ Panel, scales = scales) +
        labs(x = xlab, y = NULL) + theme_paper() + theme(panel.spacing.x = unit(1, "lines"))
      if (ref == 1) p <- p + scale_x_log10(breaks = scales_breaks)
      save_figure(p, filename, 7, 3.6)
    }

    scales_breaks <- function(lim) {
      estimates <- pretty(lim, 4)
      estimates[estimates > 0]
    }
    contrast_figure("AME_marks", "AME_Lower95", "AME_Upper95", 0,
      "Difference in expected mark (95% interval)",
      "fixed", "Figure_04_differences_in_marks")
    contrast_figure("OR", "Lower95", "Upper95", 1,
      "Adjusted odds ratio, log scale (95% Wald interval)",
      "free_x", "Figure_05_odds_ratios")
  }

  # 23. Check sensitivity to geography and the scoring scale ---------------------

  # G removes region, H treats region as random and I halves the marks.
  # A separate school intercept is possible only when a school ID is available.
  # Use F as the reference here even when another model has the lowest AIC.
  sens_fits <- list()
  alternatives <- list()
  base_f <- formulas$F
  if (RUN_REGION_SENSITIVITY) alternatives$G_no_region <- update(base_f, . ~ . - Region)
  if (RUN_REGION_RANDOM) alternatives$H_region_random <- update(base_f, . ~ . - Region +
    (1 | Region))
  if (RUN_HALF_SCALE) alternatives$I_half_scale <- update(base_f, cbind(Score2, NonScore2) ~ .)
  if (full_study && HAS_SCHOOL) alternatives$S_school <- update(base_f, . ~ . + (1 | School))
  if (length(alternatives) && "F" %in% names(model_fits) && model_valid(model_fits[["F"]])) {
    sens_fits <- Filter(Negate(is.null), setNames(lapply(names(alternatives), function(model_name)
      fit_model("F", label = model_name, formula = alternatives[[model_name]])),
        names(alternatives)))
    if (length(sens_fits)) {
      fit_summary <- do.call(rbind, Map(fit_row, names(sens_fits), sens_fits))
      fit_summary <- rbind(fit_row("F", model_fits[["F"]]), fit_summary)
      fit_summary$Note <- ifelse(fit_summary$Model == "I_half_scale",
        "Different response scale: AIC not comparable", "")
      fit_summary$Note[fit_summary$N != nrow(long)] <-
        "Different records. AIC comparison unavailable."
      write_csv(fit_summary, "Table_18_sensitivity_fit.csv")
      all_or <- do.call(rbind, lapply(c("F", names(sens_fits)), function(model_name) {
          fit <- if (model_name == "F") model_fits[["F"]] else sens_fits[[model_name]]
          if (!model_valid(fit)) return(NULL)
          data.frame(Model = model_name,
            contrast_table(fit)[, c("Subject", "Comparison", "OR", "Lower95", "Upper95")])
        }))
      write_csv(all_or, "sensitivity_G_H_I_odds_ratios.csv", CHECK_DIR)
      all_vc <- do.call(rbind, lapply(c("F", names(sens_fits)), function(model_name) {
          fit <- if (model_name == "F") model_fits[["F"]] else sens_fits[[model_name]]
          v <- glmmTMB::VarCorr(fit)$cond
          data.frame(Model = model_name, Group = names(v),
            Variance = vapply(v, function(a) as.numeric(a[1, 1]), 0))
        }))
      write_csv(all_vc, "Table_18_sensitivity_variances.csv")
    }
  }

  # 24. Prepare the additional checks for Model F --------------------------------

  # These comparisons ask how much the answer changes when we alter one
  # assumption. A few use the order of rows in the original study workbook.
  # Sorting that workbook would change the question being tested.
  #
  # J       Use one dispersion parameter for all subjects.
  # K, K2   Omit Hargeysa, with and without row blocks.
  # L       Let the shared pupil factor affect each subject differently.
  # M       Add random effects for consecutive blocks of similar records.
  # N1, N2  Explore two ways of including selected excluded records.
  # P1, P2  Omit flagged zeros or all zeros in the sensitivity analysis.
  # Q1, Q2  Drop conflicting ownership records or use the second field.
  #
  # F supplies the starting estimates. Each model is saved before the next fit.
  if (RUN_ADDED_MODELS && !model_valid(model_fits[["F"]])) {
    warning("The additional checks require a valid Model F. Review Table 10.")
  }
  if (RUN_ADDED_MODELS && "F" %in% names(model_fits) && model_valid(model_fits[["F"]])) {
    sentences <- character()

    tell <- function(tag, ...) {
      txt <- paste0("[", tag, "] ", paste0(...))
      say(txt)
      sentences <<- c(sentences, txt)
      writeLines(sentences, file.path(CHECK_DIR, "key_results.txt"), useBytes = TRUE)
    }
    model_F <- model_fits[["F"]]

    num <- function(x, d = 1) formatC(x, format = "f", digits = d, big.mark = ",")

    sgn <- function(x, d = 2) paste0(ifelse(x < 0, "-", "+"), num(abs(x), d))

    ptxt <- function(p) ifelse(p < .001, "p < .001",
      paste0("p = ", sub("^0", "", formatC(p, format = "f", digits = 3))))

    # Start each variant at the Model F estimates where the parameters match.

    par_of <- function(mod, what) unname(mod$fit$parfull[names(mod$fit$parfull) %in% what])

    fit_variant <- function(label, formula = formulas$F, data = long, disp = ~ 0 + Subject,
      start = NULL,
      ctrl = control) {
      f <- file.path(MODEL_DIR, paste0("Model_", label, ".rds"))
      vars <- intersect(c("Subject", "Gender", "SchoolType", "Residence", "Region", "DistrictID"),
        names(data))
      key <- sum(vapply(data[vars], function(v) sum(as.numeric(as.integer(v)) *
        (seq_len(nrow(data)) %% 997)), 0))
      signature <- paste(cache_key, nrow(data), sum(data$Score), key,
        sum(data$Score * (seq_len(nrow(data)) %% 9973)), paste(deparse(formula), collapse = ""),
        paste(deparse(disp), collapse = ""), as.character(utils::packageVersion("glmmTMB")),
          sep = "|")
      if (!REFIT_EXISTING && file.exists(f)) {
        cached <- tryCatch(readRDS(f), error = function(e) NULL)
        if (!is.null(cached) && identical(cached[["sig"]], signature)) {
          say("Loaded cached Model ", label)
          return(cached$model)
        }
      }
      dispersion_name <- if (any(names(model_F$fit$parfull) == "betadisp")) "betadisp" else "betad"
      starts <- list(beta = par_of(model_F, "beta"), theta = par_of(model_F, "theta"))
      starts[[dispersion_name]] <- par_of(model_F, dispersion_name)
      if (!is.null(start)) starts[names(start)] <- start
      if (length(starts[[dispersion_name]]) != ncol(stats::model.matrix(disp,
        data))) starts[[dispersion_name]] <- NULL
      nb <- qr(stats::model.matrix(fixed_part(formula), data[!duplicated(data[vars]), ]))$rank
      if (length(starts$beta) != nb) starts$beta <- NULL
      say("Fitting Model ", label, " on ", nrow(data), " subject records")
      warnings_seen <- character()
      t0 <- proc.time()[3]

      run <- function(s) tryCatch(withCallingHandlers(
        glmmTMB::glmmTMB(formula, data = data, family = glmmTMB::betabinomial(link = "logit"),
        dispformula = disp, control = ctrl, start = s),
        warning = function(w) {
          warnings_seen <<- c(warnings_seen, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
        error = function(e) {
          warnings_seen <<- c(warnings_seen, paste("ERROR:", conditionMessage(e)))
          NULL
        })
      mod <- run(starts)
      if (!model_valid(mod)) {
        say("  retrying ", label, " from default starting values")
        mod2 <- run(NULL)
        if (model_valid(mod2) || is.null(mod)) mod <- mod2
      }
      writeLines(c(paste("Elapsed seconds:", round(proc.time()[3] - t0, 1)),
        paste("Valid fit:", model_valid(mod)),
        if (length(warnings_seen)) unique(warnings_seen) else "Warnings: none"),
          file.path(CHECK_DIR, paste0("runtime_Model_", label, ".txt")))
      if (!is.null(mod)) saveRDS(list(sig = signature, model = mod), f)
      say("  ", label, " finished in ", round((proc.time()[3] - t0) / 60, 1),
        " min. Valid fit = ", model_valid(mod))
      mod
    }
    # Keep only fixed effects to check the number of starting coefficients.

    fixed_part <- function(f) {
      tl <- attr(stats::terms(f), "term.labels")
      stats::reformulate(tl[!grepl("|", tl, fixed = TRUE)])
    }

    var_table <- function(mod) vapply(glmmTMB::VarCorr(mod)$cond,
      function(a) mean(diag(as.matrix(a))), 0)

    disagreements <- group_tests[(group_tests$Welch_p_Holm < .05) != (
      group_tests$MannWhitney_p_Holm < .05), ]
    tell("Table 8", sum(group_tests$Welch_p_Holm < .05),
      " of 21 differences are significant by the Holm-adjusted Welch t-test and ",
      sum(group_tests$MannWhitney_p_Holm < .05),
        " by the Mann-Whitney U test. The tests disagree for ", nrow(disagreements), " (",
      if (nrow(disagreements)) paste(disagreements$Subject, disagreements$Group1,
        collapse = ", ") else "none", "). |Cohen's d| ranges from ",
      num(min(abs(group_tests$Cohen_d)), 2), " to ", num(max(abs(group_tests$Cohen_d)), 2), ".")

    # 25. Compare geographical variance in Models F, G and H -----------------------

    # The variance ratio compares subject-specific district differences with
    # the overall differences between districts. A ratio of two would mean
    # twice as much variance in the district-by-subject term.
    geo <- list(F = model_F)
    for (model_name in intersect(c("G_no_region", "H_region_random"), names(sens_fits))) {
      if (model_valid(sens_fits[[model_name]])) geo[[substr(model_name, 1, 1)]] <-
        sens_fits[[model_name]]
    }

    # delta-method interval for var(district x subject) / var(district)
    ratio_row <- function(model_name, mod) {
      V <- mod$sdr$cov.fixed
      k <- which(rownames(V) == "theta")
      log_sd <- mod$sdr$par.fixed[k]
      terms_re <- names(glmmTMB::VarCorr(mod)$cond)
      subject_index <- match("DistrictSubjectID", terms_re)
      district_index <- match("DistrictID", terms_re)
      lr <- unname(2 * (log_sd[subject_index] - log_sd[district_index]))
      d <- rep(0, length(k))
      d[subject_index] <- 2
      d[district_index] <- -2
      standard_error <- sqrt(drop(d %*% V[k, k] %*% d))
      v <- exp(2 * log_sd)
      region_variance <- if ("Region" %in% terms_re) unname(
        v[match("Region", terms_re)]) else NA_real_
      data.frame(Model = model_name, k = attr(logLik(mod), "df"), LogLik = as.numeric(logLik(mod)),
        AIC = AIC(mod), BIC = BIC(mod),
        PupilVar = unname(v[match("PupilID", terms_re)]), DistrictVar = unname(v[district_index]),
        DistrictVar_L = unname(exp(2 * (log_sd[district_index] - 1.96 *
          sqrt(V[k[district_index], k[district_index]])))),
        DistrictVar_U = unname(exp(2 * (log_sd[district_index] + 1.96 *
          sqrt(V[k[district_index], k[district_index]])))),
        DistrictSubjectVar = unname(v[subject_index]),
        DistrictSubjectVar_L = unname(exp(2 * (log_sd[subject_index] - 1.96 *
          sqrt(V[k[subject_index], k[subject_index]])))),
        DistrictSubjectVar_U = unname(exp(2 * (log_sd[subject_index] + 1.96 *
          sqrt(V[k[subject_index], k[subject_index]])))), RegionVar = region_variance,
        Ratio = exp(lr), Ratio_L = exp(lr - 1.96 * standard_error),
          Ratio_U = exp(lr + 1.96 * standard_error),
        SubjectSpecificShareOfGeography = unname(v[subject_index] / (v[subject_index] +
          v[district_index] + ifelse(is.na(region_variance), 0, region_variance))))
    }
    geo_tab <- do.call(rbind, Map(ratio_row, names(geo), geo))
    write_csv(geo_tab, "Table_18_variance_ratio_F_G_H.csv")
    if ("G" %in% names(geo)) {
      lr <- 2 * (geo_tab["F", "LogLik"] - geo_tab["G", "LogLik"])
      ddf <- geo_tab["F", "k"] - geo_tab["G", "k"]
      tell("Models F, G, H", "Joint test of the region fixed effects (F against G): chi-square = ",
        num(lr, 1), " on ", ddf,
        " df, ", ptxt(pchisq(lr, ddf, lower.tail = FALSE)),
          ". Ratio of district-by-subject to district variance: ",
        paste0(geo_tab$Model, " ", num(geo_tab$Ratio, 2), " (95% CI ", num(geo_tab$Ratio_L, 2),
          " to ",
        num(geo_tab$Ratio_U, 2), ")", collapse = ", "), ".")
    }

    # 26. Explore the implications of school clustering ----------------------------

    # These scenarios multiply the standard error by sqrt(1 + (m - 1) * ICC),
    # where m is pupils per school and ICC is an assumed correlation within
    # schools. BreakEven is the standard error multiplier at which the 95%
    # interval would just reach an odds ratio of 1.
    ctF <- contrast_table(model_F)
    school_contrasts <- ctF[ctF$Comparison %in% c("SchoolTypePrivate", "ResidenceRural"), ]
    school_contrasts$BreakEven <- abs(school_contrasts$LogOR) / (1.96 * school_contrasts$SE)
    for (icc in c(.10, .23)) {
      for (school_size in c(20, 40, 80)) {
        multiplier <- sqrt(1 + (school_size - 1) * icc)
        school_contrasts[[sprintf("CI_icc%02.0f_m%d", 100 * icc, school_size)]] <-
          sprintf("%.3f [%.3f, %.3f]", school_contrasts$OR,
          exp(school_contrasts$LogOR - 1.96 * multiplier * school_contrasts$SE),
            exp(school_contrasts$LogOR + 1.96 * multiplier * school_contrasts$SE))
      }
    }
    write_csv(school_contrasts, "school_clustering_allowance.csv", CHECK_DIR)

    # 27. Average effects for new pupils and districts -----------------------------

    # Average over the observed group profiles and integrate over new pupil,
    # district and district-by-subject effects. Draws come from the joint covariance
    # of the fixed effects and the variance parameters.
    XF <- as.matrix(glmmTMB::getME(model_F, "X"))
    VV <- model_F$sdr$cov.fixed
    ib <- which(rownames(VV) == "beta")
    it <- which(rownames(VV) == "theta")
    est <- c(unname(glmmTMB::fixef(model_F)$cond),
      unname(model_F$sdr$par.fixed[names(model_F$sdr$par.fixed) == "theta"]))
    Vj <- VV[c(ib, it), c(ib, it)]
    Dj <- cbind(est, est + t(chol(Vj + diag(1e-12, nrow(Vj)))) %*% matrix(
      rnorm(nrow(Vj) * AME_DRAWS), nrow(Vj)))
    Bj <- Dj[seq_along(ib), , drop = FALSE]
    tauj <- sqrt(colSums(exp(2 * Dj[-seq_along(ib), , drop = FALSE])))
    quadrature <- gauss_hermite(15L)
    population_effects <- list()
    for (effect in group_effects) {
      for (subject in subjects) {
        i <- which(long$Subject == subject)
        profiles <- XF[i, , drop = FALSE]
        profile_key <- do.call(paste, as.data.frame(profiles))
        unique_profile <- !duplicated(profile_key)
        weights <- as.numeric(table(factor(profile_key, levels = profile_key[unique_profile])))
        X0 <- X1 <- profiles[unique_profile, , drop = FALSE]
        X0[, effect] <- 0
        X1[, effect] <- 1
        interaction_name <- paste0("Subject", subject, ":", effect)
        if (interaction_name %in% colnames(XF)) {
          X0[, interaction_name] <- 0
          X1[, interaction_name] <- 1
        }
        e0 <- X0 %*% Bj
        e1 <- X1 %*% Bj
        gaps <- numeric(ncol(Bj))
        for (q in seq_along(quadrature$x)) {
          shift <- rep(tauj * quadrature$x[q], each = nrow(e0))
          gaps <- gaps + quadrature$w[q] * colSums(weights * 100 * (plogis(e1 + shift) -
            plogis(e0 + shift))) / sum(weights)
        }
        population_effects[[length(population_effects) + 1L]] <- data.frame(Subject = subject,
          Comparison = effect, PopulationAME = gaps[1],
          Pop_Lower95 = unname(quantile(gaps[-1], .025)),
            Pop_Upper95 = unname(quantile(gaps[-1], .975)))
      }
    }
    population_effects <- do.call(rbind, population_effects)
    ameF <- ame_table(model_F, long, AME_DRAWS)
    population_effects <- merge(ameF, population_effects, by = c("Comparison", "Subject"),
      sort = FALSE)
    write_csv(population_effects, "Table_A5_effects_for_new_pupils.csv")
    tell("Table A5", "Largest absolute gap between the cohort and population-averaged effects: ",
      num(max(abs(population_effects$AME - population_effects$PopulationAME)), 2),
        " marks. The signs agree in ",
      sum(sign(population_effects$AME) == sign(population_effects$PopulationAME)),
        " of 21 contrasts.")

    # 28. Compare observed and simulated correlations ------------------------------

    # Keep fitted district effects and draw new pupil effects. Compare the
    # correlations across all pairs of subjects with the observed correlations.

    re_ds_only <- function(mod) {
      # We need only the district modes. Skipping the variances saves time.
      r <- glmmTMB::ranef(mod, condVar = FALSE)$cond
      r$DistrictID[as.character(long$DistrictID), 1] +
        r$DistrictSubjectID[as.character(long$DistrictSubjectID), 1]
    }
    pairs <- which(upper.tri(diag(7)), arr.ind = TRUE)

    implied_cor <- function(mod, nsim = COR_NSIM) {  # new pupil effects, fitted district modes held
      X <- as.matrix(glmmTMB::getME(mod, "X"))
      linear_predictor <- matrix(drop(X %*% glmmTMB::fixef(mod)$cond[colnames(X)]) +
        re_ds_only(mod), N, 7)
      precision <- matrix(as.numeric(stats::predict(mod, type = "disp")), N, 7)
      pupil_covariance <- as.matrix(glmmTMB::VarCorr(mod)$cond$PupilID)
      pupil_covariance <- matrix(as.numeric(pupil_covariance), nrow(pupil_covariance))
      # one shared intercept
      if (nrow(pupil_covariance) == 1L) pupil_covariance <- matrix(pupil_covariance, 7, 7)
      ev <- eigen((pupil_covariance + t(pupil_covariance)) / 2, symmetric = TRUE)
      square_root <- ev$vectors %*% diag(sqrt(pmax(ev$values, 0)))
      replicate(nsim, {
          mu <- plogis(linear_predictor + matrix(rnorm(N * 7), N) %*% t(square_root))
          y <- matrix(rbinom(N * 7, 100L, rbeta(N * 7, mu * precision, (1 - mu) * precision)), N)
          cor(y)[pairs]
        })
    }
    stopifnot(identical(as.character(long$Subject), rep(subjects, each = N)))
    set.seed(SEED + 5L)
    observed <- cor(as.matrix(wide[subjects]))[pairs]
    simF <- implied_cor(model_F)
    pair_results <- data.frame(Subject1 = subjects[pairs[, 1]], Subject2 = subjects[pairs[, 2]],
      Observed = observed,
      ImpliedF = rowMeans(simF), F_Lower95 = apply(simF, 1, quantile, .025),
        F_Upper95 = apply(simF, 1, quantile, .975))
    pair_results$ResidualF <- pair_results$Observed - pair_results$ImpliedF
    fL <- cbind(Score, NonScore) ~ Subject * (Gender + SchoolType + Residence) + Region +
      rr(0 + Subject | PupilID, d = 1) + (1 | DistrictID) + (1 | DistrictSubjectID)
    theta_F <- par_of(model_F, "theta")
    write_csv(pair_results, "Figure_A1_data_correlations.csv")
    plot_rows <- rbind(data.frame(pair_results[1:2], r = pair_results$Observed, Panel = "Observed"),
      data.frame(pair_results[1:2], r = pair_results$ImpliedF, Panel = "Implied by Model F"),
      data.frame(pair_results[1:2], r = pair_results$ResidualF, Panel = "Observed minus implied"))
    plot_rows$Panel <- factor(plot_rows$Panel, levels = unique(plot_rows$Panel))
    plot_rows$Subject1 <- factor(plot_rows$Subject1, levels = subjects)
    plot_rows$Subject2 <- factor(plot_rows$Subject2, levels = rev(subjects))
    save_figure(ggplot(plot_rows, aes(Subject1, Subject2, fill = r)) +
      geom_tile(colour = "white", linewidth = .6) +
      geom_text(aes(label = sprintf("%.2f", r)), size = 2.6) + facet_wrap(~ Panel) +
      scale_fill_gradient2(low = "#C06B44", mid = "white", high = "#2563EB", limits = c(-1, 1)) +
      coord_fixed() + theme_paper() + labs(x = NULL, y = NULL, fill = "Correlation") +
      theme(axis.text.x = element_text(angle = 45, hjust = 1), legend.title = element_text()),
      "Figure_A1_observed_and_implied_correlations", 10, 4.6)

    # 29. Prepare the alternative datasets -----------------------------------------

    # Link the long table back to the row order before cleaning. These flags
    # define hypothetical checks. Only the main analysis determines eligibility.
    source_index <- match(as.character(long$PupilID), regular$PupilID)
    long$SourceRow <- regular$SourceExcelRow[source_index]

    refresh <- function(d) {
      d <- droplevels(d)
      d$DistrictID <- interaction(d$Region, sub(".*::", "", as.character(d$DistrictID)),
        sep = "::", drop = TRUE)
      d$DistrictSubjectID <- interaction(d$DistrictID, d$Subject, sep = "::", drop = TRUE)
      d
    }

    # P1 flags a zero next to a zero in the same subject or just above a 1
    # on a row with a mismatched total. P2 removes every zero. A pattern in
    # adjacent rows cannot tell us whether an individual mark is incorrect.
    score_matrix <- as.matrix(raw[subjects])
    row_count <- nrow(score_matrix)
    is_primary <- !is.na(raw$SchoolTrack) & raw$SchoolTrack == "Primary"
    total_mismatch <- raw$ResultStatus == "Review: total mismatch"
    above <- rbind(NA, score_matrix[-row_count, ])
    below <- rbind(score_matrix[-1, ], NA)
    mismatch_below <- c(total_mismatch[-1], FALSE)
    flagged_zero <- score_matrix == 0 & ((!is.na(above) & above == 0) |
      (!is.na(below) & below == 0) | (!is.na(below) & below == 1 & mismatch_below))
    flagged_zero[is.na(flagged_zero) | !is_primary] <- FALSE
    long$ZeroSuspect <- flagged_zero[cbind(long$SourceRow - 1L, as.integer(long$Subject))]

    # N1 and N2 look for a mark equal to the gap between the two totals.
    # If several marks match, prefer one that follows a one-point increment.
    # N1 omits the candidate mark. N2 substitutes the value implied by the
    # reported total. Neither scenario changes the original pupil data.
    mismatch_rows <- which(total_mismatch & is_primary)
    candidate_subjects <- vapply(mismatch_rows, function(r) {
        matches <- which(score_matrix[r, ] == raw$TotalDifference[r])
        increments <- integer()
        if (r > 1L) {
          previous <- score_matrix[r - 1L, matches]
          increments <- matches[!is.na(previous) & previous == score_matrix[r, matches] - 1L]
        }
        if (length(increments) > 0) return(increments[1])
        if (length(matches) > 0) return(matches[1])
        NA_integer_
      }, 0L)
    restore_rows <- c(mismatch_rows, which(is_primary & raw$ResultStatus == "Verified" &
      raw$InvalidCovariate))
    flagged_subject <- c(candidate_subjects, rep(NA_integer_, length(restore_rows) -
      length(mismatch_rows)))
    can_restore <- !is.na(raw$Gender[restore_rows]) & !is.na(raw$SchoolType[restore_rows]) &
      !is.na(raw$Residence[restore_rows]) & !is.na(raw$RegionClean[restore_rows]) &
      !(total_mismatch[restore_rows] & is.na(flagged_subject))
    restore_rows <- restore_rows[can_restore]
    flagged_subject <- flagged_subject[can_restore]
    # Compare the remaining six marks with the same subjects for retained pupils.
    if (any(!is.na(flagged_subject))) {
      flagged <- which(!is.na(flagged_subject))
      seven_means <- rowMeans(score_matrix[restore_rows[flagged], , drop = FALSE])
      six_means <- vapply(flagged,
        function(i) mean(score_matrix[restore_rows[i], -flagged_subject[i]]), 0)
      reference_means <- vapply(flagged,
        function(i) mean(colMeans(wide[subjects])[-flagged_subject[i]]), 0)
      tell("Excluded records", length(flagged), " flagged records. Mean of the candidate marks ",
        num(mean(score_matrix[cbind(restore_rows[flagged], flagged_subject[flagged])]), 1),
        ". Mean of all seven marks ", num(mean(seven_means), 2),
          ". Mean of the six remaining marks ", num(mean(six_means), 2),
        " against ", num(mean(reference_means), 2), " for the same subjects among retained pupils.")
    }
    extra_rows <- do.call(rbind, lapply(seq_along(subjects), function(j) data.frame(
      PupilID = raw$PupilID[restore_rows], Gender = raw$Gender[restore_rows],
        SchoolType = raw$SchoolType[restore_rows], Residence = raw$Residence[restore_rows],
      District = ifelse(is.na(raw$DistrictClean[restore_rows]), "Unrecorded",
        raw$DistrictClean[restore_rows]), Region = raw$RegionClean[restore_rows],
      Subject = rep(subjects[j], length(restore_rows)), Score = score_matrix[restore_rows, j],
        Flagged = !is.na(flagged_subject) & flagged_subject == j,
          Diff = raw$TotalDifference[restore_rows])))

    restore <- function(implied) {
      if (!length(restore_rows)) return(long)
      a <- extra_rows
      if (implied) {
        a$Score[a$Flagged] <- a$Score[a$Flagged] - a$Diff[a$Flagged]
      } else {
        a <- a[!a$Flagged, ]
      }
      a$NonScore <- 100L - as.integer(a$Score)
      a$Score <- as.integer(a$Score)
      v <- c("PupilID", "Gender", "SchoolType", "Residence", "Region", "Subject",
        "Score", "NonScore")
      d <- rbind(data.frame(lapply(long[v], function(x) if (is.factor(x)) as.character(x) else x),
        DistrictID = as.character(long$DistrictID)),
        data.frame(a[v], DistrictID = paste(a$Region, a$District, sep = "::")))
      d$Subject <- factor(d$Subject, levels = subjects)
      d$Gender <- factor(d$Gender, levels = levels(long$Gender))
      d$SchoolType <- factor(d$SchoolType, levels = levels(long$SchoolType))
      d$Residence <- factor(d$Residence, levels = levels(long$Residence))
      d$Region <- factor(d$Region, levels = levels(long$Region))
      d$PupilID <- factor(d$PupilID)
      d$DistrictID <- factor(d$DistrictID)
      d$DistrictSubjectID <- interaction(d$DistrictID, d$Subject, sep = "::", drop = TRUE)
      d
    }
    second_code <- if ("OwnershipTwo" %in% names(regular)) tolower(
      regular$OwnershipTwo[source_index]) else rep(NA, nrow(long))

    # The workbook uses the spelling "Goverment". Q2 keeps the original
    # category for NGO schools and unrecognised second-field entries.
    second_owner <- ifelse(second_code %in% "private", "Private",
      ifelse(second_code %in% c("goverment", "government", "public"), "Public", NA))
    conflict <- !is.na(second_owner) & second_owner != as.character(long$SchoolType)
    sensitivity_counts <- data.frame(Item = c("Excluded records restored in N1 and N2",
      "  of which flagged by the total check",
      "Suspected zeros set to missing in P1", "All zeros set to missing in P2",
      "Records with conflicting ownership dropped in Q1",
        "Records with no second ownership value or NGO (first field kept in Q2)"),
      Count = c(length(restore_rows), sum(!is.na(flagged_subject)), sum(long$ZeroSuspect),
        sum(long$Score == 0),
      sum(conflict) / 7, sum(is.na(second_owner)) / 7),
      Paper = c(72, 62, 36, 220, 145, 407))
    # expected TRUE in full mode
    sensitivity_counts$Match <- sensitivity_counts$Count == sensitivity_counts$Paper
    write_csv(sensitivity_counts, "sensitivity_record_counts.csv", CHECK_DIR)
    print(sensitivity_counts, row.names = FALSE)

    # 30. Build row blocks and specify the alternative models ----------------------

    # A block contains consecutive rows with the same track, region, district,
    # ownership and residence. These are proxies. A block need not be a school.
    block_key <- paste(raw$SchoolTrack, raw$RegionClean, raw$DistrictClean, raw$SchoolType,
      raw$Residence, sep = "|")
    block_number <- cumsum(c(TRUE, block_key[-1] != block_key[-row_count]))
    long$BlockID <- factor(block_number[long$SourceRow - 1L])
    long$BlockSubjectID <- interaction(long$BlockID, long$Subject, sep = "::", drop = TRUE)
    centred_mean <- rowMeans(score_matrix)
    centred_mean[!is_primary] <- NA
    centred_mean <- centred_mean - stats::ave(centred_mean, block_key,
      FUN = function(v) mean(v, na.rm = TRUE))
    row_correlations <- do.call(rbind, lapply(c(1, 2, 5, 10, 20, 30), function(k) {
        a <- seq_len(max(0, row_count - k))
        s <- block_number[a] == block_number[a + k] & complete.cases(centred_mean[a],
          centred_mean[a + k])
        data.frame(RowsApart = k, Pairs = sum(s),
          Correlation = if (sum(s) > 1) cor(centred_mean[a][s],
            centred_mean[a + k][s]) else NA_real_)
      }))
    a <- seq_len(row_count - 2L)
    s <- block_number[a] == block_number[a + 2L] & !is.na(centred_mean[a])
    d1 <- centred_mean[a + 1L] - centred_mean[a]
    d2 <- centred_mean[a + 2L] - centred_mean[a + 1L]
    s <- s & complete.cases(d1, d2) & d1 != 0 & d2 != 0 & (d1 + d2) != 0
    write_csv(row_correlations, "row_order_correlations.csv", CHECK_DIR)
    block_sizes <- as.integer(table(long$BlockID)) / 7
    tell("Row blocks", nlevels(long$BlockID), " blocks, median size ", median(block_sizes),
      ", mean ", num(mean(block_sizes), 1), ", maximum ", max(block_sizes),
      ". Correlation of neighbouring pupils' mean marks within a district-ownership-residence group: ",
      num(row_correlations$Correlation[1], 2), " (1 row apart), ",
        num(row_correlations$Correlation[4], 2), " (10), ", num(row_correlations$Correlation[6], 2),
      " (30). Middle of three neighbours is the median in ", num(100 * mean(d1[s] * d2[s] > 0), 1),
        "% (33.3% if rows are not sorted by mark).")
    in_hargeysa <- grepl("::Hargeysa$", as.character(long$DistrictID))
    recode <- long
    recode$SchoolType <- factor(ifelse(is.na(second_owner), as.character(long$SchoolType),
      second_owner), levels = levels(long$SchoolType))
    variants <- list(
      J_common_dispersion  = list(data = long, disp = ~ 1,
        start = list(betad = mean(par_of(model_F, c("betad", "betadisp"))),
      betadisp = mean(par_of(model_F, c("betad", "betadisp"))))),
      K_no_Hargeysa        = list(data = refresh(long[!in_hargeysa, ])),
      M_row_blocks         = list(data = long, formula = update(formulas$F, . ~ . +
        (1 | BlockID) + (1 | BlockSubjectID)),
      start = list(theta = c(theta_F, log(.3), log(.3)))),
      K2_no_Hargeysa_row_blocks = list(data = refresh(long[!in_hargeysa, ]),
      formula = update(formulas$F, . ~ . + (1 | BlockID) + (1 | BlockSubjectID)),
        start = list(theta = c(theta_F, log(.3), log(.3)))),
      N1_restored_missing  = list(data = restore(FALSE)),
      N2_restored_implied  = list(data = restore(TRUE)),
      P1_suspect_zeros_out = list(data = refresh(long[!long$ZeroSuspect, ])),
      P2_all_zeros_out     = list(data = refresh(long[long$Score > 0L, ])),
      Q1_conflicts_dropped = list(data = refresh(long[!conflict, ])),
      Q2_second_ownership  = list(data = recode))
    variants <- variants[names(variants) %in% ADDED_MODELS]

    # Skip checks that would merely repeat Model F because a field or group is absent.
    if (!length(restore_rows)) variants[c("N1_restored_missing", "N2_restored_implied")] <- NULL
    if (!any(in_hargeysa)) variants[c("K_no_Hargeysa", "K2_no_Hargeysa_row_blocks")] <- NULL
    if (!"OwnershipTwo" %in% names(regular)) variants[c("Q1_conflicts_dropped",
      "Q2_second_ownership")] <- NULL

    # 31. Fit each alternative and save its comparison with Model F ----------------

    # Compare AIC and BIC only for models using the same response observations.
    # A change in interval status means a 95% interval has crossed the null
    # value of one, or changed from one direction to the other.
    base_ct <- merge(ctF, ameF[, c("Subject", "Comparison", "AME")],
      by = c("Subject", "Comparison"))

    state <- function(estimates) ifelse(estimates$Lower95 > 1, "+",
      ifelse(estimates$Upper95 < 1, "-", "0"))

    fit_feat <- function(mod) {
      mu <- as.numeric(stats::predict(mod, type = "response"))
      precision <- as.numeric(stats::predict(mod, type = "disp"))
      vapply(subjects, function(subject) {
          i <- long$Subject == subject
          c(SD = sqrt(mean(100 * mu[i] * (1 - mu[i]) * (100 + precision[i]) /
            (1 + precision[i])) + var(100 * mu[i])),
            Below50 = 100 * mean(
              rowSums(vapply(0:49, function(y) exp(bb_logpmf(y, mu[i], precision[i])),
                numeric(sum(i))))),
            Perfect = 100 * mean(exp(bb_logpmf(100, mu[i], precision[i]))), Phi = precision[i][1])
        }, numeric(4))
    }
    llF <- as.numeric(logLik(model_F))
    kF <- attr(logLik(model_F), "df")
    aicF <- AIC(model_F)
    bicF <- BIC(model_F)
    vF <- var_table(model_F)
    featF <- fit_feat(model_F)
    # all that later fits need from Model F
    parF <- list(fit = list(parfull = model_F$fit$parfull))
    all_ct <- list(F = data.frame(Model = "F", base_ct))
    summ_rows <- list()
    extra <- list()
    summ_rows[["F"]] <- data.frame(Model = "F", Pupils = N, Observations = nrow(long),
      Parameters = kF,
      AIC = aicF, BIC = bicF, PupilVar = vF[["PupilID"]], DistrictVar = vF[["DistrictID"]],
      DistrictSubjectVar = vF[["DistrictSubjectID"]], Ratio = vF[["DistrictSubjectID"]] /
        vF[["DistrictID"]],
      MaxORChangePct = 0, MaxAMEChange = 0, Changed = "", ValidFit = TRUE)
    same_y <- c("J_common_dispersion", "M_row_blocks", "L_pupil_factor", "Q2_second_ownership")

    record <- function(model_name, mod, data) {
      if (!model_valid(mod)) {
        say("Skipping estimates for ", model_name, ". Check its runtime log.")
        return(invisible(NULL))
      }
      estimates <- merge(contrast_table(mod), ame_table(mod, data,
        if (model_name %in% c("K_no_Hargeysa", "K2_no_Hargeysa_row_blocks",
          "M_row_blocks")) AME_DRAWS else 0L), by = c("Subject", "Comparison"))
      stopifnot(identical(estimates$Subject, base_ct$Subject),
        identical(estimates$Comparison, base_ct$Comparison))
      changed <- which(state(estimates) != state(base_ct))
      variances <- var_table(mod)
      keep <- model_name %in% same_y
      all_ct[[model_name]] <<- data.frame(Model = model_name, estimates[names(base_ct)])
      extra[[model_name]] <<- estimates
      if (model_name == "J_common_dispersion") extra$J <<- list(ll = as.numeric(logLik(mod)),
        k = attr(logLik(mod), "df"),
        AIC = AIC(mod), BIC = BIC(mod), feat = fit_feat(mod), estimates = contrast_table(mod))
      summ_rows[[model_name]] <<- data.frame(Model = model_name,
        Pupils = nlevels(droplevels(data$PupilID)), Observations = nrow(data),
        Parameters = attr(logLik(mod), "df"), AIC = if (keep) AIC(mod) else NA,
          BIC = if (keep) BIC(mod) else NA,
        PupilVar = variances[["PupilID"]], DistrictVar = variances[["DistrictID"]],
          DistrictSubjectVar = variances[["DistrictSubjectID"]],
        Ratio = variances[["DistrictSubjectID"]] / variances[["DistrictID"]],
        MaxORChangePct = 100 * max(abs(estimates$OR / base_ct$OR - 1)),
          MaxAMEChange = max(abs(estimates$AME - base_ct$AME)),
        Changed = paste0(estimates$Subject[changed], " ",
          sub("Gender|SchoolType|Residence", "", estimates$Comparison[changed]), " (",
        state(base_ct)[changed], " to ", state(estimates)[changed], ")", recycle0 = TRUE,
          collapse = ", "),
        ValidFit = model_valid(mod))
      if (model_name == "M_row_blocks") {
        block_variance <- data.frame(Component = names(variances), Variance = as.numeric(variances))
        write_csv(block_variance, "Table_A3_row_block_variances.csv")
      }

      # Save each comparison so we can resume after an interruption.
      write_csv(do.call(rbind, summ_rows), "Table_A2_sensitivity_models.csv")
      write_csv(do.call(rbind,
        lapply(all_ct, function(d) d[, c("Model", "Subject", "Comparison", "OR",
          "Lower95", "Upper95", "AME")])),
        "all_refits_odds_ratios.csv", CHECK_DIR)
    }
    # The full fits can occupy several gigabytes. Release large objects
    # after saving the summaries. Reload a fit from the private cache if needed.
    model_F <- parF
    geo <- NULL
    model_fits <- NULL
    sens_fits <- NULL
    selected_fit <- NULL
    X <- XF <- Dj <- Bj <- simF <- NULL
    if (RUN_SIM_ENVELOPES) {
      conditional_sims <- NULL
      unconditional_sims <- NULL
    }
    invisible(gc())

    for (model_name in names(variants)) {
      v <- variants[[model_name]]
      st <- v$start
      if (!is.null(st)) st <- st[names(st) %in% c("beta", "theta",
        unique(names(model_F$fit$parfull)))]
      mod <- fit_variant(model_name, if (is.null(v$formula)) formulas$F else v$formula, v$data,
        if (is.null(v$disp)) ~ 0 + Subject else v$disp, st)
      record(model_name, mod, v$data)
      mod <- NULL
      variants[[model_name]]$data <- NULL
      v <- NULL
      invisible(gc())
    }

    # 32. Fit the pupil factor model and summarise the checks ----------------------

    # Model L is the most memory-intensive fit. Run it last on one thread.
    # Its extra loadings can reproduce the shared pupil effect in F, so a
    # substantially lower maximised log-likelihood suggests an unreliable fit.
    model_L <- NULL
    if (RUN_FACTOR_MODEL) {
      ctrl1 <- control
      ctrl1$parallel <- 1L
      if (is.list(control$parallel)) ctrl1$parallel <- utils::modifyList(control$parallel,
        list(n = 1L))
      try(TMB::openmp(1L, DLL = "glmmTMB"), silent = TRUE)
      model_L <- fit_variant("L_pupil_factor", fL,
        start = list(theta = c(rep(exp(theta_F[1]), 7), theta_F[2:3])), ctrl = ctrl1)
      if (model_valid(model_L) && as.numeric(logLik(model_L)) < llF - 1e-3) {
        say("  L_pupil_factor discarded: log-likelihood below Model F, which it contains")
        model_L <- NULL
      }
      try(TMB::openmp(as.integer(THREADS), DLL = "glmmTMB"), silent = TRUE)
    }
    if (model_valid(model_L)) {
      simL <- implied_cor(model_L)
      pair_results$ImpliedL <- rowMeans(simL)
      pair_results$ResidualL <- pair_results$Observed - pair_results$ImpliedL
      SL <- as.matrix(glmmTMB::VarCorr(model_L)$cond$PupilID)
      loadings <- sqrt(diag(SL)) * sign(SL[1, ])
      write_csv(data.frame(Subject = subjects, Loading = as.numeric(loadings),
        CommonSD_F = exp(theta_F[1])), "pupil_factor_loadings.csv", CHECK_DIR)
    }
    write_csv(pair_results, "Figure_A1_data_correlations.csv")

    rms <- function(x) sqrt(mean(x^2))
    tell("Figure A1", "Observed correlations range from ", num(min(pair_results$Observed), 2),
      " to ", num(max(pair_results$Observed), 2),
      ". Model F implies ", num(min(pair_results$ImpliedF), 2), " to ",
        num(max(pair_results$ImpliedF), 2),
      ". Root mean square residual ", num(rms(pair_results$ResidualF), 3), ". Largest residual ",
      sgn(pair_results$ResidualF[which.max(abs(pair_results$ResidualF))]), " (",
        pair_results$Subject1[which.max(abs(pair_results$ResidualF))], " with ",
      pair_results$Subject2[which.max(abs(pair_results$ResidualF))], "). ",
        sum(abs(pair_results$ResidualF) > .1), " of 21 residuals exceed 0.10.",
      if (model_valid(model_L)) paste0(
        " With subject-specific loadings (Model L) the root mean square residual is ",
      num(rms(pair_results$ResidualL), 3), " and AIC changes by ", sgn(AIC(model_L) - aicF, 1),
        "."))
    if (RUN_FACTOR_MODEL) record("L_pupil_factor", model_L, long)
    model_L <- NULL
    invisible(gc())
    summ_rows <- summ_rows[c("F", sort(setdiff(names(summ_rows), "F")))]
    sens_tab <- do.call(rbind, summ_rows)
    write_csv(sens_tab, "Table_A2_sensitivity_models.csv")

    line <- function(model_name) {
      r <- sens_tab[sens_tab$Model == model_name, ]
      paste0(model_name, ": ", num(r$Pupils, 0), " pupils, largest odds-ratio change ",
        num(r$MaxORChangePct, 1),
        "%, largest change in marks ", num(r$MaxAMEChange, 2),
          ", contrasts whose 95% interval newly includes or excludes 1: ",
        if (nzchar(r$Changed)) r$Changed else "none",
          if (!r$ValidFit) " [FIT NOT VALID: do not report]", ".")
    }
    for (model_name in c("N1_restored_missing", "N2_restored_implied", "P1_suspect_zeros_out",
      "P2_all_zeros_out",
      "Q1_conflicts_dropped", "Q2_second_ownership", "M_row_blocks", "L_pupil_factor",
      "K_no_Hargeysa", "K2_no_Hargeysa_row_blocks")) {
      if (model_name %in% sens_tab$Model) tell("Table A2", line(model_name))
    }

    # 33. Compare common and subject-specific dispersion ---------------------------

    # J estimates one phi. F estimates seven. Hold the fixed and random effects
    # constant so the differences here reflect the dispersion assumption.
    J <- extra[["J"]]
    if (!is.null(J)) {
      likelihood_ratio <- 2 * (llF - J$ll)
      df_difference <- kF - J$k
      features_f <- featF
      features_j <- J$feat
      standard_errors <- merge(ctF[c("Subject", "Comparison", "SE")],
        J$estimates[c("Subject", "Comparison", "SE")], by = c("Subject", "Comparison"))
      dispersion_comparison <- data.frame(Subject = subjects, Phi_F = features_f["Phi", ],
        Rho_F = 1 / (1 + features_f["Phi", ]), Phi_J = features_j["Phi", ], Rho_J = 1 /
          (1 + features_j["Phi", ]),
        SD_observed = vapply(subjects, function(subject) sd(wide[[subject]]), 0),
          SD_F = features_f["SD", ], SD_J = features_j["SD", ],
        Below50_observed = vapply(subjects, function(subject) 100 * mean(wide[[subject]] < 50), 0),
          Below50_F = features_f["Below50", ], Below50_J = features_j["Below50", ],
        Perfect_observed = vapply(subjects, function(subject) 100 * mean(wide[[subject]] == 100),
          0), Perfect_F = features_f["Perfect", ], Perfect_J = features_j["Perfect", ],
        SE_ratio_J_to_F = vapply(subjects,
          function(subject) mean(standard_errors$SE.y[standard_errors$Subject == subject] /
            standard_errors$SE.x[standard_errors$Subject == subject]), 0))
      write_csv(dispersion_comparison, "Table_A1_common_and_subject_dispersion.csv")
      tell("Table A1", "Common dispersion (Model J, k = ", J$k, "): AIC ", num(J$AIC, 1),
        ", BIC ", num(J$BIC, 1),
        ". Differences from F (J minus F) ", num(J$AIC - aicF, 1), " (AIC) and ",
          num(J$BIC - bicF, 1), " (BIC). Likelihood-ratio chi-square ",
        num(likelihood_ratio, 1), " on ", df_difference, " df, ",
          ptxt(pchisq(likelihood_ratio, df_difference, lower.tail = FALSE)),
            ". Common rho = ", num(1 / (1 + features_j["Phi", 1]), 3),
        ". Mean absolute error in the subject SDs: ",
          num(mean(abs(dispersion_comparison$SD_J - dispersion_comparison$SD_observed)), 2),
            " marks under J and ",
        num(mean(abs(dispersion_comparison$SD_F - dispersion_comparison$SD_observed)), 2),
          " under F. Largest odds-ratio change ",
        num(sens_tab["J_common_dispersion", "MaxORChangePct"], 1), "%.")
    }

    # 34. Compare estimates with and without Hargeysa ------------------------------

    ctK <- extra$K_no_Hargeysa
    ctM <- extra$M_row_blocks
    if (!is.null(ctK)) {
      without_hargeysa <- wide[wide$District != "Hargeysa", ]
      hargeysa_comparison <- merge(merge(raw_diff(wide), raw_diff(without_hargeysa),
        by = c("Comparison", "Subject"), suffixes = c("_all", "_noHargeysa")),
        merge(ameF, ctK[c("Subject", "Comparison", "AME", "AME_Lower95", "AME_Upper95",
          "OR", "Lower95", "Upper95")],
        by = c("Comparison", "Subject"), suffixes = c("_all", "_noHargeysa")),
          by = c("Comparison", "Subject"))
      hargeysa_only <- raw_diff(wide[wide$District == "Hargeysa", ])
      names(hargeysa_only)[3] <- "Unadjusted_HargeysaOnly"
      hargeysa_comparison <- merge(hargeysa_comparison, hargeysa_only,
        by = c("Comparison", "Subject"))
      k2 <- extra$K2_no_Hargeysa_row_blocks
      if (!is.null(k2)) hargeysa_comparison <- merge(hargeysa_comparison,
        setNames(k2[c("Comparison", "Subject", "AME", "AME_Lower95", "AME_Upper95",
          "OR", "Lower95", "Upper95")],
        c("Comparison", "Subject", paste0("K2_", c("AME", "AME_Lower95", "AME_Upper95",
          "OR", "Lower95", "Upper95")))), by = c("Comparison", "Subject"))
      hargeysa_comparison <- hargeysa_comparison[order(match(hargeysa_comparison$Comparison,
        group_effects), match(hargeysa_comparison$Subject, subjects)), ]
      write_csv(hargeysa_comparison, "Table_A4_with_and_without_Hargeysa.csv")
      maths_contrasts <- hargeysa_comparison[hargeysa_comparison$Subject == "Mathematics", ]
      tell("Table A4", "Mathematics without Hargeysa (", num(nrow(without_hargeysa), 0),
        " pupils): ", paste0(sub("Gender|SchoolType|Residence", "", maths_contrasts$Comparison),
        " unadjusted ", sgn(maths_contrasts$Unadjusted_noHargeysa), " (all pupils ",
          sgn(maths_contrasts$Unadjusted_all), "), adjusted ", sgn(maths_contrasts$AME_noHargeysa),
        " (all pupils ", sgn(maths_contrasts$AME_all), ")", collapse = ", "), ".")
    }
    if (!is.null(ctM)) write_csv(merge(ctF[c("Subject", "Comparison", "OR", "SE")],
      ctM[c("Subject", "Comparison", "OR", "Lower95", "Upper95", "SE", "p_Holm", "AME",
        "AME_Lower95", "AME_Upper95")],
      by = c("Subject", "Comparison"), suffixes = c("_F", "_M")),
        "Table_A3_row_block_contrasts.csv")
    say("Finished the requested sensitivity checks. Review any warnings in checks.")
  }

}

# Final step. Record what ran and where the files went -------------------------

summary_lines <- c(
  paste("Input file", basename(INPUT_FILE)),
  paste("Run mode", RUN_MODE),
  paste("Regular Primary records", nrow(regular)),
  paste("ABE records excluded", sum(raw$SchoolTrack %in% "ABE")),
  paste("Total mismatches", sum(regular$ResultStatus == "Review: total mismatch")),
  paste("Verified marks with missing group information", sum(valid_marks & !valid_covars)),
  paste("Eligible pupils before sampling", eligible_pupils),
  paste("Pupils analysed", N),
  paste("Subject observations", nrow(long)),
  paste("Recorded zero marks among regular Primary records", n_zero),
  paste("Recorded zero marks in the analysis", sum(long$Score == 0)),
  paste("Regions", nlevels(long$Region)),
  paste("Districts", nlevels(long$DistrictID)),
  paste("Selected model", chosen_model),
  if (HAS_SCHOOL) paste("School identifier detected", SCHOOL_COLUMN) else
    "No school identifier was available. School clustering could not be estimated directly.",
  "Marks alone cannot establish attendance status.",
  "Odds ratios refer to the expected mark proportion. They do not measure passing.",
  "Setting random effects to zero differs from averaging over their distribution.",
  "These are observational associations. They do not establish causation."
)
write_txt(summary_lines, "run_summary.txt")
write_txt(capture.output(sessionInfo()), "sessionInfo.txt")
message("Finished. Look in ", normalizePath(RUN_DIR, winslash = "/"))
message("Start with Table 2 for the sample and Table 6 for the marks.")


