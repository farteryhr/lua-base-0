-- test_base0/t_lang.lua -- the language itself: numeric 'for' semantics and
-- the base library functions built on top of the base-0 conventions.

T.describe('numeric for', function()

  T.it('both limits are inclusive', function()
    local seen = {}
    for i = 0, 3 do seen[#seen] = i end
    T.arrayeq(seen, {0, 1, 2, 3}, 'for i = 0, 3')
  end)

  T.it('a one-step loop runs once', function()
    local n = 0
    for i = 2, 2 do n = n + 1 end
    T.eq(n, 1, 'for i = 2, 2')
  end)

  T.it('an empty loop when the first value is past the limit', function()
    local n = 0
    for i = 3, 2 do n = n + 1 end
    T.eq(n, 0, 'for i = 3, 2')
  end)

  T.it('descending loops with a negative step are inclusive too', function()
    local seen = {}
    for i = 3, 0, -1 do seen[#seen] = i end
    T.arrayeq(seen, {3, 2, 1, 0}, 'for i = 3, 0, -1')
    local up = {}
    for i = 0, 6, 2 do up[#up] = i end
    T.arrayeq(up, {0, 2, 4, 6}, 'for i = 0, 6, 2')
  end)

  T.it('a loop whose limit equals the first value runs once (descending)', function()
    local n = 0
    for i = 0, 0, -1 do n = n + 1 end
    T.eq(n, 1, 'for i = 0, 0, -1')
  end)

  T.it('floating-point limits are inclusive as well', function()
    local seen = {}
    for i = 0.0, 1.0, 0.25 do seen[#seen] = i end
    T.arrayeq(seen, {0.0, 0.25, 0.5, 0.75, 1.0}, 'float loop')
  end)

  T.it('the loop variable is always 0-based, so 0 is a normal first value', function()
    local first
    for i = 0, 1 do
      if first == nil then first = i end
    end
    T.eq(first, 0, 'the first value of the loop is 0')
  end)
end)


T.describe('generic for / pairs / ipairs / next', function()

  T.it('next walks base-0 arrays starting at [0]', function()
    local t = {10, 20}
    local k, v = next(t)
    T.eq(k, 0, 'first key')
    T.eq(v, 10, 'first value')
    local k2 = next(t, k)
    T.eq(k2, 1, 'second key')
    T.eq(next(t, k2), nil, 'end of the traversal')
  end)

  T.it('ipairs in a generic for', function()
    local acc = {}
    for i, v in ipairs({'a', 'b', 'c'}) do
      acc[#acc] = i .. ':' .. v
    end
    T.arrayeq(acc, {'0:a', '1:b', '2:c'}, 'ipairs')
  end)

  T.it('a custom iterator is unaffected by the base', function()
    local function mk(n)
      local i = 0
      return function()
        if i < n then
          i = i + 1
          return i
        end
      end
    end
    local acc = {}
    for v in mk(3) do acc[#acc] = v end
    T.arrayeq(acc, {1, 2, 3}, 'custom iterator')
  end)
end)


T.describe('select', function()

  T.it('select("#", ...) counts the arguments', function()
    T.eq(select('#', 7, 8, 9), 3, 'three arguments')
    T.eq(select('#'), 0, 'no arguments')
  end)

  T.it('select(0, ...) returns everything', function()
    local a, b, c = select(0, 7, 8, 9)
    T.eq(a, 7, 'a')
    T.eq(b, 8, 'b')
    T.eq(c, 9, 'c')
    T.eq(select('#', select(0, 7, 8, 9)), 3, 'count')
  end)

  T.it('select(1, ...) skips the first argument', function()
    local a, b = select(1, 7, 8, 9)
    T.eq(a, 8, 'a')
    T.eq(b, 9, 'b')
    T.eq(select('#', select(1, 7, 8, 9)), 2, 'count')
  end)

  T.it('select(n, ...) past the end yields nothing', function()
    T.eq(select('#', select(5, 7, 8, 9)), 0, 'nothing returned')
  end)

  T.it('negative select counts from the end', function()
    T.eq(select(-1, 7, 8, 9), 9, 'last')
    local a, b = select(-2, 7, 8, 9)
    T.eq(a, 8, 'second to last')
    T.eq(b, 9, 'last')
  end)

  T.it('-1 with a single argument', function()
    T.eq(select(-1, 'only'), 'only', 'the only argument')
  end)
end)


T.describe('rawget / rawset / rawlen / raw* with [0]', function()

  T.it('rawget sees [0]', function()
    local t = {10, 20}
    T.eq(rawget(t, 0), 10, 'rawget(t, 0)')
    T.eq(rawget(t, 1), 20, 'rawget(t, 1)')
    T.eq(rawget(t, 2), nil, 'rawget(t, 2)')
  end)

  T.it('rawset writes [0]', function()
    local t = {}
    rawset(t, 0, 'a')
    T.eq(rawget(t, 0), 'a', 'rawget after rawset')
    T.eq(#t, 1, '#t')
  end)

  T.it('rawlen of a base-0 filled table', function()
    local t = {}
    for i = 0, 6 do rawset(t, i, i) end
    T.eq(rawlen(t), 7, 'rawlen')
    T.eq(rawlen('hello'), 5, 'rawlen of a string is unchanged')
  end)
end)


T.describe('load / loadfile environment upvalue', function()

  T.it('the 4th argument of load() becomes upvalue 0 (_ENV)', function()
    -- this is a regression test: the environment is installed through
    -- lua_setupvalue(f, 0), so if the upvalue numbering were off by one the
    -- chunk would silently keep the global environment.
    local f = assert(load('return x', '=envchunk', 't', {x = 42}))
    local name, value = debug.getupvalue(f, 0)
    T.eq(name, '_ENV', 'the first upvalue of a chunk is _ENV')
    T.eq(type(value), 'table', 'and it is the table given to load()')
    T.eq(value.x, 42, 'the environment carries x = 42')
    T.eq(f(), 42, 'the chunk sees the given environment')
  end)

  T.it('a chunk without an explicit environment uses the globals', function()
    local f = assert(load('return type', '=envchunk2', 't'))
    local name = debug.getupvalue(f, 0)
    T.eq(name, '_ENV', 'the implicit _ENV upvalue')
    T.eq(f(), type, 'the globals are visible')
  end)
end)


T.describe('error messages keep 1-based line numbers (unchanged by design)', function()

  T.it('a runtime error reports a 1-based line number', function()
    -- the chunk deliberately mixes both conventions: the *line number* in the
    -- message stays 1-based, while the table access inside it is base-0, so
    -- this case still discriminates against stock Lua.
    local f = assert(load(
      'local t = ...\n' ..
      'local v = t[0]\n' ..
      'error("boom:" .. tostring(v))', '=chunk'))
    local ok, err = pcall(f, {10, 20})
    T.falsy(ok, 'the call fails')
    T.truthy(tostring(err):find('chunk:3:', 0, true),
             'expected a 1-based line number 3, got: ' .. tostring(err))
    T.truthy(tostring(err):find('boom:10', 0, true),
             'the base-0 read t[0] must have produced 10, got: ' .. tostring(err))
  end)

  T.it('a syntax error reports a 1-based line number', function()
    local f, err = load('local x = = 1', '=badchunk')
    T.eq(f, nil, 'the chunk does not compile')
    T.truthy(tostring(err):find('badchunk:1:', 0, true),
             'expected a 1-based line number 1, got: ' .. tostring(err))
  end)

  T.it('traceback lines keep 1-based line numbers', function()
    local f = assert(load(
      'local function inner()\n' ..
      '  return ({} )[0] .. ""\n' ..
      'end\n' ..
      'return inner()', '=tb'))
    local ok, err = pcall(f)
    T.falsy(ok, 'the call fails')
    -- the failing line is line 2 of the chunk
    T.truthy(tostring(err):find('tb:2:', 0, true),
             'expected a 1-based line number 2, got: ' .. tostring(err))
  end)

  T.it('a base-0 read on the wrong side of [0] gives a different error text', function()
    -- t[0] is nil here (the table only has [1]), so the error is about nil,
    -- whereas stock Lua would have found the value 10 at [1]. The line number
    -- prefix must still be a 1-based 'clause:2:'.
    local f = assert(load(
      'local t = {10}\n' ..
      'return t[2] + 1', '=clause'))
    local ok, err = pcall(f)
    T.falsy(ok, 'arithmetic on a nil must fail')
    T.truthy(tostring(err):find('clause:2:', 0, true),
             'expected a 1-based line number 2, got: ' .. tostring(err))
  end)
end)
