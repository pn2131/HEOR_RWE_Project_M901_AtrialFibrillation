/* Adapted from Task_C/Summary of Stroke and Bleeding occurance - Binar analysis
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original reads a locked cohort-with-comorbidity-flags dataset
 * (b1.cohortdata) built earlier in the pipeline from restricted-access
 * claims/EHR extracts (never checked into the repo per its README).
 * `cohortdata` below is a small, 100% fabricated stand-in with the same
 * columns the script expects (patient_id, strok, bleed, cohort, cohort1n),
 * so the repo's own binary-outcome PROC FREQ (binomial exact CI + chi-square)
 * logic runs unmodified against synthetic rows.
 */

data cohortdata;
  length cohort $10;
  input patient_id $ cohort $ cohort1n strok bleed;
  datalines;
P0001 NOAC     1 1 .
P0002 NOAC     1 . 1
P0003 NOAC     1 . .
P0004 Warfarin 2 1 .
P0005 Warfarin 2 . 1
P0006 Warfarin 2 . .
P0007 Aspirin  2 1 .
P0008 Aspirin  2 . .
P0009 NOAC     1 . 1
P0010 Warfarin 2 . .
P0011 Aspirin  2 1 1
P0012 NOAC     1 . .
;
run;

data stroke(keep= patient_id stroke1 cohort: )  bleed(keep= patient_id bleeding cohort:) ;
set cohortdata;
if strok ne . then stroke1=1;
else if strok=. then stroke1=2;
output stroke;
if bleed ne . then bleeding=1;
else if bleed=. then bleeding=2;
output bleed;
run;

proc sort data=bleed out=bleedsort;
by cohort1n cohort;
run;

proc sort data=stroke out=strokesort;
by cohort1n cohort;
run;

proc sql;
select count(distinct patient_id) into :code1 from strokesort where cohort1n=1;
select count(distinct patient_id) into :code2 from strokesort where cohort1n=2;
%put &code1 &code2;
quit;

/*Create frequency, CI, Chisquare for stroke**/
ods output onewayfreqs=strokeonefreq BinomialCLs=CLs;

proc freq data=strokesort order=formatted;
by cohort1n;
tables stroke1/ binomial(exact) nocol norow nocum out=strokeBlock1;
run;

data stroke_freq(Keep= var cohort1n event arrange scl);
length Var$40. event$10.;
set work.strokeonefreq;
if cohort1n=1 and stroke1=1 then do;
scl=strip(frequency||'/'||put(&code1,3.)||'('||put(percent,4.1)||'%'||')');
end;
if cohort1n=2 and stroke1=1 then do;
scl=strip(frequency||'/'||put(&code2,3.)||'('||put(percent,4.1)||'%'||')');
end;
if stroke1=2 then delete;
Var='Proportion(n/N)';
arrange=4;
event='Stroke';
run;

/*CI*/
data stroke_ci(keep= var arrange cohort1n scl);
length var$40.;
set work.CLs;
LCL=put(LowerCL*100,5.2);
UCL=put(UpperCL*100,5.2);
scl='('||put(LCL,5.2)||','||Put(UCL,5.2)||')';
var='(95% CI)';
arrange=5;
run;

/*Chi-sqr*/
ods output Chisq=Chisqs;
proc freq data=strokesort order=formatted;
tables cohort1n* stroke1/CHISQ  fisher nocol norow nocum out=strokeblock2;
run;

data stroke_Chisq(keep= var arrange NOAC);
length var$40.;
set Chisqs;
if statistic='Chi-Square' then scl=put(prob,6.4);
else if statistic NE 'Chi-Square' then delete;
var='Chi-Square P Value';
rename scl=NOAC;
arrange=6;
run;

data stroke_freq_ci;
set stroke_freq stroke_ci ;
run;

proc sort data=stroke_freq_ci;
by var event arrange;
run;

proc transpose data=stroke_freq_ci out=stroke_transpose;
id cohort1n;
var scl;
by var event arrange;
run;

Data merged_stroke;
set stroke_transpose;
rename '1'n=NOAC '2'n='Aspirin+Warfarin'n;
run;

data combined_stroke;
set merged_stroke stroke_Chisq ;
class=2;
run;

proc print data=combined_stroke;
run;
