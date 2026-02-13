DELIMITER $$
CREATE PROCEDURE `update_film_price_transaction`(
    IN p_film_ids TEXT,
    IN p_new_rental_rate DECIMAL(4,2),
    IN p_new_replacement_cost DECIMAL(5,2),
    OUT p_films_updated INT,
    OUT p_status VARCHAR(50),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_film_id INT;
    DECLARE v_done INT DEFAULT FALSE;
    DECLARE v_count INT DEFAULT 0;
    DECLARE v_film_list TEXT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_status = 'ERROR';
        SET p_message = 'Transaction failed. Price update rolled back.';
        SET p_films_updated = 0;
    END;
    

    IF p_new_rental_rate IS NOT NULL AND p_new_rental_rate < 0 THEN
        SET p_status = 'ERROR';
        SET p_message = 'Rental rate cannot be negative.';
        SET p_films_updated = 0;
    ELSEIF p_new_replacement_cost IS NOT NULL AND p_new_replacement_cost < 0 THEN
        SET p_status = 'ERROR';
        SET p_message = 'Replacement cost cannot be negative.';
        SET p_films_updated = 0;
    ELSE
        START TRANSACTION;
        

        DROP TEMPORARY TABLE IF EXISTS temp_film_ids;
        CREATE TEMPORARY TABLE temp_film_ids (film_id INT);
        

        SET v_film_list = CONCAT(p_film_ids, ',');
        
        WHILE LENGTH(v_film_list) > 0 DO
            SET v_film_id = CAST(SUBSTRING_INDEX(v_film_list, ',', 1) AS UNSIGNED);
            
            IF v_film_id > 0 THEN
                INSERT INTO temp_film_ids VALUES (v_film_id);
            END IF;
            
            SET v_film_list = SUBSTRING(v_film_list, LENGTH(SUBSTRING_INDEX(v_film_list, ',', 1)) + 2);
        END WHILE;
        

        IF p_new_rental_rate IS NOT NULL THEN
            UPDATE film f
            INNER JOIN temp_film_ids t ON f.film_id = t.film_id
            SET f.rental_rate = p_new_rental_rate;
        END IF;
        

        IF p_new_replacement_cost IS NOT NULL THEN
            UPDATE film f
            INNER JOIN temp_film_ids t ON f.film_id = t.film_id
            SET f.replacement_cost = p_new_replacement_cost;
        END IF;
        

        SELECT COUNT(*) INTO v_count FROM temp_film_ids;
        
        SET p_films_updated = v_count;
        SET p_status = 'SUCCESS';
        SET p_message = CONCAT(v_count, ' film(s) updated successfully.');
        
        DROP TEMPORARY TABLE IF EXISTS temp_film_ids;
        
        COMMIT;
    END IF;
END$$
DELIMITER ;
