-- test_base0/runner.lua -- tiny self-contained test harness for the base-0
-- Lua flavour.
--
-- The harness detects the indexing flavour of the interpreter it runs on and
-- keeps its *own* bookkeeping in base-0 order, so the very same runner can be
-- pointed at a stock Lua 5.3.4. There the test files are *expected* to fail:
-- that cross-run is what proves every case really observes a base-0 vs base-1
-- difference.
--
-- Usage:
--   lua runner.lua t_tables.lua t_string.lua ...
--   lua runner.lua            -- runs every t_*.lua in this directory
--
-- Exit status: 0 when every case passed, 1 otherwise.

local T = {}
_G.T = T

-- ---------------------------------------------------------------------------
-- flavour detection
-- ---------------------------------------------------------------------------

-- The one thing the harness must know: does a table constructor start at 0?
local probe = {10}
T.base = (probe[0] == 10) and 0 or 1
T.flavour = (T.base == 0) and 'base-0' or 'base-1'

-- ---------------------------------------------------------------------------
-- flavour-independent helpers
-- ---------------------------------------------------------------------------

-- Harness lists carry an explicit length in `_n`, so `#t` is never consulted
-- (its meaning is exactly what the tests are about).
local function push(t, v)
  local n = (t._n or 0)
  t[n] = v
  t._n = n + 1
  return t
end

local function listlen(t)
  return t._n or 0
end

local function sortedkeys(t)
  local ks = {}
  for k in pairs(t) do push(ks, k) end
  table.sort(ks, function(a, b) return tostring(a) < tostring(b) end)
  return ks
end

local function repr(v, depth)
  depth = depth or 0
  local t = type(v)
  if t == 'string' then
    return string.format('%q', v)
  elseif t ~= 'table' or depth > 2 then
    return tostring(v)
  end
  local parts = {_n = 0}
  local ks = sortedkeys(v)
  for i = 0, listlen(ks) - 1 do
    local k = ks[i]
    parts[parts._n or 0] = tostring(k) .. '=' .. repr(v[k], depth + 1)
    parts._n = (parts._n or 0) + 1
  end
  return '{' .. table.concat(parts, ',', 0, listlen(parts) - 1) .. '}'
end
T.repr = repr

local function fail(msg)
  error({harness = true, msg = msg}, 3)
end

-- ---------------------------------------------------------------------------
-- registration
-- ---------------------------------------------------------------------------

function T.describe(name, body)
  local prev = current
  current = {name = name, cases = {_n = 0}}
  suite[nsuite] = current
  nsuite = nsuite + 1
  body()
  current = prev
end

function T.it(name, body)
  if not current then
    error('T.it outside T.describe', 2)
  end
  push(current.cases, {name = name, body = body})
end

-- ---------------------------------------------------------------------------
-- assertions
-- ---------------------------------------------------------------------------

-- base-0: the element list of an array is [0, #t).
function T.arrayeq(got, want, what)
  what = what or 'value'
  if type(got) ~= 'table' then
    fail(('%s: expected a table, got %s'):format(what, repr(got)))
  end
  local w = want._n or #want
  if #got ~= w then
    fail(('%s: expected %d element(s), got #=%d (%s)'):format(
           what, w, #got, repr(got)))
  end
  for i = 0, w - 1 do
    if got[i] ~= want[i] then
      fail(('%s: element [%d] expected %s, got %s (got %s)'):format(
             what, i, repr(want[i]), repr(got[i]), repr(got)))
    end
  end
end

function T.eq(got, want, what)
  if got ~= want then
    fail(('%s: expected %s, got %s'):format(
           what or 'value', repr(want), repr(got)))
  end
end

function T.neq(got, unwanted, what)
  if got == unwanted then
    fail(('%s: should differ from %s'):format(
           what or 'value', repr(unwanted)))
  end
end

function T.truthy(got, what)
  if not got then
    fail(('%s: expected a true value, got %s'):format(
           what or 'value', repr(got)))
  end
end

function T.falsy(got, what)
  if got then
    fail(('%s: expected a false value, got %s'):format(
           what or 'value', repr(got)))
  end
end

-- assert that calling 'fn' raises an error whose text contains 'pattern'
function T.err(fn, pattern, what)
  what = what or 'call'
  local ok, err = pcall(fn)
  if ok then
    fail(('%s: expected an error, but the call succeeded'):format(what))
  end
  local msg = tostring(err)
  if pattern and not msg:find(pattern, 1, true) then
    fail(('%s: error %q does not contain %q'):format(what, msg, pattern))
  end
  return msg
end

-- Pack the results of a call into a base-0 array of exactly `n` slots.
-- `{...}` itself is flavour-dependent, so it is normalised through T.base.
function T.pack(...)
  local n = select('#', ...)
  local raw = {...}
  local t = {n = n, _n = n}
  for i = 0, n - 1 do
    t[i] = raw[i + T.base]
  end
  return t
end

-- ---------------------------------------------------------------------------
-- running
-- ---------------------------------------------------------------------------

local function main(files)
  local ncase, nfail = 0, 0
  local failures = {_n = 0}

  for fi = 0, listlen(files) - 1 do
    local file = files[fi]
    suite = {}
    nsuite = 0
    local chunk, lerr = loadfile(file)
    if not chunk then
      nfail = nfail + 1
      push(failures, file .. ': cannot load: ' .. tostring(lerr))
    else
      local ok, rerr = pcall(chunk)
      if not ok then
        nfail = nfail + 1
        local msg = type(rerr) == 'table' and rerr.msg or tostring(rerr)
        push(failures, file .. ': error while registering: ' .. msg)
      end
      local nfilecase = 0
      for gi = 0, nsuite - 1 do
        local group = suite[gi]
        for ci = 0, listlen(group.cases) - 1 do
          local case = group.cases[ci]
          ncase = ncase + 1
          nfilecase = nfilecase + 1
          local cok, cerr = pcall(case.body)
          if not cok then
            nfail = nfail + 1
            local msg = type(cerr) == 'table' and cerr.msg or tostring(cerr)
            push(failures, ('%s: %s / %s\n      %s')
                   :format(file, group.name, case.name, msg))
          end
        end
      end
      io.write(('%3d case(s)  %s\n'):format(nfilecase, file))
    end
  end

  io.write('\n')
  for i = 0, listlen(failures) - 1 do
    io.write('FAIL ', failures[i], '\n\n')
  end
  io.write(('=== %s: %d case(s), %d failure(s)\n')
             :format(T.flavour, ncase, nfail))
  return nfail == 0 and 0 or 1
end

-- ---------------------------------------------------------------------------
-- entry point
-- ---------------------------------------------------------------------------

-- The global 'arg' table has the same layout in both flavours (arg[0] is the
-- script name, script arguments start at 1), so it is used to collect the
-- command line without touching `#arg` or `select`.
local files = {_n = 0}

local feed = function(v)
  if v ~= nil then push(files, v) end
end

if arg then
  local i = 1
  while arg[i] ~= nil do feed(arg[i]); i = i + 1 end
end

if listlen(files) == 0 then
  local self = (arg and arg[0]) or 'test_base0\\runner.lua'
  local dir = self:match('^(.*)[/\\][^/\\]*$') or '.'
  local p = io.popen('dir /b "' .. dir .. '\\t_*.lua" 2>nul')
  if p then
    for line in p:lines() do
      if line ~= '' then push(files, dir .. '\\' .. line) end
    end
    p:close()
  end
  if listlen(files) == 0 then
    io.write('no test files found in ', dir, '\n')
    os.exit(1)
  end
end

os.exit(main(files))
