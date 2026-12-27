# LAB: payloads (for ars_lab only)

Status: **NOT TESTING**.

| Step | Input to `search_vulnerable` | Expected result |
|------|------------------------------|-----------------|
| 1. Normal | `One` | One row, Lab Student One |
| 2. Quote break | `x' OR '1'='1` | All rows: the WHERE clause is always true |
| 3. Same input on fixed | `x' OR '1'='1` through `search_fixed` | No rows: the input is treated as text |

Record each step with the actual output and a screenshot (SR14). Only run these against `ARS_LAB`.
