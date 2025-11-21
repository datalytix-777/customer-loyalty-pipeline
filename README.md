# 📊 Customer Loyalty Analytics Pipeline (PostgreSQL)

This project implements a **production-style analytics pipeline** inside PostgreSQL to identify **low-engagement customers** based on rental activity.  
It uses the industry-standard **dvdrental** sample database and showcases real-world SQL engineering patterns including:

- Functions  
- Stored procedures  
- CTE-based transformations  
- Automated summary tables  
- Incremental trigger updates  

---

## 🎯 Project Overview

**Objective:**  
Build an automated SQL workflow that calculates customer engagement metrics, generates analytical tables, and keeps them up-to-date without manual intervention.

**Highlights:**

- ✔️ Custom boolean formatting (`yes_or_no()`)  
- ✔️ Function-based threshold logic (`global_engagement_threshold()`)  
- ✔️ ETL-style stored procedure to create detailed + summary tables  
- ✔️ Incremental trigger system updating only affected customers  
- ✔️ Clean LEFT-JOIN-first design to preserve all customer records  
- ✔️ Indexing for performance  
- ✔️ Business-oriented structure and documentation  

This project demonstrates:

- End-to-end SQL pipeline design  
- Data modeling and business logic integration  
- Trigger-driven automation  
- Production-oriented code style  

---

## 🧠 Business Logic

### **Central Question:**  
> *Which active customers rent significantly less than the typical customer?*

### **Engagement Metric Logic:**

1. Count rentals per customer  
2. Calculate the global rental average  
3. Compute a low-engagement threshold:  
   ```
   threshold = AVG(total_rentals) * 0.66
   ```
4. Filter for:
   - Active customers  
   - total_rentals > 0  
   - total_rentals < threshold  

These customers are prime candidates for outreach, loyalty incentives, or churn-prevention workflows.

---

## 🗂️ Pipeline Architecture

```
dvdrental DB
   │
   ├── customer
   ├── rental
   ├── address
   └── city
        │
        ▼
Stored Procedure (ETL)
        │
        ├── customer_rentals_detailed (per-customer rental facts)
        └── customer_loyalty_summary (filtered low-engagement customers)
        │
        ▼
Incremental Trigger
Updates summary table only for affected customer_id
```

---

## 🛠️ Technologies & Concepts

- PostgreSQL 13+  
- PL/pgSQL functions + procedures  
- CTE-based aggregation  
- Trigger automation  
- Incremental SQL updates  
- Analytical table design  
- Index optimization  

---

## 📥 Setup & Requirements

### 1. Install dvdrental sample database

Download:  
https://www.postgresqltutorial.com/postgresql-getting-started/postgresql-sample-database/

Restore via CLI:

```bash
pg_restore -U postgres -d dvdrental dvdrental.tar
```

### 2. Run the pipeline SQL

Execute:

```sql
CALL create_customer_total_tables();
```

This creates:

- `customer_rentals_detailed`  
- `customer_loyalty_summary`

### 3. Test the trigger

```sql
UPDATE customer_rentals_detailed
SET total_rentals = total_rentals + 1
WHERE customer_id = 144;

SELECT * FROM customer_loyalty_summary;
```

Only the updated customer is recalculated.

---

## 📁 Repository Structure

```
customer-loyalty-pipeline/
│
├── README.md                     # You are here
│
├── sql/
│   ├── customer_loyalty_pipeline.sql
│   ├── schema_reference.sql   
│
├── diagrams/
│   ├── workflow.png
│
├── examples/
│   ├── customer_rentals_detailed.csv
│   └── customer_loyalty_summary.csv
│
└── docs/
    ├── business_logic.md
    └── trigger_behavior.md
```

---

## 📈 Example Outputs

### **customer_rentals_detailed**

| active | customer_id | total_rentals | email |
|--------|-------------|---------------|-------|
| yes    | 144         | 28            | …     |
| no     | 222         | 3             | …     |

### **customer_loyalty_summary**

| customer_id | first_name | last_name | total_rentals |
|--------------|------------|-----------|----------------|
| 87           | MARY       | SMITH     | 4              |
| 132          | JOHN       | DOE       | 3              |

---

## 💡 Portfolio Value

This project demonstrates:

- A complete end-to-end data engineering workflow  
- Realistic SQL automation techniques  
- Business-aligned analytics logic  
- Clean architecture, documentation, and reproducibility  
- Understanding of performance, triggers, and data quality  

It shows you’re capable of building **practical analytical systems**, not just writing SELECT queries.

---

## 🚀 Future Enhancements

- Add Docker Compose for full reproducibility  
- Add a Python analytics notebook  
- Add a Metabase/Tableau dashboard  
- Add unit tests for SQL functions  
