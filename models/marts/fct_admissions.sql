with

all_admission_indexed as (

    select 
     *
    from {{ ref("int_admissions") }}

),

with_next as (

    select

        *,
        lead(admit_datetime) over(
            partition by subject_id
            order by admit_datetime
        ) as next_admit_time,

        lead(hadm_id) over(
            partition by subject_id
            order by admit_datetime
        ) as next_hadm_id,

        lead(is_unplanned) over(
            partition by subject_id
            order by admit_datetime
        ) as next_is_unplanned

    from all_admission_indexed
),


final as (

    select
        *,
        datediff(day, discharge_datetime, next_admit_time) as days_to_readmit,

        -- ONLY count readmission if:
        -- 1. Patient was discharged alive from CURRENT admission
        -- 2. There is a next admission
        -- 3. Next admission came AFTER discharge (days_to_readmit >= 0)
        -- 4. Within window

        -- Standard readmission flags - only count if patient was discharged alive
        case
          when is_alive_discharge = 1
            and next_admit_time is not null
            and discharge_datetime <= next_admit_time
            and datediff(day, discharge_datetime, next_admit_time) <= 7
          then 1
          else 0
        end as readmit_7d,

        case
          when is_alive_discharge = 1
            and next_admit_time is not null
            and discharge_datetime <= next_admit_time
            and datediff(day, discharge_datetime, next_admit_time) <= 30
          then 1
          else 0
        end as readmit_30d,

        case
          when is_alive_discharge = 1
            and next_admit_time is not null
            and discharge_datetime <= next_admit_time
            and datediff(day, discharge_datetime, next_admit_time) <= 30
            and next_is_unplanned = 1
          then 1
          else 0
        end as readmit_30d_unplanned

    from with_next            

)

select * from final

