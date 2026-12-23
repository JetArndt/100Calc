$numberPattern = '^[+-]?(\d+\.?\d*|\.\d+)$'
$culture = [System.Globalization.CultureInfo]::InvariantCulture

function ConvertTo-Number([string]$text) {
    if ($text -notmatch $numberPattern) { return $null }
    $value = [double]::Parse($text, $culture)
    if ([double]::IsNaN($value) -or [double]::IsInfinity($value)) {
        return $null
    }
    return $value
}

function Invoke-Calc([double]$a, [string]$op, [double]$b) {
    $value = switch ($op) {
        '+' { $a + $b }
        '-' { $a - $b }
        '*' { $a * $b }
        '/' {
            if ($b -eq 0) { return $null }
            $a / $b
        }
        '^' {
            if ($a -lt 0 -and $b -ne [math]::Floor($b)) { return $null }
            [math]::Pow($a, $b)
        }
        default { return $null }
    }
    if ([double]::IsNaN($value) -or [double]::IsInfinity($value)) { return $null }
    return $value
}

$line = [string][Console]::In.ReadLine()
$parts = @($line.Trim() -split '\s+')
if ($parts.Count -ne 3) { [Console]::Out.WriteLine('ERR'); exit 0 }
$a = ConvertTo-Number $parts[0]
$b = ConvertTo-Number $parts[2]
if ($null -eq $a -or $null -eq $b) { [Console]::Out.WriteLine('ERR'); exit 0 }
$result = Invoke-Calc $a $parts[1] $b
if ($null -eq $result) {
    [Console]::Out.WriteLine('ERR')
} else {
    [Console]::Out.WriteLine($result.ToString('R', $culture))
}
