* ============================================================
* NPL Accumulation and Credit Supply in European Banks
* Author : Giovanni Adelchi Colalillo
* Course  : Econ 66, Professor Eric Zitzewitz, Dartmouth College
* Date    : May 2026
* Data    : Capital IQ balance-sheet panel, 133 banks,
*           12 European countries, 2008-2019
* ============================================================
* Replication note: raw data (bank_data_final.xls, sourced from
* Capital IQ) cannot be redistributed. Contact the author for
* the cleaned Stata dataset (bank_data_final.dta).
* ============================================================

* -------------------------------------------------------
* PART 1 — Setup and Data Load
* -------------------------------------------------------

clear all
set more off
capture log close
log using npl_analysis_log.txt, replace text

use bank_data_final.dta, clear
keep if clean_sample == 1
xtset bank_id year

* -------------------------------------------------------
* PART 2 — Variable Construction
* -------------------------------------------------------

* 2.1 Dependent variable: winsorised net loan growth
winsor2 dln_loans, cuts(1 99) replace
label variable dln_loans "Loan growth (log diff, winsorized 1/99)"

* 2.2 GIPS interaction term (manually constructed for clean esttab labels)
gen L_npl_giips = L.npl_ratio * giips
label variable L_npl_giips "NPL ratio (t-1) x GIPS"

* 2.3 Profitability control: NII / gross loans, winsorised
gen nii_ratio = nii / gross_loans
winsor2 nii_ratio, cuts(1 99) replace
label variable nii_ratio "NII / gross loans (winsorized 1/99)"

* 2.4 Numeric country code for country x year FE in robustness checks
encode ccode, gen(ccode_n)

* 2.5 Gross loan growth (used in robustness check R3)
sort bank_id year
by bank_id: gen dln_gross = ln(gross_loans) - ln(gross_loans[_n-1])
winsor2 dln_gross, cuts(1 99) replace
label variable dln_gross "Gross loan growth (log diff, winsorized 1/99)"

* -------------------------------------------------------
* PART 3 — Summary Statistics
* -------------------------------------------------------

* Panel A: full sample
estpost summarize dln_loans npl_ratio tier1_ratio nii_ratio gdp_growth, detail
esttab using table1_panelA.tex, replace cells("mean sd p50 min max") label title("Panel A — Full Sample") booktabs

* Panel B: GIPS vs non-GIPS t-tests
estpost ttest dln_loans npl_ratio tier1_ratio gdp_growth, by(giips)
esttab using table1_panelB.tex, replace cells("mu_1 mu_2 p") label title("Panel B — GIPS vs Non-GIPS") booktabs

* Parallel trends figure: yearly GIPS vs non-GIPS NPL and loan growth
preserve
collapse (mean) npl_ratio dln_loans, by(giips year)
label define gipslab 0 "Non-GIPS" 1 "GIPS"
label values giips gipslab
twoway ///
    (line npl_ratio year if giips==1, lcolor(red) lwidth(medthick)) ///
    (line npl_ratio year if giips==0, lcolor(blue) lwidth(medthick)), ///
    xline(2013, lpattern(dash) lcolor(black)) ///
    xlabel(2008(1)2019) ylabel(, angle(horizontal)) ///
    title("Mean NPL Ratio: GIPS vs Non-GIPS") ///
    subtitle("Vertical line = 2013 (post-crisis period onset)") ///
    legend(order(1 "GIPS" 2 "Non-GIPS"))
graph export npl_trends.png, replace width(2000)
restore

* -------------------------------------------------------
* PART 4 — Main Regressions: NPL Effect on Loan Growth (H1)
* Table 2
* -------------------------------------------------------

* Column 1: baseline (NPL + GDP)
xtreg dln_loans L.npl_ratio gdp_growth i.year, fe vce(cluster bank_id)
estimates store m1

* Column 2: Tier 1 only (collinearity diagnostic)
xtreg dln_loans L.tier1_ratio gdp_growth i.year, fe vce(cluster bank_id)
estimates store m2

* Column 3: NPL + Tier 1
xtreg dln_loans L.npl_ratio gdp_growth L.tier1_ratio i.year, fe vce(cluster bank_id)
estimates store m3

* Column 4: full controls (preferred specification)
xtreg dln_loans L.npl_ratio gdp_growth L.tier1_ratio nii_ratio i.year, fe vce(cluster bank_id)
estimates store m4

esttab m1 m2 m3 m4 using table2.tex, replace ///
    keep(L.npl_ratio gdp_growth L.tier1_ratio nii_ratio) ///
    star(* 0.10 ** 0.05 *** 0.01) b(3) se(3) ///
    stats(N r2_within N_g, labels("Observations" "R² (within)" "Banks")) ///
    coeflab(L.npl_ratio "NPL ratio t-1" gdp_growth "GDP growth" L.tier1_ratio "Tier 1 ratio t-1" nii_ratio "NII ratio (%)") ///
    mtitles("Baseline" "Tier 1 only" "Tier 1 included" "Full controls") ///
    title("Table 2 — Effect of NPL Accumulation on Loan Growth") booktabs

