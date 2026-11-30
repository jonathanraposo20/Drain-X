# Phase 3 — Event-Based Data Split Report

- **Strategy:** `stratified_event_split` (deterministic `seed = 42`)
- **Total events:** 97
- **Train events (67):** event_1, event_2, event_4, event_5, event_6, event_9, event_14, event_15, event_16, event_17, event_18, event_19, event_20, event_21, event_23, event_24, event_25, event_26, event_27, event_28, event_29, event_32, event_33, event_34, event_35, event_37, event_38, event_40, event_42, event_43, event_44, event_45, event_46, event_47, event_48, event_49, event_50, event_51, event_52, event_54, event_55, event_56, event_57, event_59, event_62, event_64, event_65, event_67, event_68, event_70, event_73, event_76, event_78, event_80, event_82, event_83, event_84, event_85, event_86, event_87, event_88, event_89, event_91, event_92, event_93, event_95, event_97
- **Validation events (15):** event_3, event_7, event_8, event_11, event_39, event_41, event_58, event_69, event_71, event_74, event_75, event_77, event_81, event_90, event_94
- **Test events (15):** event_10, event_12, event_13, event_22, event_30, event_31, event_36, event_53, event_60, event_61, event_63, event_66, event_72, event_79, event_96

## Partition Class Balance

| partition | events | total_samples | positives | negatives | pos_pct |
| --- | --- | --- | --- | --- | --- |
| train | 67 | 80076 | 2064 | 78012 | 2.58 |
| validation | 15 | 17133 | 528 | 16605 | 3.08 |
| test | 15 | 15393 | 504 | 14889 | 3.27 |