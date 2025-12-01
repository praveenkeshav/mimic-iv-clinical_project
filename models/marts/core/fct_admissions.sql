{{ config(
    materialized = 'table', 
    tags = ['core', 'fact']
    ) 
}}

with 

enhanced as (

    select

        *
    from {{ ref("int_admissions") }}
),

readmissions as (

    select

        *
    from {{ ref("fct_admissions_with_readmissions") }}
),

final as (

    select
        -- Surrogate & natural keys
        r.hadm_id as admission_sk,
        r.hadm_id,
        p.patient_sk,
        date_trunc(day, r.admit_datetime)::date as admit_date_key,
        date_trunc(day, r.discharge_datetime)::date as discharge_date_key,
        drg.drg_key,
        dx.diagnosis_sk,

        -- Patient attributes (denormalized for performance)
        p.gender,
        r.age_at_admission,
        p.real_world_era,

        -- Admission details
        r.admission_type,
        r.insurance,
        r.los_days,

        --DRG
        r.drg_code,
        r.drg_description,

        -- Readmission flags & measures
        r.days_to_readmit,
        r.readmit_7d,
        r.readmit_30d,
        r.readmit_30d_unplanned,
        r.next_hadm_id as readmission_hadm_id,

        -- Flags
        r.is_unplanned as is_unplanned_admission,
        r.is_alive_discharge

    from readmissions r
    left join {{ ref("dim_patients") }} p 
        on r.subject_id = p.patient_sk
    left join {{ ref("dim_admission_drgs") }} drg 
        on r.drg_code = drg.drg_code
    left join {{ ref("dim_principal_diagnosis") }} dx 
        on r.hadm_id = dx.hadm_id

)

select * from final