CREATE OR REPLACE VIEW view_rental_report AS
SELECT 
    r.rental_id,
    r.rental_date,
    r.return_date,
    CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
    c.email AS customer_email,
    f.title AS film_title,
    f.rental_rate,
    f.rating,
    CONCAT(s.first_name, ' ', s.last_name) AS staff_name,
    st.store_id,
    CASE 
        WHEN r.return_date IS NULL THEN 'pending'
        ELSE 'returned'
    END AS rental_status,
    DATEDIFF(COALESCE(r.return_date, CURDATE()), r.rental_date) AS days_rented
FROM rental r
JOIN customer c ON r.customer_id = c.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN film f ON i.film_id = f.film_id
JOIN staff s ON r.staff_id = s.staff_id
JOIN store st ON i.store_id = st.store_id;

