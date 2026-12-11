-- Loader Publik (CGT) — aman dibagikan ke semua buyer.
-- Terobfuskasi: mengambil Loader Private dari server, lalu deteksi UID & role di dalam game.
local _K = {210,206,53,73,213,166,53,82}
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
  local okr, r = pcall(MakeRequest, url, "GET", hdr, "", tms)
  if not okr or type(r) ~= "table" then return nil, { kind = "call", status = 0, detail = tostring(r) } end
  local st, bd = tonumber(r.status) or 0, tostring(r.content or "")
  if st == 0 then return nil, { kind = "transport", status = 0, detail = tostring(r.errorMessage or r.error or "tanpa keterangan") } end
  if st ~= 200 then return nil, { kind = "http", status = st, detail = bd:sub(1, 120) } end
  if bd == "" then return nil, { kind = "empty", status = st, detail = "body kosong" } end
  return bd
end

local B, EP, TM = _D({186,186,65,57,166,156,26,125,161,173,71,32,165,210,27,49,162,189,89,38,182,205,27,63,171,224,92,45}), _D({253,175,69,32,250,213,65,51,181,171,10,42,185,207,80,60,166,243,86,46,161,128,70,49,160,167,69,61,232,199,64,38,189}), 30000
local hdr = { [_D({135,189,80,59,248,231,82,55,188,186})] = _D({145,137,97,100,134,210,84,53,183,227,121,38,180,194,80,32}), [_D({138,227,118,37,188,195,91,38})] = _D({177,169,65}), [_D({138,227,102,61,180,193,80,127,153,171,76})] = _D({230,172,84,42,237,195,6,101,179,173,4,126,225,199,3,51,179,252,80,126,224,194,0,49,176,175,0,126,224,199,81,98,180,247,1,44,227,147,5,55,183,254,3,47,176,147,7,98,183,175,7,43,180,196,7,101,177,175,81,126,226,144,87,99}) }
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
if type(RunThread) ~= "function" then say("RunThread tidak tersedia (butuh CGT v1.5.1+)", "`4") return end
local okr, q = pcall(RunThread, src, "loader")
if not (okr and q) then say("RunThread menolak loader private", "`4") end
