with

source as (

    select * from {{ source('mimic_core', 'patients') }}

),

staged as (

    select
    
        {{ dbt_utils.generate_surrogate_key(['subject_id']) }} as patient_sk,
        cast(subject_id as number) as subject_id,

        -- Demographics
        upper(trim(gender)) as gender,

        -- Anchor year & group (de-identification metadata)
        cast(anchor_age as number) as anchor_age,
        cast(anchor_year as number) as anchor_year,
        trim(anchor_year_group) as anchor_year_group,

        -- Age group buckets (standard PHM buckets)
        CASE
            WHEN anchor_age BETWEEN 0   AND 17  THEN '00-17 Pediatric'
            WHEN anchor_age BETWEEN 18  AND 34  THEN '18-34 Young Adult'
            WHEN anchor_age BETWEEN 35  AND 49  THEN '35-49 Adult'
            WHEN anchor_age BETWEEN 50  AND 64  THEN '50-64 Middle Aged'
            WHEN anchor_age BETWEEN 65  AND 89  THEN '65-89 Elderly'
            WHEN anchor_age >= 90               THEN '90+ Extreme Elderly'
            ELSE 'Unknown'
        END AS age_group,

        try_to_date(dod) as date_of_death,

        case
            when dod is not null then 1 else 0 
        end as is_deceased,

        -- Calculated age at death (if known)
        CASE 
          WHEN dod IS NOT NULL 
          THEN anchor_age + (EXTRACT(YEAR FROM dod::date) - anchor_year)
          ELSE NULL 
        END AS age_at_death

    from source    
)

select * from staged