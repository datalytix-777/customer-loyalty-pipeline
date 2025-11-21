# Trigger Behavior: Keeping Loyalty Metrics in Sync

This document explains how the trigger on `customer_rentals_detailed` works, why it exists, and how it keeps `customer_loyalty_summary` consistent with changes.

---

## 1. Purpose

The trigger ensures `customer_loyalty_summary` always reflects the latest engagement status by running incremental updates instead of full-table rebuilds.

---

## 2. Trigger Setup

```sql
CREATE TRIGGER customer_loyalty_summary_update
AFTER INSERT OR UPDATE OR DELETE
ON customer_rentals_detailed
FOR EACH ROW
EXECUTE FUNCTION insert_trigger_function();
```

The trigger fires after every row-level change.

---

## 3. Trigger Function Logic

### 3.1 Determine the Affected Customer

```sql
IF TG_OP = 'DELETE' THEN
    v_customer_id := OLD.customer_id;
ELSE
    v_customer_id := NEW.customer_id;
END IF;
```

### 3.2 Remove Any Existing Summary Entry

```sql
DELETE FROM customer_loyalty_summary
WHERE customer_id = v_customer_id;
```

### 3.3 Reinsert (Only on INSERT or UPDATE)

```sql
IF TG_OP <> 'DELETE' THEN
    INSERT INTO customer_loyalty_summary (...)
    SELECT ...
    WHERE crd.customer_id = v_customer_id
      AND crd.active = 'yes'
      AND crd.total_rentals > 0
      AND crd.total_rentals <= global_engagement_threshold();
END IF;
```

### 3.4 Return Correct Tuple

```sql
IF TG_OP = 'DELETE' THEN
    RETURN OLD;
ELSE
    RETURN NEW;
END IF;
```

---

## 4. Behavior in Each Case

### INSERT  
Re-evaluates and inserts the customer if they qualify.

### UPDATE  
Removes the old summary row and conditionally reinserts based on updated totals.

### DELETE  
Removes the customer’s summary row permanently.

---

## 5. Why Incremental Logic?

- More efficient than full refreshes  
- Scales better with large datasets  
- Realistic production-style behavior  
- Keeps summary table fully consistent  

---

## 6. Real-World Considerations

This pattern is common in:

- Materialized views  
- Data marts  
- Slowly changing dimensions  
- Streaming-style updates  

The logic here imitates a simple but robust **churn monitoring pipeline** inside PostgreSQL.
