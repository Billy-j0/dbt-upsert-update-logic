/* ============================================================
   A. Record Count Reconciliation
   Ensures no records were lost during migration
   ============================================================ */
SELECT 
    (SELECT count(distinct "SERVICE_CONFIRMATION_SK") FROM curated.br_stg1_hdr) AS hdr_count,
    (SELECT count(distinct "SERVICE_CONFIRMATION_SK") FROM curated.br_stg2_itm) AS itm_count,
    (SELECT count(*) FROM curated.int_service_confirmation_joined) AS final_count;
/* Expected: final_count = unique SKs across STG1 + STG2 (8) */


/* ============================================================
   B. Priority Logic Check (Job 4 Wins)
   SC_004 exists in all files; Job 4 should overwrite Job 3
   ============================================================ */
SELECT 
    "SERVICE_CONFIRMATION_SK", 
    "SOLDTO_SK", 
    "ALIGNMENT_SK", 
    "DW_UPDATE_DT"
FROM curated.int_service_confirmation_joined
WHERE "SERVICE_CONFIRMATION_SK" = 'SC_004';
/* Expected: SOLDTO_SK = 'SOLD4A', ALIGNMENT_SK = 'AL4' */


/* ============================================================
   C. Update-Only Exclusion Test
   Records only in Jobs 3/4 (SC_005, SC_006) should not appear
   ============================================================ */
SELECT "SERVICE_CONFIRMATION_SK"
FROM curated.int_service_confirmation_joined
WHERE "SERVICE_CONFIRMATION_SK" IN ('SC_005', 'SC_006');
/* Expected: 0 rows */


/* ============================================================
   D. Audit Column Verification
   DW_INSERT_DT preserved, DW_UPDATE_DT latest
   ============================================================ */
SELECT 
    "SERVICE_CONFIRMATION_SK", 
    "DW_INSERT_DT", 
    "DW_UPDATE_DT"
FROM curated.int_service_confirmation_joined
WHERE "SERVICE_CONFIRMATION_SK" = 'SC_004';
/* Expected: DW_INSERT_DT = '2024-01-01', DW_UPDATE_DT = '2024-03-01' */


/* ============================================================
   E. Full Join Verification (Job 2 without Job 1)
   Identifies records only from Item job (SC_007)
   ============================================================ */
SELECT 
    "SERVICE_CONFIRMATION_SK", 
    "MATERIAL_SK", 
    "LIST_PRICE"
FROM curated.int_service_confirmation_joined
WHERE "EQUIPMENT_SK" IS NULL 
  AND "NUMBER_INT" IS NOT NULL;


/* ============================================================
   F. Priority Overwrite Audit (Job 3 vs Job 4)
   Confirms COALESCE(s4, s3, b) sequence
   ============================================================ */
SELECT 
    "SERVICE_CONFIRMATION_SK",
    "SOLDTO_SK" AS final_soldto,
    "ALIGNMENT_SK"
FROM curated.int_service_confirmation_joined
WHERE "SERVICE_CONFIRMATION_SK" = 'SC_004';
/* Expected: ALIGNMENT_SK = 'AL4' and SOLDTO_SK = 'SOLD4A' */


/* ============================================================
   G. Null Constraint Validation
   Flags records breaking Master Data rules
   ============================================================ */
SELECT 
    "SERVICE_CONFIRMATION_SK"
FROM curated.int_service_confirmation_joined
WHERE "SERVICE_CONFIRMATION_HDR_SK" IS NULL
   OR "DW_INSERT_DT" IS NULL
   OR "DW_SOURCE_REGION" IS NULL;


/* ============================================================
   H. Data Lineage Completeness Check
   Summary of enrichment by each stage
   ============================================================ */
SELECT 
    COUNT(*) AS total_records,
    COUNT("EQUIPMENT_SK") AS records_with_hdr_data,
    COUNT("NUMBER_INT") AS records_with_item_data,
    COUNT("SOLDTO_SK") AS records_with_customer_data,
    COUNT("ALIGNMENT_SK") AS records_aligned_by_job4
FROM curated.int_service_confirmation_joined;


/* ============================================================
   I. Value Integrity Check (HDR vs ITM)
   MATERIAL_SK exists in both Job 1 and Job 2; Job 2 should win
   ============================================================ */
SELECT 
    base."SERVICE_CONFIRMATION_SK",
    s1."MATERIAL_SK" AS hdr_material,
    s2."MATERIAL_SK" AS itm_material,
    base."MATERIAL_SK" AS final_material
FROM curated.int_service_confirmation_joined base
JOIN curated.br_stg1_hdr s1 ON base."SERVICE_CONFIRMATION_SK" = s1."SERVICE_CONFIRMATION_SK"
JOIN curated.br_stg2_itm s2 ON base."SERVICE_CONFIRMATION_SK" = s2."SERVICE_CONFIRMATION_SK"
WHERE s1."MATERIAL_SK" <> s2."MATERIAL_SK";
/* Expected: final_material should match itm_material */
