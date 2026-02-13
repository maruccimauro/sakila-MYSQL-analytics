# Sakila Database Procedures and Views

This project is built on the **Sakila sample database for MySQL**, a widely used schema for exploring and learning about rental systems. It includes **transactional stored procedures** to safely update film prices and assign discount coupons to top customers, as well as **views that summarize customer activity and rental history**. These tools make it easier to analyze data, track operations, and test real-world scenarios in a controlled environment.

You can download the Sakila database from the official MySQL documentation: [Sakila Sample Database](https://dev.mysql.com/doc/sakila/en/).

---

# Table of Contents

- [Sakila Database Procedures and Views](#sakila-database-procedures-and-views)
- [Procedure transactional Update film prices](#procedure-transactional-update-film-prices)
    - [Description](#description)
    - [My conceptual procedural flow on this procedure](#my-conceptual-procedural-flow-on-this-procedure)
    - [Input & Output Parameters](#1-input--output-parameters)
    - [Error Handling](#2-error-handling)
    - [Success Message](#3-success-message)
    - [Example Usage](#4-example-usage)
- [Procedure Transactional Customer Discount](#procedure-transactional-customer-discount)
    - [Description](#description-1)
    - [Input & Output Parameters](#1-input--output-parameters-1)
    - [Error Handling](#2-error-handling-1)
    - [Success Message](#3-success-message-1)
    - [Example Usage](#4-example-usage-1)
- [View Customer Report](#view-customer-report)
    - [Description](#description-2)
    - [Columns in the View](#1-columns-in-the-view)
    - [Example Usage](#2-example-usage-2)
- [View Rental Report](#view-rental-report)
    - [Description](#description-3)
    - [Columns in the View](#1-columns-in-the-view-1)
    - [Example Usage](#2-example-usage-3)
- [Author](#author)

---

# Project Structure

**Project**

```
Project/
├─ transaccional/
│ ├─ get_top_customers_with_discount.sql
│ └─ update_film_price_transaction.sql
├─ views/
│ ├─ view_customer_activity.sql
│ └─ view_rental_report.sql

```

---

# Procedure transactional Update film prices

## Description

`update_film_price_transaction`

This stored procedure allows you to **update the rental price (`rental_rate`) and/or replacement cost (`replacement_cost`) of one or more films** in a transactional way. It ensures that all changes are **atomic** and handles errors automatically, so your data remains consistent.

<hr width="50%" color="#5597" />

## My conceptual procedural flow on this procedure

![update_film_price_transaction_flow](doc/update_film_price_transaction_flow.svg)

<hr width="50%" color="#5597" />

## 1. Input & Output Parameters

**Inputs:**

- `p_film_ids (TEXT)`→ Comma-separated list of film IDs to update (e.g., `'10,11,12'`).
- `p_new_rental_rate (DECIMAL(4,2))` → New rental price. Can be `NULL` if no change is required.
- `p_new_replacement_cost (DECIMAL(5,2))` → New replacement cost. Can be `NULL` if no change is required.

**Outputs:**

- `p_films_updated (INT)` → Number of films successfully updated.
- `p_status (VARCHAR(50))` → Status of the operation: `SUCCESS` or `ERROR`.
- `p_message (VARCHAR(255))` → Descriptive message about the operation.

<hr width="50%" color="#5597" />

## 2. Error Handling

An `EXIT HANDLER` is defined to catch any SQL exceptions. If an error occurs during the transaction:

- All changes are rolled back (`ROLLBACK`).
- Output parameters are updated to indicate failure.

Additionally, the procedure checks for invalid input:

- Rental rate cannot be negative.
- Replacement cost cannot be negative.

<hr width="50%" color="#5597" />

## 3. Success Message

When the transaction completes successfully:

- `p_status` is set to `'SUCCESS'`.
- `p_message` contains the number of films updated, e.g., `'3 film(s) updated successfully.'`.

Output parameters always reflect the **final outcome** of the operation, whether it was a success or an error.

<hr width="50%" color="#5597" />

## 4. Example Usage

```sql
# Update price of multiple films
SET @films_updated = NULL;
SET @status = NULL;
SET @message = NULL;

CALL update_film_price_transaction('10,11,12', 3.99, 15.99, @films_updated, @status, @message);

SELECT @films_updated AS films_updated, @status AS status, @message AS message;

```

This will update the rental rate and replacement cost for films with IDs 10, 11, and 12 in a safe, transactional way.

---

# Procedure Transactional Customer Discount

## Description

`get_top_customers_and_assign_discount`

This stored procedure allows you to **identify your top customers and automatically generate discount coupons for them** in a safe, transactional way. All operations are atomic and include robust error handling, so your data stays consistent.

<hr width="50%" color="#5597" />

## 1. Input & Output Parameters

**Inputs:**

- `p_full_names` (TEXT) → Comma-separated list of full customer names (e.g., `'John Doe,Jane Smith'`). If `NULL`, all customers are considered.
- `p_limit` (INT) → Maximum number of top customers to process.
- `p_order` (VARCHAR(4)) → Order by total spending: `'ASC'` (lowest to highest) or `'DESC'` (highest to lowest).
- `p_discount_percentage` (DECIMAL(5,2)) → Discount percentage to assign (0–100).
- `p_valid_days` (INT) → Number of days the coupon will be valid.

**Outputs:**

- `p_coupons_created` (INT) → Number of discount coupons successfully created.
- `p_status` (VARCHAR(50)) → Status of the operation: `SUCCESS` or `ERROR`.
- `p_message` (VARCHAR(255)) → Descriptive message about the operation.

<hr width="50%" color="#5597" />

## 2. Error Handling

An `EXIT HANDLER` is defined to catch any SQL exceptions. If an error occurs during the transaction:

- All changes are rolled back (`ROLLBACK`).
- Output parameters are updated to indicate failure.

The procedure also validates inputs:

- `p_order` must be `'ASC'` or `'DESC'`.
- `p_discount_percentage` must be greater than 0 and no more than 100.
- `p_valid_days` must be a positive number.

<hr width="50%" color="#5597" />

## 3. Success Message

When the transaction completes successfully:

- `p_status` is set to `'SUCCESS'`.
- `p_message` contains the number of coupons created, e.g., `'5 discount coupon(s) created for top customers.'`.

Output parameters always reflect the **final outcome** of the operation, whether it was a success or an error.

<hr width="50%" color="#5597" />

## 4. Example Usage

1.  First we need to create the coupon table if it doesn't exist

```sql
CREATE TABLE IF NOT EXISTS customer_discounts (
    discount_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT NOT NULL,
    customer_name VARCHAR(255),
    discount_percentage DECIMAL(5,2) NOT NULL,
    discount_code VARCHAR(50) UNIQUE,
    total_spent DECIMAL(10,2),
    valid_from DATE NOT NULL,
    valid_until DATE NOT NULL,
    is_active TINYINT DEFAULT 1,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    created_by VARCHAR(100),
    FOREIGN KEY (customer_id) REFERENCES customer(customer_id) ON DELETE CASCADE
);
```

2.  Then we can make a consultation through a call.

```sql

SET @coupons_created = NULL;
SET @status = NULL;
SET @message = NULL;

CALL get_top_customers_and_assign_discount(NULL, 10, 'DESC', 15.00, 30, @coupons_created, @status, @message);

SELECT @coupons_created AS coupons_created, @status AS status, @message AS message;

```

Create 15% coupons for the top 10 customers (valid for 30 days)

---

# View Customer Report

## Description

This view lets you see at a glance how each customer is engaging with the service, including their past rentals, the total amount they’ve spent, and their current activity status. It pulls together information from the customer, rental, and payment tables, giving a clear perspective that’s useful for both tracking behavior and generating reports.

<hr width="50%" color="#5597" />

## My conceptual query result set assembly

This is how I see the process of the query piecing together data from multiple tables to form the final set of results in the view.

![update_film_price_transaction_flow](doc/conceptual_result_set_assembly.svg)

<hr width="50%" color="#5597" />

## 1. Columns in the View

- `customer_id` → Unique ID of the customer.
- `customer_name` → Full name of the customer (`first_name` + `last_name`).
- `email` → Customer email address.
- `is_active` → Indicates if the customer is active (`1`) or not (`0`).
- `total_rentals` → Total number of rentals the customer has made.
- `last_rental_date` → Date of the most recent rental.
- `first_rental_date` → Date of the first rental.
- `days_since_last_rental` → Number of days since the last rental (`CURDATE() - last_rental_date`).
- `total_spent` → Total amount the customer has spent on rentals.

<hr width="50%" color="#5597" />

## 2. Example Usage

```sql

SELECT *
FROM view_customer_activity
WHERE total_rentals > 10
ORDER BY total_spent DESC;
```

This query retrieves all customers with more than 10 rentals, ordered by the total amount spent.

---

# View Rental Report

## Description

This view gives a complete overview of rentals, including details about the customers, the films they rented, the staff handling each transaction, the store where it took place, the rental status, and how long each rental lasted. It brings together data from the rental, customer, inventory, film, staff, and store tables to provide a clear and practical view, useful for both analysis and day-to-day operations.

<hr width="50%" color="#5597" />

## 1. Columns in the View

- `rental_id` → Unique ID of the rental transaction.
- `rental_date` → Date and time when the rental was made.
- `return_date` → Date and time when the rental was returned (`NULL` if pending).
- `customer_name` → Full name of the customer (`first_name` + `last_name`).
- `customer_email` → Email address of the customer.
- `film_title` → Title of the rented film.
- `rental_rate` → Rental rate of the film.
- `rating` → Film rating (e.g., G, PG, PG-13, R).
- `staff_name` → Full name of the staff member handling the rental.
- `store_id` → Store where the film was rented from.
- `rental_status` → Status of the rental (`pending` if not returned, `returned` otherwise).
- `days_rented` → Number of days the film was rented (`return_date - rental_date`, or `CURDATE() - rental_date` if pending).

<hr width="50%" color="#5597" />

## 2. Example Usage

```sql
SELECT *
FROM view_rental_report
WHERE rental_status = 'pending'
ORDER BY days_rented DESC;
```

---

# Author

Mauro Marucci.
