# Builds excel/retail_sales_analysis.xlsx from the CSV marts using the installed Excel.
# Run after `python -m pipeline.run`:  powershell -File excel/build_workbook.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$out = Join-Path $PSScriptRoot 'retail_sales_analysis.xlsx'
$csv = Join-Path $root 'outputs'

$xl = New-Object -ComObject Excel.Application
$xl.Visible = $false
$xl.DisplayAlerts = $false
$wb = $xl.Workbooks.Add()
try {

function Import-Csv-Sheet($name, $file, $table) {
    $src = $xl.Workbooks.Open((Join-Path $csv $file))
    $src.Worksheets.Item(1).Copy([Type]::Missing, $wb.Worksheets.Item($wb.Worksheets.Count))
    $src.Close($false)
    $ws = $wb.Worksheets.Item($wb.Worksheets.Count)
    $ws.Name = $name
    $lo = $ws.ListObjects.Add(1, $ws.UsedRange, $null, 1)   # xlSrcRange, has headers
    $lo.Name = $table
    $lo.TableStyle = 'TableStyleMedium2'
    return $ws
}

$orders    = Import-Csv-Sheet 'Orders'    'mart_orders.csv'          'Orders'
$customers = Import-Csv-Sheet 'Customers' 'mart_customer_rfm.csv'    'Customers'
$monthly   = Import-Csv-Sheet 'Monthly'   'mart_monthly_kpis.csv'    'Monthly'
$cohorts   = Import-Csv-Sheet 'Cohorts'   'mart_cohort_matrix.csv'   'Cohorts'
$wb.Worksheets.Item(1).Name = 'Dashboard'
$dash = $wb.Worksheets.Item('Dashboard')

# XLOOKUP: bring each customer's RFM segment onto their orders; guest checkouts have no customer id.
$seg = $orders.ListObjects.Item('Orders').ListColumns.Add()
$seg.Name = 'segment'
$seg.DataBodyRange.Formula2 = '=IF([@[customer_id]]="","Guest",XLOOKUP([@[customer_id]],Customers[customer_id],Customers[segment],"Unknown"))'

# Number formats
$orders.Range('B:C').NumberFormat = 'yyyy-mm-dd'
$orders.Range('H:H').NumberFormat = '#,##0.00'
$monthly.Range('A:A').NumberFormat = 'mmm yyyy'
$monthly.Range('B:B').NumberFormat = '#,##0'
$monthly.Range('I:K').NumberFormat = '0.0%'
$customers.Range('F:F').NumberFormat = '#,##0.00'
$cohorts.Range('A:A').NumberFormat = 'mmm yyyy'
$cohorts.Range('C:O').NumberFormat = '0%'

# Cohort heatmap: 3-colour scale on the retention matrix.
$heat = $cohorts.Range('D2:O' + $cohorts.UsedRange.Rows.Count)
[void]$heat.FormatConditions.AddColorScale(3)

# Return-rate months above 2% get flagged.
$rr = $monthly.Range('I2:I' + $monthly.UsedRange.Rows.Count)
$fc = $rr.FormatConditions.Add(1, 5, '=0.02')   # xlCellValue, xlGreater
$fc.Interior.Color = 13551615
$fc.Font.Color = 393372

# Dashboard KPIs, all live formulas over the tables.
$dash.Range('A1').Value2 = 'UK Online Retailer - Sales & Customer KPIs (Dec 2009 - Dec 2011, GBP)'
$dash.Range('A1').Font.Size = 16
$dash.Range('A1').Font.Bold = $true
$kpis = @(
    @('Total revenue',                    '=SUM(Orders[revenue])',                                   '#,##0'),
    @('Orders',                           '=ROWS(Orders[invoice])',                                  '#,##0'),
    @('Known customers',                  '=ROWS(Customers[customer_id])',                           '#,##0'),
    @('Average order value',              '=B3/B4',                                                  '#,##0.00'),
    @('Repeat customer rate',             '=COUNTIFS(Customers[frequency],">1")/B5',                 '0.0%'),
    @('Revenue from top 20% of customers','=SUM(LARGE(Customers[monetary],SEQUENCE(ROUND(B5*0.2,0))))/SUM(Customers[monetary])', '0.0%'),
    @('Year 2 vs Year 1 revenue',         '=SUMIFS(Orders[revenue],Orders[order_date],">="&DATE(2010,12,1),Orders[order_date],"<"&DATE(2011,12,1))/SUMIFS(Orders[revenue],Orders[order_date],">="&DATE(2009,12,1),Orders[order_date],"<"&DATE(2010,12,1))-1', '+0.0%;-0.0%'),
    @('Nov 2011 vs Oct 2011 revenue',     '=XLOOKUP(DATE(2011,11,1),Monthly[order_month],Monthly[revenue])/XLOOKUP(DATE(2011,10,1),Monthly[order_month],Monthly[revenue])-1', '+0.0%;-0.0%'),
    @('Revenue share of At Risk customers','=SUMIFS(Customers[monetary],Customers[segment],"At Risk")/SUM(Customers[monetary])', '0.0%')
)
for ($i = 0; $i -lt $kpis.Count; $i++) {
    $r = $i + 3
    $dash.Cells.Item($r, 1).Value2 = $kpis[$i][0]
    $dash.Cells.Item($r, 2).Formula2 = $kpis[$i][1]
    $dash.Cells.Item($r, 2).NumberFormat = $kpis[$i][2]
}
$dash.Range('A3:A11').Font.Bold = $true
$dash.Columns.Item(1).ColumnWidth = 36
$dash.Columns.Item(2).ColumnWidth = 16

# Monthly revenue line chart.
$n = $monthly.UsedRange.Rows.Count
$chart = $dash.Shapes.AddChart2(227, 4, 420, 30, 620, 300).Chart   # xlLine
$chart.SetSourceData($monthly.Range("A1:B$n"))
$chart.HasTitle = $true
$chart.ChartTitle.Text = 'Monthly revenue (GBP) - Dec 2011 is a partial month'
[void]$chart.Export((Join-Path $root 'docs\monthly_revenue.png'))

# Pivot tables: revenue and orders by segment, and by country.
$pv = $wb.Worksheets.Add([Type]::Missing, $dash)
$pv.Name = 'Pivots'
$cache = $wb.PivotCaches().Create(1, 'Orders')
$pt = $cache.CreatePivotTable("'Pivots'!R3C1", 'RevenueBySegment')
$pt.PivotFields('segment').Orientation = 1
[void]$pt.AddDataField($pt.PivotFields('revenue'), 'Total revenue', -4157)
[void]$pt.AddDataField($pt.PivotFields('invoice'), 'Order count', -4112)
$pt.DataBodyRange.Columns.Item(1).NumberFormat = '#,##0'
$pt.PivotFields('segment').AutoSort(2, 'Total revenue')            # descending

$pt2 = $cache.CreatePivotTable("'Pivots'!R3C6", 'RevenueByCountry')
$pt2.PivotFields('country').Orientation = 1
[void]$pt2.AddDataField($pt2.PivotFields('revenue'), 'Country revenue', -4157)
$pt2.DataBodyRange.NumberFormat = '#,##0'
$pt2.PivotFields('country').AutoSort(2, 'Country revenue')
[void]$pt2.PivotFields('country').PivotFilters.Add2(1, $pt2.PivotFields('Country revenue'), 10)   # top 10
$pv.Range('A1').Value2 = 'Pivot tables over the Orders table (refresh with Data > Refresh All)'
$pv.Range('A1').Font.Bold = $true

foreach ($ws in @($orders, $customers, $monthly, $cohorts)) { [void]$ws.UsedRange.Columns.AutoFit() }
$dash.Activate()
$wb.SaveAs($out, 51)   # xlOpenXMLWorkbook
} finally {
    $wb.Close($false)
    $xl.Quit()
}
[void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl)
"saved $out"
