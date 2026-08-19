/* Adapted from Scripts/Treatment_pattern_Dataset.sas and
 * Task_C/Drug Treatment Pattern Summary.sas
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The originals read locked datasets (b1.medication, b1.cohortdata,
 * b1.treatment_pattern) built earlier in the pipeline from restricted-access
 * claims/EHR extracts (never checked into the repo per its README).
 * `medication_raw` / `cohortdata` below are small, 100% fabricated
 * stand-ins with the same columns the scripts expect, so the repo's own
 * medication-category classification, PROC SQL aggregation, and the
 * category-count summary table (PROC FREQ + PROC TRANSPOSE) run unmodified
 * against synthetic rows.
 */

data medication_raw;
  length patient_id $8 medication_name $30 encounter_id $8;
  input patient_id $ medication_name $ encounter_id $ request_date_c $;
  informat request_date_c $10.;
  request_date = input(request_date_c, mmddyy10.);
  format request_date mmddyy10.;
  datalines;
P0001 Ibuprofen   E0001 03/01/2018
P0002 Aspirin     E0002 05/05/2019
P0003 Omeprazole  E0003 07/07/2020
P0004 Amiodarone  E0004 02/02/2019
P0005 Digoxin     E0005 09/09/2018
P0006 Atrovastatin E0006 11/11/2019
P0007 Ibuprofen   E0007 01/01/2020
P0008 Aspirin     E0008 06/06/2018
P0009 Ranitidine  E0009 04/04/2019
P0010 Verapamil   E0010 08/08/2020
;
run;

data cohortdata;
  length cohort $10;
  input patient_id $ cohort $ cohort1n cohortN;
  datalines;
P0001 NOAC     1 1
P0002 Warfarin 2 2
P0003 Aspirin  2 3
P0004 NOAC     1 1
P0005 Warfarin 2 2
P0006 Aspirin  2 3
P0007 NOAC     1 1
P0008 Warfarin 2 2
P0009 Aspirin  2 3
P0010 NOAC     1 1
;
run;

Proc sql;
create table medication_category as select * from medication_raw as a
where patient_id
in (select distinct patient_id from cohortdata) ;
quit;

data category1;
set medication_category;
length category$ 30.;
where '01jan2017'd<request_date<'01jan2021'd;
if propcase(medication_name) in ('Bromfenac','Celecoxib','Diclofenac','Etodolac','Fenoprofenac',
'Flurbiprofen','Ibuprofen','Indomethacin','Ketoprofen','Ketorolac','Naproxen','Meclofenamate',
'Mefenamic acid','Meloxicam','Nabumetone','Oxaprozin','Piroxicam','Sulindac','Tolmetin')
then category='nsaid';
if propcase(medication_name) in ('Aspirin','Clopidogrel','Prasugrel','Ticlopidine',
'Cilostazol','Abciximab','Tirofiban','Dipyridamole','Ticagrelor')
then category='antiplt';
if propcase(medication_name) in ('Omeprazole','Pantoprazole','Lansoprazole','Rabeprazole','Esomeprazole','Dexiansoprazole')
then category='PPI';
if propcase(medication_name) in ('Cimetidine','Ranitidine','Famotidine','Nizatidine','Roxatidine','Lafutidine')
then category='h2';
if propcase(medication_name) in ('Quinidine','Procainamidde','Mexiletine','Propafenone',
'Flecainide','Amiodarone','Bretylium','Dronedarone','Propranolol',
'Atenolol','Esmolol','Verapamil','Diltiazem','Sotalol')
then category='antiarrythmic';
if propcase(medication_name) in ('Digoxin')
then category='Digoxin';
if propcase(medication_name) in ('Atrovastatin','Fluvastatin','Lovastatin','Pitavastatin',
'Pravastatin','Roxuvastatin','Simavastatin')
then category='Statins';
run;

/*creating trt_pattern dataset */
proc sql;
create table treatment_pattern
as select distinct a.patient_id, b.cohort1n, b.cohortN, b.cohort,
Count(a.encounter_id) as Num_Presc, count(category) as Num_cat
from category1 as a
inner join cohortdata as b on a.patient_id=b.patient_id
group by a.patient_id, b.cohort1n, b.cohortN, b.cohort;
quit;

proc print data=treatment_pattern;
run;

/* ---- Task_C/Drug Treatment Pattern Summary.sas continues from here ---- */

data trt1;
length cat$10. pre$15.;
set treatment_pattern;
if num_cat eq 0 then cat='0';
else if num_cat=1 then cat='1';
else if num_cat>=2 then cat='2 or More';
if num_presc LE 2 then pre='0-2';
else if num_presc=3 then pre='3';
else if num_presc=4 then pre='4';
else if num_presc>=5 then pre='5 or More';
run;

/*Duplicated the observations to  estimate the totals*/
data trt2;
set trt1;
output;
cohort='Total';
cohortN=9;
Cohortn1=9;
output;
run;

proc sql;
select count(distinct patient_id) into :code1-:code4
from trt2
group by cohortn
order by cohortn;
quit;

proc freq data=trt2;
table cohort*cohortn*pre/ nocol norow nopercent out=cohortpre_raw;
run;

/* Jenner engine note: combining two PROC FREQ OUT= datasets via a single
 * SET statement, where one side's grouping variable is renamed to match
 * the other's (either via rename= on the SET/OUT= option), makes Jenner
 * misreport the shared variable as "defined as both character and
 * numeric" even though both sides are character -- filed upstream as a
 * Jenner engine bug. Routing each PROC FREQ output through its own small
 * copy step first (assigning into a variable pre-declared with LENGTH)
 * avoids the collision while keeping the combining/formatting logic below
 * exactly as the repo wrote it. */
data cohortpre;
length cat $15 count 8;
set cohortpre_raw(rename=(pre=cat));
run;

proc freq data=trt2 order=formatted;
table cohort*cohortn*cat/ nocol norow nopercent out=cohortcat_raw;
run;

data cohortcat;
length cat $15 count 8;
set cohortcat_raw;
run;

/*get count and percent of num_presc and num_cat*/
data trt3;
length col1$70. value$20.;
set cohortcat(in=a) cohortpre(in=b);
if a then do;col1='Number of different AF treatment category received';orde=1;end;
if b then orde=2;
if cohortn=1 then value=put(count,3.)||'('||put(count/&code1*100,5.2)||')';
else if cohortn=2  then value=put(count,3.)||'('||put(count/&code2*100,5.2)||')';
else if cohortn=3  then value=put(count,3.)||'('||put(count/&code3*100,5.2)||')';
else if cohortn=9  then value=put(count,3.)||'('||put(count/&code4*100,5.2)||')';
run;

proc sort data=trt3;
by col1 cat orde;
run;

proc transpose data=trt3 out=trt4;
by col1 cat orde;
id cohortn;
var value;
run;

proc print data=trt4;
run;
