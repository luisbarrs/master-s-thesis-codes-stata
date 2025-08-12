/*******************************************************************************
  Masther's thesis data analysis code:
  "Determinantes de los ingresos en jovenes trabajadores independientes en Peru, 2017-2022"
	"Determinants of income in young self-employed workers in Peru, 2017-2022"
  Author: B.A. Luis Enrique Barriga Sairitupa
*******************************************************************************/

********************************************************************************
*   1.  Initial setup and download database
********************************************************************************
	* User settings and their location
	cls 
	clear all	

	* Globals
	global path "E:/PHD ECONOMICS/RESEARCH ASSISTANT/"
	global years "21 22 23"						//Can add more years, for example: 18 19 20
	
	* Path directory
	cd "$path"
	
	* Download databases: National household survey from the INEI Peru
	global url "912-Modulo1474 912-Modulo1475 912-Modulo1476 912-Modulo1477 912-Modulo1478 912-Modulo1479"
	foreach urls in $url {
		copy "https://proyectos.inei.gob.pe/iinei/srienaho/descarga/STATA/`urls'.zip" "`urls'.zip",replace
		capture unzipfile `urls'.zip
		erase `urls'.zip
	}
		
********************************************************************************
*   2.  Information treatment 
********************************************************************************
  ** Characteristics of members of household database***************************
  use "$path/912-Modulo1479/enaho01-2019-2023-200-panel.dta",clear
  keep if perpanel_21_23 == 1				//years: 21 22 23
	* Sort
	foreach y in $years {
		sort conglome_`y' vivienda_`y' hogar_`y' codperso_`y'
	}
	
  * Age: Only 14-29
	foreach ag in $years {
		gen youths_`ag' = .
		replace youths_`ag' = 1	if p208a_`ag' > 13 & p208a_`ag' < 30 & missing(youths_`ag')
		replace youths_`ag' = 0	if missing(youths_`ag')
		label var youths_`ag' "youths_`ag'"
	}
	
  * Rural
  foreach estra in $years {
    recode estrato_`estra' (1/6 = 0 "urban area") (7/8 = 1 "rural area"),generate(rural_`estra')
    label var rural_`estra' "rural area"
  }  
  
  * Marital status
  foreach mss in $years {
    rename p209_`mss' marital_s_`mss'
    label var marital_s_`mss' "marital status"
  }
	
  * Children under 5 years in the household
  foreach chi in $years {
    gen c_5_`chi' = (p208a_`chi' <= 5)
    egen children_`chi' = sum(c_5_`chi'), by(conglome_`chi' vivienda_`chi' hogar_`chi')
    label var children_`chi' "children under 5 years"
  } 
	
  * Adults over 65 years in the household
  foreach ad in $years {
    gen a_65_`ad' = (p208a_`ad' >= 65)
    egen adult_65_`ad' = sum(a_65_`ad'), by(conglome_`ad' vivienda_`ad' hogar_`ad')
    label var adult_65_`ad' "adult over 65 years" 
  }
	
  ** Keep varlist 
  keep numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor                ///
      conglome_21 conglome_22 conglome_23                                       /// 
      vivienda_21 vivienda_22 vivienda_23                                       /// 
      hogar_21 hogar_22 hogar_23                                                ///
      codperso_21 codperso_22 codperso_23                                       ///
      ubigeo_21 ubigeo_22 ubigeo_23                                             ///
      dominio_21 dominio_22 dominio_23                                          ///
      estrato_21 estrato_22 estrato_23                                          ///
			youths_21 youths_22 youths_23																							///
      rural_21 rural_22 rural_23                                                ///
      children_21 children_22 children_23                                       ///
      adult_65_21 adult_65_22 adult_65_23                                       ///
      marital_s_21 marital_s_22 marital_s_23
  ** Reshape varlist
  reshape long conglome_ vivienda_ hogar_ codperso_ ubigeo_ dominio_ estrato_   ///
          rural_ children_ adult_65_ marital_s_ youths_,                        ///
          i(numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor) j(year)
  recode year (21 = 2021) (22 = 2022) (23 = 2023)      
  label var year "year"  
  save "$path/final/01_characteristics_2021_2023.dta",replace
  
  ** education database*********************************************************
  *use "${data_2021_2023_1}/912-Modulo1475/enaho01a-2019-2023-300-panel.dta",clear
	use "$path/912-Modulo1475/enaho01a-2019-2023-300-panel.dta",clear
  keep if perpanel_21_23 == 1    //years: 21 22 23
	* Sort
  foreach yy in $years {
    sort conglome_`yy' vivienda_`yy' hogar_`yy' codperso_`yy'
  }    
	
  * Mother tongue 
  foreach lang in $years {
    gen language_`lang' = .
    label var language_`lang' "mother tongue"
    replace language_`lang' = 0    if p300a_`lang' != 4 & missing(language_`lang')
    replace language_`lang' = 1    if p300a_`lang' == 4 & missing(language_`lang')
    label define language_`lang' 0"other" 1"spanish"
    label values language_`lang' language_`lang'  
  }  
	
  * Years of education 
	tab p301a_23 						//Level education for 2023
	tab p301b_23						//Last year of studies approved
	tab p301c_23						//Last grade of studies approved
  foreach edu in $years {
    generate educ_`edu' =  .
		* No level (p301a = 1)
    replace educ_`edu'  =  1              if p301a_`edu'==1		//No level: replace if p301a=1
		* Initial education
    replace educ_`edu'  =  2              if p301a_`edu'==2   //Initial education: replace if p301a=2
		*Elementary school (p301a = 3)
    replace educ_`edu'  =  2+p301c_`edu'  if p301a_`edu'==3		//Elementary school: 2 years + last year of study (p301c) if p301a=3
		* Incomplete elementary school - Additional cases: Recorded as years and not grade
    replace educ_`edu'  = 2+1       if p301a_`edu'==3 & p301b_`edu'==1
    replace educ_`edu'  = 2+2       if p301a_`edu'==3 & p301b_`edu'==2
    replace educ_`edu'  = 2+3       if p301a_`edu'==3 & p301b_`edu'==3
    replace educ_`edu'  = 2+4       if p301a_`edu'==3 & p301b_`edu'==4
		* Complete elementary school (p301a = 4)
    replace educ_`edu'  = 2+6       if p301a_`edu'==4   				//Elementary school: 2+6 (elementary years) if p301a=4
		* Incomplete middle and high school (p301a = 5)
    replace educ_`edu'  = 8+p301b_`edu'   if p301a_`edu'==5			//Incomplete high school: 8+years of high school(p301b) if p301a=5
		* Complete middle and high school (p301a = 6)
    replace educ_`edu'  = 13        if p301a_`edu'==6    				//Complete high school: 8+5 high school years if p301a=6
    ** Special basic education (p301a=12)
    replace educ_`edu'  = 2+p301b_`edu' if p301a_`edu'==12								 	//initial education + elementary education if p301a =12
    replace educ_`edu'  = 6+1       	if p301a_`edu'==12 & p301c_`edu'==1		//elementary education + last year of study (1) 
    replace educ_`edu'  = 6+2       	if p301a_`edu'==12 & p301c_`edu'==2		//elementary education + last year of study (2)
    replace educ_`edu'  = 6+3       	if p301a_`edu'==12 & p301c_`edu'==3  	//elementary education + last year of study (3)
    replace educ_`edu'  = 6+4      		if p301a_`edu'==12 & p301c_`edu'==4 	//elementary education + last year of study (4)
    replace educ_`edu'  = 6+5       	if p301a_`edu'==12 & p301c_`edu'==5		//elementary education + last year of study (5)
    replace educ_`edu'  = 6+6       	if p301a_`edu'==12 & p301c_`edu'==6		//elementary education + last year of study (6)
		* Technical education (p301a = 7 & 8)
		* Incomplete technical education (p301a = 7)
    replace educ_`edu'  = 13+p301b_`edu'  if p301a_`edu'==7 			//	13+years of incomplete technical education(p301b) if p301a=7
		* Complete technical education (p301a = 8)
    replace educ_`edu'  = 13+p301b_`edu'  if p301a_`edu'==8			  //	13+years of complete technical education(p301b) if p301a=8
		* University education (p301a = 9 & 10)
		* Incomplete university education (p301a = 9)
    replace educ_`edu'  = 13+p301b_`edu'  if p301a_`edu'==9			  //	13+years of incomplete university education (p301b) if p301a=9
		* Complete university education (p301a = 10)
    replace educ_`edu'  = 13+p301b_`edu'  if p301a_`edu'==10			//	13+years of complete university education (p301b) if p301a=10
		* Graduate school (p301a = 11)
    replace educ_`edu'  = 18+p301b_`edu'  if p301a_`edu'==11			//	18+years of graduate school(p301b) if p301a=11
    label variable educ_`edu' "Years of education"
		drop if missing(educ_`edu')
  }
	tab1 p301a_23 educ_23 			//They have the same number of observations
	
  * Study center
  foreach stud in $years {
    gen study_c_`stud' = .
    label var study_c_`stud' "study center"
    replace study_c_`stud' = 0   if p301d_`stud' == 2 & missing(study_c_`stud')
    replace study_c_`stud' = 1   if p301d_`stud' == 1 & missing(study_c_`stud')
    label define study_c_`stud' 0"not-state" 1"state"
    label values study_c_`stud' study_c_`stud'  
  }
  
  ** Keep varlist
  keep numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor                ///
      conglome_21 conglome_22 conglome_23                                       /// 
      vivienda_21 vivienda_22 vivienda_23                                       /// 
      hogar_21 hogar_22 hogar_23                                                ///
      codperso_21 codperso_22 codperso_23                                       ///
      ubigeo_21 ubigeo_22 ubigeo_23                                             ///
      dominio_21 dominio_22 dominio_23                                          ///
      estrato_21 estrato_22 estrato_23                                          ///
      codinfor_21 codinfor_22 codinfor_23                                       ///
      language_21 language_22 language_23                                       ///
      study_c_21 study_c_22 study_c_23                                          ///
      educ_21 educ_22 educ_23                                                   ///
      p301a_21 p301a_22 p301a_23
  ** Reshape varlist
  reshape long conglome_ vivienda_ hogar_ codperso_ ubigeo_ dominio_ estrato_   ///
          codinfor_ language_ study_c_ educ_ p301a_,                            ///
          i(numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor) j(year)
  recode year (21 = 2021) (22 = 2022) (23 = 2023)      
  label var year "year"    
  save "$path/final/01_education_2021_2023.dta",replace  

  ** Health database************************************************************
  *use "${data_2021_2023_1}/912-Modulo1476/enaho01a-2019-2023-400-panel.dta",clear
	use "$path/912-Modulo1476/enaho01a-2019-2023-400-panel.dta",clear
  keep if perpanel_21_23 == 1    //years: 21 22 23
	*Sort
  foreach yy in $years {
    sort conglome_`yy' vivienda_`yy' hogar_`yy' codperso_`yy'
  }
	
  *illnes
  foreach ill in $years {
    gen illnes_`ill' = .
    label var illnes_`ill' "0=not 1=yes"
    replace illnes_`ill' = 0  if p401_`ill' == 2 & missing(illnes_`ill')
    replace illnes_`ill' = 1  if p401_`ill' == 1 & missing(illnes_`ill')
    label define illnes_`ill' 0"not" 1"yes"
    label values illnes_`ill' illnes_`ill'  
  }
	
  * Keep varlist
  keep numper /*numpanh19 numpanh18 numpanh17*/ conglome p201pcor               ///
      conglome_21 conglome_22 conglome_23                                       /// 
      vivienda_21 vivienda_22 vivienda_23                                       /// 
      hogar_21 hogar_22 hogar_23                                                ///
      codperso_21 codperso_22 codperso_23                                       ///
      ubigeo_21 ubigeo_22 ubigeo_23                                             ///
      dominio_21 dominio_22 dominio_23                                          ///
      estrato_21 estrato_22 estrato_23                                          ///
      codinfor_21 codinfor_22 codinfor_23                                       ///
      illnes_21 illnes_22 illnes_23
  * Reshape varlist
  reshape long conglome_ vivienda_ hogar_ codperso_ ubigeo_ dominio_ estrato_   ///
          codinfor_ illnes_,                                            				///
          i(numper conglome p201pcor) j(year)
  recode year (21 = 2021) (22 = 2022) (23 = 2023)      
  label var year "year"        
  save "$path/final/01_health_2021_2023.dta",replace
  
  ** Employment and incomes database *******************************************
	use "$path/912-Modulo1477/enaho01a-2019-2023-500-panel.dta",clear
  keep if perpanel_21_23 == 1    //years: 21 22 23
	* Sort
  foreach yy in $years {
    sort conglome_`yy' vivienda_`yy' hogar_`yy' codperso_`yy'
  }
	
  * Self-employed or independent worker
  foreach inde in $years {
    recode p507_`inde' (1/2 = 1 "independent worker") (3/7 = 0 "dependent worker"),generate(indep_`inde')
    label var indep_`inde' "independent worker" 
  }  
	
  * Head of household
  foreach hea in $years {
    gen head_`hea' = .
    label var head_`hea' "head of household"
    replace head_`hea' = 0    if p203_`hea' != 1 & missing(head_`hea')
    replace head_`hea' = 1    if p203_`hea' == 1 & missing(head_`hea')
    label define head_`hea' 0"not" 1"yes"
    label values head_`hea' head_`hea' 
  }  
	
  * Gender
  foreach wom in $years {
    gen woman_`wom' = .
    label var woman_`wom' "0=not 1=yes"
    replace woman_`wom' = 0   if p207_`wom' == 1 & missing(woman_`wom')
    replace woman_`wom' = 1   if p207_`wom' == 2 & missing(woman_`wom')
    label define woman_`wom' 0"not" 1"yes"
    label values woman_`wom' woman_`wom'  
  } 
	
  * Age
  foreach ag in $years {
    gen age_`ag' = p208a_`ag'
    label var age_`ag' "age in years"
    gen age2_`ag' = age_`ag'*age_`ag'
    label var age2_`ag' "age squared"  
  }
	
  * Formal and informal worker
  foreach infor in $years {
    gen informal_`infor' = .
    label var informal_`infor' "0=not 1=yes"
    replace informal_`infor' = 0    if ocupinf_`infor' == 2 & missing(informal_`infor')
    replace informal_`infor' = 1    if ocupinf_`infor' == 1 & missing(informal_`infor')
    label define informal_`infor' 0"not" 1"yes"
    label values informal_`infor' informal_`infor'  
  } 
	
  ** Economic activity in employment
  foreach econo in $years {
    recode p506_`econo' (111/200=1 "Agropecuary") (500=2 "Fishing") (1010/1429=3 "Mining")                ///
    (1511/3720=4 "Manufacture") (4010/4100=5 "Electricity, gas and water")                          			///
    (4510/4550=6 "Construction") (5010/5260=7 "Wholesale and retail trade")                    						///
    (5510/5520=8 "Hotels and restaurants") (6010/6420=9 "Transportation and storage")            					///
    (6511/6720=10 "Financial intermediation") (7010/7499=11 "Inmobiliary and business activities")  			///
    (7511/7530=12 "Defense and public admin") (8010/8090=13 "Education")                             			///
    (8511/8532=14 "Health and social services") (9000/9309=15 "Social and community services")       			///
    (9500=16 "Domestic services") (9609/9900=17 "Extraterritorial org"),generate(activity_`econo')
    label variable activity_`econo' "Economic activity"
  ** Recode activity economic
    recode activity_`econo' (1/2=1 "agropecuary and fishing") (3 5 6=2 "mining, elect & construction")    ///
    (4 7/9=3 "manufacture, trade, hotels & transp") (10/17=4 "services"),generate(act_`econo')
    label variable act_`econo' "Economic activities"  
  }
  
  * Employment status
  egen ocu = rowtotal(ocu500_19 ocu500_20 ocu500_21 ocu500_22 ocu500_23)
  drop if ocu == 0
  foreach emp in $years {
    gen emp_st_`emp' = .
    label var emp_st_`emp' "employment status"
    replace emp_st_`emp' = 0    if ocu500_`emp' == 4 & missing(emp_st_`emp')
    replace emp_st_`emp' = 1    if ocu500_`emp' != 4 & missing(emp_st_`emp')
    label define emp_st_`emp' 0"unemployed" 1"employed"
    label values emp_st_`emp' emp_st_`emp'  
  }
	
  * Antiquity or age of the business (p513a1 p513a2) 
  foreach anti in $years {
    gen ant_m_`anti' = p513a2_`anti'/12
    egen antiquity_`anti' = rowtotal(ant_m_`anti' p513a1_`anti')
    label var antiquity_`anti' "business antiquity"
    gen antiquity2_`anti' = antiquity_`anti'*antiquity_`anti'
    label var antiquity2_`anti' "square antiquity"  
  }
	
  ** Income monthly for independent workers
  foreach inco in $years {
    egen income_`inco' = rowtotal(i524e1_`inco' d529t_`inco' d544t_`inco' i530a_`inco' d536_`inco' i541a_`inco' d543_`inco')
    label var income_`inco' "annual income"
    replace income_`inco' = income_`inco'/12
    label var income_`inco' "income monthly"
    gen l_income_`inco' = ln(income_`inco')
    label var l_income_`inco' "logarithm of income"
  }
	
  * Keep varlist
  keep numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor                ///
      conglome_21 conglome_22 conglome_23                                       /// 
      vivienda_21 vivienda_22 vivienda_23                                       /// 
      hogar_21 hogar_22 hogar_23                                                ///
      codperso_21 codperso_22 codperso_23                                       ///
      ubigeo_21 ubigeo_22 ubigeo_23                                             ///
      dominio_21 dominio_22 dominio_23                                          ///
      estrato_21 estrato_22 estrato_23                                          ///
      codinfor_21 codinfor_22 codinfor_23                                       ///
      indep_21 indep_22 indep_23                                                ///
      head_21 head_22 head_23                                                   ///
      woman_21 woman_22 woman_23                                                ///
      age_21 age_22 age_23                                                      ///
      age2_21 age2_22 age2_23                                                   ///
      informal_21 informal_22 informal_23                                       ///
      emp_st_21 emp_st_22 emp_st_23                                             ///
      income_21 income_22 income_23                                             ///
      l_income_21 l_income_22 l_income_23                                       ///
      antiquity_21 antiquity_22 antiquity_23                                    ///
      antiquity2_21 antiquity2_22 antiquity2_23                                 ///
      act_21 act_22 act_23
  * Reshape varlist
  reshape long conglome_ vivienda_ hogar_ codperso_ ubigeo_ dominio_ estrato_   ///
          codinfor_ indep_ head_ woman_ age_ age2_ informal_ emp_st_ income_    ///
          l_income_ antiquity_ antiquity2_ act_ numpanh,                        ///
          i(numper numpanh_21 numpanh_22 numpanh_23 conglome p201pcor) j(year)
  recode year (21 = 2021) (22 = 2022) (23 = 2023)      
  label var year "year"            
  save "$path/final/01_employment_2021_2023.dta",replace      
	
********************************************************************************
*   3.  Databases union
********************************************************************************  
  * Depedent and independent workers
  use "$path/final/01_characteristics_2021_2023.dta",clear
	local data employment education health
	foreach data_ in `data' {
		merge 1:1 numper conglome year using "$path/final/01_`data_'_2021_2023.dta",nogenerate		
	}
  *** Can use numper or p201pcor for merge database          
		
	* Youths
	keep if youths_ == 1
	* drop other variables irrelevant 
  drop numpanh_21 numpanh_23 numpanh_23 conglome p201pcor numpanh codinfor_ p301a_
  drop conglome_ vivienda_ hogar_ codperso_ estrato_ dominio_

  * Productivity activities
  tab act_ 
  label define act_ 1"agriculture and fishing" 2"mining, electricity & construction" ///
        3"manufacture, trade, hotels & transport" 4"services" 
  label val act_ act_ 
  
  * Marital status
  label define marital_s_ 1"cohabitant" 2"married" 3"widower" 4"divorced"       ///
          5"separate" 6"single"
  label val marital_s_ marital_s_
  
  * Peru regions
  gen region_= real(substr(ubigeo_,1,2))
  replace region_=15 if (region_==7)
  label define region 1"Amazonas" 2"Ancash" 3"Apurimac" 4"Arequipa" 5"Ayacucho"         ///
    6"Cajamarca" 8"Cusco" 9"Huancavelica" 10"Huanuco" 11"Ica" 12"Junin"                 ///
    13"La_Libertad" 14"Lambayeque" 15"Lima" 16"Loreto" 17"Madre_de_Dios" 18"Moquegua"   ///
    19"Pasco" 20"Piura" 21"Puno" 22"San_Martin" 23"Tacna" 24"Tumbes" 25"Ucayali" 
  lab val region_ region_
	
	* Self-employed 
	gen self_emp = .
	replace self_emp = 1	if indep_== 1
	replace self_emp = 0	if self_emp !=1
	keep if self_emp == 1
	tab1 indep_ self_emp		//They have the same number of observations 
	
	* Labels
	label var youths_				"youths"
  label var region_       "region"
  label var numper 				"person code"
  label var ubigeo_ 			"distric code"	
  label var marital_s_    "marital status"
  label var rural_        "rural area"
  label var children_     "children at home"
  label var adult_65_     "seniors at home"
  label var indep_        "self-employed workers"
  label var head_         "head of household"
  label var woman_        "woman"
  label var age_          "person age"
  label var age2_         "person age squared"
  label var informal_     "informal worker"
  label var act_          "productive activity"
  label var emp_st_       "employment status"
  label var antiquity_    "business or job antiquity"
  label var antiquity2_   "business or job antiquity squared"
  label var income_       "income of business or job"
  label var l_income_     "income logarithm"
  label var language_     "mother's language"
  label var educ_         "years of education"
  label var study_c_      "study center"
  label var illnes_       "illnes"  
		
  save "$path/final/02_finaldata_2021_2023.dta",replace
	
	/*
	**Unbalanced data to linear mixed models for R********************************
	* Men
	preserve
	keep if woman_ == 0
	tab act_, nofreq generate(ac_)
	drop ac_2
	tab marital_s_, nofreq generate(ms_)
  drop ms_2
	keep numper year l_income_ educ_ antiquity_ antiquity2_ age_ language_ 				///
				illnes_ informal_ ac_1 ac_3 ac_4 head_ ms_1 ms_3 ms_4 head_ children_ adult_65_
	save "D:/TESIS MAESTRIA/2024/main/r/2021_2023/lqmix_data_men_2021_23.dta",replace		
	restore
	
	* Women
	preserve
	keep if woman_ == 1
	tab act_, nofreq generate(ac_)
	drop ac_1
	tab marital_s_, nofreq generate(ms_)
  drop ms_2
	drop ms_3
	keep numper year l_income_ educ_ antiquity_ antiquity2_ age_ language_ 				///
				illnes_ informal_ ac_2 ac_3 head_ ms_1 ms_4 ms_5 head_ children_ adult_65_
	save "D:/TESIS MAESTRIA/2024/main/r/2021_2023/lqmix_data_women_2021_23.dta",replace		
	restore
	*/
	
