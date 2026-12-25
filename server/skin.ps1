# Zako's three looks: amber (the first), aurora (violet with many colours) and night (black with green). The other windows load this file.
$skins = @{
  amber  = @{ dark = $false; top = 'FAA833'; low = 'FFD65C'; third = 'FFFFFF'; mix = 0; base = 'FFFFFF'; tint = 0; ink = '2A2A2A'; quiet = 'D92A2A2A'; soft = '66FFFFFF'; line = '262A2A2A'; card = 'FAFFFFFF'; tip = 'E6FFFFFF F0FFF7E6'; deep = '17120B'; milk = 0.42; dim = 0.3
    fill = 'F6A630 FBD65A'; onfill = '2A2A2A'; edge = 'F6A630 FBE27A'; lit = 'FFFFFF F6A630 FFF6D8 FBD65A FFFFFF'; main = '2A2A2A'; onmain = 'FFFFFF'
    halo = 'F9B84A FAC255 FBCF62 FBDA70 FBE07A'; ball = 'F2FFF6E2 ECFFE3A8 F0FBD65A'; pool = 'FFF3C4 FFE28A FFD75A'; ring = 'F6A630 FBD04E'; face = '2A2A2A'; rim = 'FFFFFF' }
  aurora = @{ dark = $false; top = '8A5CFF'; low = 'FF6FC3'; third = '38C6FF'; mix = 0.85; base = 'F1E8FF'; tint = 0.14; ink = '2A2140'; quiet = 'D92A2140'; soft = '66FFFFFF'; line = '262A2140'; card = 'FAFBF7FF'; tip = 'E6F6EEFF F0FFEAF7'; deep = '140E22'; milk = 0.42; dim = 0.3
    fill = 'B79CFF F0A6EC FFB0D0'; onfill = '2A2140'; edge = '8A5CFF E070F0 FF7DB4 FFB46A 45C8FF'; lit = 'FFFFFF 8A5CFF FF7DC8 45C8FF FFFFFF'; main = '4B2FA8'; onmain = 'FFFFFF'
    halo = '9A6CFF B57BFF E58BEA FF9CD0 8FD3FF'; ball = 'F2F6EEFF ECDCC8FF F0FFB3DE'; pool = 'FFFFFF BFE9FF 9AD8FF'; ring = '7F5BFF C865F5 FF74B8 FFB067 45C8FF'; face = '2A2140'; rim = 'FFFFFF' }
  night  = @{ dark = $true; top = '00FF00'; low = '00B812'; third = '9CFF3C'; mix = 0.35; base = '07100B'; tint = 0.52; ink = 'F0FBF4'; quiet = 'D9DCEFE3'; soft = '24FFFFFF'; line = '2EC8FFE0'; card = 'FA0C1510'; tip = 'E6101B15 F00A130E'; deep = '07100B'; milk = 0.4; dim = 0.4
    fill = '3BFF3B 00F200'; onfill = '000000'; edge = '2BFF2B 00B80A'; lit = 'DCFFDC 1CFF1C 007A08 7CFF7C DCFFDC'; main = '00FF00'; onmain = '000000'
    halo = '0CF50C 0AE30A 08D208 06C006 05B005'; ball = 'F2182018 F00B120B F2053A08'; pool = '6BFF6B 0CE50C 00B00A'; ring = '3BFF3B 00D800'; face = 'E9FFF2'; rim = '9DFFC8' }
}
function Get-Skin([string]$name) { if ($skins.ContainsKey($name)) { $skins[$name] } else { $skins.amber } }
function Color-Of([string]$h) { [Windows.Media.ColorConverter]::ConvertFromString("#$h") }
function Solid([string]$h) { New-Object Windows.Media.SolidColorBrush (Color-Of $h) }
function Stops($brush, $colors, $at) { for ($i = 0; $i -lt $colors.Count; $i++) { $brush.GradientStops.Add((New-Object Windows.Media.GradientStop (Color-Of $colors[$i]), $(if ($at) { $at[$i] } else { $i / [Math]::Max(1, $colors.Count - 1) }))) }; $brush }
function Fade([string]$colors, $x = 0, $y = 1) { $b = New-Object Windows.Media.LinearGradientBrush; $b.StartPoint = '0,0'; $b.EndPoint = New-Object Windows.Point $x, $y; Stops $b $colors.Split(' ') $null }
function Round([string]$colors, $alpha, $at) { $b = New-Object Windows.Media.RadialGradientBrush; $c = @($colors.Split(' ')); if ($alpha.Count -gt $c.Count) { $c += $c[-1] }; Stops $b @(for ($i = 0; $i -lt $c.Count; $i++) { $alpha[$i] + $c[$i] }) $at }
function Put($r, [string]$name, $brush) { $r[$name] = $brush.psobject.BaseObject }
function Use-Skin($place, [string]$name) {
  $s = Get-Skin $name; $r = $place.Resources; $many = $s.ring.Split(' ').Count -gt 2
  foreach ($k in 'ink', 'quiet', 'soft', 'line', 'card', 'onfill', 'main', 'onmain', 'face') { Put $r $k (Solid $s.$k) }
  Put $r 'fill' (Fade $s.fill $(if ($many) { 1 } else { 0 }) 1); Put $r 'edge' (Fade $s.edge $(if ($many) { 1 } else { 0 }) 1); Put $r 'lit' (Fade $s.lit 1 1); Put $r 'tip' (Fade $s.tip)
  Put $r 'ball' (Fade $s.ball); Put $r 'ring' (Fade $s.ring $(if ($many) { 1 } else { 0 }) 1); Put $r 'rim' (Fade "F0$($s.rim) 10$($s.rim) 10$($s.rim) B0$($s.rim)" .6 1); Put $r 'gleam' (Fade $(if ($s.dark) { '70FFFFFF 04FFFFFF' } else { 'C8FFFFFF 10FFFFFF' })); Put $r 'back' (Solid $(if ($s.dark) { '66000000' } else { 'D8FFFFFF' }))
  Put $r 'halo' (Round $s.halo @('A8', '6E', '34', '12', '04', '00') @(.48, .58, .70, .83, .93, 1))
  $p = Round $s.pool @('C0', '50', '00') @(0, .5, 1); $p.GradientOrigin = '.5,.95'; $p.Center = '.5,.9'; $p.RadiusX = .55; $p.RadiusY = .6; Put $r 'pool' $p
}
# milk: how much of the look's own white or black lies in the glass. A card full of small words needs more of it than the sign.
function Set-Glass($glass, [string]$name, [double]$milk = 0) { $s = Get-Skin $name; $glass.Dress((Color-Of $s.top), (Color-Of $s.low), (Color-Of $s.third), $s.mix, (Color-Of $s.base), [Math]::Max($s.tint, $milk), $(if ($s.dark) { 2 } elseif ($milk) { 1 } else { 0 })) }
function Set-Card($glass, [string]$name) { $s = Get-Skin $name; $glass.Haze = 0.7; $glass.Dress((Color-Of $s.top), (Color-Of $s.low), (Color-Of $s.third), $s.mix, (Color-Of $s.base), $s.milk, $(if ($s.dark) { 2 } else { 0 })); $glass.Deep((Color-Of $s.deep), $s.dim) }
function Use-Ink($place, [string]$name, [bool]$dark) {
  $s = Get-Skin $name; $r = $place.Resources; $c = if ($dark -and -not $s.dark) { 'FFFFFF' } else { $s.ink }
  Put $r 'ink' (Solid $c); Put $r 'quiet' (Solid "E0$c"); Put $r 'line' (Solid "4D$c"); Put $r 'soft' (Solid $(if ($dark) { '2EFFFFFF' } else { '80FFFFFF' })); Put $r 'back' (Solid $(if ($dark) { '66000000' } else { 'D8FFFFFF' }))
}
