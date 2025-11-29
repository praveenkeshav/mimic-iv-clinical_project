with

raw_labs as (

    select * from {{ source('mimic_core', 'lab_results') }}

),

--join lab_items for label, fluid, category
labs_with_items as (

    select

        l.*,
        d.label as item_label,
        d.fluid as specimen_type,
        d.category as lab_category

    from raw_labs l
    left join {{ ref("lab_items") }} d
      on l.itemid = d.itemid 

),

--join loinc mapping seed

labs_with_loinc as (

    select
        li.*,
        coalesce(loinc.omop_concept_code, 'UNKNOWN') as loinc_code,
        coalesce(loinc.omop_concept_name, li.item_label) as loinc_description,
        loinc.labevents_row_count as loinc_usage_count

    from labs_with_items li
    left join {{ ref("lab_loinc") }} loinc
        on li.itemid = loinc.itemid

),

labs_cleaned_values as (

    select
        lwl.*,
        trim(value) as result_value,

        coalesce(
            try_to_number(valuenum),
            try_to_number(regexp_substr(trim(value), '-?[0-9]+(\\.[0-9]+)?'))
        ) as result_value_numeric

    from labs_with_loinc lwl

),

final as (

    select

        labevent_id,
        subject_id,
        hadm_id,
        specimen_id,

        itemid,
        loinc_code,
        loinc_description,
        item_label,
        specimen_type,
        lab_category,

        charttime as result_charted_at,
        storetime as  result_stored_at,

        result_value,
        result_value_numeric,
        valueuom as result_unit,

        try_to_number(ref_range_lower) as reference_range_low,
        try_to_number(ref_range_upper) as reference_range_high,

        flag as result_flag,
        flag = 'abnormal' as is_abnormal,
        valuenum is null as is_missing_numeric,

        priority,
        comments,

        --clinical domain groupings

        case
            when loinc_code in ('2160-0', '17861-6', '4548-4') then 'Diabetes & Kidney'
            when loinc_code in ('718-7', '20570-8', '4544-3') then 'Hematology'
            when loinc_code in ('3094-0', '2823-3', '2947-5') then 'Electrolytes & Renal'
            when loinc_code in ('2345-7', '14771-0') then 'Glucose'
            when loinc_code in ('1920-8', '1742-6', '14631-6') then 'Liver Function'
            when loinc_code in ('2276-4', '2277-2') then 'Lipids'
            else 'Other'
        end as clinical_domain,

        'raw.clinical.lab_results, seeds.lab_loinc' as source_tables,
        current_timestamp as dbt_loaded_at

    from labs_cleaned_values
)    

select * from final