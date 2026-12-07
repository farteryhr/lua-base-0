-- test_base0/t_utf8.lua -- the utf8 library, whose positions follow the base-0
-- conventions.
--
-- Strings are built with explicit byte escapes so that the file's own encoding
-- can never influence the byte offsets under test.
--
-- 'H' is 'h' followed by U+00E9, then "llo":  6 bytes, 5 characters.
--   byte 0     : 'h'
--   bytes 1, 2 : U+00E9
--   byte 3     : 'l'
--   byte 4     : 'l'
--   byte 5     : 'o'

local H = 'h\195\169llo'

T.describe('utf8.len', function()

  T.it('counts characters of a well-formed string', function()
    T.eq(utf8.len('hello'), 5, 'ascii')
    T.eq(utf8.len(H), 5, 'with an accented character')
    T.eq(utf8.len(''), 0, 'empty')
    T.eq(#H, 6, 'byte length of H')
  end)

  T.it('range arguments are half-open and 0-based', function()
    -- characters *starting* in [i, j)
    T.eq(utf8.len(H, 0, 1), 1, 'range [0,1): just the h')
    T.eq(utf8.len(H, 0, 2), 2, 'range [0,2): h and the start of e-acute')
    T.eq(utf8.len(H, 0, 3), 2, 'range [0,3): h and e-acute')
    T.eq(utf8.len(H, 0, 4), 3, 'range [0,4): adds the first l')
    T.eq(utf8.len(H, 0, 6), 5, 'range [0,6): the whole string')
    T.eq(utf8.len(H, 1, 3), 1, 'range [1,3): only e-acute')
    T.eq(utf8.len(H, 0, 0), 0, 'empty range')
  end)

  T.it('default range is the whole string', function()
    T.eq(utf8.len(H), 5, 'no arguments')
    T.eq(utf8.len(H, 3), 3, 'from byte 3 to the end')
  end)

  T.it('negative positions count from the end', function()
    T.eq(utf8.len(H, -3, -1), 2, 'range [3,5): the two l')
    T.eq(utf8.len(H, -1, 6), 1, 'the last o')
  end)

  T.it('returns nil plus the position of an invalid sequence', function()
    local bad = 'h\255ello'
    local n, pos = utf8.len(bad)
    T.eq(n, nil, 'length')
    T.eq(pos, 1, '0-based position of the invalid byte')
  end)
end)


T.describe('utf8.codepoint', function()

  T.it('default range is the single character at [0]', function()
    T.eq(utf8.codepoint(H), 104, 'the first codepoint only')
    T.eq(select('#', utf8.codepoint(H)), 1, 'one result')
    T.eq(utf8.codepoint('abc'), 97, 'a')
  end)

  T.it('explicit half-open ranges', function()
    local a = utf8.codepoint(H, 0, 1)
    T.eq(a, 104, '[0,1) is h')
    local b, c = utf8.codepoint(H, 1, 3)
    T.eq(b, 233, '[1,3) is e-acute')
    T.eq(c, nil, 'one character only')
    local d, e, f = utf8.codepoint(H, 0, 4)
    T.eq(d, 104, 'h')
    T.eq(e, 233, 'e-acute')
    T.eq(f, 108, 'first l')
    local all = select('#', utf8.codepoint(H, 0, 6))
    T.eq(all, 5, 'five codepoints in the whole string')
  end)

  T.it('out of range', function()
    -- 5.5 reports "out of bounds" where 5.4 said "out of range"
    T.err(function() utf8.codepoint('abc', 4) end, 'out of bounds',
          'start past the end')
    T.err(function() utf8.codepoint('abc', 0, 4) end, 'out of bounds',
          'end past the end')
  end)
end)


T.describe('utf8.char', function()

  T.it('builds a string from codepoints', function()
    T.eq(utf8.char(104, 233, 108, 108, 111), H, 'five codepoints')
    T.eq(utf8.char(97), 'a', 'one codepoint')
    T.eq(#utf8.char(104, 233), 3, 'byte length')
  end)

  T.it('round-trips with codepoint', function()
    local s = utf8.char(104, 233, 108)
    local a, b, c = utf8.codepoint(s, 0, #s)
    T.eq(a, 104, 'a')
    T.eq(b, 233, 'b')
    T.eq(c, 108, 'c')
  end)
end)


T.describe('utf8.codes', function()

  T.it('yields 0-based byte positions', function()
    local pos, cp = {}, {}
    for p, c in utf8.codes(H) do
      pos[#pos] = p
      cp[#cp] = c
    end
    T.arrayeq(pos, {0, 1, 3, 4, 5}, 'positions')
    T.arrayeq(cp, {104, 233, 108, 108, 111}, 'codepoints')
  end)

  T.it('an empty string yields nothing', function()
    local n = 0
    for _ in utf8.codes('') do n = n + 1 end
    T.eq(n, 0, 'no iterations')
  end)

  T.it('the position is a byte offset, not a character index', function()
    -- the second codepoint starts at byte 1, and the third at byte 3
    local n = 0
    for p in utf8.codes(H) do
      n = n + 1
      if n == 2 then T.eq(p, 1, 'second character at byte 1') end
      if n == 3 then T.eq(p, 3, 'third character at byte 3') end
    end
  end)
end)


T.describe('utf8.offset', function()

  T.it('offset(s, 0) is the start of the character containing i', function()
    T.eq(utf8.offset(H, 0), 0, 'offset 0 at the default position')
    T.eq(utf8.offset(H, 0, 2), 1, 'inside the two bytes of e-acute')
  end)

  T.it('positive n counts forward from 0', function()
    T.eq(utf8.offset(H, 1), 1, 'second character')
    T.eq(utf8.offset(H, 2), 3, 'third character')
    T.eq(utf8.offset(H, 3), 4, 'fourth character')
    T.eq(utf8.offset(H, 4), 5, 'fifth character')
  end)

  T.it('negative n counts backward from the end', function()
    T.eq(utf8.offset(H, -1), 5, 'last character (o)')
    T.eq(utf8.offset(H, -2), 4, 'second to last (l)')
    T.eq(utf8.offset(H, -3), 3, 'third to last (l)')
  end)

  T.it('out of range returns nil', function()
    T.eq(utf8.offset(H, 99), nil, 'too far forward')
  end)
end)


T.describe('utf8.charpattern', function()

  T.it('matches one UTF-8 character at a time', function()
    local n = 0
    for ch in H:gmatch(utf8.charpattern) do
      n = n + 1
    end
    T.eq(n, 5, 'five characters')
  end)
end)
