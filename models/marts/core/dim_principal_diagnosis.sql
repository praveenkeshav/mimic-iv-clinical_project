with 

principal_as_is as (
    
    select
        hadm_id,
        icd_code as principal_icd_code,
        icd_version as principal_icd_version,
        diagnosis_long_title as principal_diagnosis_long_title

    from {{ ref("stg_admission_diagnoses") }}
    where seq_num = 1
),

-- Ensure every hadm_id from admissions appears exactly once
base as (

    select 
        hadm_id 
    
    from {{ ref("stg_admissions") }}
),

final as (

    select

        {{ dbt_utils.generate_surrogate_key(['b.hadm_id']) }} as diagnosis_sk,
        b.hadm_id,
        p.principal_icd_code,
        p.principal_icd_version,
        p.principal_diagnosis_long_title,
        case 
          when p.hadm_id is not null 
          then 1 
          else 0 
        end as has_principal_diagnosis

    from base b
    left join principal_as_is p 
        on b.hadm_id = p.hadm_id
)

select * from final