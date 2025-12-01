with

diagnoses as (

    select
        subject_id,
        hadm_id,
        seq_num,
        icd_code,
        icd_version,
        icd_code || '_' || icd_version as icd_key

    from {{ source('mimic_core', 'admission_diagnoses') }}

),

dictionary as (

    select
        icd_code,
        icd_version,
        long_title

    from {{ ref("icd_diagnoses") }}

),

staged as (

    select
        d.subject_id,
        d.hadm_id,
        d.seq_num,
        d.icd_code,
        d.icd_version,
        d.icd_key,
        dict.long_title as diagnosis_long_title,

        case
          when d.seq_num = 1 then true else false
        end as is_principal_dignosis,

        row_number() over(
            partition by d.hadm_id 
            order by d.seq_num)
        as diagnosis_rank,

        case 
          when d.seq_num = 1 then d.icd_key 
        end as principal_diagnosis_code,

        case 
          when d.seq_num = 1 then dict.long_title 
        end as principal_diagnosis_name,

    from diagnoses as d
    left join dictionary as dict
        on d.icd_code = dict.icd_code
       and d.icd_version = dict.icd_version          
)

select * from staged

