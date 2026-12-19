# -*- coding: utf-8 -*-
# 第2步：采集脚本 —— 抓取公开练习站 books.toscrape.com，生成 raw_books.csv
import requests
import time
import csv
from bs4 import BeautifulSoup
from urllib.parse import urljoin

BASE = "https://books.toscrape.com/"
HEADERS = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                  "(KHTML, like Gecko) Chrome/120.0 Safari/537.36"
}
rows = []

# 翻 1~5 页
for page in range(1, 6):
    if page == 1:
        url = BASE
    else:
        url = urljoin(BASE, f"catalogue/page-{page}.html")

    resp = requests.get(url, headers=HEADERS)
    resp.raise_for_status()
    resp.encoding = resp.apparent_encoding
    soup = BeautifulSoup(resp.text, "html.parser")

    for item in soup.select("article.product_pod"):
        a = item.select_one("h3 a")
        price = item.select_one("p.price_color")
        rating = item.select_one("p.star-rating")

        rating_class = rating.get("class", []) if rating else []
        rating_text = next(
            (c for c in rating_class if c in ["One", "Two", "Three", "Four", "Five"]),
            "",
        )

        rows.append({
            "title": a["title"].strip(),
            "price": price.get_text(strip=True) if price else "",
            "rating": rating_text,
            "link": urljoin(url, a["href"]),
            "source_page": page,
        })

    time.sleep(1)  # 低频抓取，合规不绕验证码

with open("raw_books.csv", "w", newline="", encoding="utf-8-sig") as f:
    w = csv.DictWriter(f, fieldnames=["title", "price", "rating", "link", "source_page"])
    w.writeheader()
    w.writerows(rows)

print("抓取条数:", len(rows))
