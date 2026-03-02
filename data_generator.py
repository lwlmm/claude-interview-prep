#!/usr/bin/env python3
"""
PySpark 面试练习数据生成器
生成电商相关的模拟数据
"""

import csv
import random
from datetime import datetime, timedelta
import os
from pathlib import Path

# 配置
DATA_DIR = Path("./data")
ORDERS_FILE = DATA_DIR / "orders.csv"
USER_BEHAVIOR_FILE = DATA_DIR / "user_behavior.csv"
PRODUCTS_FILE = DATA_DIR / "products.csv"

# 数据规模配置
NUM_ORDERS = 100_000
NUM_USER_BEHAVIORS = 1_000_000
NUM_PRODUCTS = 1000
NUM_USERS = 10_000

# 商品类别
CATEGORIES = ["电子产品", "服装", "食品", "图书", "家居", "美妆", "运动", "母婴"]

# 订单状态
ORDER_STATUSES = ["待支付", "已支付", "已发货", "已完成", "已取消"]

# 用户行为类型
EVENT_TYPES = ["page_view", "click", "add_to_cart", "purchase", "search"]

def generate_orders():
    """生成电商订单数据"""
    print(f"生成 {NUM_ORDERS} 条订单数据...")

    orders = []
    start_date = datetime(2024, 1, 1)
    end_date = datetime(2024, 3, 31)

    for i in range(NUM_ORDERS):
        order_id = f"ORD{2024000000 + i:010d}"
        user_id = random.randint(1, NUM_USERS)
        amount = round(random.uniform(10, 5000), 2)
        status = random.choice(ORDER_STATUSES)

        # 生成随机时间
        random_days = random.randint(0, (end_date - start_date).days)
        random_seconds = random.randint(0, 86400)
        create_time = start_date + timedelta(days=random_days, seconds=random_seconds)

        # 分区字段
        dt = create_time.strftime("%Y-%m-%d")

        orders.append({
            "order_id": order_id,
            "user_id": user_id,
            "amount": amount,
            "status": status,
            "create_time": create_time.strftime("%Y-%m-%d %H:%M:%S"),
            "dt": dt
        })

    # 按时间排序
    orders.sort(key=lambda x: x["create_time"])

    # 写入CSV
    with open(ORDERS_FILE, 'w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=["order_id", "user_id", "amount", "status", "create_time", "dt"])
        writer.writeheader()
        writer.writerows(orders)

    print(f"订单数据已保存到 {ORDERS_FILE}")
    return orders

def generate_user_behavior():
    """生成用户行为数据"""
    print(f"生成 {NUM_USER_BEHAVIORS} 条用户行为数据...")

    behaviors = []
    start_date = datetime(2024, 1, 1)
    end_date = datetime(2024, 3, 31)

    for i in range(NUM_USER_BEHAVIORS):
        user_id = random.randint(1, NUM_USERS)
        event_type = random.choice(EVENT_TYPES)
        page_id = random.randint(1000, 9999)

        # 生成随机时间
        random_days = random.randint(0, (end_date - start_date).days)
        random_seconds = random.randint(0, 86400)
        timestamp = start_date + timedelta(days=random_days, seconds=random_seconds)

        # 分区字段
        dt = timestamp.strftime("%Y-%m-%d")

        behaviors.append({
            "user_id": user_id,
            "event_type": event_type,
            "page_id": page_id,
            "timestamp": timestamp.strftime("%Y-%m-%d %H:%M:%S"),
            "dt": dt
        })

    # 按时间排序
    behaviors.sort(key=lambda x: x["timestamp"])

    # 写入CSV
    with open(USER_BEHAVIOR_FILE, 'w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=["user_id", "event_type", "page_id", "timestamp", "dt"])
        writer.writeheader()
        writer.writerows(behaviors)

    print(f"用户行为数据已保存到 {USER_BEHAVIOR_FILE}")
    return behaviors

def generate_products():
    """生成商品维度表"""
    print(f"生成 {NUM_PRODUCTS} 条商品数据...")

    products = []

    for i in range(NUM_PRODUCTS):
        sku_id = f"SKU{100000 + i:06d}"
        category = random.choice(CATEGORIES)
        price = round(random.uniform(5, 1000), 2)
        stock = random.randint(0, 1000)

        products.append({
            "sku_id": sku_id,
            "category": category,
            "price": price,
            "stock": stock
        })

    # 写入CSV
    with open(PRODUCTS_FILE, 'w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=["sku_id", "category", "price", "stock"])
        writer.writeheader()
        writer.writerows(products)

    print(f"商品数据已保存到 {PRODUCTS_FILE}")
    return products

def main():
    """主函数"""
    # 创建数据目录
    DATA_DIR.mkdir(parents=True, exist_ok=True)

    print("开始生成模拟数据...")
    print("=" * 50)

    # 生成数据
    generate_orders()
    print()

    generate_user_behavior()
    print()

    generate_products()
    print()

    print("=" * 50)
    print("数据生成完成！")
    print(f"数据文件保存在 {DATA_DIR.absolute()} 目录下")
    print("\n文件清单：")
    print(f"  - orders.csv: {ORDERS_FILE.stat().st_size / 1024 / 1024:.2f} MB")
    print(f"  - user_behavior.csv: {USER_BEHAVIOR_FILE.stat().st_size / 1024 / 1024:.2f} MB")
    print(f"  - products.csv: {PRODUCTS_FILE.stat().st_size / 1024:.2f} KB")

if __name__ == "__main__":
    main()
