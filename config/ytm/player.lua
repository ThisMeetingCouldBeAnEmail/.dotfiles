-- ytm's now-playing screen, drawn by mpv in the terminal:
-- square cover art (in kitty), title, artist, progress bar, state, and the next tracks up.
-- Extra keys: s shuffle · S unshuffle · r repeat off/all/one. mpv's own keys still work.
-- ytm passes YTM_SOURCE (list name), YTM_SHUFFLE (1 if shuffled) and YTM_CACHE (for cover art).
local mp = require 'mp'

local E = string.char(27)
local ST = E .. '\\'
local function rgb(hex)
  local r, g, b = hex:match('#(%x%x)(%x%x)(%x%x)')
  return string.format('%s[38;2;%d;%d;%dm', E, tonumber(r, 16), tonumber(g, 16), tonumber(b, 16))
end
-- the dotfiles' apple palette (kitty, starship, fzf): blue accent, grays for everything quiet.
-- icons are nerd font glyphs (JetBrainsMono Nerd Font in kitty)
local C = {
  accent = rgb('#0a84ff'), text = rgb('#f2f2f7'), dim = rgb('#8e8e93'), dim2 = rgb('#636366'),
  faint = rgb('#48484a'), bold = E .. '[1m', reset = E .. '[0m',
}
local CARD = E .. '[48;2;44;44;46m'   -- #2c2c2e, the cover placeholder
local I = {
  play = '󰐊', pause = '󰏤', loading = '󰔟', shuffle = '󰒝', rep = '󰑖',
  rep1 = '󰑘', vol = '󰕾', mute = '󰖁', note = '󰝚', list = '󰲸',
}

local source = os.getenv('YTM_SOURCE') or 'YouTube Music'
local cache = (os.getenv('YTM_CACHE') or '/tmp') .. '/art'
local shuffled = os.getenv('YTM_SHUFFLE') == '1'
local can_art = os.getenv('KITTY_WINDOW_ID') ~= nil and os.getenv('TMUX') == nil
local note, note_until = nil, 0
local W, H = 0, 0
local current_art = nil

