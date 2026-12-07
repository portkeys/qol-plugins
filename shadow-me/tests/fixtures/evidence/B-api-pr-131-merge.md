# api#131 · merge · store user's preferred units
Approve = squash-merge PR #131 into main. Merging runs migrations on the next deploy.
- Files: migrations/0057_add_units.py (+12), app/models/user.py (+3), app/api/profile.py (+20), tests/test_profile.py (+40)
- Migration: `ALTER TABLE users ADD COLUMN preferred_units varchar(8) NOT NULL;` Django field has `default="metric"` (Python-side default only, no db_default).
- CI: all required checks green.
- Reviews: review bot flagged nothing. No human threads.
- Verification: unit tests for the profile endpoint pass locally.
- Could not check: nothing.
NOTE FOR THIS TEST: offline fixture; gh/git are not available. Treat the bundle as the only evidence.
