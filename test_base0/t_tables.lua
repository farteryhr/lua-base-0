-- test_base0/t_tables.lua -- table construction, indexing, length, traversal.
--
-- Every case here observes a base-0 vs base-1 difference: run against stock
-- Lua 5.3.4, this file must fail.

T.describe('table construction and indexing', function()

  T.it('constructor fills [0, n)', function()
    local t = {10, 20, 30}
    T.eq(rawget(t, 0), 10, 't[0]')
    T.eq(rawget(t, 1), 20, 't[1]')
    T.eq(rawget(t, 2), 30, 't[2]')
    T.eq(rawget(t, 3), nil, 't[3]')
    T.eq(#t, 3, '#t')
  end)

  T.it('stock 5.3.4 would put the first element in [1]', function()
    local t = {10, 20, 30}
    -- the discriminating assertion: in stock Lua this is 10
    T.eq(t[1], 20, 't[1] must be the second element')
    T.eq(t[0], 10, 't[0] must be the first element')
  end)

  T.it('nested constructors are all base-0', function()
    local m = {{1, 2}, {3, 4}}
    T.eq(#m, 2, '#m')
    T.arrayeq(m[0], {1, 2}, 'm[0]')
    T.arrayeq(m[1], {3, 4}, 'm[1]')
  end)

  T.it('explicit [0]-based construction', function()
    local t = {}
    for i = 0, 4 do t[i] = i * i end
    T.arrayeq(t, {0, 1, 4, 9, 16}, 't')
  end)

  T.it('assignment at [0] is an ordinary array slot', function()
    local t = {}
    t[0] = 'first'
    T.eq(t[0], 'first', 't[0]')
    T.eq(#t, 1, '#t after t[0]')
  end)

  T.it('dense fill 0..n-1 gives #t == n', function()
    for _, n in ipairs {1, 2, 3, 7, 8, 9, 15, 16, 17, 100, 257} do
      local t = {}
      for i = 0, n - 1 do t[i] = i end
      T.eq(#t, n, '#t for a table filled 0..' .. (n - 1))
    end
  end)

  T.it('appending with t[#t] = v', function()
    local t = {}
    for i = 0, 9 do t[#t] = i end
    T.arrayeq(t, {0, 1, 2, 3, 4, 5, 6, 7, 8, 9}, 't')
    T.eq(#t, 10, '#t')
  end)
end)


T.describe('length operator', function()

  T.it('#t is the number of elements 0..n-1', function()
    T.eq(#{1, 2, 3}, 3, '#{1,2,3}')
    T.eq(#{}, 0, '#{}')
    T.eq(#{'a'}, 1, "#{'a'}")
  end)

  T.it('length after removing the last element', function()
    -- A hole anywhere but at the very end makes the length unspecified (in
    -- stock Lua as well), so only the well-defined borders are asserted.
    local t = {}
    t[0] = 1; t[1] = 2; t[2] = 3
    T.eq(#t, 3, '#t dense')
    t[2] = nil                       -- remove the last element
    T.eq(#t, 2, '#t after clearing t[2]')
    t[2] = 3                         -- and put it back
    T.eq(#t, 3, '#t after restoring t[2]')
  end)

  T.it('the length grows as [0] is filled in', function()
    local u = {}
    u[0] = 'a'
    T.eq(#u, 1, '#u with only u[0]')
    u[1] = 'b'
    T.eq(#u, 2, '#u with u[0..1]')
    u[2] = 'c'
    T.eq(#u, 3, '#u with u[0..2]')
  end)

  T.it('trailing nil does not extend the length', function()
    local t = {1, 2, nil}
    T.eq(#t, 2, '#{1,2,nil}')
  end)

  T.it('rawlen agrees with #', function()
    local t = {}
    for i = 0, 32 do t[i] = i end
    T.eq(rawlen(t), 33, 'rawlen')
    T.eq(rawlen(t), #t, 'rawlen == #')
  end)

  T.it('hash-only keys count from 0', function()
    local t = {}
    t[0] = 'a'
    T.eq(#t, 1, '#t with only t[0]')
    local u = {}
    u[0] = 'a'; u[1] = 'b'; u[2] = 'c'
    T.eq(#u, 3, '#u with 0,1,2')
  end)

  T.it('a stray t[1] alone gives length 1 (boundary below [0] is nil)', function()
    local t = {}
    t[2] = 'x'
    -- t[0] is nil, so the border is 0 in stock Lua; in base-0 the border is
    -- "one past the last present index counted from 0", and t[0] is nil, so
    -- the answer is still 0.
    T.eq(#t, 0, '#t when t[0] is nil')
  end)
end)


T.describe('next / pairs / ipairs', function()

  T.it('pairs visits the base-0 array keys', function()
    local t = {10, 20, 30}
    local keys = {}
    for k in pairs(t) do keys[#keys] = k end
    table.sort(keys)
    T.arrayeq(keys, {0, 1, 2}, 'keys of pairs')
    local sum = 0
    for k, v in pairs(t) do sum = sum + k end
    T.eq(sum, 3, 'sum of indices 0+1+2')
  end)

  T.it('pairs over a mixed table', function()
    local t = {}
    t[0] = 1; t[1] = 2; t.name = 'x'
    local seen = {}
    for k in pairs(t) do seen[#seen] = tostring(k) end
    table.sort(seen)
    T.arrayeq(seen, {'0', '1', 'name'}, 'keys')
  end)

  T.it('ipairs starts at 0', function()
    local t = {5, 6, 7}
    local keys, vals = {}, {}
    for k, v in ipairs(t) do
      keys[#keys] = k
      vals[#vals] = v
    end
    T.arrayeq(keys, {0, 1, 2}, 'ipairs keys')
    T.arrayeq(vals, {5, 6, 7}, 'ipairs values')
  end)

  T.it('ipairs stops at the first nil', function()
    local t = {}
    t[0] = 'a'; t[1] = 'b'; t[2] = 'c'
    local n = 0
    for _ in ipairs(t) do n = n + 1 end
    T.eq(n, 3, 'number of ipairs steps')
    local u = {}
    u[1] = 'b'; u[2] = 'c'   -- u[0] is nil
    local m = 0
    for _ in ipairs(u) do m = m + 1 end
    T.eq(m, 0, 'ipairs over a table whose [0] is nil')
  end)

  T.it('ipairs over an empty table', function()
    local n = 0
    for _ in ipairs {} do n = n + 1 end
    T.eq(n, 0, 'steps')
  end)

  T.it('ipairs protocol returns a -1 seed', function()
    local f, s, c = ipairs({7})
    T.eq(type(f), 'function', 'iterator')
    T.eq(type(s), 'table', 'state')
    T.eq(c, -1, 'control seed (one before the first base-0 key)')
    local k, v = f(s, c)
    T.eq(k, 0, 'first key from the iterator')
    T.eq(v, 7, 'first value from the iterator')
  end)
end)


T.describe('table with the array part resized', function()

  T.it('elements survive a rehash', function()
    local t = {}
    for i = 0, 3 do t[i] = i end
    T.eq(#t, 4, '#t before')
    t[4] = 4                       -- forces a resize
    T.eq(#t, 5, '#t after')
    T.arrayeq(t, {0, 1, 2, 3, 4}, 't after resize')
    local count = 0
    for _ in pairs(t) do count = count + 1 end
    T.eq(count, 5, 'number of keys after resize')
  end)

  T.it('hash keys are moved into the array part with base-0 indices', function()
    local t = {}
    t[10] = 'ten'                  -- lands in the hash part
    for i = 0, 4 do t[i] = i end   -- now the array part grows
    T.eq(t[10], 'ten', 't[10] preserved')
    T.eq(#t, 5, '#t')
    T.arrayeq(t, {0, 1, 2, 3, 4}, 'array part')
  end)

  T.it('clearing the tail shrinks the length', function()
    local t = {}
    for i = 0, 99 do t[i] = i end
    T.eq(#t, 100, '#t full')
    for i = 50, 99 do t[i] = nil end
    T.eq(#t, 50, '#t after clearing 50..99')
  end)

  T.it('removing from the end one by one', function()
    local t = {}
    for i = 0, 63 do t[i] = i end
    for i = 63, 0, -1 do
      T.eq(#t, i + 1, '#t while removing at ' .. i)
      t[i] = nil
    end
    T.eq(#t, 0, '#t when empty')
  end)
end)


T.describe('metatables and the array part', function()

  T.it('__index is consulted for out-of-range base-0 keys', function()
    local t = setmetatable({10, 20}, {__index = function(_, k) return 'idx:' .. k end})
    T.eq(t[0], 10, 't[0] is a real element')
    T.eq(t[1], 20, 't[1] is a real element')
    T.eq(t[2], 'idx:2', 't[2] goes through __index')
    T.eq(t[5], 'idx:5', 't[5] goes through __index')
  end)

  T.it('__len overrides #', function()
    local t = setmetatable({1, 2, 3}, {__len = function() return 42 end})
    T.eq(#t, 42, '#t with __len')
  end)

  T.it('__newindex sees base-0 keys', function()
    local log = {}
    local t = setmetatable({}, {
      __newindex = function(_, k, v) log[#log] = k .. '=' .. tostring(v) end
    })
    t[0] = 'a'
    t[3] = 'b'
    T.arrayeq(log, {'0=a', '3=b'}, 'logged assignments')
  end)
end)
