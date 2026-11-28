/*==============================================================================
  ANALYSIS CODE - Bulletin of the World Health Organization submission
  (bagian 1-9: sudah dijalankan di Stata 17, 24 Nov 2026; bagian 10-13: baru)
  CEK SILANG: replikasi Python vs Stata
  Manuskrip SSGI 2024 (Soraya) - koreksi analisis + joint effect
  Data   : Dataset_Mei 2026.dta (n = 300.143)
  Dibuat : 24 Nov 2026

  Cara pakai:
    1. Ubah path di bagian 0.
    2. Jalankan seluruh file. Hasil tersimpan di log.
    3. Bandingkan output dengan angka "HARUS:" di komentar.
       Selisih 0,01 di desimal kedua masih wajar karena pembulatan.
       Selisih yang lebih besar berarti ada perbedaan koding; laporkan.

  Desain survei sama dengan analisis asli:
    svyset PSU [pw = w_ind_final], strata(STRATA) singleunit(centered)
==============================================================================*/

clear all
set more off
version 17

*---- 0. PATH (ubah sesuai komputer) -------------------------------------------
cd "~/Library/Mobile Documents/com~apple~CloudDocs/fetp 2021/Sibijaks award 2025/Soraya"
capture log close
log using "19 - Nov 2026 - Bulletin WHO submission/07_Analysis_code_SSGI2024.log", replace text

use "04 - Dataset/Dataset_Mei 2026.dta", clear
svyset PSU [pweight = w_ind_final], strata(STRATA) singleunit(centered)


/*==============================================================================
  1. CEK KODING (temuan review)
==============================================================================*/

* 1a. Label asuransi terbalik: 0 = PUNYA (P411 kode 1-30), 1 = TIDAK PUNYA (kode 32)
*     HARUS: kode 32 seluruhnya jatuh di asuransi==1 (133.469 anak)
tab P411_anak asuransi if P411_anak >= 25, missing
svy: tab asuransi, percent
*     HARUS: asuransi==0 (punya) = 53,42%

* 1b. Pemanfaatan asuransi hanya ditanyakan pada anak berasuransi
*     HARUS: semua manfaat_asuransi non-missing berada di asuransi==0
tab asuransi manfaat_asuransi, missing

* 1c. Riwayat ASI hanya untuk anak 0-23 bulan
*     HARUS: riw_asi missing seluruhnya untuk umur >= 24 bulan
gen byte u24 = P4072_anak < 24
tab u24 riw_asi, missing


/*==============================================================================
  2. VARIABEL
==============================================================================*/

* --- variabel model asli (sesuai do-file Soraya) ---
gen byte jawa = !inlist(P101, 31, 32, 33, 34, 35, 36)   // 1 = luar Jawa
gen byte umur6 = (P4072_anak > 6) if !missing(P4072_anak)
gen byte hh_gt4 = (P202 > 4) if !missing(P202)

* --- variabel koreksi ---
gen byte rural   = (lokasi == 2)                                  // 1 kota, 2 desa
gen byte agecat  = irecode(P4072_anak, 5, 11, 23, 35, 47)         // 0=0-5 ... 5=48-59 bln
label define agecat 0 "0-5" 1 "6-11" 2 "12-23" 3 "24-35" 4 "36-47" 5 "48-59"
label values agecat agecat
gen byte insured = inrange(P411_anak, 1, 31) if !missing(P411_anak) // 1 = PUNYA asuransi
gen byte neverbf = (riw_asi == 2) if inlist(riw_asi, 1, 2)        // 1 = tidak pernah ASI
gen byte unsafe_water = (air_minum >= 1) if !missing(air_minum)   // risiko sedang/tinggi

* --- antropometri dengan flag WHO (z hilang / tidak plausibel -> missing) ---
gen byte st = (haz06 < -2) if inrange(haz06, -6, 6) & !missing(haz06)
gen byte wa = (whz06 < -2) if inrange(whz06, -5, 5) & !missing(whz06)
gen byte uw = (waz06 < -2) if inrange(waz06, -6, 5) & !missing(waz06)

