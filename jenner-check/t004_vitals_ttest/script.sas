/* Adapted from Scripts/Vital_Sign_Analysis_Dataset
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original reads a locked vital-sign analysis dataset (b1.vitalanalysis)
 * built earlier in the pipeline from restricted-access claims/EHR extracts
 * (never checked into the repo per its README). `vitalanalysis` below is a
 * small, 100% fabricated stand-in with the same columns the script expects
 * (patient_id, loinc, cohort1n, chg), so the repo's own %vitals macro --
 * PROC TTEST + the stat-formatting/PROC TRANSPOSE chain -- runs unmodified
 * against synthetic rows for one LOINC code (heart rate, 8867-4).
 */

data vitalanalysis;
  length loinc $6;
  input patient_id $ loinc $ cohort1n chg;
  datalines;
P0001 8867-4 1 -3.2
P0002 8867-4 1 -1.5
P0003 8867-4 1  2.1
P0004 8867-4 1 -4.0
P0005 8867-4 2  0.8
P0006 8867-4 2  1.2
P0007 8867-4 2 -0.5
P0008 8867-4 2  3.4
P0009 8867-4 1 -2.7
P0010 8867-4 2  1.9
;
run;

%macro vitals(loinc, output, label, orde);

data vital1;
set vitalanalysis;
where loinc="&loinc";
run;

ods output ttests=Ttest statistics=summarys;

proc ttest data=vital1;
class cohort1n;
var chg;
run;

/*statistics*/
data statistics;
length means$20. ci$20. min_max$20.;
set summarys;
Means=put(mean, 5.2)||'('||put(stdErr, 6.2)||')';
CI='('||put(LowerCLmean, 7.2)||','||put(UpperCLmean, 7.2)||')';
min_max='('||put(Minimum, 5.1)||','||put(Maximum, 5.1)||')';
if method ne '' then delete;
keep Means CI min_max variable class;
run;

proc transpose data=statistics out=stat_transpose;
by variable;
var means ci min_max;
id class;
run;

data stat2;
set stat_transpose;
rename _name_=var '1'n=NOAC '2'n='Aspirin+Warfarin'n;
arrange=1;
run;

proc sort data=stat2;
by var arrange;
run;

/*Ttest p value*/
data test;
length var$40. pvalue$15;
set ttest;
where variances='Equal';
var='Ttest P-Value';
pvalue=put(probt, 6.4);
arrange=4;
KEEP variable pvalue var arrange;
run;

proc transpose data=test out=test1;
by variable;
var pvalue;
by var arrange;
run;

data test2;
set test1;
rename COL1=NOAC;
run;

proc sort data=stat2;
by var arrange;
run;

data &output;
Length name$40. event$40.;
set stat2 test2;
by arrange;
if var='means' then do;
name='Mean (SE)';
arrange=1;
event=&label;
end;
else if var='ci' then do;
name='95% CI';
arrange=2;
end;
else if var='min_max' then do;
name='Min, Max';
arrange=3;
end;
else if var='Ttest P-' then do;
name='Ttest P Value';
arrange=4;
end;
orde=&orde;
run;

proc sort data=&output;
by orde arrange var;RUN;
%mend;

%vitals(loinc=8867-4, output=heart, label='Heart Rate', orde=1);

proc print data=heart;
run;
