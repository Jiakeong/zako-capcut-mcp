$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$text = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env:ZAKO_SAY))
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$lang = if ($text -match '[\u4e00-\u9fff]') { 'zh' } else { 'en' }
$v = $s.GetInstalledVoices() | Where-Object { $_.Enabled -and $_.VoiceInfo.Culture.TwoLetterISOLanguageName -eq $lang } | Select-Object -Last 1
if ($v) { $s.SelectVoice($v.VoiceInfo.Name) }
$s.Rate = if ($env:ZAKO_SAY_RATE) { [int]$env:ZAKO_SAY_RATE } else { 1 }
if ($env:ZAKO_SAY_FILE) { $s.SetOutputToWaveFile($env:ZAKO_SAY_FILE) }
$s.Speak($text); $s.Dispose()
