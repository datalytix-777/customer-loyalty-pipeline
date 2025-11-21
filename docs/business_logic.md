# Business Logic: Customer Loyalty & Engagement

This document explains the **business reasoning** behind the SQL pipeline and how the tables, functions, and triggers support a real-world customer loyalty use case.

---

## 1. Business Problem

A video rental business wants to:

- Understand **which customers are under-engaging** with the service.
- Identify **at-risk customers** who may be likely to churn.
- Keep these insights **up to date automatically** as new rentals are made.

The goal is not just to report current activity, but to maintain a **living analytics layer** that surfaces customers who could benefit from loyalty campaigns, outreach, or promotions.

---

## 2. Core Concepts

### 2.1 Customer Engagement

Engagement is measured as the **number of rentals per customer** over the lifetime of the dataset:

- Each rental in the `rental` table contributes to a customer’s total activity.
- The pipeline aggregates this into a `total_rentals` metric per customer.

### 2.2 Active vs. Inactive Customers

The `customer` table includes an `active` flag. This is transformed into a human-readable field via the function:

```sql
yes_or_no(cu.active) AS active
```

This provides a quick, business-friendly view:

- `active = 'yes'` → customer is currently active
- `active = 'no'`  → customer is inactive

Only **active** customers are considered for loyalty analysis.

---

## 3. Low-Engagement Threshold

To identify low-engagement customers, we define a **relative threshold**:

```sql
threshold = AVG(total_rentals) * 0.66
```

This is implemented in the function:

```sql
global_engagement_threshold()
```

### Why 66%?

- It’s a simple but effective way to flag customers who are performing **significantly below the average**.
- Instead of using a hard-coded number (e.g., "fewer than 5 rentals"), this approach scales with the data.
- If overall engagement changes over time (e.g., more rentals across the board), the threshold updates automatically.

### Criteria for Low Engagement

A customer is considered **low engagement** if:

1. They are **active**.
2. They have **more than 0 rentals**.
3. Their **total rentals** are **below** the global threshold.

In SQL terms:

```sql
WHERE
  crd.active = 'yes'
  AND crd.total_rentals > 0
  AND crd.total_rentals <= global_engagement_threshold()
```

---

## 4. Analytical Tables

### 4.1 `customer_rentals_detailed`

A **per-customer fact table** serving as the analytical base. Includes:

- Activity status  
- Customer identifiers  
- Contact info  
- Total rentals  

### 4.2 `customer_loyalty_summary`

A **filtered subset** representing only:

- Active  
- Low-engagement  
- Non-zero-rental customers  

Used as the primary loyalty/churn-prevention view.

---

## 5. Business Use Cases

- Targeted email/SMS outreach  
- Churn prediction  
- BI dashboards  
- Trend monitoring  
- Loyalty / reward program analysis  

---

## 6. Extensibility

This model can be expanded by adding:

- Recency/frequency metrics  
- Location-based segmentation  
- Loyalty tiers  
- Behavioral cohorting  
- Dynamic thresholds  

The current version serves as a clean, scalable foundation.
