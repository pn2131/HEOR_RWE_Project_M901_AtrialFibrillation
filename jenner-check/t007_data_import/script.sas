/* Adapted from Scripts/01_data_import.sas
 * (pn2131/HEOR_RWE_Project_M901_AtrialFibrillation)
 *
 * The original imports ten CSVs from a restricted-access local extract
 * folder (/home/u62744457/HEOR_DATA/Task A/*.csv, never checked into the
 * repo per its README) via PROC IMPORT, then rebuilds character-typed
 * patient_id/encounter_id columns and PROC COMPAREs against a QA copy.
 * Here one representative import+recode pipeline (allergy.csv) is kept,
 * with 100% fabricated inline CSV rows standing in for the restricted
 * extract and the PROC IMPORT DATAFILE= path pointed at that inline file's
 * relative sibling instead of the original absolute path -- the IMPORT,
 * rename/PUT-format recode, and PROC CONTENTS logic all run unmodified.
 */

filename allergy temp;

data _null_;
  file allergy;
  put "patient_id,encounter_id,allergy_type,severity";
  put "10001,50001,Penicillin,Moderate";
  put "10002,50002,Peanuts,Severe";
  put "10003,50003,Latex,Mild";
  put "10004,50004,Penicillin,Severe";
  put "10005,50005,Shellfish,Moderate";
  put "10006,50006,Pollen,Mild";
  put "10007,50007,Peanuts,Moderate";
  put "10008,50008,Latex,Severe";
run;

/* Assign library for imported files/tables to manipulate later */
libname HEOR_A (work);

/* Importing allergy.csv. It will be stored in work library */
proc import datafile=allergy
  dbms=csv
  out=allergy_import
  replace;
  guessingrows=max;
  run;
proc contents data=allergy_import;
  run;

data HEOR_A.allergyChar;
  set work.allergy_import (rename=(patient_id=Charpatient_id encounter_id=Charencounter_id));
  drop Charpatient_id Charencounter_id;
  patient_id=put(Charpatient_id, comma12.);
  encounter_id=put(Charencounter_id, comma12.);
  Format patient_id comma12.;
  Format encounter_id comma12.;
  run;
proc contents data=HEOR_A.allergyChar;
run;

proc print data=HEOR_A.allergyChar;
run;
