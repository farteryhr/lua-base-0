-- test_base0/t_string.lua -- string library: sub/byte/find/match/gmatch/
-- gsub/unpack positions.

T.describe('string.sub', function()

  T.it('positions are 0-based and the interval is half-open', function()
    T.eq(string.sub('abcdef', 0, 3), 'abc', "sub(0,3)")
    T.eq(string.sub('abcdef', 2, 4), 'cd', "sub(2,4)")
    T.eq(string.sub('abcdef', 0, 1), 'a', "sub(0,1)")
  end)

  T.it('stock 5.3.4 sub(0,3) would be "abcd"', function()
    T.neq(string.sub('abcdef', 0, 3), 'abcd', "sub(0,3) must not be 4 chars")
    T.eq(#string.sub('abcdef', 0, 3), 3, 'length of sub(0,3)')
  end)

  T.it('negative indices count back from the end', function()
    T.eq(string.sub('abcdef', -3), 'def', "sub(-3)")
    T.eq(string.sub('abcdef', -3, -1), 'de', "sub(-3,-1)")
    T.eq(string.sub('abcdef', 0, -1), 'abcde', "sub(0,-1)")
  end)

  T.it('default start is 0, default end is #s', function()
    T.eq(string.sub('abcdef', 0), 'abcdef', 'sub(0)')
    T.eq(string.sub('abcdef', 0, 6), 'abcdef', 'sub(0,6)')
  end)

  T.it('empty intervals', function()
    T.eq(string.sub('abcdef', 3, 3), '', 'sub(3,3)')
    T.eq(string.sub('abcdef', 4, 2), '', 'sub(4,2)')
    T.eq(string.sub('abc', 10), '', 'sub past the end')
  end)
end)


T.describe('string.byte', function()

  T.it('byte() starts at 0', function()
    local a, b = string.byte('abc')
    T.eq(a, 97, 'first byte')
    T.eq(b, nil, 'byte() returns only one value')
  end)

  T.it('byte with an explicit 0-based range', function()
    local a, b, c = string.byte('abc', 0, 3)
    T.eq(a, 97, 'byte[0]')
    T.eq(b, 98, 'byte[1]')
    T.eq(c, 99, 'byte[2]')
    local n = select('#', string.byte('abc', 0, 3))
    T.eq(n, 3, 'number of values from byte(0,3)')
  end)

  T.it('byte with a single position', function()
    T.eq(string.byte('abc', 0), 97, 'byte(0)')
    T.eq(string.byte('abc', 2), 99, 'byte(2)')
    T.eq(string.byte('abc', -1), 99, 'byte(-1)')
  end)

  T.it('byte interval default end is posi+1', function()
    local a = string.byte('abc', 1)
    T.eq(a, 98, 'byte(1) is the second character')
    T.eq(select('#', string.byte('abc', 1)), 1, 'byte(1) returns one value')
  end)
end)


T.describe('string.find / string.match', function()

  T.it('find returns 0-based half-open positions', function()
    local a, b = string.find('hello', 'll')
    T.eq(a, 2, 'match start')
    T.eq(b, 4, 'one past the match end')
    T.eq(string.sub('hello', a, b), 'll', 'sub with the returned range')
  end)

  T.it('find at the very beginning', function()
    local a, b = string.find('hello', 'he')
    T.eq(a, 0, 'start')
    T.eq(b, 2, 'end')
  end)

  T.it('find with a 0-based init', function()
    T.eq(string.find('hello', 'l'), 2, 'first l')
    T.eq(string.find('hello', 'l', 3), 3, 'second l')
    T.eq(string.find('hello', 'l', 4), nil, 'no l from 4 on')
    T.eq(string.find('hello', 'h', 1), nil, 'no h from 1 on')
  end)

  T.it('find plain', function()
    local a, b = string.find('a.b', '.', 0, true)
    T.eq(a, 1, 'plain find of a dot')
    T.eq(b, 2, 'end')
  end)

  T.it('match returns the match too', function()
    T.eq(string.match('hello', 'l+'), 'll', 'greedy l+')
    T.eq(string.match('hello', '^h'), 'h', 'anchored')
    T.eq(string.match('hello', 'o$'), 'o', 'anchored at the end')
  end)

  T.it('captures', function()
    local a, b = string.match('key=value', '(%w+)=(%w+)')
    T.eq(a, 'key', 'first capture')
    T.eq(b, 'value', 'second capture')
  end)
end)


T.describe('string.gmatch', function()

  T.it('iterates in order', function()
    local out = {}
    for w in string.gmatch('the quick brown fox', '%a+') do
      out[#out] = w
    end
    T.arrayeq(out, {'the', 'quick', 'brown', 'fox'}, 'words')
  end)

  T.it('position captures are 0-based', function()
    local out = {}
    for p in string.gmatch('abc', '()') do
      out[#out] = p
    end
    T.arrayeq(out, {0, 1, 2, 3}, 'every position (including one past the end)')
  end)
end)


T.describe('string.gsub / string.rep', function()

  T.it('gsub replaces every match and reports the count', function()
    local s, n = string.gsub('abc', '%a', 'x')
    T.eq(s, 'xxx', 'result')
    T.eq(n, 3, 'count')
  end)

  T.it('gsub with captures', function()
    local s, n = string.gsub('abc', '(%a)', '%1%1')
    T.eq(s, 'aabbcc', 'result')
    T.eq(n, 3, 'count')
  end)

  T.it('gsub with a position capture is 0-based', function()
    local s = string.gsub('abc', '()', '<%1>')
    T.eq(s, '<0>a<1>b<2>c<3>', 'positions')
  end)

  T.it('rep', function()
    T.eq(string.rep('ab', 2), 'abab', 'rep')
    T.eq(string.rep('x', 0), '', 'rep 0')
  end)
end)


T.describe('string.pack / string.unpack', function()

  T.it('unpack reports the next position 0-based', function()
    local data = string.pack('i4i4', 7, 8)
    T.eq(#data, 8, '#data')
    local v, pos = string.unpack('i4', data)
    T.eq(v, 7, 'first value')
    T.eq(pos, 4, 'next position after one i4')
    local v2, pos2 = string.unpack('i4', data, 4)
    T.eq(v2, 8, 'second value')
    T.eq(pos2, 8, 'next position after the second i4')
  end)

  T.it('unpack from position 0 explicitly', function()
    local data = string.pack('i4', 42)
    local v, pos = string.unpack('i4', data, 0)
    T.eq(v, 42, 'value')
    T.eq(pos, 4, 'next position')
  end)

  T.it('unpack of several values', function()
    local a, b, pos = string.unpack('i4i4', string.pack('i4i4', 7, 8))
    T.eq(a, 7, 'a')
    T.eq(b, 8, 'b')
    T.eq(pos, 8, 'position')
  end)
end)
