/* Adapted from Task_C/Overall Survival Summary
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original reads a locked cohort-with-outcomes dataset (b1.os) built
 * earlier in the pipeline from restricted-access claims/EHR extracts (never
 * checked into the repo per its README). `cohort_os` below is a small,
 * 100% fabricated stand-in with the same columns the script expects
 * (patient_id, cohort, AVAL, cnsr), so the real cohort-recode / PROC FREQ /
 * PROC LIFETEST / PROC REPORT logic runs unmodified against synthetic rows.
 */

Data cohort_os;
length cohort $10;
input patient_id $ cohort $ AVAL cnsr;
datalines;
P0001 NOAC     4.2  0
P0002 NOAC     8.7  1
P0003 NOAC     2.1  0
P0004 Warfarin 6.5  1
P0005 Warfarin 3.3  0
P0006 Warfarin 9.9  1
P0007 Aspirin  5.4  0
P0008 Aspirin  7.1  1
P0009 Aspirin  1.8  0
P0010 NOAC     10.2 1
P0011 Warfarin 4.4  0
P0012 Aspirin  6.6  1
;
run;

data cohort_os2;
length cat1 $10;
set cohort_os;
If cohort in ('NOAC') then
do;
cat1='NOAC';
ode=1;
END;
If cohort in ('Warfarin') then
do;
cat1='Warfarin';
ode=2;
end;
if cohort in ('Aspirin') then
do;
cat1='Aspirin';
ode=3;
end;
run;

proc sql;
select count(distinct patient_id) into :code1, :code2, :code3
from cohort_os2
group by ode
order by ode;
quit;

proc freq data=cohort_os2 ;
table ode/ out=OS1 NOCOL NOROW NOPERCENt nocum;
run;

proc freq data=cohort_os2;
table ode*CNSR/ out=OSCNSR NOCOL NOROW NOPERCENT;
run;

data combined_cnsr;
length category$80.;
set os1(in=a) oscnsr(in=b);
if a then do;
category='Number of subjects';
arrange=1;
class=1;end;
if b then do;
if cnsr=0 then do;category='^_^_^_^_^_^_'||'Number of subjects with an events (%)';
arrange=2;
class=2;end;
if cnsr=1 then do;category='^_^_^_^_^_^_'||'Number of subjects without an events(%)';
arrange=3;
class=2;
end;
end;
run;

data percent_cnsr;
length value$20.;
set combined_cnsr;
if cnsr=. then value=count;
if cnsr ne . then value=put(count,3.)||'('||put(percent,4.2)||'%'||')';
run;

proc sort data=percent_cnsr;by category class arrange;
run;

proc transpose data=percent_cnsr out=os_transpose;
by category arrange ;
id ode;
var value;run;

Data Blocks1(drop=  _name_);
set os_transpose;
rename '1'n=NOAC '2'n=Warfarin '3'n=Aspirin Category=Var;
class=1;
run;

/*second part - PROC LIFETEST */
proc sort data=cohort_os2;
by ode;
run;

ods output
Quartiles=Quartiles1;
proc lifetest data=cohort_os2  alpha=0.05 outsurv=outsurv1;
time AVAL*cnsr(1);
Strata ode;
run;

data CI;
length ci$20.;
set Quartiles1;
CI='('||put(Upperlimit,5.2)||','||put(lowerlimit,5.2)||')';
run;

proc print data=Blocks1;
run;

proc print data=CI;
run;
