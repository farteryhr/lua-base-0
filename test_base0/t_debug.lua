-- test_base0/t_debug.lua -- debug library: locals and upvalues are numbered from
-- 0.  Note that line numbers in messages/tracebacks deliberately stay 1-based.

T.describe('debug.getlocal', function()

  T.it('local 0 is the first parameter', function()
    local function f(a, b)
      local n0, v0 = debug.getlocal(1, 0)
      local n1, v1 = debug.getlocal(1, 1)
      T.eq(n0, 'a', 'name of local 0')
      T.eq(v0, 10, 'value of local 0')
      T.eq(n1, 'b', 'name of local 1')
      T.eq(v1, 20, 'value of local 1')
    end
    f(10, 20)
  end)

  T.it('locals beyond the parameters follow', function()
    local function f(a)
      local x = a * 2
      local y = a * 3
      local n1, v1 = debug.getlocal(1, 1)
      local n2, v2 = debug.getlocal(1, 2)
      T.eq(n1, 'x', 'name of local 1')
      T.eq(v1, 4, 'value of local 1')
      T.eq(n2, 'y', 'name of local 2')
      T.eq(v2, 6, 'value of local 2')
    end
    f(2)
  end)

  T.it('the last local + 1 is out of range', function()
    local function f(a)
      local n = debug.getlocal(1, 1)
      T.eq(n, nil, 'no local at index 1')
    end
    f(1)
  end)

  T.it('negative indices still address varargs', function()
    local function f(...)
      -- -1 is the first vararg in both flavours (unchanged by design).
      -- The generic name of a vararg changed in 5.5 ("(*vararg)" until 5.4,
      -- "(vararg)" since), so only the value is asserted here.
      local name, value = debug.getlocal(1, -1)
      T.eq(type(name), 'string', 'vararg has a generic name')
      T.eq(value, 'first', 'first vararg')
    end
    f('first', 'second')
  end)
end)


T.describe('debug.setlocal', function()

  T.it('setlocal at 0 writes the first parameter', function()
    local function f(a, b)
      debug.setlocal(1, 0, 'changed')
      return a, b
    end
    local x, y = f('a', 'b')
    T.eq(x, 'changed', 'first parameter')
    T.eq(y, 'b', 'second parameter untouched')
  end)
end)


T.describe('debug.getupvalue / setupvalue', function()

  T.it('upvalue 0 is the first upvalue', function()
    local first = 'one'
    local second = 'two'
    local function f() return first, second end
    local n0, v0 = debug.getupvalue(f, 0)
    local n1, v1 = debug.getupvalue(f, 1)
    T.eq(n0, 'first', 'name of upvalue 0')
    T.eq(v0, 'one', 'value of upvalue 0')
    T.eq(n1, 'second', 'name of upvalue 1')
    T.eq(v1, 'two', 'value of upvalue 1')
  end)

  T.it('upvalue beyond the last is nil', function()
    local u = 1
    local function f() return u end
    T.eq(debug.getupvalue(f, 1), nil, 'no second upvalue')
  end)

  T.it('setupvalue at 0 replaces the first upvalue', function()
    local u = 'old'
    local function f() return u end
    local name = debug.setupvalue(f, 0, 'new')
    T.eq(name, 'u', 'name returned')
    T.eq(f(), 'new', 'the upvalue was replaced')
  end)
end)


T.describe('debug.upvalueid / upvaluejoin', function()

  T.it('upvalueid at 0 identifies the shared upvalue', function()
    local u = 1
    local function f() return u end
    local function g() return u end
    T.eq(debug.upvalueid(f, 0), debug.upvalueid(g, 0), 'same upvalue')
    -- f has a single upvalue, so index 1 does not exist. (Since 5.5 an
    -- out-of-range index yields a non-nil dummy id here, so only the
    -- in-range spelling and the getupvalue behaviour are asserted.)
    T.eq(debug.getupvalue(f, 1), nil, 'getupvalue(f, 1) is out of range')
  end)

  T.it('upvaluejoin at 0 links the first upvalues', function()
    local a = 1
    local function f() return a end
    local b = 2
    local function g() return b end
    debug.upvaluejoin(f, 0, g, 0)
    T.eq(f(), 2, 'f now sees g\'s upvalue')
    T.eq(g(), 2, 'g is unchanged')
  end)
end)


T.describe('upvalue numbering is consistent between the API and pseudo-indices', function()

  T.it('a C closure sees its upvalues at the same numbers', function()
    -- `debug.getupvalue` on a C closure numbers from 0; the C function itself
    -- addresses them through lua_upvalueindex, which is now 0-based as well.
    local f = string.gmatch('abc', '%a')
    local n0 = debug.getupvalue(f, 0)
    T.eq(type(n0), 'string', 'first upvalue of the gmatch closure exists')
    T.eq(n0, '', 'C closure upvalues have no name')
    T.eq(debug.getupvalue(f, 100), nil, 'out of range')
  end)
end)


T.describe('debug.traceback keeps 1-based line numbers', function()

  T.it('traceback mentions the 1-based line of the call', function()
    local f = assert(load(
      'local function boom()\n' ..
      '  error("here")\n' ..
      'end\n' ..
      'local ok, err = pcall(boom)\n' ..
      'return ok, err, debug.traceback("tb", 1)', '=trace'))
    local failed, err, tb = f()
    T.falsy(failed, 'the inner pcall failed')
    T.truthy(tostring(err):find('trace:2:', 0, true),
             'expected a 1-based line 2, got: ' .. tostring(err))
    T.eq(type(tb), 'string', 'a traceback is produced')
    T.truthy(tostring(tb):find('trace:', 0, true),
             'the traceback names the chunk')
  end)
end)