* -------------------------------------------------------
* PART 5 — GIPS Heterogeneity (H2, GIPS component)
* Table 3
* -------------------------------------------------------

* Column 1: interaction, no additional controls
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth i.year, fe vce(cluster bank_id)
estimates store g1

* Column 2: interaction, full controls
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio i.year, fe vce(cluster bank_id)
estimates store g2

* Column 3: GIPS only
xtreg dln_loans L.npl_ratio gdp_growth L.tier1_ratio i.year if giips==1, fe vce(cluster bank_id)
estimates store g3

* Column 4: non-GIPS only
xtreg dln_loans L.npl_ratio gdp_growth L.tier1_ratio i.year if giips==0, fe vce(cluster bank_id)
estimates store g4

esttab g1 g2 g3 g4 using table3.tex, replace ///
    keep(L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio) ///
    star(* 0.10 ** 0.05 *** 0.01) b(3) se(3) ///
    stats(N r2_within N_g, labels("Observations" "R² (within)" "Banks")) ///
    coeflab(L.npl_ratio "NPL ratio t-1" L_npl_giips "NPL ratio t-1 x GIPS" gdp_growth "GDP growth" L.tier1_ratio "Tier 1 ratio t-1" nii_ratio "NII ratio (%)") ///
    mtitles("Interactions" "Full controls" "GIPS only" "Non-GIPS only") ///
    title("Table 3 — GIPS Heterogeneity") booktabs

* -------------------------------------------------------
* PART 6 — Split-Period Regressions (H2, temporal component)
* Table 4
* -------------------------------------------------------

* Column 1: full sample, crisis period (2008-2012)
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio i.year if year<=2012, fe vce(cluster bank_id)
estimates store p1

* Column 2: full sample, post-crisis period (2013-2019)
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio i.year if year>=2013, fe vce(cluster bank_id)
estimates store p2

* Column 3: GIPS only, crisis period
xtreg dln_loans L.npl_ratio gdp_growth i.year if year<=2012 & giips==1, fe vce(cluster bank_id)
estimates store p3

* Column 4: GIPS only, post-crisis period (headline result)
xtreg dln_loans L.npl_ratio gdp_growth i.year if year>=2013 & giips==1, fe vce(cluster bank_id)
estimates store p4

esttab p1 p2 p3 p4 using table4.tex, replace ///
    keep(L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio) ///
    star(* 0.10 ** 0.05 *** 0.01) b(3) se(3) ///
    stats(N r2_within N_g, labels("Observations" "R² (within)" "Banks")) ///
    coeflab(L.npl_ratio "NPL ratio t-1" L_npl_giips "NPL ratio t-1 x GIPS" gdp_growth "GDP growth" L.tier1_ratio "Tier 1 ratio t-1") ///
    mtitles("Crisis" "Post-crisis" "GIPS crisis" "GIPS post-crisis") ///
    title("Table 4 — Prevalence of NPL Effect in the Post-Crisis Period") booktabs

* -------------------------------------------------------
* PART 7 — Robustness Checks
* Table 5
* -------------------------------------------------------

* R1: country x year FE (replaces plain year FE)
xi: xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio i.ccode_n*i.year, fe vce(cluster bank_id)
estimates store r1

* R2: tighter winsorisation at 5th/95th percentile
preserve
winsor2 dln_loans, cuts(5 95) replace
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio i.year, fe vce(cluster bank_id)
estimates store r2
restore

* R3: gross loan growth as dependent variable
xtreg dln_gross L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio i.year, fe vce(cluster bank_id)
estimates store r3

* R4: standard errors clustered at country level
xtreg dln_loans L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio i.year, fe vce(cluster ccode_n)
estimates store r4

esttab r1 r2 r3 r4 using table5.tex, replace ///
    keep(L.npl_ratio L_npl_giips gdp_growth L.tier1_ratio nii_ratio) ///
    star(* 0.10 ** 0.05 *** 0.01) b(3) se(3) ///
    stats(N r2_within N_g, labels("Observations" "R² (within)" "Banks")) ///
    coeflab(L.npl_ratio "NPL ratio t-1" L_npl_giips "NPL ratio t-1 x GIPS" gdp_growth "GDP growth" L.tier1_ratio "Tier 1 ratio t-1" nii_ratio "NII ratio (%)") ///
    mtitles("Country×year FE" "Wins. 5/95" "Gross loans" "Country cluster") ///
    title("Table 5 — Robustness Checks") booktabs

log close