********************************************************************************
*   4.  Descriptive statistics
******************************************************************************** 			
	use "$path/final/02_finaldata_2021_2023.dta", clear
			
	**	Table 1: Mean of key variables
	global 	tab_1 		///
			income_ 			///
			educ_					///
			antiquity_ 		///
			age_ 					///
			children_ 		///	
			adult_65_
		* Latex
	local y = "2021 2022 2023"
 	foreach year in `y' {
		eststo clear
		estpost ci $tab_1 if year == `year', listwise
		esttab using "$path/final/outputs/tab_1_`year'.tex", 	///
		cells("b se") 																				///
		wide nonumber fragment noobs nogaps 									///
		nofloat collabels(none) noline label replace
	}
	
	** 	Table 2: Distribution of other variables
	global tab_2 			///
			head_ 				///
			woman_				///
			informal_ 		///
			language_ 		///
			illnes_
		* Latex
 	foreach var in $tab_2 {
		forvalues i = 2021/2023 {
			eststo clear
			estpost tabulate `var' if year == `i'
			esttab using "$path/final/outputs/tab_2_`var'_`i'.tex", 	///
			cells ("b pct")																						///
			wide nonumber fragment noobs nogaps 											///
			nofloat collabels(none) noline drop(Total) label replace							
		}
	}
		
	** Table 3: Income by bivariate variable
	global tab_3 			///
			head_ 				///
			woman_				///
			informal_ 		///
			language_ 		///
			illnes_				
		* Latex
	foreach var in $tab_3 {
		forvalues i = 2021/2023 {
			forvalues ii = 0/1 {
				eststo clear
				estpost ci income_ if year == `i' & `var' == `ii', listwise
				esttab using "$path/final/outputs/tab_3_income_`var'_`ii'_`i'.tex",	///
				cells ("b se")																											///
				wide nonumber fragment noobs nogaps 																///
				nofloat collabels(none) noline label replace
			}
		}
	}
	
	** Figure 1: income & years of education
	twoway scatter income_ educ_,				///
    graphregion(color(white)) 				///                    
    plotregion(color(white)) 					///                     
    msymbol(oh) 											///                                  
    mcolor(maroon)                                   
	graph export "income_education.pdf", replace
	graph export "income_education.png", replace
	
	* Graphic exportation
	graph export "precio_vs_mpg.pdf", replace 
	graph export "precio_vs_mpg.png", replace width(800) height(600) 
	
	
	
	