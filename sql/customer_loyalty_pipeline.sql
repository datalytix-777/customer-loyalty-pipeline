-- Helper function: turn 0/1 into 'no' / 'yes'
CREATE OR REPLACE FUNCTION yes_or_no(active INT)
RETURNS VARCHAR(3)
LANGUAGE plpgsql
AS $$
BEGIN
    IF active = 1 THEN
        RETURN 'yes';
    ELSE
        RETURN 'no';
    END IF;
END;
$$;

-- Optional quick test
-- SELECT yes_or_no(0), yes_or_no(1);

-- Global threshold for low engagement: 66% of average rentals
CREATE OR REPLACE FUNCTION global_engagement_threshold()
RETURNS numeric
LANGUAGE sql
AS $$
    WITH customer_counts AS (
        SELECT
            customer_id,
            COUNT(*) AS count_customer
        FROM rental
        GROUP BY customer_id
    )
    SELECT AVG(count_customer)::numeric * 0.66
    FROM customer_counts;
$$;

------------------------------------------------------------
-- Add indexes for performance optimization if none exist
------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_rental_customer_id
    ON rental(customer_id);

CREATE INDEX IF NOT EXISTS idx_customer_active
    ON customer(active);

------------------------------------------------------------
-- Procedure: build detailed and summary customer tables
------------------------------------------------------------
CREATE OR REPLACE PROCEDURE create_customer_total_tables()
LANGUAGE plpgsql
AS $$
BEGIN
    -- Drop existing tables if they are present
    DROP TABLE IF EXISTS customer_rentals_detailed;
    DROP TABLE IF EXISTS customer_loyalty_summary;

    --------------------------------------------------------
    -- Detailed table: per-customer rental facts used as a base for loyalty scoring
    --------------------------------------------------------
    CREATE TABLE customer_rentals_detailed AS
    SELECT
        yes_or_no(cu.active) AS active,
        cu.customer_id,
        cu.first_name,
        cu.last_name,
        ad.address,
        ad.district,
        c1.city,
        ad.postal_code,
        ad.phone,
        cu.email,
        COUNT(r.customer_id) AS total_rentals
    FROM customer cu
    LEFT JOIN rental r    ON r.customer_id  = cu.customer_id
    LEFT JOIN address ad  ON ad.address_id  = cu.address_id
    LEFT JOIN city c1     ON c1.city_id     = ad.city_id
    GROUP BY
        cu.active,
        cu.customer_id,
        cu.first_name,
        cu.last_name,
        ad.address,
        ad.district,
        c1.city,
        ad.postal_code,
        ad.phone,
        cu.email
    ORDER BY
        cu.customer_id;

    --------------------------------------------------------
    -- Summary table: low-engagement active customers
    -- (below ~66% of average rental count)
    --------------------------------------------------------
    CREATE TABLE customer_loyalty_summary AS
    SELECT
        crd.customer_id,
        crd.first_name,
        crd.last_name,
        crd.phone,
        crd.email,
        crd.total_rentals
    FROM customer_rentals_detailed AS crd
    JOIN rental AS r
      ON r.customer_id = crd.customer_id
    GROUP BY
        crd.active,
        crd.customer_id,
        crd.first_name,
        crd.last_name,
        crd.phone,
        crd.email,
        crd.total_rentals
    HAVING
        COUNT(r.customer_id) < global_engagement_threshold()
        AND COUNT(r.customer_id) > 0
        AND crd.active = 'yes'
    ORDER BY
        crd.total_rentals;
END;
$$;

-- run procedure
CALL create_customer_total_tables();

-- Optional: inspect results
-- SELECT * FROM customer_rentals_detailed;
-- SELECT * FROM customer_loyalty_summary;

------------------------------------------------------------
-- Trigger function: refresh summary table on changes
------------------------------------------------------------
CREATE OR REPLACE FUNCTION insert_trigger_function()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_customer_id INT;
BEGIN
    -- Set customer_id depending on operation
    IF TG_OP = 'DELETE' THEN
        v_customer_id := OLD.customer_id;
    ELSE
        v_customer_id := NEW.customer_id;
    END IF;

    -- Always remove old summary row
    DELETE FROM customer_loyalty_summary
    WHERE customer_id = v_customer_id;

    -- Re-insert if they qualify (only for INSERT or UPDATE)
    IF TG_OP <> 'DELETE' THEN
        INSERT INTO customer_loyalty_summary (
            customer_id,
            first_name,
            last_name,
            phone,
            email,
            total_rentals
        )
        SELECT
            crd.customer_id,
            crd.first_name,
            crd.last_name,
            crd.phone,
            crd.email,
            crd.total_rentals
        FROM customer_rentals_detailed AS crd
        WHERE crd.customer_id = v_customer_id
          AND crd.active = 'yes'
          AND crd.total_rentals > 0
          AND crd.total_rentals <= global_engagement_threshold();
    END IF;

    -- Return correct value
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

------------------------------------------------------------
-- Actual trigger on the detailed table
------------------------------------------------------------
CREATE TRIGGER customer_loyalty_summary_update
AFTER INSERT OR UPDATE OR DELETE
ON customer_rentals_detailed
FOR EACH ROW
EXECUTE FUNCTION insert_trigger_function();

-- Optional manual trigger test
-- DELETE FROM customer_rentals_detailed
-- WHERE customer_id = 318;
-- SELECT * FROM customer_loyalty_summary;