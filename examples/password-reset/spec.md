# Password reset

Users who forget their password need a self-service way back into their account.

## What we want

- A "Forgot password?" link on the login page that asks for an email address.
- If the address belongs to an account, email a single-use reset link that expires
  after 30 minutes. Always show the same confirmation message, whether or not the
  address exists.
- The link opens a form to choose a new password (same rules as sign-up).
- After a successful reset, sign out every other session for that user.
- Rate-limit requests per email address and per IP.

## Context

- Existing stack: Python 3.12, FastAPI, PostgreSQL, SQLAlchemy, a transactional
  email provider behind an internal `send_email()` helper.
- Passwords are hashed with argon2.
