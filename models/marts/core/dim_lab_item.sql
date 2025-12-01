-- models/marts/core/dim_lab_item.sql
{{ config(
    materialized='table'
    ) 
}}

SELECT DISTINCT
    itemid as lab_item_id,
    item_label as lab_name,
    loinc_code,
    loinc_description,
    specimen_type,
    lab_category,
    clinical_domain,
    
    CASE 
        WHEN itemid IN (50931, 51222)                  THEN 'HbA1c'
        WHEN itemid = 50920                            THEN 'eGFR'
        WHEN itemid IN (50809, 50931)                  THEN 'Glucose'
        WHEN itemid = 50971                            THEN 'Potassium'
        ELSE 'Other'
    END AS lab_group_kpi

FROM {{ ref('stg_lab_results') }}
WHERE itemid IS NOT NULL