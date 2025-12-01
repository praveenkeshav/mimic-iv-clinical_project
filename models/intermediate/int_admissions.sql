{{
  config(
    materialized = 'view'
    )
}}

with

admissions as (

    select * from {{ ref("stg_admissions") }}
),

final as (

    select

        a.subject_id,
        a.hadm_id,
        a.admit_datetime,
        a.discharge_datetime,
        a.admission_type,
        a.discharge_location,
        a.insurance,
        a.ed_registration_datetime,
        a.ed_discharge_datetime,

        --Correct age using anchor logic
        p.anchor_age + (date_part(
            'year', a.admit_datetime) - p.anchor_year) 
        as age_at_admission,
        
        -- Original era hint (useful for grouping)
        p.anchor_year_group as admission_era_group,

        --DRG
        d.drg_code_raw as drg_code,
        d.drg_description,

        --LOS in days (fractional)
        datediff('hour', a.admit_datetime, a.discharge_datetime) / 24.0 as los_days,

        --flags
        case
          when a.admission_type in ('EW EMER.', 'URGENT', 'DIRECT EMER.')
          then 1
          else 0
        end as is_unplanned,

        case
          when a.discharge_location not in ('DIED', 'HOSPICE')
          then 1
          else 0
        end as is_alive_discharge

    from admissions a
    left join {{ ref("stg_patients") }} p
        on a.subject_id = p.subject_id
    left join {{ ref("stg_admission_drgs") }} d
        on a.hadm_id = d.hadm_id
)

select * from final