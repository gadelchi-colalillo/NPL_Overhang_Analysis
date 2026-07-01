# NPL Accumulation and Credit Supply in European Banks (2008–2019)

Empirical analysis of whether non-performing loan (NPL) accumulation suppressed credit supply in European banks over the period 2008–2019, with a focus on banks from Greece, Italy, Portugal, and Spain (GIPS) during and after the Sovereign Debt Crisis.

Paper: [giovanni_adelchi_colalillo_NPL.pdf](giovanni_adelchi_colalillo_NPL.pdf)  
Code walkthrough: [stata_study_guide.pdf](stata_study_guide.pdf)

## Research questions

1. Does NPL accumulation reduce bank loan growth? (H1)
2. Is the effect concentrated in GIPS banks and in the post-crisis period (2013–2019)? (H2)

## Design

| | |
|---|---|
| **Data** | Capital IQ balance-sheet panel |
| **Sample** | 133 banks, 12 European countries, 2008–2019 (1,547 obs.) |
| **Estimator** | Within estimator (bank + year FE), SE clustered at bank level |
| **Main regressor** | NPL ratio, lagged one period |
| **Outcome** | Net loan growth (log difference, winsorized 1/99) |
| **Controls** | Tier 1 capital ratio (lagged), NII/gross loans ratio, GDP growth |

## Key results

| Specification | NPL coef | Interpretation |
|---|---|---|
| Full sample baseline | −0.004 ** | 1pp ↑ NPL ratio → −0.4pp loan growth |
| GIPS only | −0.007 ** | Effect concentrated in periphery |
| GIPS, post-2013 | −0.009 ** | NPL overhang persists into recovery |

The effect is entirely driven by GIPS banks in the post-crisis period, consistent with zombie-lending theories (Schivardi, Sette & Tabellini, 2022) and NPL overhang persistence (Ari, Chen & Ratnovski, 2021).

## Robustness checks

Four checks confirm the main result: country×year fixed effects, tighter winsorization (5/95), gross loan growth as the dependent variable, and country-level clustering of standard errors.

## Limitations

- No firm-level data to disentangle credit supply from credit demand
- Capital IQ over-represents large publicly traded banks, undercounting smaller GIPS institutions
- GIPS subsample (472 obs.) is smaller than non-GIPS (1,075 obs.)

## Data

Raw data sourced from Capital IQ and the World Bank. Capital IQ data cannot be redistributed. The cleaned Stata dataset (`bank_data_final.dta`) is available from the author on request.

## Replication

```stata
* Requires: Stata 16+, winsor2, esttab (from estout)
do npl_analysis.do
```

Outputs: regression tables as .tex files; NPL trend figure as `npl_trends.png`.

## File structure

```
npl_analysis.do                       # full analysis do-file
stata_study_guide.pdf                 # line-by-line code walkthrough
giovanni_adelchi_colalillo_NPL.pdf    # paper
README.md
```
