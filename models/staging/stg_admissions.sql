with

source as (

    select * from {{ source('mimic_core', 'admissions') }}
),

staged as (

    select
    
        cast(subject_id as number) as subject_id,
        cast(hadm_id as number) as hadm_id,

        admittime as admit_datetime,
        dischtime as discharge_datetime,
        deathtime as death_datetime,
        upper(trim(admission_type)) as admission_type,
        upper(trim(admission_location)) as admission_location,
        upper(trim(discharge_location)) as discharge_location,
        upper(trim(insurance)) as insurance,

        case
            when trim(language) = '?' then 'UNKNOWN'
            when trim(language) = '' then 'UNKNOWN'
            when language is null then 'UNKNOWN'
            else upper(trim(language))
        end as language,

        upper(trim(marital_status)) as marital_status,
        upper(trim(race)) as race,

        -- ED times (if present)
        cast(edregtime as timestamp_ntz) as ed_registration_datetime,
        cast(edouttime as timestamp_ntz)  as ed_discharge_datetime,

        -- flags
        cast(hospital_expire_flag as number) as hospital_expire_flag,
        case
            when hospital_expire_flag = 1 then true else false
        end as is_in_hospital_death,

        --calculated fields
        datediff(day, admit_datetime, discharge_datetime) as los_days,
        datediff(hour, admit_datetime, discharge_datetime) as los_hours,
        datediff(minute, admit_datetime, discharge_datetime) / 60.0 as los_hours_decimal,

        --ED-specific calculated fields
        case
            when upper(trim(admission_location)) like '%EMERGENCY%' then true
            when ed_registration_datetime is not null
                and ed_discharge_datetime is not null then true
            else false
        end as is_ed_visit,

        case
            when ed_registration_datetime is not null
                and ed_discharge_datetime is not null
            then DATEDIFF(minute, ed_registration_datetime, ed_discharge_datetime) / 60.0
            else null
        end as ed_los_hours    


    from source
)

select * from staged