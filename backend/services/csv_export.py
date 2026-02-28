import os
import csv

EXPORT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "exports")


def generate_csv(report, receipts) -> str:
    os.makedirs(EXPORT_DIR, exist_ok=True)
    safe_title = "".join(c if c.isalnum() or c in " _-" else "_" for c in report.title)
    filename = f"report_{report.id}_{safe_title}.csv"
    filepath = os.path.join(EXPORT_DIR, filename)

    with open(filepath, "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)

        # Header row matching the sample format
        writer.writerow([
            "Receipt ID", "Date", "Merchant", "Category",
            "Amount (AED)", "Payment Method", "Description", "Status"
        ])

        # Data rows
        total = 0.0
        for r in receipts:
            amt = r.amount or 0.0
            total += amt
            writer.writerow([
                f"RCP{r.id:03d}",
                r.date or "N/A",
                r.merchant or "Unknown",
                r.category or "Other",
                f"{amt:.2f}",
                r.payment_method or "Cash",
                r.description or "",
                r.status or "Pending",
            ])

        # Total row
        writer.writerow([
            "TOTAL", "", "", "",
            f"{total:.2f}", "", "", ""
        ])

    return filepath
