# MyGuide: `test/auth-trips-integration

## What I changed

- Created the local branch `test/auth-trips-integration` from `feature/auth-api`.
- Copied the `tourism/` and `trips/` app folders from the separate trips-backend clone. I did not merge the whole trips branch because Git reported unrelated histories and the branches had different project setups.
- Updated `mysite/settings.py` locally to include the two apps and use a local test database.
- Updated `mysite/urls.py` locally to include the users, tourism and trips URL files.
- Restored Tumelo's edited SQL draft to local test databases for the earlier checks. The original `myguide_database_backup.sql` was left unchanged.
- Added `users/test_password_reset_serializers.py` with three focused tests for the password-reset serializers.
- No remote merge or push was made.

## Database and data notes

- `myguide_auth_api_test_db` was used for the local authentication checks.
- `myguide_trips_backend_test_db` was used for the local trips integration checks. The local settings were last confirmed to point to this database after the scratch migration test.
- `myguide_trips_migration_scratch_db` was a separate, blank database used to check that Django migrations could build the schema from scratch. It wasn't a restore of application data.
- Running the password-reset tests created a temporary database called `test_myguide_trips_backend_test_db`; Django removed it after the tests completed.
- The original SQL backup contains existing account data and password hashes. The combined SQL draft adds six tourism/trips table definitions and migration records, but it has no place or trip seed rows. It is a local test artifact, not a fresh production backup. Do not commit or publicly share it.
- The test Place and other dummy records were added to local test databases only; they were not added to the SQL draft.

## Checks completed

- Django `check` passed with no reported issues.
- `makemigrations --check --dry-run` reported no model changes missing from migration files at the time it was run.
- On the blank scratch database, all 22 migrations applied successfully. The database had 16 tables, including `users_customuser` and the six tourism/trips tables; a follow-up migration plan was empty.
- Local API tests succeeded for registration, JWT login, profile retrieval, bucket-list create/list, favorite create/list, visited-place create/read, and itinerary create/list/detail.
- The first two visited-place reads returned `401` because the access token had expired. Token refresh returned `200`, and the next read succeeded. This points to a client token-refresh flow to review, rather than a failed database write.
- The itinerary detail endpoint returned `200`, but its `items` list was empty. There is not yet a tested API route for writing itinerary stops.
- `manage.py test users.test_password_reset_serializers -v 2` ran three tests successfully: a reset link was generated for a dummy account, a valid token changed the password, and an invalid token was rejected. The temporary test database was destroyed afterward.

These are local checks only. no full Flutter-to-backend catalogue test has been performed.

## Problems encountered

- The untouched `feature/trips-backend` branch used SQLite and had a placeholder users app rather than the existing `users.CustomUser` setup. A full merge also failed because Git reported unrelated histories. I used a local copy of only the two app folders instead of forcing a merge.
- The project was later run with its `.venv` Python executable.
- While password-reset code was being edited, incomplete saves briefly caused syntax errors. The final file passed Python syntax compilation, Django's system check, and the three serializer tests. Some Pylance type warnings remain; they are editor type-analysis warnings, not proof of runtime failure.
- The `tourism/urls.py` file currently has an empty `urlpatterns`, so it does not expose a place catalogue API.

## Work still needed — by team

### Front-end team

- Replace or connect the hard-coded catalogue in `lib/data/places.dart` to a backend service once the API contract is agreed. The current Explore screen reads fields such as `title`, `location`, `lat`, `lng`, `rating`, `category`, `image`, `description`, `moreInfo`, `hours` and `distance`.
- Review `lib/models/place.dart`: it contains another, older-looking list with different category names. Check its imports before deleting or replacing it so there is one clear source of catalogue data.
- Decide how images will work when catalogue data comes from the API. The current detail screen uses `Image.asset`, which expects bundled Flutter assets.
- Review the separate `lib/data/hotel_data.dart` and `lib/models/hotels.dart` data. Agree with backend whether hotels belong in the same catalogue or remain separate.
- Add loading, empty and error states when screens begin fetching catalogue data. Check token refresh/retry behaviour for protected trip requests.
- Connect itinerary screens to the backend's itinerary-item write API once that API exists.

### Backend team

- Agree the catalogue fields and JSON names with the front-end team. The current Django `Place` model is marked as a temporary stub; it uses `name`, `latitude` and `longitude`, while Flutter currently uses `title`, `lat` and `lng`. Flutter also displays `moreInfo`, which the stub model does not contain.
- Implement and test place-list/detail endpoints in `tourism/urls.py`, which is currently empty. Add category/search filters if the agreed app requirements need them.
- Decide with the other teams whether hotels are a category of Place or need a separate Hotel model/API.
- Secure trips endpoints: remove anonymous access and unsafe first-user fallback behaviour; require authentication for user data and restrict each user's records to that user.
- Add a protected API route for adding itinerary stops if that feature is required.
- Fix the `phone_number` mismatch: registration code reads it, but the registration serializer does not currently accept it, and the profile serializer does not return it.
- Before production, change password reset so it sends mail through a configured service, does not print reset tokens to the console, and does not reveal whether an email address has an account.
- Add broader API and permission tests. The three current automated tests cover password-reset serializers only.

### Database team

- Review the final Place/Hotel fields and migration plan with the backend team before changing the schema. Do not delete the existing tourism migration files; they have already been applied in test databases. Use new forward migrations for approved changes.
- If approved catalogue content is needed, keep it in a separate reviewed fixture or data-loading step, not in the original backup. Confirm its source and accuracy before loading it.
- For the planned account-data restore, rehearse the chosen backup on a separate staging database first. Check the target PostgreSQL version, table relationships, migration status and row counts. Back up any existing target before changing it.
- we must not run migrations or restore the draft directly on a Render database until the restore plan, credentials, backup and rollback steps are reviewed.

