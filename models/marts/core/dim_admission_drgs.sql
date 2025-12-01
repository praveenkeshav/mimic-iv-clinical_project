with

source as (

    select 
      *

    from {{ ref("stg_admission_drgs") }}
),

cleaned as (

    select

        drg_key,
        drg_code_raw as drg_code,
        drg_description,
        drg_system,

        --Cleaned / normalized fields
        trim(upper(drg_description)) as drg_description_clean,

        --grouping flags
        case when drg_system = 'HCFA' then 'HCFA (v1-v18)' 
             when drg_system = 'APR'  then 'APR-DRG'
             else drg_system 
        end as drg_system_group,

        case 
            when drg_description ilike '%MCC%' then 'With Major Complications/Comorbidities (MCC)'
            when drg_description ilike '%CC%'  then 'With Complications/Comorbidities (CC)'
            else 'Without CC/MCC'
        end as drg_severity,

        case 
            when drg_code_raw in ('870') then 'Septicemia or Severe Sepsis'
            when drg_code_raw in ('871', '872') then 'Septicemia (lower severity)'
            when drg_code_raw in ('291', '292', '293') then 'Heart Failure & Shock'
            when drg_code_raw in ('190', '191', '192') then 'Chronic Obstructive Pulmonary Disease'
            when drg_code_raw in ('470') then 'Major Joint Replacement'
            when drg_code_raw in ('460') then 'Major Cardiovascular Procedures'
            when drg_code_raw in ('003') then 'ECMO or Trach w MV >96 hrs'
            else 'Other'
        end as drg_clinical_group_simple
        

    from source
)

select * from cleaned
order by drg_code::int