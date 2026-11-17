# Fixes applied

- Tourism serializer/views/urls rewritten for the real Place model (UUID ids, title/address/etc.), keeping Flutter's JSON names; ?category= and ?search= filters added.
- Trips serializers rewritten (place.title, visited_on, days -> items); all trips URLs now use <uuid:...>.
- Trips views: login required, rows limited to request.user, no "first user" fallback.
- Removed the old stub migrations (trips 0001_initial; tourism 0001/0002/0003) and the `replaces` lines. Recreate your test databases before running `migrate`.
- Settings read secrets from environment variables (see .env.example); DEBUG/CORS/ALLOWED_HOSTS tied to env; EMAIL_BACKEND fixed; default permission is IsAuthenticated.
- Registration accepts phone_number; profile returns it.
- Password reset sends an email (no console print) and gives the same answer for unknown emails.
- requirements.txt re-saved as UTF-8; .gitignore added; __pycache__ removed.
