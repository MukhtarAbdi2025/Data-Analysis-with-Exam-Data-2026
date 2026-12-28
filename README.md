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