* --- CIAF: 7 kelompok saling eksklusif ---
gen byte ciaf = .
replace ciaf = 0 if st==0 & wa==0 & uw==0
replace ciaf = 1 if st==1 & wa==0 & uw==0
replace ciaf = 2 if st==0 & wa==1 & uw==0
replace ciaf = 3 if st==0 & wa==0 & uw==1
replace ciaf = 4 if st==1 & wa==0 & uw==1
replace ciaf = 5 if st==0 & wa==1 & uw==1
replace ciaf = 6 if st==1 & wa==1          // stunting + wasting (+/- underweight)
label define ciaf 0 "Tidak ada" 1 "Stunting saja" 2 "Wasting saja" 3 "Underweight saja" ///
                  4 "Stunting+UW" 5 "Wasting+UW" 6 "Stunting+wasting"
label values ciaf ciaf
gen byte anyfail = (ciaf > 0) if !missing(ciaf)

* HARUS (n tidak tertimbang): 0=215.949  1=25.016  2=6.065  3=7.328
*                             4=23.593   5=11.594  6=7.774
tab ciaf, missing

* --- 2x2 stunting x wasting ---
gen byte sw = .
replace sw = 0 if st==0 & wa==0
replace sw = 1 if st==1 & wa==0
replace sw = 2 if st==0 & wa==1
replace sw = 3 if st==1 & wa==1
label define sw 0 "Tidak keduanya" 1 "Stunting saja" 2 "Wasting saja" 3 "Keduanya"
label values sw sw

* --- 2x2 air minum x sanitasi ---
gen byte ws = .
replace ws = 0 if unsafe_water==0 & sarana_BAB==0
replace ws = 1 if unsafe_water==1 & sarana_BAB==0
replace ws = 2 if unsafe_water==0 & sarana_BAB==1
replace ws = 3 if unsafe_water==1 & sarana_BAB==1


/*==============================================================================
  3. REPRODUKSI TABEL 4 MANUSKRIP (model asli, untuk cek)
     HARUS: n = 53.821 (ARI), 53.825 (diare), 53.847 (pneumonia), 53.815 (TB)
            -> hanya anak 0-23 bulan yang berasuransi
     aOR luar Jawa: ARI 0,41 (0,35-0,47); diare 0,62 (0,54-0,71);
                    pneumonia 0,53 (0,43-0,65); TB 0,29 (0,20-0,42)
     aOR tidak memakai asuransi: 0,54; 0,47; 0,17; 0,19
     i.asuransi akan "omitted" (konstan dalam sampel)
==============================================================================*/
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== MODEL ASLI: `y' ==="
    svy: logistic `y' i.rural i.jawa i.JK i.umur6 i.stunted_new i.wasted_new ///
        i.underweight_new i.riw_asi i.hh_gt4 i.asuransi i.manfaat_asuransi   ///
        i.air_minum i.air_lain i.sarana_BAB, baselevel
    di as text "n model = " e(N)
    sum P4072_anak if e(sample)          // HARUS: max = 23
}


/*==============================================================================
  4. MODEL A (koreksi): 0-59 bulan, any anthropometric failure,
     kepemilikan asuransi, tanpa pemanfaatan asuransi
     HARUS anyfail: ARI 1,12 (1,04-1,20); diare 1,30 (1,21-1,39);
                    pneumonia 1,28 (1,11-1,47); TB 2,84 (2,35-3,43)
     HARUS insured: ARI 1,07 (1,00-1,15); diare 0,99 (0,93-1,06);
                    pneumonia 2,28 (1,90-2,74); TB 3,24 (2,53-4,15)
     HARUS n: 296.206 / 296.194 / 296.409 / 296.307
==============================================================================*/
local adj i.jawa i.rural i.JK i.agecat i.hh_gt4 i.insured i.air_minum i.air_lain i.sarana_BAB

