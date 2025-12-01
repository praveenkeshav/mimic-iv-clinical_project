{{
  config(
    materialized = 'table',
    tags = ['marts', 'lab', 'flags']
    )
}}

with

admission_lab_summary as (

    select

        hadm_id,
        subject_id,

        -- 1. Any abnormal lab during the entire stay
        max(
          case
            when is_abnormal = true 
            then 1 else 0 
          end) as lab_abnormality_any,

        -- 2. HbA1c > 9% ever during admission
        max(
            case
              when itemid in(50931, 51222)
                and result_value_numeric > 9.0
              then 1 else 0
            end     
        ) as lab_hba1c_poor_control,

        -- 3. eGFR < 30 ever (severe CKD)
        max(
            case
              when itemid in (50931, 51222)
                and result_value_numeric < 30
              then 1 else 0
            end     
        ) as lab_egfr_severe_ckd,

        -- 4. Critical hypoglycemia (glucose < 54 mg/dL)
        max(
            case
              when itemid in (50809, 50931) 
                and result_value_numeric < 54
              then 1 else 0
            end    
        ) as lab_hypoglycemia_critical,

        -- 5. Critical hyperkalemia (K ≥ 6.0 mmol/L)
        max(
            case
              when itemid = 50971 
                and result_value_numeric >= 6.0
              then 1 else 0
            end    
        ) as lab_hyperkalemia_critical,

        --useful counts
        count(*) as total_lab_tests,
        sum(
            case
              when is_abnormal = true
              then 1 else 0
            end) as count_abnormal_labs

    from {{ ref('stg_lab_results') }}
    where hadm_id is not null
        and result_charted_at is not null
    group by hadm_id, subject_id        

),

final as (

    select

        als.hadm_id,
        als.subject_id,

        --dimensional foreign_keys
        dp.patient_sk,
        dp.anchor_age as patient_age,
        dp.gender,

        adm.admission_type,
        adm.admission_location,
        adm.admit_datetime::date as admission_date,
        adm.discharge_datetime::date as discharge_datetime,

        --measure/flags
        (als.lab_abnormality_any = 1) as has_any_abnormal_lab,
        (als.lab_hba1c_poor_control = 1) as has_any_hba1c_over_9,
        (als.lab_egfr_severe_ckd = 1) as has_egfr_under_30,
        (als.lab_hypoglycemia_critical = 1) as has_hypoglycemia,
        (als.lab_hyperkalemia_critical = 1) as has_hyperkalemia,

        --other metrics
        als.total_lab_tests,
        als.count_abnormal_labs,
        round(100 * als.count_abnormal_labs / nullif(als.total_lab_tests,0), 1) as pct_abnormal_labs

    from admission_lab_summary als
    left join {{ ref('dim_patients') }} dp
        on als.subject_id = dp.subject_id
    left join {{ ref('stg_admissions') }} adm 
        on als.hadm_id = adm.hadm_id

)

select * from final