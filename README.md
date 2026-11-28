# Concurrent anthropometric failure and diagnosed infections among children younger than 5 years, Indonesia

Analysis code and supplementary tables for the manuscript submitted to the *Bulletin of the World Health Organization*.

**Authors:** Soraya Isfandiary Iskandar, Erica Yunita Trisnawati, Jihan Rizka Syafiya La Moma, Devvy Herawati Silayuningsih, Bayu Satria Wiratama

**Corresponding author:** Bayu Satria Wiratama, Department of Biostatistics, Epidemiology and Population Health, Faculty of Medicine, Public Health and Nursing, Universitas Gadjah Mada, Yogyakarta, Indonesia

## About the study

This study used the 2024 Indonesian Nutritional Status Survey (Survei Status Gizi Indonesia, SSGI 2024). We assessed the joint effects of stunting, wasting and underweight on caregiver-reported diagnoses of acute respiratory infection, diarrhoea, pneumonia and tuberculosis among 297 319 children aged 0–59 months. Anthropometric failure was classified with the composite index of anthropometric failure (CIAF). Additive interaction between stunting and wasting was measured with the relative excess risk due to interaction (RERI), the attributable proportion due to interaction (AP) and the synergy index (S). All analyses account for the complex survey design.

## Repository contents

| File | Description |
|---|---|
| `07_Analysis_code_SSGI2024.do` | Stata do-file that reproduces every estimate in the manuscript and supplementary tables |
| `05_Web_appendix_Tables_S1-S3.docx` | Supplementary tables: S1 crude odds ratios; S2 sensitivity analyses (province fixed effects; children aged 0–23 months with adjustment for breastfeeding); S3 sex-disaggregated joint effects and test of effect modification by sex |

This repository does **not** contain individual-level survey data.

## Data access

SSGI 2024 microdata are owned by the Ministry of Health of the Republic of Indonesia. Researchers can request access from the Ministry of Health under its data request procedure. The do-file expects the analysis file `Dataset_Mei 2026.dta` (300 143 children). It uses these variables:

- **Survey design:** `PSU`, `STRATA`, `w_ind_final`
- **Outcomes:** `ispa`, `diare`, `pneumonia`, `tbc` (recoded from questions P801, P804, P807 and P810)
- **Anthropometry:** `haz06`, `whz06`, `waz06` (WHO Anthro z-scores), `stunted_new`, `wasted_new`, `underweight_new`
- **Covariates:** `P101` (province), `lokasi`, `JK`, `P4072_anak` (age in months), `P202` (household size), `P411_anak`, `asuransi`, `P412_anak`, `manfaat_asuransi` (health insurance ownership and use), `riw_asi` (ever breastfed), `air_minum`, `air_lain`, `sarana_BAB`

## How to run

1. Install Stata 17 or later.
2. Place `Dataset_Mei 2026.dta` in a folder named `04 - Dataset`.
3. Open `07_Analysis_code_SSGI2024.do` and change the working directory in section 0 (`cd "..."`) to the parent folder.
4. Run the whole file. Results are written to a text log.

The survey design is declared as:

```stata
svyset PSU [pweight = w_ind_final], strata(STRATA) singleunit(centered)
```

Each block of the do-file lists the expected results in comments (`HARUS:`), so the output can be checked line by line.

| Section | Content |
|---|---|
| 1 | Coding checks (health insurance labels, skip patterns) |
| 2 | Variable construction: WHO plausibility flags, CIAF groups, stunting × wasting categories |
| 3 | Reproduction of the original model (for transparency) |
| 4–5 | Corrected main models (children aged 0–59 months; children aged 0–23 months with breastfeeding) |
| 6 | Joint effects of CIAF groups (Table 2, Fig. 1) |
| 7 | Additive and multiplicative interaction between stunting and wasting (Table 3, Fig. 2) |
| 8 | Interaction between unsafe drinking water and at-risk sanitation |
| 9 | Co-occurrence of the four outcomes |
| 10 | Weighted prevalence by characteristic (Table 1) |
| 11 | Crude odds ratios (Table S1) |
| 12 | Sensitivity analyses (Table S2) |
| 13 | Sex-disaggregated analyses and effect modification by sex (Table S3) |

## Reproducibility

All estimates were produced independently in Python and in Stata 17, and the two sets of results agreed to the second decimal place.

## Ethics

The SSGI 2024 survey was approved by the Health Research Ethics Committee of Poltekkes Kemenkes Jakarta II (DP.04.03/I/KE/230/2024). This secondary analysis was approved by the Medical and Health Research Ethics Committee, Faculty of Medicine, Public Health and Nursing, Universitas Gadjah Mada (KE/FK/0096/EC/2026).

## How to cite

Iskandar SI, Trisnawati EY, La Moma JRS, Silayuningsih DH, Wiratama BS. Supplementary material: concurrent anthropometric failure and diagnosed infections among children younger than 5 years, Indonesia [online repository]. 2026. Available from: https://github.com/satriafetp2012-oss/SSGI2024

<!-- After archiving a release on Zenodo, add the DOI badge and DOI here. -->

## Licence

The code is released under the MIT Licence. The supplementary tables are released under the Creative Commons Attribution 4.0 International Licence (CC BY 4.0).
