# Adds INTERNET + location permissions to the Android manifest (safe to run many times).
$m = 'android\app\src\main\AndroidManifest.xml'
if (-not (Test-Path $m)) { Write-Host "Manifest not found. Run 'flutter create --platforms=android .' first."; exit 1 }
$t = [System.IO.File]::ReadAllText((Resolve-Path $m))
$need = @(
  'android.permission.INTERNET',
  'android.permission.ACCESS_NETWORK_STATE',
  'android.permission.ACCESS_FINE_LOCATION',
  'android.permission.ACCESS_COARSE_LOCATION'
)
$add = ''
foreach ($p in $need) {
  if ($t -notmatch [regex]::Escape($p)) { $add += "    <uses-permission android:name=`"$p`"/>`r`n" }
}
if ($add -ne '') {
  $t = [regex]::Replace($t, '<application', ($add + '    <application'), 1)
  [System.IO.File]::WriteAllText((Resolve-Path $m), $t, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host "Permissions added to AndroidManifest.xml"
} else { Write-Host "Manifest already has all permissions" }

# Lets url_launcher open tel: / https: / Telegram links on Android 11+ (safe to run many times).
$t = [System.IO.File]::ReadAllText((Resolve-Path $m))
if ($t -notmatch '<queries>') {
  $q = "    <queries>`r`n" +
       "        <intent><action android:name=`"android.intent.action.VIEW`"/><data android:scheme=`"https`"/></intent>`r`n" +
       "        <intent><action android:name=`"android.intent.action.DIAL`"/><data android:scheme=`"tel`"/></intent>`r`n" +
       "    </queries>`r`n"
  $t = [regex]::Replace($t, '<application', ($q + '    <application'), 1)
  [System.IO.File]::WriteAllText((Resolve-Path $m), $t, (New-Object System.Text.UTF8Encoding($false)))
  Write-Host "Added <queries> for tel/https links"
}
