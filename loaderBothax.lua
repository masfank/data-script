-- Loader Publik (Bothax) — aman dibagikan ke semua buyer.
-- Tidak berisi kunci script: server membuat Loader Private sekali pakai per UID.
local CFG = {
  baseUrl = "https://script.cpslock.my.id",
  key     = "70d65b8d8a9332a6f54e2d7b4ce319dadff081513c075f5f893019dd4d676d41",
  script  = "auto",   -- "auto" = pilih dari daftar script milik UID
  timeout = 30000,       -- ms per percobaan
}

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

local function dk(sd)
  local h = 5381
  for i = 1, #sd do h = (h * 33 + string.byte(sd, i)) % 2147483647 end
  local k = {}
  for i = 1, 32 do h = (h * 1103515245 + 12345) % 2147483647 k[i] = math.floor(h / 65536) % 256 end
  return k
end
local function enc(sec, txt, t, n)
  local k, o = dk(sec .. ":" .. t .. ":" .. n), {}
  for i = 1, #txt do o[i] = string.format("%02x", (string.byte(txt, i) + k[((i - 1) % 32) + 1] + i * 13) % 256) end
  return table.concat(o)
end
local B64 = {}
do
  local a = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  for i = 1, 64 do B64[string.byte(a, i)] = i - 1 end
end
local function unb64(s)
  local o, bits, cnt = {}, 0, 0
  for i = 1, #s do
    local v = B64[string.byte(s, i)]
    if v then
      bits = bits * 64 + v
      cnt = cnt + 6
      if cnt >= 8 then
        cnt = cnt - 8
        local p = 2 ^ cnt
        local b = math.floor(bits / p)
        o[#o + 1] = b % 256
        bits = bits - b * p
      end
    end
  end
  return o
end
local function dec(sec, body, t, n)
  local k, bytes = dk(sec .. ":" .. t .. ":" .. n), nil
  if body:sub(1, 4) == "EB6:" then
    bytes = unb64(body:sub(5))
  elseif body:sub(1, 4) == "ENC:" then
    bytes = {}
    local hex = body:sub(5)
    for i = 1, #hex, 2 do
      local b = tonumber(hex:sub(i, i + 1), 16)
      if not b then return nil end
      bytes[#bytes + 1] = b
    end
  else
    return body
  end
  local o, chunk = {}, {}
  for i = 1, #bytes do
    chunk[#chunk + 1] = string.char((bytes[i] - k[((i - 1) % 32) + 1] - i * 13) % 256)
    if #chunk >= 4096 then o[#o + 1] = table.concat(chunk) chunk = {} end
  end
  o[#o + 1] = table.concat(chunk)
  return table.concat(o)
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

local okp, me = pcall(GetLocal)
if not okp or type(me) ~= "table" then say("GetLocal gagal (masuk world dulu)", "`4") return end
local uid = me.userid or me.userID
if uid == nil or uid == -1 then say("UID tidak terbaca (masuk world dulu)", "`4") return end
uid = tostring(math.floor(tonumber(uid) or -1))
if not uid:match("^%d+$") then say("UID tidak valid: " .. uid, "`4") return end
local cn = me.name
if (not cn or cn == "") and type(Client) == "table" and type(Client.GetLocalState) == "function" then
  local o, st = pcall(Client.GetLocalState) if o and type(st) == "table" and st.name then cn = st.name end
end
cn = tostring(cn or ""):gsub("`.", ""):gsub("[:\r\n]", ""):gsub("^%s*(.-)%s*$", "%1")

local B = CFG.baseUrl
local hdr = { ["User-Agent"] = "Bothax-Stage-Loader", ["X-Client"] = "bothax" }
local src, err
for attempt = 1, 2 do
  local t = os.time()
  local n = tostring(math.random(100000, 9999999)) .. tostring(attempt)
  local mu = tostring(math.floor((tonumber(uid) or 0) * 31 + 648321 + (((t % 1000) + 7) * 17)))
  local d = enc(CFG.key, uid .. ":_stage:" .. t .. ":" .. n .. ":" .. mu .. ":" .. cn, t, n)
  local url = B .. "/api/stage?d=" .. d .. "&t=" .. t .. "&n=" .. n .. "&client=bothax&script=" .. urlenc(CFG.script)
  local body
  body, err = http(url, hdr, CFG.timeout)
  if body then
    if body:sub(1, 6) == "ERROR:" then
      err = { kind = "license", status = 200, code = body:sub(7):match("^([%w_]+)") or body:sub(7) }
      break
    end
    src = dec(CFG.key, body, t, n)
    if not src then err = { kind = "crypto", status = 200, detail = "dekripsi gagal" } end
    break
  end
  if err.kind ~= "transport" and err.kind ~= "call" then break end
  if attempt == 1 then say("koneksi lambat, mencoba lagi...", "`8") if type(Sleep) == "function" then Sleep(1500) end end
end
if not src then
  say(why(err), "`4")
  if err.kind == "transport" or err.kind == "call" then
    say("  Loader private belum bisa diambil dari " .. B, "`8")
    say("  Coba: ganti jaringan (WiFi/data seluler), matikan VPN / DNS khusus / proxy,", "`8")
    say("  pastikan jam HP/PC otomatis, lalu jalankan ulang.", "`8")
  end
  say("  Panduan error: " .. B .. "/help#" .. tostring(err.code or err.kind), "`8")
  pcall(MakeRequest, B .. "/api/report?stage=init&status=" .. tostring(err.status or 0) .. "&detail=" .. urlenc(err.code or err.detail or "-") .. "&uid=" .. uid .. "&char=" .. urlenc(cn), hdr, "", { method = "GET", timeout = 5 })
  return
end
local fn, lerr = load(src, "@loader")
if not fn then say("loader private rusak: " .. tostring(lerr), "`4") return end
local okr, rerr = pcall(fn)
if not okr then say("loader private error: " .. tostring(rerr), "`4") end
