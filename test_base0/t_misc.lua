-- test_base0/t_misc.lua -- the remaining index-carrying surfaces: coroutines,
-- io.lines, the package searchers table, the CLI 'arg' table and the registry.

T.describe('package.searchers is a 0-based array', function()

  T.it('searchers[0] is the preload searcher', function()
    T.eq(type(package.searchers), 'table', 'searchers is a table')
    T.eq(type(package.searchers[0]), 'function', 'searchers[0]')
    T.eq(type(package.searchers[1]), 'function', 'searchers[1]')
  end)

  T.it('there is no element at index #searchers', function()
    local n = #package.searchers
    T.truthy(n >= 4, '#package.searchers is at least 4, got ' .. tostring(n))
    T.eq(package.searchers[n], nil, 'the last 1-based slot is empty')
  end)

  T.it('iterating from 0 finds every searcher', function()
    local count = 0
    for i = 0, 99 do
      if package.searchers[i] == nil then break end
      count = count + 1
    end
    T.eq(count, #package.searchers, 'count matches #')
  end)
end)


T.describe('require', function()

  T.it('loads a preloaded module', function()
    package.preload['base0_test_mod'] = function() return {value = 42} end
    local m = require('base0_test_mod')
    T.eq(m.value, 42, 'module value')
    package.loaded['base0_test_mod'] = nil
    package.preload['base0_test_mod'] = nil
  end)
end)


T.describe('coroutines are count-agnostic but still work', function()

  T.it('wrap/resume/yield', function()
    local co = coroutine.wrap(function()
      coroutine.yield(1)
      coroutine.yield(2)
      return 3
    end)
    T.eq(co(), 1, 'first yield')
    T.eq(co(), 2, 'second yield')
    T.eq(co(), 3, 'return value')
  end)

  T.it('a coroutine can drive a base-0 iterator', function()
    local t = {10, 20, 30}
    local co = coroutine.wrap(function()
      for i, v in ipairs(t) do
        coroutine.yield(i, v)
      end
    end)
    local k, v = co()
    T.eq(k, 0, 'first key')
    T.eq(v, 10, 'first value')
    k, v = co()
    T.eq(k, 1, 'second key')
    T.eq(v, 20, 'second value')
  end)
end)


T.describe('io.lines', function()

  T.it('iterates over the lines of a file', function()
    local name = os.tmpname()
    local f = assert(io.open(name, 'w'))
    f:write('one\ntwo\nthree\n')
    f:close()
    local n, first = 0, nil
    for line in io.lines(name) do
      n = n + 1
      if first == nil then first = line end
    end
    os.remove(name)
    T.eq(n, 3, 'number of lines')
    T.eq(first, 'one', 'first line')
  end)
end)


T.describe('the CLI arg table is 0-based', function()

  T.it('arg[0] is the script name', function()
    -- the runner is invoked as `lua runner.lua ...`, so arg[0] is the runner
    T.truthy(arg ~= nil, 'the interpreter provides a global arg table')
    T.truthy(tostring(arg[0]):find('runner.lua', 0, true) ~= nil,
             'arg[0] is the script name, got: ' .. tostring(arg[0]))
  end)

  T.it('$#arg counts the script name too', function()
    -- in base-0 the length operator counts arg[0] as well, so #arg is one
    -- larger than the number of script arguments. With no script arguments
    -- at all, arg has the single element arg[0] and #arg is therefore 1.
    local nargs = 0
    while arg[nargs + 1] ~= nil do nargs = nargs + 1 end
    T.eq(#arg, nargs + 1, '#arg counts arg[0] plus the script arguments')
  end)
end)


T.describe('the registry uses 0-based predefined slots', function()

  T.it('LUA_RIDX_MAINTHREAD == 0 and LUA_RIDX_GLOBALS == 1', function()
    local reg = debug.getregistry()
    T.eq(type(reg[0]), 'thread', 'registry[0] is the main thread')
    T.eq(reg[1], _G, 'registry[1] is the globals table')
  end)
end)
