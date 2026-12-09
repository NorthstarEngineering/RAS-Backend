# QA Test Data Register

**Date:** 2026-12-09  
**Naming Convention:** `QA_TEST_20261209_<ENTITY>_<NUMBER>`

| Entity | QA identifier | Record ID | Created | Updated | Deleted | Current status |
|---|---|---|---|---|---|---|
| Branch | `QA_TEST_20261209_BRANCH_2` | `37167d8d-24d3-4c56-a9e0-b16fc6fa56f3` | Yes | Yes | No (no DELETE endpoint) | Active in dev DB |
| Employee | `QA_TEST_20261209_EMP_1` | `06113cbc-b9d9-4258-8991-1acfe251102a` | Yes | Yes | No | Active in dev DB |
| Employee | `QA_TEST_20261209_EMP_2` | `0fd0110e-7dac-43b1-a97d-692770dce311` | Yes | No | No | Active in dev DB |
| Employee | `QA_TEST_20261209_EMP_3` | `7cefe0b2-3174-4bec-b716-810b305ee50d` | Yes | No | No | Active in dev DB |
| Menu Category | `QA_TEST_20261209_CAT_1` | `a1137369-ab66-49f3-b367-c50d817daddc` | Yes | No | No (no DELETE endpoint) | Active in dev DB |
| Menu Item | `QA_TEST_20261209_MENU_1` | `61e19504-58c2-4867-ab2c-b6bfeb97c171` | Yes | No | No (no DELETE endpoint) | Active in dev DB |
| Inventory Good | `QA_TEST_20261209_GOOD_1` | `7f99e051-8c84-4dcd-9227-604486100ab5` | Yes | No | No (no DELETE endpoint) | Active in dev DB |

## Summary
- **Total records created:** 7
- **Total records successfully retrieved:** 7
- **Total records updated:** 2 (`QA_TEST_20261209_BRANCH_2`, `QA_TEST_20261209_EMP_1`)
- **Total records deleted:** 0 (entities do not expose `DELETE` endpoints; left clearly prefixed with `QA_TEST_20261209_` for safe cleanup)
- **Records remaining:** 7
- **Failed operations:** 0
