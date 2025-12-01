with

procedures as (

    select

        subject_id,
        hadm_id,
        seq_num,
        icd_code,
        icd_version,
        chartdate,
        icd_code || '_' || icd_version as icd_key

    from {{ source('mimic_core', 'admission_procedures') }}
),

dictionary as (

    select
        icd_code,
        icd_version,
        long_title
    from {{ ref("icd_procedures") }}    
),

staged as (

    select
        p.subject_id,
        p.hadm_id,
        p.seq_num,
        p.icd_code,
        p.icd_version,
        p.icd_key,
        p.chartdate,
        dict.long_title as procedure_long_title,

        case
          when p.seq_num = 1 then true
          else false
        end as is_primary_procedure,

        row_number() over (
            partition by p.hadm_id
            order by p.seq_num
        ) as procedure_rank

    from procedures p
    left join dictionary as dict
        on p.icd_code = dict.icd_code
       and p.icd_version = dict.icd_version       
)

select * from staged