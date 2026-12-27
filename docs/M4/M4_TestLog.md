# M4 acceptance tests (T1 to T13, with T12 split)

Status of every test: **NOT TESTING**.

| ID | Scenario | Expected | Date | Tester | Result | Evidence |
|----|----------|----------|------|--------|--------|----------|
| T1 to T10 | See docs/M3/M3_SecurityTests.md | | - | - | NOT TESTING | - |
| T11 | Check TDE or TCPS protection | Works, limits explained | - | - | NOT TESTING | - |
| T12a | Export and restore, unmasked | Counts and hashes match | - | - | NOT TESTING | db/recovery/verify.sql |
| T12b | Mask the restored copy | Sensitive data replaced, relationships intact | - | - | NOT TESTING | db/recovery/mask.sql |
| T13 | Port or connection scan from an isolated lab | Only the required service reachable | - | - | NOT TESTING | - |