foreach y in ispa diare pneumonia tbc {
    di as result _n "=== MODEL A: `y' ==="
    svy: logistic `y' i.anyfail `adj'
}


/*==============================================================================
  5. MODEL B: 0-23 bulan + riwayat ASI
     HARUS neverbf: ARI 1,26 (1,03-1,55); diare 1,58 (1,32-1,89);
                    pneumonia 1,26 (0,78-2,04); TB 1,41 (0,76-2,63)
     HARUS anyfail: 1,11 (0,98-1,25); 1,23 (1,10-1,37); 1,30 (1,06-1,60); 3,02 (2,18-4,18)
     HARUS n: 103.827 / 103.831 / 103.891 / 103.838
     Catatan: Python membatasi sampel (setara "if"). Untuk publikasi, pakai
     svy, subpop(u24): ... (CI bisa berbeda sedikit).
==============================================================================*/
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== MODEL B (0-23 bln): `y' ==="
    svy: logistic `y' i.anyfail i.neverbf i.jawa i.rural i.JK i.agecat ///
        i.hh_gt4 i.insured i.air_minum i.air_lain i.sarana_BAB if u24 == 1
}


/*==============================================================================
  6. JOINT EFFECT A: CIAF (Table X / Figure 1)
     HARUS (aOR vs "tidak ada"):
                     ARI               Diare             Pneumonia         TB
     Stunting saja   1,06 (0,94-1,20)  1,15 (1,02-1,30)  1,24 (0,98-1,56)  1,67 (1,16-2,39)
     Wasting saja    0,89 (0,72-1,12)  1,15 (0,91-1,45)  0,95 (0,63-1,44)  1,91 (1,07-3,42)
     UW saja         1,19 (0,98-1,44)  1,44 (1,19-1,74)  1,56 (1,02-2,36)  2,73 (1,58-4,73)
     Stunting+UW     1,19 (1,06-1,33)  1,33 (1,19-1,48)  1,31 (1,05-1,64)  2,69 (2,04-3,54)
     Wasting+UW      1,07 (0,91-1,25)  1,30 (1,12-1,51)  1,08 (0,83-1,40)  3,99 (2,84-5,60)
     Stunting+wast.  1,28 (1,06-1,55)  1,69 (1,43-2,00)  1,64 (1,18-2,27)  6,76 (4,79-9,54)
==============================================================================*/
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== CIAF: `y' ==="
    svy: logistic `y' i.ciaf `adj'
}

