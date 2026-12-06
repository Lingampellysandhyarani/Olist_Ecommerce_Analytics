import os
import pandas as pd
import numpy as np

# 1. Exact folder paths matching your PC
RAW_DIR = r'Dataset\Raw'
CLEAN_DIR = r'Dataset\Clean'
os.makedirs(CLEAN_DIR, exist_ok=True)

print("Loading raw datasets...")
orders = pd.read_csv(os.path.join(RAW_DIR, 'olist_orders_dataset.csv'))
items = pd.read_csv(os.path.join(RAW_DIR, 'olist_order_items_dataset.csv'))
payments = pd.read_csv(os.path.join(RAW_DIR, 'olist_order_payments_dataset.csv'))
reviews = pd.read_csv(os.path.join(RAW_DIR, 'olist_order_reviews_dataset.csv'))
customers = pd.read_csv(os.path.join(RAW_DIR, 'olist_customers_dataset.csv'))
products = pd.read_csv(os.path.join(RAW_DIR, 'olist_products_dataset.csv'))
sellers = pd.read_csv(os.path.join(RAW_DIR, 'olist_sellers_dataset.csv'))
translations = pd.read_csv(os.path.join(RAW_DIR, 'product_category_name_translation.csv'))

# 2. Clean Orders & Engineer Delivery Metrics
date_cols = [
    'order_purchase_timestamp', 'order_approved_at',
    'order_delivered_carrier_date', 'order_delivered_customer_date',
    'order_estimated_delivery_date'
]
for col in date_cols:
    orders[col] = pd.to_datetime(orders[col], errors='coerce')

orders = orders.drop_duplicates(subset=['order_id'])

orders['actual_delivery_days'] = (
    orders['order_delivered_customer_date'] - orders['order_purchase_timestamp']
).dt.days

orders['delivery_delay_days'] = (
    orders['order_delivered_customer_date'] - orders['order_estimated_delivery_date']
).dt.days

orders['is_late'] = np.where(orders['delivery_delay_days'] > 0, 1, 0)

# 3. Translate Product Categories to English
products = products.drop_duplicates(subset=['product_id'])
products = products.merge(translations, on='product_category_name', how='left')
products['category_english'] = (
    products['product_category_name_english']
    .fillna('other_uncategorized')
    .str.replace('_', ' ')
    .str.title()
)
products_clean = products[['product_id', 'category_english', 'product_weight_g']]

# 4. Deduplicate Reviews (keep latest review per order)
reviews['review_creation_date'] = pd.to_datetime(reviews['review_creation_date'], errors='coerce')
reviews_clean = (
    reviews.sort_values('review_creation_date')
    .drop_duplicates(subset=['order_id'], keep='last')
    [['order_id', 'review_score']]
)

# 5. Clean Customers, Sellers & Items
customers = customers.drop_duplicates(subset=['customer_id'])
sellers = sellers.drop_duplicates(subset=['seller_id'])
items['total_item_value'] = items['price'] + items['freight_value']

# 6. Export Clean Tables to Dataset\Clean
orders.to_csv(os.path.join(CLEAN_DIR, 'clean_orders.csv'), index=False)
items.to_csv(os.path.join(CLEAN_DIR, 'clean_order_items.csv'), index=False)
payments.to_csv(os.path.join(CLEAN_DIR, 'clean_payments.csv'), index=False)
reviews_clean.to_csv(os.path.join(CLEAN_DIR, 'clean_reviews.csv'), index=False)
customers.to_csv(os.path.join(CLEAN_DIR, 'clean_customers.csv'), index=False)
products_clean.to_csv(os.path.join(CLEAN_DIR, 'clean_products.csv'), index=False)
sellers.to_csv(os.path.join(CLEAN_DIR, 'clean_sellers.csv'), index=False)

print("\n--- CLEANING COMPLETE: ROW COUNTS ---")
print(f"clean_orders.csv      : {len(orders):,} rows")
print(f"clean_order_items.csv : {len(items):,} rows")
print(f"clean_payments.csv    : {len(payments):,} rows")
print(f"clean_reviews.csv     : {len(reviews_clean):,} rows")
print(f"clean_customers.csv   : {len(customers):,} rows")
print(f"clean_products.csv    : {len(products_clean):,} rows")
print(f"clean_sellers.csv     : {len(sellers):,} rows")
