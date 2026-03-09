WITH base_upsert AS (
    /* Step 1: Combine Job 1 (HDR) and Job 2 (ITM). 
       Since they share a driving table but Job 2 has the Items join, 
       a FULL OUTER JOIN ensures we don't miss records present in only one.
    */
    SELECT 
        COALESCE(s2."SERVICE_CONFIRMATION_SK", s1."SERVICE_CONFIRMATION_SK") AS "SERVICE_CONFIRMATION_SK",
        COALESCE(s2."SERVICE_CONFIRMATION_HDR_SK", s1."SERVICE_CONFIRMATION_HDR_SK") AS "SERVICE_CONFIRMATION_HDR_SK",
        
        /* Audit: Insert from first available job, Update from last available job */
        COALESCE(s1."DW_INSERT_DT", s2."DW_INSERT_DT") AS "DW_INSERT_DT",
        COALESCE(s1."DW_INSERT_BY", s2."DW_INSERT_BY") AS "DW_INSERT_BY",
        COALESCE(s1."DW_SOURCE_REGION", s2."DW_SOURCE_REGION") AS "DW_SOURCE_REGION",
        COALESCE(s1."DW_SOURCE_SYSTEM", s2."DW_SOURCE_SYSTEM") AS "DW_SOURCE_SYSTEM",
        
        /* Update Audit: Job 2 runs after Job 1 */
        COALESCE(s2."DW_UPDATE_DT", s1."DW_UPDATE_DT") AS "DW_UPDATE_DT",
        COALESCE(s2."DW_UPDATE_BY", s1."DW_UPDATE_BY") AS "DW_UPDATE_BY",

        /*(Job 2 wins on shared columns like Material) */
        COALESCE(s2."MATERIAL_SK", s1."MATERIAL_SK") AS "MATERIAL_SK",
        
        /* Header specific */
        s1."EQUIPMENT_SK",
        s1."HDR_FLAG",
        s1."HDR_DISCOUNT",
        s1."HDR_LIST_PRICE",
        s1."HDR_PRICE_OVERRIDE",
        s1."REPAIR_HDR_SK",
        s1."SERVICE_CONTRACT_HDR_SK",
        s1."CONFIRMATION_CREATE_DATE_SK",
        s1."EQUIPMENT_PLAN",
        
        /*Item Specific */
        s2."DISCOUNT_AMOUNT",
        s2."NUMBER_INT",
        s2."LIST_PRICE",
        s2."PRICE_OVERRIDE"

    FROM {{ ref('br_stg1_hdr') }} s1
    FULL OUTER JOIN {{ ref('br_stg2_itm') }} s2 
        ON s1."SERVICE_CONFIRMATION_SK" = s2."SERVICE_CONFIRMATION_SK"
)

SELECT 
    b."SERVICE_CONFIRMATION_SK",
    
    /* Sequence Priority: Job 4 > Job 3 > Base (1 & 2) */
    COALESCE(s4."SERVICE_CONFIRMATION_HDR_SK", s3."SERVICE_CONFIRMATION_HDR_SK", b."SERVICE_CONFIRMATION_HDR_SK") AS "SERVICE_CONFIRMATION_HDR_SK",
    COALESCE(s4."SOLDTO_SK", s3."SOLDTO_SK") AS "SOLDTO_SK",
    COALESCE(s4."SHIPTO_SK", s3."SHIPTO_SK") AS "SHIPTO_SK",
    COALESCE(s4."BILLTO_SK", s3."BILLTO_SK") AS "BILLTO_SK",
    COALESCE(s4."PAYER_SK", s3."PAYER_SK") AS "PAYER_SK",
    
    /* Final Audit */
    COALESCE(s4."DW_UPDATE_DT", s3."DW_UPDATE_DT", b."DW_UPDATE_DT") AS "DW_UPDATE_DT",
    COALESCE(s4."DW_UPDATE_BY", s3."DW_UPDATE_BY", b."DW_UPDATE_BY") AS "DW_UPDATE_BY",
    
    /* Alignment  */
    s4."ALIGNMENT_SK",

    /* Pass through all other columns from base */

    b."DW_INSERT_DT",
    b."DW_INSERT_BY",
    b."DW_SOURCE_REGION",
    b."DW_SOURCE_SYSTEM",
    b."EQUIPMENT_SK",
    b."HDR_FLAG",
    b."HDR_DISCOUNT",
    b."HDR_LIST_PRICE",
    b."HDR_PRICE_OVERRIDE",
    b."MATERIAL_SK",
    b."REPAIR_HDR_SK",
    b."SERVICE_CONTRACT_HDR_SK",
    b."CONFIRMATION_CREATE_DATE_SK",
    b."EQUIPMENT_PLAN",
    b."DISCOUNT_AMOUNT",
    b."NUMBER_INT",
    b."LIST_PRICE",
    b."PRICE_OVERRIDE"

FROM base_upsert b
LEFT JOIN {{ ref('br_stg3_sk') }}  s3 ON b."SERVICE_CONFIRMATION_SK" = s3."SERVICE_CONFIRMATION_SK"
LEFT JOIN {{ ref('br_stg4_align') }}  s4 ON b."SERVICE_CONFIRMATION_SK" = s4."SERVICE_CONFIRMATION_SK"
