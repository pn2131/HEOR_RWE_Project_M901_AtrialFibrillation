/* Adapted from Scripts/Cohort_dataset.sas
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original reads b1.medication / b1.patient / b1.condition — locked
 * datasets built from restricted-access claims/EHR extracts (never checked
 * into the repo per its README). `medication_raw` and `condition_raw` below
 * are small, 100% fabricated stand-ins with the same columns the script
 * expects, so the real NDC/medication-name cohort-assignment logic and the
 * comorbidity flag logic (stroke/bleed/CHF/HTN/etc.) run unmodified.
 */

data medication_raw;
  length patient_id $8 medication_name $30 request_date_c $10;
  input patient_id $ ndc medication_name $ request_date_c $;
  informat request_date_c $10.;
  request_date = input(request_date_c, mmddyy10.);
  format request_date mmddyy10.;
  datalines;
P0001 3089421   Apixaban    01/15/2018
P0002 5970108   Dabigatran  03/22/2019
P0003 50458577  Rivaroxaban 06/10/2020
P0004 31722327  Warfarin    02/05/2018
P0005 2802100   Aspirin     11/30/2019
P0006 3089421   Apixaban    07/17/2020
P0007 99999999  Ibuprofen   04/01/2019
P0008 31722327  Warfarin    09/09/2018
P0009 2802100   Aspirin     05/05/2020
P0010 636297747 Apixaban    12/12/2019
;
run;

/*inclusion criteria 3 - patient who took NOAC/Warfarin/Aspirin during the index period - 01Jan2017 to 01Jan2021 */
data medication1;
set medication_raw;
length cohort $20;
format request_date mmddyy10.;
if ndc in (3089421 636297747) or Index (upcase(medication_name), "APIXABAN")
then do;
Cohort="NOAC";
CohortN=1;
end;
else if ndc in (5970108) or Index(upcase(medication_name), "DABIGATRAN")
then do;
Cohort="NOAC";
CohortN=1;
end;
else if ndc in (50458577) or Index(upcase(medication_name), "RIVAROXABAN")
then do;
Cohort="NOAC";
CohortN=1;
end;
else if ndc in (31722327) or Index(upcase(medication_name), "WARFARIN")
then do;
Cohort="Warfarin";
CohortN=2;
end;
else if ndc in (2802100) or Index(upcase(medication_name), "ASPIRIN")
then do;
Cohort="Aspirin";
CohortN=3;
end;
run;

/*inclusion criteria 3 continued - Index period - 01Jan2017 to 01Jan2021 */
proc sort data=medication1 out=medication2 /* we don't want any duplocates, so --> */ nodupkey;
where /*remove missing char values*/ (Cohort ne '') and ('01Jan2017'd <=request_date <='01Jan2021'd);
by Cohort patient_id medication_name;
run;

proc print data=medication2;
run;

data condition_raw;
  length patient_id $8 code $8 condition_date_c $10;
  input patient_id $ code $ condition_date_c $;
  informat condition_date_c $10.;
  condition_date = input(condition_date_c, mmddyy10.);
  format condition_date mmddyy10.;
  datalines;
P0001 I4891 01/10/2018
P0002 I480  02/12/2019
P0003 I4891 05/01/2020
P0004 M8100 03/03/2018
P0005 I4891 10/10/2019
P0006 I482  06/06/2020
P0007 I4891 03/15/2019
P0008 I489  08/08/2018
P0009 I4891 04/04/2020
P0010 I63   01/01/2019
P0011 I60X  09/09/2020
;
run;

/* 1. Stroke flag (from the repo's comorbidity block) */
data stroke;
set condition_raw;
strok1=substr(code, 1, 3);
strok2=substr(code, 1, 4);
if strok1 in ('I63','I69', 'G45') or strok2 in ('I693', 'G459') then stroke=1;
else stroke=2;
if stroke=2 then delete;
run;

/* 2. bleed flag */
data bleed;
set condition_raw;
substr3 = substr(code, 1, 3);
substr4 = substr(code, 1, 4);
Substr5=substr(code,1,5);
if substr3 in ('I60', 'I61', 'I62','D62','R58') or
substr4 in ('I690', 'I691', 'I692', 'S064','S065', 'S066', 'S068', 'I850', 'I983',
'K226', 'K228', 'K250', 'K252',
'K254', 'K256', 'K260', 'K262', 'K264', 'K266', 'K270', 'K272', 'K274',
'K276', 'K280', 'K282', 'K284', 'K286', 'K290',  'K625', 'K920', 'K921', 'K922',
'H448', 'H356', 'H313', 'H210', 'H113', 'H052', 'H470', 'H431', 'I312',
'N020', 'N021', 'N022', 'N023', 'N024', 'N025', 'N026', 'N027', 'N028', 'N029', 'N421', 'N831', 'N857',
'N920', 'N923', 'N930', 'N938', 'N939', 'M250',
'R233', 'R040', 'R041', 'R042', 'R048', 'R049', 'T792', 'T810', 'N950', 'R310', 'R311', 'R318',
'T455', 'Y442', 'D683') or substr5 in ('K2211','K3181', 'K5521','H3572')then bleed = 1;
 else bleed = 2;
 if bleed = 2 then delete;
run;

proc print data=stroke;
run;

proc print data=bleed;
run;
