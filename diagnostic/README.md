# PipBand D1

Run `python3 -m diagnostic.build` from the repository root. This standalone diagnostic uses ID 894156971 and M3.7 native action ordering. The normal build is unchanged.

Test KCAL first. Tap SCAN, then OFF, test KCAL, then ON and test again. N counts objects inspected, GEO counts readable rectangles and HIT counts exact matches. OFF and ON count accepted flag calls, not actual dispatch. Re-select the face to reset the test. No timer or sensor subscription is added. A partial match never changes flags. The mock verifies matching, refusal on incomplete geometry and reversible flag calls. Firmware access remains unverified.
