CREATE OR REPLACE VIEW view_customer_activity AS
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.email,
    c.active AS is_active,
    COUNT(r.rental_id) AS total_rentals,
    MAX(r.rental_date) AS last_rental_date,
    MIN(r.rental_date) AS first_rental_date,
    DATEDIFF(CURDATE(), MAX(r.rental_date)) AS days_since_last_rental,
    SUM(p.amount) AS total_spent
FROM customer c
LEFT JOIN rental r ON c.customer_id = r.customer_id
LEFT JOIN payment p ON r.rental_id = p.rental_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.email, c.active;