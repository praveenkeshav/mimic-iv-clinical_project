-- models/marts/core/dim_date.sql
{{ config(
    materialized = 'table'
    ) 
}}

with 

raw_dates as (
    
    select 
        dateadd(day, seq4(), '1995-01-01')::date as date_day
    from table(generator(rowcount => 15000))
)

select
    date_day,

    -- Surrogate key exactly the way your model uses it
    {{ dbt_utils.generate_surrogate_key(['date_day']) }} as date_sk,

    to_number(to_char(date_day, 'YYYYMMDD')) as date_key,
    year(date_day) as year,
    quarter(date_day) as quarter,
    month(date_day) as month,
    day(date_day) as day_of_month,
    dayofweekiso(date_day) as day_of_week,
    monthname(date_day) as month_name,
    dayname(date_day) as day_of_week_name

from raw_dates
where date_day <= '2035-12-31'