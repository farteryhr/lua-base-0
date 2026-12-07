-- test_base0/t_math.lua -- math.random's argument-count-dependent convention is
-- the only base-0-flavoured thing in the math library.

T.describe('math.random', function()

  T.it('one argument yields [0, n)', function()
    for _ = 1, 200 do
      local r = math.random(5)
      T.truthy(r >= 0 and r < 5, 'random(5) in [0,5), got ' .. tostring(r))
    end
  end)

  T.it('one argument still reaches 0', function()
    local sawzero = false
    for _ = 1, 500 do
      if math.random(2) == 0 then sawzero = true end
    end
    T.truthy(sawzero, 'random(2) must be able to return 0')
  end)

  T.it('one argument never reaches n', function()
    for _ = 1, 500 do
      T.neq(math.random(3), 3, 'random(3) must never return 3')
    end
  end)

  T.it('two arguments yield the closed range [a, b]', function()
    for _ = 1, 200 do
      local r = math.random(3, 5)
      T.truthy(r >= 3 and r <= 5, 'random(3,5) in [3,5], got ' .. tostring(r))
    end
  end)

  T.it('two equal arguments yield exactly that value', function()
    T.eq(math.random(7, 7), 7, 'random(7,7)')
  end)

  T.it('an empty interval is rejected', function()
    T.err(function() math.random(5, 3) end, 'interval is empty', 'descending')
    T.err(function() math.random(0) end, 'interval is empty', 'random(0) has no [0,0)')
  end)

  T.it('no arguments yields a float in [0,1)', function()
    for _ = 1, 100 do
      local r = math.random()
      T.truthy(r >= 0 and r < 1, 'random() in [0,1), got ' .. tostring(r))
    end
  end)
end)


T.describe('the rest of the math library is unchanged', function()

  T.it('floor/ceil/abs', function()
    T.eq(math.floor(1.7), 1, 'floor')
    T.eq(math.ceil(1.2), 2, 'ceil')
    T.eq(math.abs(-3), 3, 'abs')
  end)

  T.it('max/min', function()
    T.eq(math.max(1, 5, 3), 5, 'max')
    T.eq(math.min(1, 5, 3), 1, 'min')
  end)

  T.it('integer division and modulo keep their sign conventions', function()
    T.eq(7 // 2, 3, '7//2')
    T.eq(-7 // 2, -4, '-7//2')
    T.eq(7 % 3, 1, '7%3')
    T.eq(-7 % 3, 2, '-7%3')
  end)
end)
