{{ config(
    materialized     = 'table',
    on_schema_change = 'sync_all_columns'
) }}

with pat as (

    -- base patient attributes from MIMIC patients table
    select
        subject_id,
        gender,
        anchor_age,
        anchor_year,
        anchor_year_group,
        date_of_death

    from {{ ref("stg_patients") }}

),

adm as (

    -- all admissions, already cleaned in stg_admissions
    select
        subject_id,
        hadm_id,
        admit_datetime,
        discharge_datetime,
        admission_type,
        language,
        race,
        insurance,
        marital_status,
        hospital_expire_flag,
        is_in_hospital_death
    from {{ ref("stg_admissions") }}

),

latest_demo as (

    -- latest admission per patient (for language / race / insurance / marital_status)
    select
        subject_id,
        language           as latest_language,
        race               as latest_race,
        insurance          as latest_insurance,
        marital_status     as latest_marital_status
    from (
        select
            subject_id,
            language,
            race,
            insurance,
            marital_status,
            admit_datetime,
            row_number() over (
                partition by subject_id
                order by admit_datetime desc
            ) as rn
        from adm
    )
    where rn = 1

),

enc_stats as (

    -- basic encounter stats per patient
    select
        subject_id,
        min(admit_datetime)      as first_admit_datetime,
        max(discharge_datetime)  as last_discharge_datetime,
        count(*)                 as total_admissions,
        sum(iff(is_in_hospital_death, 1, 0)) as num_in_hospital_deaths
    from adm
    group by subject_id

),

final as (

    select

        p.subject_id as patient_sk,
        p.subject_id,

        -- core demographics
        p.gender,
        p.anchor_age,
        p.anchor_year,
        p.anchor_year_group as real_world_era,
        p.date_of_death,

        -- derived
        iff(p.date_of_death is not null, 1, 0) as is_deceased,

        case
            when p.anchor_age < 18 then '0-17'
            when p.anchor_age between 18 and 34 then '18-34'
            when p.anchor_age between 35 and 49 then '35-49'
            when p.anchor_age between 50 and 64 then '50-64'
            when p.anchor_age between 65 and 79 then '65-79'
            else '80+'
        end as age_band_anchor,

        -- latest demographics from admissions (if patient was ever admitted)
        ld.latest_language,
        ld.latest_race,
        ld.latest_insurance,
        ld.latest_marital_status,

        -- encounter stats
        es.first_admit_datetime,
        es.last_discharge_datetime,
        es.total_admissions,
        es.num_in_hospital_deaths,

        current_timestamp                     as dbt_loaded_at

    from pat p
    left join latest_demo ld
        on p.subject_id = ld.subject_id
    left join enc_stats es
        on p.subject_id = es.subject_id
)

select * from final
