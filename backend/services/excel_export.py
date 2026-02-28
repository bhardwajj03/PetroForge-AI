import os
from openpyxl import Workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

EXPORT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "exports")


def generate_excel(report, receipts) -> str:
    os.makedirs(EXPORT_DIR, exist_ok=True)
    safe_title = "".join(c if c.isalnum() or c in " _-" else "_" for c in report.title)
    filename = f"report_{report.id}_{safe_title}.xlsx"
    filepath = os.path.join(EXPORT_DIR, filename)

    wb = Workbook()
    ws = wb.active
    ws.title = "Expense Report"

    header_fill = PatternFill(start_color="009688", end_color="009688", fill_type="solid")
    header_font = Font(color="FFFFFF", bold=True, size=11)
    total_fill = PatternFill(start_color="E0F2F1", end_color="E0F2F1", fill_type="solid")
    total_font = Font(bold=True, size=11)
    thin_border = Border(
        left=Side(style="thin"), right=Side(style="thin"),
        top=Side(style="thin"), bottom=Side(style="thin"),
    )

    # Title
    ws.merge_cells("A1:H1")
    title_cell = ws["A1"]
    title_cell.value = f"Expense Report: {report.title}"
    title_cell.font = Font(size=16, bold=True)

    created = report.created_at.strftime("%B %d, %Y") if report.created_at else "N/A"
    ws["A2"] = f"Status: {report.status.capitalize()}"
    ws["D2"] = f"Created: {created}"

    # Headers
    headers = ["Receipt ID", "Date", "Merchant", "Category", "Amount (AED)",
               "Payment Method", "Description", "Status"]
    for col, header in enumerate(headers, 1):
        cell = ws.cell(row=4, column=col, value=header)
        cell.fill = header_fill
        cell.font = header_font
        cell.alignment = Alignment(horizontal="center")
        cell.border = thin_border

    # Data rows
    total = 0.0
    for i, r in enumerate(receipts, 1):
        row = 4 + i
        amt = r.amount or 0.0
        total += amt

        cells = [
            (1, f"RCP{r.id:03d}"),
            (2, r.date or "N/A"),
            (3, r.merchant or "Unknown"),
            (4, r.category or "Other"),
            (5, amt),
            (6, r.payment_method or "Cash"),
            (7, r.description or ""),
            (8, r.status or "Pending"),
        ]
        for col, val in cells:
            c = ws.cell(row=row, column=col, value=val)
            c.border = thin_border
        ws.cell(row=row, column=5).number_format = '#,##0.00" AED"'

    # Total row
    total_row = 4 + len(receipts) + 1
    for col in range(1, 9):
        ws.cell(row=total_row, column=col).border = thin_border
        ws.cell(row=total_row, column=col).fill = total_fill

    ws.cell(row=total_row, column=1, value="TOTAL").font = total_font
    total_cell = ws.cell(row=total_row, column=5, value=total)
    total_cell.font = total_font
    total_cell.number_format = '#,##0.00" AED"'

    # Auto-width
    widths = {"A": 12, "B": 14, "C": 25, "D": 22, "E": 16,
              "F": 16, "G": 25, "H": 14}
    for col_letter, width in widths.items():
        ws.column_dimensions[col_letter].width = width

    wb.save(filepath)
    return filepath
