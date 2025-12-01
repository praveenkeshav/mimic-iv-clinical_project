{{ config(
    materialized = 'table',
    on_schema_change = 'sync_all_columns'
) }}

with date_spine as (
    {{ dbt_utils.date_spine(
        datepart   = "day",
        start_date = "cast('2000-01-01' as date)",
        end_date   = "cast('2030-12-31' as date)"
    ) }}
),

final as (
    select
        to_number(to_char(d.date_day, 'YYYYMMDD'))                  as date_key,
        d.date_day                                                  as date_actual,

        -- Year / Quarter / Month / Day
        year(d.date_day)                                            as year,
        quarter(d.date_day)                                         as quarter,
        month(d.date_day)                                           as month_number,
        day(d.date_day)                                             as day_of_month,

        -- Names
        monthname(d.date_day)                                       as month_name,           -- January
        to_char(d.date_day, 'Mon')                                  as month_name_short,     -- Jan
        to_char(d.date_day, 'Dy')                                   as day_of_week_short,    -- Mon
        dayname(d.date_day)                                         as day_of_week_full,     -- Monday

        -- Day of week numbers (Snowflake valid)
        dayofweek(d.date_day)                                       as day_of_week_sunday0,  -- 0 = Sunday … 6 = Saturday
        dayofweekiso(d.date_day)                                    as day_of_week_monday1,  -- 1 = Monday … 7 = Sunday

        weekofyear(d.date_day)                                      as week_of_year,
        to_char(d.date_day, 'YYYY-MM')                                   as year_month,           -- 2025-03
        year(d.date_day) || '-Q' || quarter(d.date_day)             as year_quarter,         -- 2025-Q1

        -- Boolean flags
        dayofweek(d.date_day) in (0, 6)                             as is_weekend,
        d.date_day = current_date                                   as is_today,
        d.date_day < current_date                                   as is_past,
        d.date_day >= date_trunc('month', current_date)             as is_current_month,
        d.date_day >= date_trunc('year',  current_date)             as is_current_year,
        d.date_day = last_day(d.date_day)                            as is_month_end,
        d.date_day = date_from_parts(year(d.date_day), 12, 31)      as is_year_end

    from date_spine d
)

select * from final