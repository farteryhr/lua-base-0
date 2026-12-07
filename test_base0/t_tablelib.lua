-- test_base0/t_tablelib.lua -- the `table` library.

T.describe('table.insert', function()

  T.it('appends after the last base-0 element', function()
    local t = {1, 2, 3}
    table.insert(t, 4)
    T.arrayeq(t, {1, 2, 3, 4}, 't')
    T.eq(#t, 4, '#t')
  end)

  T.it('inserts at a 0-based position', function()
    local t = {1, 2, 3}
    table.insert(t, 0, 0)
    T.arrayeq(t, {0, 1, 2, 3}, 'insert at 0')
    local u = {1, 2, 3}
    table.insert(u, 1, 99)
    T.arrayeq(u, {1, 99, 2, 3}, 'insert at 1')
  end)

  T.it('inserting at #t is an append', function()
    local t = {1, 2, 3}
    table.insert(t, #t, 4)
    T.arrayeq(t, {1, 2, 3, 4}, 'insert at #t')
  end)

  T.it('position out of bounds', function()
    T.err(function() table.insert({1, 2, 3}, -1, 0) end,
          'position out of bounds', 'negative position')
    T.err(function() table.insert({1, 2, 3}, 4, 0) end,
          'position out of bounds', 'position past the end')
  end)
end)


T.describe('table.remove', function()

  T.it('removes the last element by default', function()
    local t = {1, 2, 3}
    local v = table.remove(t)
    T.eq(v, 3, 'returned value')
    T.arrayeq(t, {1, 2}, 'rest')
    T.eq(#t, 2, '#t')
  end)

  T.it('removes at a 0-based position', function()
    local t = {1, 2, 3}
    local v = table.remove(t, 0)
    T.eq(v, 1, 'removed value')
    T.arrayeq(t, {2, 3}, 'rest')
  end)

  T.it('removes in the middle', function()
    local t = {1, 2, 3, 4}
    T.eq(table.remove(t, 1), 2, 'removed value')
    T.arrayeq(t, {1, 3, 4}, 'rest')
  end)

  T.it('removing the last element explicitly', function()
    local t = {1, 2, 3}
    T.eq(table.remove(t, #t - 1), 3, 'removed value')
    T.arrayeq(t, {1, 2}, 'rest')
  end)

  T.it('removing the only element empties the table', function()
    local t = {42}
    T.eq(table.remove(t), 42, 'value')
    T.eq(#t, 0, '#t after')
    T.eq(next(t), nil, 'no keys left')
  end)

  T.it('the #t + 1 border case is kept, as in stock Lua', function()
    -- stock Lua accepts 'pos == #t + 1' in table.remove; the base-0 spelling
    -- of that border is 'pos == #t'. It removes nothing and returns nil.
    local t = {1, 2, 3}
    local v = table.remove(t, #t)
    T.eq(v, nil, 'removed value')
    T.arrayeq(t, {1, 2, 3}, 'table unchanged')
  end)

  T.it('out of bounds positions raise', function()
    T.err(function() table.remove({1, 2, 3}, -1) end,
          'position out of bounds', 'negative')
    T.err(function() table.remove({1, 2, 3}, 4) end,
          'position out of bounds', 'past the #t + 1 border')
  end)
end)


T.describe('table.concat', function()

  T.it('concatenates the whole base-0 array', function()
    T.eq(table.concat({1, 2, 3}), '123', 'no separator')
    T.eq(table.concat({1, 2, 3}, '-'), '1-2-3', 'with separator')
    T.eq(table.concat({'a', 'b'}, ', '), 'a, b', 'strings')
  end)

  T.it('concatenates a half-open range', function()
    local t = {1, 2, 3, 4}
    T.eq(table.concat(t, '-', 1, 3), '2-3', 'range [1,3)')
    T.eq(table.concat(t, '-', 0, 2), '1-2', 'range [0,2)')
    T.eq(table.concat(t, '-', 0, 0), '', 'empty range')
    T.eq(table.concat(t, '-', 2, 2), '', 'empty range at 2')
  end)

  T.it('empty table', function()
    T.eq(table.concat({}), '', 'no elements')
    T.eq(table.concat({}, ','), '', 'no elements with a separator')
  end)

  T.it('separators are not repeated at the ends', function()
    T.eq(table.concat({1, 2, 3}, ','), '1,2,3', 'exactly two separators')
  end)
end)


T.describe('table.move', function()

  T.it('moves a half-open range with 0-based positions', function()
    local a = {1, 2, 3, 4, 5}
    table.move(a, 0, 3, 1)
    T.arrayeq(a, {1, 1, 2, 3, 5}, 'a')
  end)

  T.it('moves to another table', function()
    local a = {10, 20, 30}
    local b = {}
    table.move(a, 0, 3, 0, b)
    T.arrayeq(b, {10, 20, 30}, 'b')
  end)

  T.it('an empty source range moves nothing', function()
    local a = {1, 2, 3}
    table.move(a, 1, 1, 0, a)
    T.arrayeq(a, {1, 2, 3}, 'unchanged')
  end)
end)


T.describe('table.pack / table.unpack', function()

  T.it('pack puts the first value in [0]', function()
    local t = table.pack(1, 2, 3)
    T.eq(t[0], 1, 't[0]')
    T.eq(t[1], 2, 't[1]')
    T.eq(t[2], 3, 't[2]')
    T.eq(t.n, 3, 't.n')
    T.eq(#t, 3, '#t')
  end)

  T.it('pack with nils preserves t.n', function()
    local t = table.pack(1, nil, 3)
    T.eq(t.n, 3, 't.n')
    T.eq(t[0], 1, 't[0]')
    T.eq(t[1], nil, 't[1]')
    T.eq(t[2], 3, 't[2]')
  end)

  T.it('unpack over a whole base-0 array', function()
    local a, b, c = table.unpack({7, 8, 9})
    T.eq(a, 7, 'a')
    T.eq(b, 8, 'b')
    T.eq(c, 9, 'c')
    T.eq(select('#', table.unpack({7, 8, 9})), 3, 'three results')
  end)

  T.it('unpack over a half-open range', function()
    local a, b = table.unpack({7, 8, 9}, 0, 2)
    T.eq(a, 7, 'a')
    T.eq(b, 8, 'b')
    T.eq(select('#', table.unpack({7, 8, 9}, 0, 2)), 2, 'two results')
    T.eq(select('#', table.unpack({7, 8, 9}, 1, 3)), 2, 'range [1,3)')
  end)

  T.it('unpack of an empty range', function()
    T.eq(select('#', table.unpack({1, 2, 3}, 2, 2)), 0, 'empty range')
  end)
end)


T.describe('table.sort', function()

  T.it('sorts a base-0 array ascending', function()
    local t = {5, 3, 1, 4, 2}
    table.sort(t)
    T.arrayeq(t, {1, 2, 3, 4, 5}, 'sorted')
    T.eq(#t, 5, '#t unchanged')
  end)

  T.it('sorts with a comparator', function()
    local t = {5, 3, 1, 4, 2}
    table.sort(t, function(a, b) return a > b end)
    T.arrayeq(t, {5, 4, 3, 2, 1}, 'descending')
  end)

  T.it('sorts every element including [0]', function()
    local t = {3, 1, 2}
    t[#t] = 9            -- append (base-0 idiom): now 4 elements
    T.eq(#t, 4, '#t before the sort')
    table.sort(t)
    T.arrayeq(t, {1, 2, 3, 9}, 't[0] is part of the sorted range')
  end)

  T.it('sorts a single-element and an empty array', function()
    local one = {7}
    table.sort(one)
    T.arrayeq(one, {7}, 'single element')
    local none = {}
    table.sort(none)
    T.eq(#none, 0, 'empty')
  end)

  T.it('sorts a long array', function()
    local t = {}
    for i = 0, 199 do t[i] = (i * 7919) % 200 end
    table.sort(t)
    for i = 1, 199 do
      if t[i - 1] > t[i] then
        error(('not sorted at %d: %s > %s'):format(i, tostring(t[i-1]), tostring(t[i])), 0)
      end
    end
    T.eq(#t, 200, '#t')
  end)
end)
