/* Adapted from Task_C/Demographic & Baseline Characteristics SummaryS
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original reads a locked cohort dataset (b1.cohortdata) built earlier
 * in the pipeline from restricted-access claims/EHR extracts. Those inputs
 * are never checked into the repo (see README "Confidential Information").
 * Here `cohortdata` is a small, 100% fabricated stand-in with the same
 * columns the script expects (cha2ds2, hasbled, year, gender, race,
 * cohort, patient_id) so the real classification + %percent/%convert
 * macro logic below runs unmodified against synthetic rows.
 */

data cohortdata;
  length patient_id $8 cohort $10 gender $6 race $40;
  input patient_id $ cohort $ gender $ race $ cha2ds2 hasbled year agecat_src $;
  datalines;
P0001 NOAC     Male   White                             4 2 2020 A
P0002 NOAC     Female White                             3 3 2019 B
P0003 Warfarin Male   Black_Or_African_American         5 1 2018 C
P0004 Aspirin  Female Asian                             1 4 2020 A
P0005 NOAC     Male   White                             2 2 2019 A
P0006 Warfarin Female White                              6 5 2018 C
P0007 Aspirin  Male   Black_Or_African_American         3 3 2020 B
P0008 NOAC     Female Asian                             4 1 2019 A
P0009 NOAC     Male   White                             2 2 2020 A
P0010 Warfarin Female White                              5 4 2018 C
P0011 Aspirin  Male   Other_Race                        1 1 2019 A
P0012 NOAC     Female White                             3 3 2020 B
P0013 NOAC     Male   Black_Or_African_American         4 2 2018 B
P0014 Warfarin Female White                              6 5 2019 C
P0015 Aspirin  Male   White                             2 2 2020 A
P0016 NOAC     Female Asian                             3 3 2019 B
P0017 NOAC     Male   White                             5 4 2018 C
P0018 Warfarin Female White                              1 1 2020 A
P0019 Aspirin  Male   Black_Or_African_American         4 2 2019 B
P0020 NOAC     Female White                             2 2 2018 A
;
run;

data reorganize;
length cha$20.;
set cohortdata;
if agecat_src='A' then agecat='<65';
else if agecat_src='B' then agecat='65=< to 75';
else if agecat_src='C' then agecat='75<';
race=tranwrd(race, '_', ' ');
if cha2ds2 LE 2 then
cha='0-2';
else if cha2ds2=3 then
cha='3';
else if cha2ds2=4 then
cha='4';
else if cha2ds2>=5 then
cha='>=5';
if hasbled LE 2 then
hads='<=2';
if hasbled GE 3 then
hads='>=3';
if year=2020 then
years='2020';
if year=2019 then
years='2019';
if year=2018 then
years='2018';
run;

/*Duplicated the observations to  estimate the totals*/
data total;
set reorganize;
output;
cohort='Total';
output;
run;

/*Categorize cohort to the three drug varients*/
Data cohort_code;
set total;
length cohort_cat $9.;
if cohort in ('Aspirin') then
do;
cohort_cat='Aspirin';
Cohort_code=1;
end;
If cohort in ('Warfarin') then
do;
cohort_cat='Warfarin';
Cohort_code=2;
end;
If cohort in ('NOAC') then
do;
cohort_cat='NOAC';
Cohort_code=3;
END;
If cohort in ('Total') then
do;
cohort_cat='Total';
Cohort_code=4;
end;
run;

/*Estimated the count of patients taking each drug*/
proc sql;
select count(distinct patient_id) into :code1 - :code4
from cohort_code
group by cohort_code order by cohort_code;
quit;

%put &code1. &code2. &code3. &code4.;

/*Creating a table for the count of patients taking each drugg under each
subCategory-frequency,categorizing the variable,transposed them and calculated theor percentage*/
proc freq data=cohort_code;
table gender*cohort_cat/ out=sex;
run;

data gender;
set sex;
length var$9.;
if gender='Male' then
do;
var='Male';
orde=1;
end;
if gender='Female' then
do;
var='Female';
orde=2;
end;
run;

proc sort data=gender;
by orde var;
run;

proc transpose data=gender out=gender1;
by orde var;
id cohort_cat;
var count;
run;

%macro percent(output, input);

data &output(drop=Aspirin Warfarin NOAC Total _NAME_ _LABEL_);
set &input;
length Aspirin1$12. Warfarin1$12. NOAC1$12. Total1$12.;
if aspirin=. then
aspirin1='0||(0)';
else
aspirin1=put(aspirin, 3.)||'('||put(Aspirin/&code1*100, 4.1)||')';
if Warfarin=. then
Warfarin1='0||(0)';
else
Warfarin1=put(Warfarin, 3.)||'('||put(Warfarin/&code2*100, 4.1)||')';
if NOAC=. then
NOAC1='0||(0)';
else
NOAC1=put(NOAC, 3.)||'('||put(NOAC/&code3*100, 4.1)||')';
if Total=. then
Total1='0||(0)';
else
Total1=put(Total, 3.)||'('||put(Total/&code4*100, 4.1)||')';
run;
%mend;
%percent (Genderr, gender1);

/*CHA2DS2*/
proc freq data=cohort_code;
table cha*cohort_cat/ out=cha2 NOROW NOCOL;
run;

data cha3;
set cha2;
if cha='0-2' then
do;
var='0-2';
orde=1;
end;
if cha='3' then
do;
var='3';
orde=2;
end;
if cha='4' then
do;
var='4';
orde=3;
end;
if cha='>=5' then
do;
var='>=5';
orde=4;
end;
run;

proc sort data=cha3;
by orde var ;
run;

proc transpose data=cha3 out=cha4;
by orde var;
id cohort_cat;
var count;
run;

data CHA5(drop=Aspirin Warfarin NOAC Total _NAME_ _LABEL_);
set cha4;
length Aspirin1$12. Warfarin1$12. NOAC1$12. Total1$12.;
if aspirin=. then
aspirin1='0||(0)';
else
aspirin1=put(aspirin, 3.)||'('||put(Aspirin/&code1*100, 4.1)||')';
if Warfarin=. then
Warfarin1='0||(0)';
else
Warfarin1=put(Warfarin, 3.)||'('||put(Warfarin/&code2*100, 4.1)||')';
if NOAC=. then
NOAC1='0||(0)';
else
NOAC1=put(NOAC, 3.)||'('||put(NOAC/&code3*100, 4.1)||')';
if Total=. then
Total1='0||(0)';
else
Total1=put(Total, 3.)||'('||put(Total/&code4*100, 4.1)||')';
run;

%macro convert(output, input);

data &output(drop=Aspirin1 Warfarin1 NOAC1 Total1);
length var$90. Aspirin$10. Warfarin$10. NOAC$10. Total$10.;
set &input;
Aspirin=Aspirin1;
Warfarin=Warfarin1;
NOAC=NOAC1;
Total=Total1;
run;
%mend;
%convert(Gender2, genderr);
%convert(hadSCORE, CHA5);

proc print data=Gender2;
run;

proc print data=hadSCORE;
run;
