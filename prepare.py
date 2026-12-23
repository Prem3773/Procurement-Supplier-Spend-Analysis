"""Optional rebuild from the California DGS purchase order export."""
from pathlib import Path
import pandas as pd
import sys

# Keep IDs as text in the source. PO numbers can repeat in different departments.
source = pd.read_csv(sys.argv[1], encoding='utf-8', dtype=str,
                     usecols=['Creation Date', 'Purchase Date', 'Fiscal Year', 'Acquisition Type',
                              'Department Name', 'Supplier Code', 'Supplier Name',
                              'Purchase Order Number', 'Total Price'])
po = source[(source['Fiscal Year'] == '2014-2015') &
            (source['Acquisition Type'] == 'IT Goods')].copy()
po['LineID'] = po.index + 1
po['CreatedOn'] = pd.to_datetime(po['Creation Date']).dt.strftime('%Y-%m-%d')
po['PurchasedOn'] = pd.to_datetime(po['Purchase Date']).dt.strftime('%Y-%m-%d')
po['DepartmentID'] = pd.factorize(po['Department Name'], sort=True)[0] + 1
po['SupplierID'] = po['Supplier Code'].fillna('0').astype(int)
po['SupplierName'] = po['Supplier Name'].fillna('Unknown').str.strip()
po['OrderNo'] = po['Purchase Order Number'].str.strip()

# Parentheses mark negative adjustments. Keep those rows for the audit.
amount = po['Total Price'].str.strip().str.replace(r'[$,()]', '', regex=True).astype(float)
amount = amount.where(~po['Total Price'].str.contains('(', regex=False), -amount)
po['AmountCents'] = (amount * 100).round().astype('int64')
po['CreatedMonth'] = po['CreatedOn'].str[:7]
po['DepartmentName'] = po['Department Name'].str.strip()
assert po.groupby('SupplierID').SupplierName.nunique().max() == 1
assert len(po) == 16841
out = Path(__file__).parent / 'data'
out.mkdir(exist_ok=True)
po[['DepartmentID','DepartmentName']].drop_duplicates().to_csv(out/'Department.csv', index=False)
po[['SupplierID','SupplierName']].drop_duplicates().to_csv(out/'Supplier.csv', index=False)
po[['LineID','OrderNo','CreatedOn','CreatedMonth','PurchasedOn','DepartmentID',
    'SupplierID','AmountCents']].to_csv(out/'OrderLine.csv', index=False)
