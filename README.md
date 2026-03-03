# Wallet Transfer API

A minimal Rails API for atomic wallet transfers, built for a backend take-home assignment.

## Features

- Atomic transfers using database transactions and row-level locking.
- Idempotency via unique keys to prevent duplicate processing.
- Decimal amounts (supports values like `30.75`).
- Comprehensive error handling with meaningful HTTP status codes.
- RSpec test suite covering success, failures, and concurrency scenarios.

---

## Requirements

- Ruby 3.2+
- Rails 7.0+
- SQLite (or PostgreSQL – adapter can be changed in `database.yml`)

---

## Setup

1. **Clone the repository**

  ```bash
  git clone https://github.com/arkhanpathan/my-wallet.git
  cd my-wallet
  ```
2. **Install dependencies**

  ```bash
  bundle install
  ```

3. **Create and migrate the database

  ```bash
  rails db:create db:migrate
  ```

---
## Running the Server

  ```bash
  rails server
  ```
  The API will be available at http://localhost:3000.

---

## API Endpoint
``POST /api/v1/transfers``
Creates a transfer from one wallet to another.

**Request Body**
| Field	| Type | Description
|-------|------|-----------
| from_wallet_id |	integer | ID of the source wallet
| to_wallet_id |	integer | ID of the destination wallet
| amount |	decimal | Amount to transfer (must be > 0)
| idempotency_key |	string | Amount key per source wallet (prevents duplicates)

Example
  ```bash
  {
    "from_wallet_id": 1,
    "to_wallet_id": 2,
    "amount": 30.75,
    "idempotency_key": "abc-123"
  }
```

**Responses**
| Status Code |	Description |
|-------------|-------------|
| 201 | Created	Transfer successful. Returns the transfer object.|
| 200 | OK	Idempotent request – same key already used. Returns the existing transfer.|
| 422 | Unprocessable Entity	Validation error (e.g., insufficient balance, same wallet, negative amount).|
| 500 | Internal Server Error	Unexpected server error.

Success Response (201/200)

---

# Testing
The test suite is written with RSpec. To run all tests:

```bash
bundle exec rspec
```
**This includes tests for:**

1. Successful transfers

2. Insufficient balance

3. Invalid inputs (same wallet, zero/negative amount, non-existent wallets)

4. Idempotency (duplicate keys)

5. Concurrency safety (simulated with threads)