* Prevalensi outcome per kelompok CIAF (tertimbang)
* HARUS kira-kira: TB 0,38% (tidak ada) -> 2,05% (stunting+wasting);
*                  diare 3,84% -> 6,29%
* (Python menghitung outcome missing sebagai 0, jadi bisa beda di desimal kedua)
foreach y in ispa diare pneumonia tbc {
    svy: mean `y', over(ciaf)
}


/*==============================================================================
  7. JOINT EFFECT B: interaksi stunting x wasting (Figure 2)
     Rumus (Knol & VanderWeele 2012; CI metode delta, Hosmer & Lemeshow 1992):
       RERI = OR11 - OR10 - OR01 + 1
       AP   = RERI / OR11
       S    = (OR11 - 1) / [(OR10 - 1) + (OR01 - 1)]  -> CI dari ln(S)
       Multiplikatif = OR11 / (OR10 x OR01)
     HARUS:
       Outcome   OR10  OR01  OR11  RERI (95% CI)        AP (95% CI)          S (95% CI)         Mult (95% CI)
       ARI       1,11  1,00  1,28  0,16 (-0,12 to 0,43) 0,12 (-0,07 to 0,32) 2,34 (0,49-11,25)  1,14 (0,91-1,44)
       Diare     1,22  1,24  1,67  0,22 (-0,10 to 0,54) 0,13 (-0,05 to 0,30) 1,48 (0,84-2,59)   1,11 (0,89-1,38)
       Pneumonia 1,25  1,02  1,61  0,34 (-0,25 to 0,93) 0,21 (-0,10 to 0,52) 2,25 (0,54-9,29)   1,26 (0,83-1,92)
       TB        2,05  3,19  6,47  2,22 (-0,07 to 4,52) 0,34 (0,08 to 0,60)  1,68 (1,04-2,74)   0,99 (0,61-1,60)
     Catatan: Python memakai distribusi t (df = jumlah PSU - jumlah strata).
     Dengan df > 30.000, beda dengan z dari nlcom bisa diabaikan.
==============================================================================*/
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== INTERAKSI STUNTING x WASTING: `y' ==="
    svy: logistic `y' i.sw `adj'
    nlcom (RERI: exp(_b[3.sw]) - exp(_b[1.sw]) - exp(_b[2.sw]) + 1)                  ///
          (AP:   (exp(_b[3.sw]) - exp(_b[1.sw]) - exp(_b[2.sw]) + 1) / exp(_b[3.sw])) ///
          (lnS:  ln((exp(_b[3.sw]) - 1) / (exp(_b[1.sw]) + exp(_b[2.sw]) - 2))), post
    * S dan CI-nya = exp(lnS)
    di as text "S = " %5.2f exp(_b[lnS]) "  (95% CI " ///
        %5.2f exp(_b[lnS] - invnormal(.975)*_se[lnS]) "-" ///
        %5.2f exp(_b[lnS] + invnormal(.975)*_se[lnS]) ")"
    * interaksi multiplikatif (estimasi ulang karena nlcom, post mengganti e())
    quietly svy: logistic `y' i.sw `adj'
    lincom 3.sw - 1.sw - 2.sw, eform
}


/*==============================================================================
  8. JOINT EFFECT C: air minum tidak aman x sanitasi berisiko (suplemen)
     Kovariat: tanpa air minum & sarana BAB, ditambah stunting & wasting (flag WHO)
     HARUS:
       Outcome   air saja           sanitasi saja      keduanya           RERI (95% CI)          Mult (95% CI)
       ARI       1,13 (0,93-1,37)   1,24 (0,96-1,60)   1,64 (1,17-2,31)   0,27 (-0,31 to 0,84)   1,17 (0,79-1,73)
       Diare     1,01 (0,85-1,21)   1,59 (1,35-1,87)   1,17 (0,82-1,67)   -0,43 (-0,88 to 0,02)  0,73 (0,51-1,04)
       Pneumonia 1,02 (0,64-1,60)   1,32 (0,80-2,19)   1,34 (0,49-3,66)   0,00 (-1,47 to 1,47)   1,00 (0,32-3,08)
       TB        1,05 (0,56-1,95)   0,76 (0,43-1,35)   2,68 (0,98-7,33)   1,87 (-0,55 to 4,29)   3,36 (1,21-9,28)
==============================================================================*/
local adj2 i.jawa i.rural i.JK i.agecat i.hh_gt4 i.insured i.air_lain i.st i.wa

foreach y in ispa diare pneumonia tbc {
    di as result _n "=== INTERAKSI AIR x SANITASI: `y' ==="
    svy: logistic `y' i.ws `adj2'
    nlcom (RERI: exp(_b[3.ws]) - exp(_b[1.ws]) - exp(_b[2.ws]) + 1)
    lincom 3.ws - 1.ws - 2.ws, eform
}


/*==============================================================================
  9. MULTIMORBIDITAS (deskriptif)
     HARUS (tertimbang, n = 297.159 dengan 4 outcome lengkap):
       0 penyakit 90,30%; 1 = 8,69%; 2 = 0,94%; 3 = 0,06%; 4 = 0,01%
==============================================================================*/
egen byte nmiss = rowmiss(ispa diare pneumonia tbc)
egen byte nmorb = rowtotal(ispa diare pneumonia tbc) if nmiss == 0
count if nmiss == 0
svy: tab nmorb, percent


