-- test_base0/t_os.lua -- os.date / os.time: month, wday and yday are 0-based.

T.describe('os.date("*t")', function()

  T.it('month is 0-based', function()
    -- 2020-01-15 12:00:00 UTC
    local t = os.date('!*t', 1579089600)
    T.eq(t.year, 2020, 'year')
    T.eq(t.month, 0, 'January is month 0')
    T.eq(t.day, 15, 'day of the month stays 1-based')
  end)

  T.it('month is 0-based for december too', function()
    -- 2020-12-15 12:00:00 UTC
    local t = os.date('!*t', 1608033600)
    T.eq(t.year, 2020, 'year')
    T.eq(t.month, 11, 'December is month 11')
  end)

  T.it('wday is 0-based', function()
    -- 2020-01-15 was a Wednesday
    local t = os.date('!*t', 1579089600)
    T.eq(t.wday, 3, 'Wednesday is wday 3 (Sunday is 0)')
    -- 2020-01-19 was a Sunday
    local sun = os.date('!*t', 1579435200)
    T.eq(sun.wday, 0, 'Sunday is wday 0')
  end)

  T.it('yday is 0-based', function()
    local jan1 = os.date('!*t', 1577836800)   -- 2020-01-01 00:00:00 UTC
    T.eq(jan1.yday, 0, 'the 1st of January is yday 0')
    local jan15 = os.date('!*t', 1579089600)
    T.eq(jan15.yday, 14, 'the 15th of January is yday 14')
    local dec31 = os.date('!*t', 1609416000)  -- 2020-12-31 12:00:00 UTC
    T.eq(dec31.yday, 365, '2020 is a leap year: Dec 31 is yday 365')
  end)

  T.it('hours, minutes, seconds stay 1-based-like (0..23 / 0..59)', function()
    local t = os.date('!*t', 1579089600)      -- 12:00:00
    T.eq(t.hour, 12, 'hour')
    T.eq(t.min, 0, 'minute')
    T.eq(t.sec, 0, 'second')
  end)
end)


T.describe('os.time', function()

  T.it('round-trips a 0-based month table', function()
    -- os.time uses the *local* calendar, so the round trip must go through
    -- os.date("*t") (not the '!' / UTC variant).
    local t = os.date('*t', 1579089600)
    T.eq(os.time(t), 1579089600, 'os.time(os.date(t)) == t')
  end)

  T.it('os.time reads month as 0-based', function()
    local t = os.date('*t', 1579089600)
    T.eq(t.month, 0, 'January is month 0')
    local again = os.date('*t', os.time(t))
    T.eq(again.month, 0, 'still January after the round-trip')
    T.eq(again.day, 15, 'still the 15th')
  end)

  T.it('yday and wday are recomputed consistently', function()
    local t = os.date('*t', 1579089600)
    local again = os.date('*t', os.time(t))
    T.eq(again.yday, t.yday, 'yday round-trips')
    T.eq(again.wday, t.wday, 'wday round-trips')
  end)
end)


T.describe('os.date with a format string', function()

  T.it('strftime itself is untouched, so %m stays 1-based', function()
    -- the *table* fields are converted; a raw strftime format is not
    local s = os.date('!%m', 1579089600)
    T.eq(s, '01', '%m is strftime month 01')
  end)
end)