-- text helpers ------------------------------------------------------------------------------
local function ulen(s) local _, n = s:gsub('[^\128-\191]', ''); return n end
local function trunc(s, n)
  if n <= 0 then return '' end
  if ulen(s) <= n then return s end
  local out, count = {}, 0
  for ch in s:gmatch('[\0-\127\194-\244][\128-\191]*') do
    if count >= n - 1 then break end
    out[#out + 1] = ch; count = count + 1
  end
  return table.concat(out) .. '…'
end
local function pad(s, n) return s .. string.rep(' ', math.max(0, n - ulen(s))) end

local junk = { 'official', 'lyric', 'audio', 'video', 'visualizer', 'visualiser', '^hd$', '^4k$', 'hq', 'mv' }
local function clean_title(t)
  t = t:gsub('%s*([%(%[])([^%)%]]*)[%)%]]', function(_, inner)
    local l = inner:lower()
    for _, j in ipairs(junk) do if l:find(j) then return '' end end
  end)
  return (t:gsub('^%s+', ''):gsub('%s+$', ''))
end
local function clean_artist(a)
  return (a:gsub(' %- Topic$', ''):gsub('VEVO$', ''):gsub('^%s+', ''):gsub('%s+$', ''))
end
-- playlist entries are titled "song  ·  channel" by ytm
local function split(entry)
  if not entry then return '…', '' end
  local t, a = entry:match('^(.*)  ·  (.*)$')
  if not t then return clean_title(entry), '' end
  return clean_title(t), clean_artist(a)
end

local function fmt(sec)
  if not sec or sec < 0 then return '-:--' end
  sec = math.floor(sec)
  if sec >= 3600 then return string.format('%d:%02d:%02d', math.floor(sec / 3600), math.floor(sec % 3600 / 60), sec % 60) end
  return string.format('%d:%02d', math.floor(sec / 60), sec % 60)
end

local function term_size()
  local p = io.popen('stty size </dev/tty 2>/dev/null')
  if not p then return 80, 24 end
  local s = p:read('*l') or ''; p:close()
  local h, w = s:match('(%d+)%s+(%d+)')
  return tonumber(w) or 80, tonumber(h) or 24
end

local b64chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
local function b64(s)
  return ((s:gsub('.', function(x)
    local r, b = '', x:byte()
    for i = 8, 1, -1 do r = r .. (b % 2 ^ i - b % 2 ^ (i - 1) > 0 and '1' or '0') end
    return r
  end) .. '0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
    if #x < 6 then return '' end
    local c = 0
    for i = 1, 6 do c = c + (x:sub(i, i) == '1' and 2 ^ (6 - i) or 0) end
    return b64chars:sub(c + 1, c + 1)
  end) .. ({ '', '==', '=' })[#s % 3 + 1])
end

-- layout --------------------------------------------------------------------------------------
local L = {}
local function layout()
  -- art: row, col, cells high (shrinks in short windows so next up keeps ~6 rows), cells wide (square)
  L.ar, L.ac = 2, 4
  L.ah = math.min(10, math.max(6, H - 15))
  L.aw = L.ah * 2
  L.art = can_art and W >= 70 and H >= 16
  L.tx = L.art and (L.ac + L.aw + 4) or 4                -- text column
  L.tw = math.max(10, W - L.tx - 3)
  local top = L.art and (L.ar + math.max(0, math.floor((L.ah - 6) / 2))) or 2
  L.title, L.artist, L.src, L.bar, L.state = top, top + 1, top + 2, top + 4, top + 5
  L.next = L.art and (L.ar + L.ah + 1) or (L.state + 2)
end

local function at(buf, r, c, s) buf[#buf + 1] = E .. '[' .. r .. ';' .. c .. 'H' .. s .. C.reset .. E .. '[K' end

-- cover art (kitty graphics protocol, quiet mode so no replies reach mpv's input) -----------
local function draw_art(file)
  if not L.art then return end
  io.write(E .. '_Ga=d,d=a,q=2' .. ST)
  if file then
    io.write(E .. '[' .. L.ar .. ';' .. L.ac .. 'H' ..
      E .. '_Ga=T,f=100,t=f,q=2,C=1,c=' .. L.aw .. ',r=' .. L.ah .. ';' .. b64(file) .. ST)
  else  -- placeholder until the cover is in
    local buf = {}
    for i = 0, L.ah - 1 do
      buf[#buf + 1] = E .. '[' .. (L.ar + i) .. ';' .. L.ac .. 'H' .. CARD ..
        (i == math.floor(L.ah / 2) and (string.rep(' ', math.floor(L.aw / 2) - 1) .. C.faint .. I.note .. ' ' .. string.rep(' ', L.aw - math.floor(L.aw / 2) - 1))
          or string.rep(' ', L.aw)) .. C.reset
    end
    io.write(table.concat(buf))
  end
  io.flush()
end

local function load_art()
  current_art = nil
  local id = (mp.get_property('path') or ''):match('[?&]v=([%w_-]+)')
  if not L.art or not id then return end
  local png = cache .. '/' .. id .. '.png'
  local f = io.open(png, 'r')
  if f then f:close(); current_art = png; draw_art(png); return end
  draw_art(nil)
  mp.command_native_async({
    name = 'subprocess', playback_only = false, capture_stdout = true,
    args = { 'sh', '-c', 'mkdir -p "$1" && curl -fsm 8 "https://i.ytimg.com/vi/$2/mqdefault.jpg" | ' ..
      'ffmpeg -v error -y -f image2pipe -i - -vf "crop=ih:ih,scale=320:320" "$3.tmp.png" && mv "$3.tmp.png" "$3"',
      'sh', cache, id, png },
  }, function(ok, res)
    local now = (mp.get_property('path') or ''):match('[?&]v=([%w_-]+)')
    if ok and res and res.status == 0 and now == id then current_art = png; draw_art(png) end
  end)
end

-- drawing -------------------------------------------------------------------------------------
local function full_redraw()
  W, H = term_size(); layout()
  io.write(E .. '[2J' .. E .. '[?25l'); io.flush()
  draw_art(current_art)
end

local function render()
  local w, h = term_size()
  if w ~= W or h ~= H then full_redraw() end
  local buf = {}
  local pos = mp.get_property_number('playlist-pos', 0)
  local count = mp.get_property_number('playlist-count', 0)
  local title, artist = split(mp.get_property('playlist/' .. pos .. '/title'))

  at(buf, L.title, L.tx, C.bold .. C.text .. trunc(title, L.tw))
  at(buf, L.artist, L.tx, C.accent .. trunc(artist, L.tw))
  at(buf, L.src, L.tx, C.dim .. trunc(I.list .. '  ' .. source, L.tw))

  -- progress
  local t, d = mp.get_property_number('time-pos'), mp.get_property_number('duration')
  local lt, rt = fmt(t), fmt(d)
  local bw = math.max(8, L.tw - ulen(lt) - ulen(rt) - 2)
  local filled = (t and d and d > 0) and math.floor(math.min(1, t / d) * bw) or 0
  at(buf, L.bar, L.tx, C.dim .. lt .. ' ' .. C.accent .. string.rep('━', filled) ..
    C.text .. '●' .. C.faint .. string.rep('─', math.max(0, bw - filled - 1)) .. ' ' .. C.dim .. rt)

  -- state line
  local state
  if mp.get_property_bool('pause') then state = C.text .. I.pause .. '  Paused'
  elseif not d or mp.get_property_bool('paused-for-cache') or mp.get_property_bool('seeking') then state = C.dim .. I.loading .. '  Loading'
  else state = C.accent .. I.play .. '  Playing' end
  local parts = { state }
  local vol = mp.get_property_number('volume', 100)
  parts[#parts + 1] = C.dim .. (mp.get_property_bool('mute') and (I.mute .. ' muted') or string.format('%s %d%%', I.vol, vol))
  if shuffled then parts[#parts + 1] = C.accent .. I.shuffle .. ' shuffle' end
  local lf, lp = mp.get_property('loop-file'), mp.get_property('loop-playlist')
  if lf and lf ~= 'no' then parts[#parts + 1] = C.accent .. I.rep1 .. ' one'
  elseif lp and lp ~= 'no' then parts[#parts + 1] = C.accent .. I.rep .. ' all' end
  parts[#parts + 1] = C.dim2 .. string.format('%d of %d', pos + 1, count)
  local sep = C.faint .. '  ·  '
  local line = table.concat(parts, sep)
  if note and mp.get_time() < note_until then line = line .. sep .. C.dim .. note end
  at(buf, L.state, L.tx, line)

  -- next up
  local first = L.next + 1
  local last = h - 3
  at(buf, L.next, 4, C.bold .. C.dim .. 'Next up')
  local n = 0
  for r = first, last do
    local i = pos + 1 + n
    if i < count then
      local nt, na = split(mp.get_property('playlist/' .. i .. '/title'))
      local num = C.dim2 .. pad(tostring(n + 1), 3)
      local room = W - 10
      local tt = trunc(nt, room)
      local aa = na ~= '' and trunc(na, room - ulen(tt) - 3) or ''
      at(buf, r, 4, num .. ' ' .. C.text .. tt .. (aa ~= '' and (C.faint .. '  ' .. C.dim .. aa) or ''))
    elseif n == 0 then
      at(buf, r, 4, C.faint .. 'nothing after this one')
    else
      at(buf, r, 4, '')
    end
    n = n + 1
  end

  -- keys
  at(buf, h - 1, 4, C.faint .. trunc('space pause · ←→ seek · <> prev/next · s shuffle · r repeat · 9 0 volume · q menu', W - 6))
  io.write(table.concat(buf)); io.flush()
end

-- keys ------------------------------------------------------------------------------------------
local function flash(msg) note, note_until = msg, mp.get_time() + 3; render() end
mp.add_forced_key_binding('s', 'ytm-shuffle', function()
  mp.command('playlist-shuffle'); shuffled = true; flash('shuffled')
end)
mp.add_forced_key_binding('S', 'ytm-unshuffle', function()
  mp.command('playlist-unshuffle'); shuffled = false; flash('back in order')
end)
mp.add_forced_key_binding('r', 'ytm-repeat', function()
  local lf, lp = mp.get_property('loop-file'), mp.get_property('loop-playlist')
  if lf ~= 'no' then mp.set_property('loop-file', 'no'); mp.set_property('loop-playlist', 'no'); flash('repeat off')
  elseif lp ~= 'no' then mp.set_property('loop-playlist', 'no'); mp.set_property('loop-file', 'inf'); flash('repeat one')
  else mp.set_property('loop-playlist', 'inf'); flash('repeat all') end
end)

-- events ----------------------------------------------------------------------------------------
mp.register_event('start-file', function()
  load_art()
  local pos = mp.get_property_number('playlist-pos', 0)
  local t, a = split(mp.get_property('playlist/' .. pos .. '/title'))
  io.write(E .. ']2;' .. t .. (a ~= '' and (' — ' .. a) or '') .. '\7')   -- window / tab title
  render()
end)
mp.register_event('end-file', function(e)
  if e.reason == 'error' then flash('couldn’t play that one, skipped') end
end)
mp.register_event('shutdown', function()
  local f = io.open((os.getenv('YTM_CACHE') or '/tmp') .. '/volume', 'w')   -- ytm starts there next time
  if f then f:write(string.format('%d', mp.get_property_number('volume', 100))); f:close() end
  io.write(E .. '_Ga=d,d=a,q=2' .. ST .. E .. '[?25h' .. E .. '[?1049l'); io.flush()
end)

io.write(E .. '[?1049h'); io.flush()   -- own screen, like a full-screen app
full_redraw()
mp.add_periodic_timer(0.5, render)
for _, p in ipairs({ 'pause', 'volume', 'mute', 'playlist-count' }) do mp.observe_property(p, nil, render) end
