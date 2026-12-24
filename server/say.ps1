# Speaks one sentence with a Windows voice. The text comes in ZAKO_SAY, so nothing in it can be read as a command.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$text = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($env:ZAKO_SAY))
$s = New-Object System.Speech.Synthesis.SpeechSynthesizer
$lang = if ($text -match '[\u4e00-\u9fff]') { 'zh' } else { 'en' }
$v = $s.GetInstalledVoices() | Where-Object { $_.Enabled -and $_.VoiceInfo.Culture.TwoLetterISOLanguageName -eq $lang } | Select-Object -Last 1
if ($v) { $s.SelectVoice($v.VoiceInfo.Name) }
$s.Rate = 1
if ($env:ZAKO_SAY_FILE) { $s.SetOutputToWaveFile($env:ZAKO_SAY_FILE) }
$s.Speak($text); $s.Dispose()
