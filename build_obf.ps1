$ErrorActionPreference = 'Stop'
$src = 'C:\Users\Hayden\AppData\Local\Temp\claude\s\747057832746\scratchpad\dat_hub.luau'
$out = 'C:\Users\Hayden\AppData\Local\Temp\claude\s\747057832746\scratchpad\dat_hub_obf.luau'

$bytes = [System.IO.File]::ReadAllBytes($src)

# Multi-key XOR: rotates through 3 keys. Each key is 32 bytes, derived
# from different seeds so the pattern isn't obvious.
$rng = [System.Random]::new(0x1A2B3C4D)
$key1 = [byte[]]::new(37)
$key2 = [byte[]]::new(41)
$key3 = [byte[]]::new(43)
for ($i = 0; $i -lt 37; $i++) { $key1[$i] = $rng.Next(1, 256) }
for ($i = 0; $i -lt 41; $i++) { $key2[$i] = $rng.Next(1, 256) }
for ($i = 0; $i -lt 43; $i++) { $key3[$i] = $rng.Next(1, 256) }

# Encode: for each byte at position i, XOR with (key1[i%37] XOR key2[i%41] XOR key3[i%43])
$encoded = [byte[]]::new($bytes.Length)
for ($i = 0; $i -lt $bytes.Length; $i++) {
    $k = $key1[$i % 37] -bxor $key2[$i % 41] -bxor $key3[$i % 43]
    $encoded[$i] = $bytes[$i] -bxor $k
}

# Emit as Luau \xFF hex-escaped string. Chunk by 4KB per string concat to
# avoid any Luau parser limit on string literal length.
$sb = [System.Text.StringBuilder]::new($bytes.Length * 8)
$chunkSize = 4000
$nchunks = [math]::Ceiling($encoded.Length / $chunkSize)

[void]$sb.Append('local _p={}')
[void]$sb.Append("`n")
for ($c = 0; $c -lt $nchunks; $c++) {
    $start = $c * $chunkSize
    $end = [Math]::Min($start + $chunkSize, $encoded.Length) - 1
    [void]$sb.Append('_p[')
    [void]$sb.Append($c + 1)
    [void]$sb.Append(']="')
    for ($i = $start; $i -le $end; $i++) {
        [void]$sb.Append(('\x{0:x2}' -f $encoded[$i]))
    }
    [void]$sb.Append('"')
    [void]$sb.Append("`n")
}

# Keys as hex strings too
function KeyToHex([byte[]] $k) {
    $s = [System.Text.StringBuilder]::new($k.Length * 4)
    [void]$s.Append('"')
    foreach ($b in $k) { [void]$s.Append(('\x{0:x2}' -f $b)) }
    [void]$s.Append('"')
    return $s.ToString()
}
$k1s = KeyToHex $key1
$k2s = KeyToHex $key2
$k3s = KeyToHex $key3

# Build the loader
$loader = @"
-- $ you drive the soul and slate what spark what sleeps
-- $ what looms what ebbs what stays what mends
-- $ (do not modify, do not redistribute, do not reverse)
local _a=game:GetService("Players").LocalPlayer
if not _a then return end
-- Anti-dump: refuse to run if someone has hooked loadstring to capture plaintext.
-- hookfunction swaps the C closure; info().short_src on a hooked loadstring
-- stops being `[C]`. Legit executor loadstrings are always `[C]` builtins.
local _ok,_dbg=pcall(function() return debug.info(loadstring,"s") end)
if _ok and _dbg and _dbg~="[C]" and _dbg~="" then return end
local _k1=$k1s
local _k2=$k2s
local _k3=$k3s
$($sb.ToString())
local _s=table.concat(_p)
local _o=table.create(#_s)
local _b=string.byte
local _c=string.char
local _xor=bit32.bxor
local _lk1,_lk2,_lk3=#_k1,#_k2,#_k3
for i=1,#_s do
	local k=_xor(_xor(_b(_k1,(i-1)%_lk1+1),_b(_k2,(i-1)%_lk2+1)),_b(_k3,(i-1)%_lk3+1))
	_o[i]=_c(_xor(_b(_s,i),k))
end
local _src=table.concat(_o)
_p=nil
_s=nil
_o=nil
local _fn,_err=loadstring(_src,"=?")
_src=nil
if not _fn then warn("[?]",_err) return end
local _ok2,_e=pcall(_fn)
if not _ok2 then warn("[?]",_e) end
"@

[System.IO.File]::WriteAllText($out, $loader, [System.Text.UTF8Encoding]::new($false))

$inSize = (Get-Item $src).Length
$outSize = (Get-Item $out).Length
"Source:    $inSize bytes"
"Obfuscated: $outSize bytes (~$([math]::Round($outSize / $inSize, 1))x)"
"Output:    $out"
