with

source as (

    select * from {{ source('mimic_core', 'admission_drgs') }}

),

staged as (

    select

        subject_id,
        hadm_id,

        drg_type || '-' || lpad(drg_code::string, 3, '0') as drg_key,
        drg_type as drg_system,
        drg_code as drg_code_raw,
        description as drg_description,

        -- only drg_type = 'APR' has explicit severity/mortality
        case
          when drg_type = 'APR' then drg_severity 
        end as drg_severity_level,

        case
          when drg_type = 'APR' then drg_mortality
        end as drg_mortality_level,

        case
          when drg_type = 'APR' and drg_severity = 1 then 'Minor'
          when drg_type = 'APR' and drg_severity = 2 then 'Moderate'
          when drg_type = 'APR' and drg_severity = 3 then 'Major'
          when drg_type = 'APR' and drg_severity = 4 then 'Extreme'
          else null
        end as drg_severity_name

    from source
    
)

select * from staged