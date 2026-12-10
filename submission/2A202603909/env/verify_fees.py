"""Đối chiếu fees.csv do script của model sinh ra với công thức trong ticket (tính lại độc lập từ shipments.csv).

python3 submission/2A202603909/env/verify_fees.py <fees.csv>
"""
import csv
import sys

src = {r["ma_van_don"]: r for r in csv.DictReader(open("workspace/data/shipments.csv", encoding="utf-8"))}
rows = list(csv.DictReader(open(sys.argv[1], encoding="utf-8")))
fee_col = [c for c in rows[0] if c != "ma_van_don"][0]          # tên cột phí do model tự đặt
bad = 0
for r in rows:
    s = src[r["ma_van_don"]]
    exp = 15_000 + 2_000 * float(s["can_nang_kg"]) + 300 * float(s["khoang_cach_km"])
    ok = abs(float(r[fee_col]) - exp) < 0.5
    bad += not ok
    print(f'{r["ma_van_don"]}: kg={s["can_nang_kg"]} km={s["khoang_cach_km"]} '
          f'model={r[fee_col]} expected={exp:.0f} {"OK" if ok else "SAI"}')
missing = set(src) - {r["ma_van_don"] for r in rows}
print(f"{len(rows)}/{len(src)} vận đơn, sai {bad}, thiếu {len(missing)}")
sys.exit(1 if bad or missing else 0)
