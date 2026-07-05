Create database PBProject;

Use PBProject;

Select * from doctor_patients_data;

Select * from hospital_er;

Select
	dp.doctor_name,
    Sum(total_bill)/1000000 As total_revenue_in_millions,
    Count(distinct he.patient_id) As total_patients
From doctor_patients_data dp
Join hospital_er he
On dp.patient_id = he.patient_id
Group By dp.doctor_name
Order By Sum(total_bill) Desc, Count(distinct he.patient_id)
Limit 5;

With cte1 As(
	Select
		department_referral,
        extract(month from date) as month_num,
        avg(patient_waittime) as current_month_avg_time
	From hospital_er
    Group By department_referral, extract(month from date)
    Order By department_referral, extract(month from date)
),
cte2 As(
	Select
		department_referral,
        month_num,
        current_month_avg_time,
        LAG(current_month_avg_time, 1) Over(partition by department_referral Order By month_num) As prev_month_avg_time,
        LAG(current_month_avg_time, 2) Over(partition by department_referral Order By month_num) As prev_to_prev_month_avg_time
	From cte1
)

Select
	Distinct department_referral
From cte2
Where current_month_avg_time > prev_month_avg_time
And prev_month_avg_time > prev_to_prev_month_avg_time;


With cte1 as(
	Select
		dp.doctor_name,
        Count(hr.patient_gender) as male_patient_count
	From hospital_er hr
    Inner Join doctor_patients_data dp
    On hr.patient_id = dp.patient_id
    Where patient_gender = 'M'
    Group By dp.doctor_name
),
cte2 as(
	Select
		dp.doctor_name,
        Count(hr.patient_gender) as male_patient_count
	From hospital_er hr
    Inner Join doctor_patients_data dp
    On hr.patient_id = dp.patient_id
    Where patient_gender = 'F'
    Group By dp.doctor_name
)

Select
	ct.doctor_name,
    ct.male_patient_count,
    ct2.female_patient_count,
    round(ct.male_patient_count*1.0 / ct2.female_patient_count,2) as male_female_ration,
    rank() over (order by (ct.male_patient_count * 1.0 / ct2.female_patient_count) desc) as ratio_rank
From cte1 ct
Join cte2 ct2
On ct.doctor_name = ct2.doctor_name;    


Select
	dp.doctor_name,
    count(distinct hr.patient_id) as patient_visits,
    avg(coalesce(hr.patient_sat_score,0)) as avg_sat_score
From hospital_er hr
Join doctor_patients_data dp
On hr.patient_id = dp.patient_id
Group By dp.doctor_name;


Select
	dp.doctor_name,
    Round(count(distinct hr.patient_race) * 100.0 / (
														Select 
															count(distinct patient_race)
                                                            From hospital_er)
													) as diversity_of_doctors_patients_race
From doctor_patients_data dp
Join hospital_er hr
On dp.patient_id = hr.patient_id
Group By dp.doctor_name;


With cte1 as(
	Select
		hr.department_referral,
        sum(dp.total_bill)/1000000 as total_bill_by_male_patient_in_million
	From hospital_er hr
	Join doctor_patients_data dp
    On hr.patient_id = dp.patient_id
    Where hr.patient_gender = 'M'
    Group By hr.department_referral
),
cte2 as(
	Select
		hr.department_referral,
        sum(dp.total_bill)/1000000 as total_bill_by_female_patient_in_million
	From hospital_er hr
	Join doctor_patients_data dp
    On hr.patient_id = dp.patient_id
    Where hr.patient_gender = 'F'
    Group By hr.department_referral
)

Select 
	ct1.department_referral,
    round(ct1.total_bill_by_male_patient_in_million * 1.0 
    / ct2.total_bill_by_female_Patient_in_million, 2) as ratio_total_bill_male_to_female
From cte1 ct1
Join cte2 ct2
On ct1.department_referral = ct2.department_referral
Order By department_referral;


Alter table hospital_er
Add column updated_sat_score Decimal(5,2);

Update hospital_er
Set updated_sat_score = 
	Case
		When Lower(department_referral) = 'general practice' And patient_waittime > 30
			Then Least(coalesce(patient_sat_score, 0) + 2, 10)
		Else coalesce(patient_sat_score, 0)
	End;
    
Select
	department_referral,
    patient_waittime,
    coalesce(patient_sat_score, 0 ) as old_sat_score,
    updated_sat_score
From hospital_er
Where department_referral = "General Practice";

