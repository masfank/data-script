-- Loader Publik (Bothax) — aman dibagikan ke semua buyer.
-- Terobfuskasi: mengambil Loader Private dari server, lalu deteksi UID & role di dalam game.
local _K = {158,55,213,79,152,34,75,52}
local function _D(t) local r = {} for i = 1, #t do r[i] = string.char(t[i] ~ _K[((i - 1) % #_K) + 1]) end return table.concat(r) end

local function say(m, c) pcall(LogToConsole, "`9[lisensi]`w " .. (c or "`w") .. tostring(m) .. "`0") end
local function urlenc(s)
  return (tostring(s or ""):gsub("([^%w%-_%.~])", function(c) return string.format("%%%02X", string.byte(c)) end))
end
local REASONS = {
  not_found = "UID belum terdaftar di whitelist", banned = "UID diblokir",
  no_scripts = "UID tidak punya script untuk client ini", script_mismatch = "script tidak terdaftar untuk UID ini",
  payload_expired = "jam device tidak sinkron, nyalakan jam otomatis atau minta admin matikan cek jam",
  stage_expired = "sesi loader habis, jalankan ulang loader", stage_limited = "terlalu sering, tunggu beberapa menit",
  stage_disabled = "loader bertahap dimatikan admin", rate_limited = "terlalu banyak request, tunggu 1 menit",
  replay_detected = "request ganda, jalankan ulang loader", decryption_failed = "loader rusak / versi lama, minta loader baru",
}
local function why(err)
  if err.kind == "license" then return "ditolak: " .. tostring(err.code) .. " — " .. (REASONS[err.code] or "kode tidak dikenal") end
  if err.kind == "http" then return "server membalas HTTP " .. tostring(err.status) end
  if err.kind == "transport" then return "gagal konek / timeout (" .. tostring(err.detail) .. ")" end
  return tostring(err.kind) .. ": " .. tostring(err.detail)
end

local function http(url, hdr, tms)
  local okr, r = pcall(MakeRequest, url, hdr, "", { method = "GET", timeout = math.max(1, math.ceil(tms / 1000)) })
  if not okr or type(r) ~= "table" then return nil, { kind = "call", status = 0, detail = tostring(r) } end
  local st, bd = tonumber(r.status) or 0, tostring(r.content or "")
  if r.error or st == 0 then return nil, { kind = "transport", status = 0, detail = bd ~= "" and bd or ("code " .. tostring(r.code or 0)) } end
  if st ~= 200 then return nil, { kind = "http", status = st, detail = bd:sub(1, 120) } end
  if bd == "" then return nil, { kind = "empty", status = st, detail = "body kosong" } end
  return bd
end

local B, EP, TM = _D({246,67,161,63,235,24,100,27,237,84,167,38,232,86,101,87,238,68,185,32,251,73,101,89,231,25,188,43}), _D({177,86,165,38,183,81,63,85,249,82,234,44,244,75,46,90,234,10,183,32,236,74,42,76,184,68,182,61,241,82,63,9,255,66,161,32}), 30000
local hdr = { [_D({203,68,176,61,181,99,44,81,240,67})] = _D({220,88,161,39,249,90,102,103,234,86,178,42,181,110,36,85,250,82,167}), [_D({198,26,150,35,241,71,37,64})] = _D({252,88,161,39,249,90}), [_D({198,26,134,59,249,69,46,25,213,82,172})] = _D({170,85,180,44,160,71,120,3,255,84,228,120,172,67,125,85,255,5,176,120,173,70,126,87,252,86,224,120,173,67,47,4,248,14,225,42,174,23,123,81,251,7,227,41,253,23,121,4,251,86,231,45,249,64,121,3,253,86,177,120,175,20,41,5}) }
local src, err
for attempt = 1, 2 do
  local body
  body, err = http(B .. EP, hdr, TM)
  if body then
    if body:sub(1, 6) == "ERROR:" then
      err = { kind = "license", status = 200, code = body:sub(7):match("^([%w_]+)") or body:sub(7) }
      break
    end
    src = body
    break
  end
  if err.kind ~= "transport" and err.kind ~= "call" then break end
  if attempt == 1 then say("koneksi lambat, mencoba lagi...", "`8") if type(Sleep) == "function" then Sleep(1500) end end
end
if not src then
  say(why(err), "`4")
  if err.kind == "transport" or err.kind == "call" then
    say("  Loader private belum bisa diambil dari " .. B, "`8")
    say("  Coba: ganti jaringan (WiFi/data seluler), matikan VPN / DNS khusus / proxy.", "`8")
  end
  say("  Panduan error: " .. B .. "/help#" .. tostring(err.code or err.kind), "`8")
  return
end
local fn, lerr = load(src, "@loader")
if not fn then say("loader private rusak: " .. tostring(lerr), "`4") return end
local okr, rerr = pcall(fn)
if not okr then say("loader private error: " .. tostring(rerr), "`4") end
