with 

source as (
    
    select *
    
    from {{ source('mimic_core', 'patient_transfers') }}
),

renamed as (
    select
        -- Primary keys
        subject_id,
        hadm_id,
        transfer_id,

        -- Timestamps
        intime  as transfer_in_datetime,
        outtime as transfer_out_datetime,

        -- Location & care unit
        careunit as care_unit,
        eventtype as transfer_event_type,

        -- Metadata
        {{ dbt_utils.generate_surrogate_key(['subject_id', 'hadm_id', 'transfer_id']) }} as transfer_sk

    from source
    where hadm_id is not null
)

select * from renamed