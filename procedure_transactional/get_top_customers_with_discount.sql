DELIMITER $$
CREATE  PROCEDURE `get_top_customers_and_assign_discount`(
    IN p_full_names TEXT,     
    IN p_limit INT,
    IN p_order VARCHAR(4),
    IN p_discount_percentage DECIMAL(5,2),
    IN p_valid_days INT,
    OUT p_coupons_created INT,
    OUT p_status VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_count INT DEFAULT 0;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_message = 'Transaction failed. Discount coupons were not created.';
        SET p_coupons_created = 0;
    END;
    
    
    IF p_order NOT IN ('ASC', 'DESC') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid order parameter. Use ASC or DESC.';
    END IF;
    
    IF p_discount_percentage IS NULL OR p_discount_percentage <= 0 OR p_discount_percentage > 100 THEN
        SET p_status = 'ERROR';
        SET p_message = 'Discount percentage must be between 0 and 100.';
        SET p_coupons_created = 0;
    ELSEIF p_valid_days IS NULL OR p_valid_days <= 0 THEN
        SET p_status = 'ERROR';
        SET p_message = 'Valid days must be a positive number.';
        SET p_coupons_created = 0;
    ELSE
        START TRANSACTION;
        
        DROP TEMPORARY TABLE IF EXISTS temp_top_customers;
        CREATE TEMPORARY TABLE temp_top_customers (
            customer_id INT,
            customer_name VARCHAR(255),
            total_paid DECIMAL(10,2)
        );
        
        
        IF p_full_names IS NULL THEN
            SET p_full_names = '1=1';
        ELSE
            SET p_full_names = CONCAT(
                'CONCAT(c.first_name, " ", c.last_name) IN ("',
                REPLACE(p_full_names, ',', '","'),
                '")'
            );
        END IF;
        
        SET @sql = CONCAT(
            'INSERT INTO temp_top_customers (customer_id, customer_name, total_paid) ',
            'SELECT c.customer_id, CONCAT(c.first_name, " ", c.last_name), SUM(p.amount) AS total_paid ',
            'FROM customer c ',
            'JOIN payment p ON c.customer_id = p.customer_id ',
            'WHERE ', p_full_names, ' ',
            'GROUP BY c.customer_id, c.first_name, c.last_name ',
            'ORDER BY total_paid ', p_order, ' ',
            'LIMIT ', p_limit
        );
        
        PREPARE stmt FROM @sql;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
        
        
        INSERT INTO customer_discounts (
            customer_id, 
            customer_name, 
            discount_percentage, 
            discount_code,
            total_spent,
            valid_from, 
            valid_until,
            created_by
        )
        SELECT 
            t.customer_id,
            t.customer_name,
            p_discount_percentage,
            CONCAT('VIP', LPAD(t.customer_id, 6, '0'), '-', DATE_FORMAT(NOW(), '%Y%m%d')) AS discount_code,
            t.total_paid,
            CURDATE(),
            DATE_ADD(CURDATE(), INTERVAL p_valid_days DAY),
            USER()
        FROM temp_top_customers t
        WHERE NOT EXISTS (
            
            SELECT 1 FROM customer_discounts cd
            WHERE cd.customer_id = t.customer_id
              AND cd.is_active = 1
              AND cd.valid_until >= CURDATE()
        );
        
        
        SELECT COUNT(*) INTO v_count 
        FROM customer_discounts
        WHERE DATE(created_at) = CURDATE()
          AND created_by = USER();
        
        SET p_coupons_created = v_count;
        SET p_status = 'SUCCESS';
        SET p_message = CONCAT(v_count, ' discount coupon(s) created for top customers.');
        
        
        SELECT 
            cd.discount_id,
            cd.customer_id,
            cd.customer_name,
            cd.total_spent,
            cd.discount_percentage,
            cd.discount_code,
            cd.valid_from,
            cd.valid_until,
            cd.is_active
        FROM customer_discounts cd
        INNER JOIN temp_top_customers t ON cd.customer_id = t.customer_id
        WHERE DATE(cd.created_at) = CURDATE()
        ORDER BY cd.total_spent DESC;
        
        DROP TEMPORARY TABLE IF EXISTS temp_top_customers;
        
        COMMIT;
    END IF;
END$$
DELIMITER ;