/*==============================================================================
  10. TABLE 1: prevalensi outcome per karakteristik (sampel analitik, CIAF tidak missing)
      HARUS (contoh): umur 0-5 bln TB 0,04%; 12-23 bln TB 0,84%;
                      perempuan diare 3,72%; laki-laki diare 4,44%
==============================================================================*/
gen byte analytic = !missing(ciaf)
svy, subpop(analytic): tab agecat, percent
foreach y in ispa diare pneumonia tbc {
    foreach v in agecat JK rural jawa hh_gt4 insured air_minum air_lain sarana_BAB ciaf {
        di as result _n "=== Prevalensi `y' menurut `v' ==="
        svy, subpop(analytic): mean `y', over(`v')
    }
}
* Proporsi kegagalan antropometri menurut jenis kelamin
* HARUS: anyfail perempuan 23,48% / laki-laki 25,70%; S+W 1,81% / 2,60%
gen byte sw_both = (ciaf == 6) if !missing(ciaf)
svy: mean anyfail sw_both, over(JK)


/*==============================================================================
  11. TABEL S1: OR kasar CIAF
      HARUS stunting+wasting: ARI 1,13 (0,94-1,37); diare 1,68 (1,43-1,99);
                              pneumonia 1,44 (1,03-2,00); TB 5,46 (3,92-7,62)
==============================================================================*/
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== CRUDE CIAF: `y' ==="
    svy: logistic `y' i.ciaf
}


/*==============================================================================
  12. TABEL S2: sensitivitas
      A. Efek tetap provinsi. HARUS stunting+wasting TB 6,98 (4,93-9,88);
         interaksi TB: RERI 2,28 (-0,10 to 4,66), AP 0,34 (0,08-0,61), S 1,68 (1,03-2,73)
      B. Umur 0-23 bulan + ASI. HARUS stunting+wasting TB 7,62 (3,93-14,79)
==============================================================================*/
local adjp i.P101 i.rural i.JK i.agecat i.hh_gt4 i.insured i.air_minum i.air_lain i.sarana_BAB
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== S2A PROVINSI: `y' ==="
    svy: logistic `y' i.ciaf `adjp'
    svy: logistic `y' i.sw `adjp'
    nlcom (RERI: exp(_b[3.sw]) - exp(_b[1.sw]) - exp(_b[2.sw]) + 1)                  ///
          (AP:   (exp(_b[3.sw]) - exp(_b[1.sw]) - exp(_b[2.sw]) + 1) / exp(_b[3.sw])) ///
          (lnS:  ln((exp(_b[3.sw]) - 1) / (exp(_b[1.sw]) + exp(_b[2.sw]) - 2)))
}
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== S2B 0-23 BULAN + ASI: `y' ==="
    svy: logistic `y' i.ciaf i.neverbf i.jawa i.rural i.JK i.agecat i.hh_gt4 ///
        i.insured i.air_minum i.air_lain i.sarana_BAB if u24 == 1
}


/*==============================================================================
  13. TABEL S3: dipilah menurut jenis kelamin (SAGER) + uji modifikasi efek
      HARUS stunting+wasting TB: perempuan 5,58 (3,48-8,96); laki-laki 7,56 (4,71-12,13)
      HARUS p interaksi jenis kelamin x CIAF: ARI 0,234; diare 0,677;
                                              pneumonia 0,078; TB 0,371
==============================================================================*/
local adjns i.jawa i.rural i.agecat i.hh_gt4 i.insured i.air_minum i.air_lain i.sarana_BAB
foreach y in ispa diare pneumonia tbc {
    di as result _n "=== S3 PEREMPUAN: `y' ==="
    svy: logistic `y' i.ciaf `adjns' if JK == 0
    di as result _n "=== S3 LAKI-LAKI: `y' ==="
    svy: logistic `y' i.ciaf `adjns' if JK == 1
    di as result _n "=== S3 UJI INTERAKSI: `y' ==="
    quietly svy: logistic `y' i.ciaf##i.JK `adjns'
    testparm i.ciaf#i.JK
}

log close
