use NepaliDateTime::Data;
need NepaliDateTime::Exceptions;

my &to-devanagari := &NepaliDateTime::Data::to-devanagari;

sub do-strftime($obj, Str:D $fmt --> Str:D) is export {
    my Int $hour   = $obj.^can('hour')        ?? $obj.hour        !! 0;
    my Int $minute = $obj.^can('minute')      ?? $obj.minute      !! 0;
    my Int $second = $obj.^can('second')      ?? $obj.second      !! 0;
    my Int $usec   = $obj.^can('microsecond') ?? $obj.microsecond !! 0;

    my Str $result = '';
    my Int $i = 0;
    my Int $n = $fmt.chars;
    while $i < $n {
        my Str $ch = $fmt.substr($i, 1);
        $i++;
        if $ch ne '%' {
            $result ~= $ch;
            next;
        }
        if $i >= $n {
            $result ~= '%';
            last;
        }
        $ch = $fmt.substr($i, 1);
        $i++;
        $result ~= do given $ch {
            when '%' { '%' }
            when 'a' { @WDAY-ABBR[$obj.weekday] }
            when 'A' { @WDAY-FULL[$obj.weekday] }
            when 'G' { @WDAY-NP[$obj.weekday] }
            when 'w' { $obj.weekday.Str }
            when 'd' { sprintf '%02d', $obj.day }
            when 'D' { to-devanagari(sprintf '%02d', $obj.day) }
            when 'b' { @MONTH-ABBR[$obj.month] }
            when 'B' { @MONTH-FULL[$obj.month] }
            when 'N' { @MONTH-NP[$obj.month] }
            when 'm' { sprintf '%02d', $obj.month }
            when 'n' { to-devanagari(sprintf '%02d', $obj.month) }
            when 'y' { sprintf '%02d', $obj.year mod 100 }
            when 'Y' { sprintf '%04d', $obj.year }
            when 'k' { to-devanagari(sprintf '%02d', $obj.year mod 100) }
            when 'K' { to-devanagari($obj.year.Str) }
            when 'j' { sprintf '%03d', $obj.day-of-year }
            when 'U' { sprintf '%02d', $obj.week-of-year }
            when 'H' { sprintf '%02d', $hour }
            when 'h' { to-devanagari(sprintf '%02d', $hour) }
            when 'I' { sprintf '%02d', ($hour mod 12 || 12) }
            when 'i' { to-devanagari(sprintf '%02d', ($hour mod 12 || 12)) }
            when 'p' { $hour < 12 ?? 'AM' !! 'PM' }
            when 'M' { sprintf '%02d', $minute }
            when 'l' { to-devanagari(sprintf '%02d', $minute) }
            when 'S' { sprintf '%02d', $second }
            when 's' { to-devanagari(sprintf '%02d', $second) }
            when 'f' { sprintf '%06d', $usec }
            when 'z' {
                $obj.^can('utcoffset-string')
                    ?? $obj.utcoffset-string.subst(':', '')
                    !! ''
            }
            when 'Z' {
                $obj.^can('tzname') ?? $obj.tzname !! ''
            }
            default  { '%' ~ $ch }
        };
    }
    $result
}

sub do-strptime(Str:D $str, Str:D $fmt --> Hash:D) is export {
    my Int $si = 0;
    my Int $sn = $str.chars;
    my Int $fi = 0;
    my Int $fn = $fmt.chars;

    my %cap;
    my sub fail-parse(Str:D $msg) {
        X::NepaliDateTime::ParseError.new(
            message => "strptime: $msg (input '$str', format '$fmt')"
        ).throw;
    }

    my sub match-digits(Int:D $min, Int:D $max, Str:D $name --> Str:D) {
        my Str $rest = $str.substr($si);
        if $rest ~~ /^ (<[0..9]> ** {$min..$max}) / {
            my Str $m = ~$0;
            $si += $m.chars;
            return $m;
        }
        fail-parse("expected $name at position $si");
    }

    my sub match-one-of(@candidates, Str:D $name --> Pair:D) {
        my Str $rest = $str.substr($si);
        # Try longest matches first so prefixes don't shadow longer names
        for @candidates.sort({ -$_.key.chars }) -> $pair {
            if $rest.starts-with($pair.key) {
                $si += $pair.key.chars;
                return $pair;
            }
        }
        fail-parse("expected $name at position $si");
    }

    my @month-full-pairs = (1..12).map({ @MONTH-FULL[$_] => $_ });
    my @month-abbr-pairs = (1..12).map({ @MONTH-ABBR[$_] => $_ });
    my @month-np-pairs   = (1..12).map({ @MONTH-NP[$_]   => $_ });
    my @wday-full-pairs  = (0..6).map({ @WDAY-FULL[$_]   => $_ });
    my @wday-abbr-pairs  = (0..6).map({ @WDAY-ABBR[$_]   => $_ });
    my @wday-np-pairs    = (0..6).map({ @WDAY-NP[$_]     => $_ });

    while $fi < $fn {
        my Str $ch = $fmt.substr($fi, 1);
        $fi++;
        if $ch ne '%' {
            if $si >= $sn || $str.substr($si, 1) ne $ch {
                fail-parse("literal mismatch expecting '$ch' at position $si");
            }
            $si++;
            next;
        }
        if $fi >= $fn {
            fail-parse("dangling '%' at end of format");
        }
        $ch = $fmt.substr($fi, 1);
        $fi++;
        given $ch {
            when '%' {
                if $si >= $sn || $str.substr($si, 1) ne '%' {
                    fail-parse("expected '%%' at position $si");
                }
                $si++;
            }
            when 'Y' { %cap<Y>  = match-digits(4, 4, '4-digit year').Int }
            when 'y' {
                my Int $y2 = match-digits(2, 2, '2-digit year').Int;
                %cap<y> = $y2 <= 89 ?? $y2 + 2000 !! $y2 + 1900;
            }
            when 'm' { %cap<m>  = match-digits(1, 2, 'month').Int }
            when 'd' { %cap<d>  = match-digits(1, 2, 'day').Int }
            when 'j' { %cap<j>  = match-digits(1, 3, 'day of year').Int }
            when 'B' { %cap<m>  = match-one-of(@month-full-pairs, 'month name').value }
            when 'b' { %cap<m>  = match-one-of(@month-abbr-pairs, 'abbreviated month').value }
            when 'N' { %cap<m>  = match-one-of(@month-np-pairs,   'Nepali month name').value }
            when 'A' { match-one-of(@wday-full-pairs, 'weekday name') }
            when 'a' { match-one-of(@wday-abbr-pairs, 'abbreviated weekday') }
            when 'G' { match-one-of(@wday-np-pairs,   'Nepali weekday name') }
            when 'w' {
                my Int $w = match-digits(1, 1, 'weekday (0..6)').Int;
                fail-parse("weekday $w out of range 0..6") unless 0 <= $w <= 6;
                %cap<w> = $w;
            }
            when 'H' { %cap<H>  = match-digits(1, 2, 'hour').Int }
            when 'I' { %cap<I>  = match-digits(1, 2, '12-hour').Int }
            when 'M' { %cap<M>  = match-digits(1, 2, 'minute').Int }
            when 'S' { %cap<S>  = match-digits(1, 2, 'second').Int }
            when 'f' { %cap<f>  = match-digits(1, 6, 'microseconds') }
            when 'p' {
                my Str $rest = $str.substr($si);
                if $rest ~~ /^ (:i 'AM' | 'PM') / {
                    %cap<p> = (~$0).uc;
                    $si += 2;
                } else {
                    fail-parse("expected AM/PM at position $si");
                }
            }
            when 'z' {
                my Str $rest = $str.substr($si);
                if $rest ~~ /^ ('Z' | (<[+-]>) (<[0..9]>**2) ':'? (<[0..9]>**2)) / {
                    my Str $z = ~$0;
                    $si += $z.chars;
                    if $z eq 'Z' {
                        %cap<zone_z> = 'UTC';
                    } else {
                        my Str $sign = ~$0[0];
                        my Int $zh   = (~$0[1]).Int;
                        my Int $zm   = (~$0[2]).Int;
                        my Bool $is-utc = ($zh == 0 && $zm == 0);
                        my Bool $is-nst = ($sign eq '+' && $zh == 5 && $zm == 45);
                        unless $is-utc || $is-nst {
                            X::NepaliDateTime::InvalidTimeZone.new(
                                message => "strptime: unsupported UTC offset '$z' (only +05:45 and +00:00/Z are supported)"
                            ).throw;
                        }
                        %cap<zone_z> = $is-utc ?? 'UTC' !! 'NST';
                    }
                } else {
                    fail-parse("expected UTC offset (%z) at position $si");
                }
            }
            when 'Z' {
                my Str $rest = $str.substr($si);
                if $rest ~~ /^ ('NST' | 'UTC') / {
                    %cap<zone_Z> = ~$0;
                    $si += 3;
                } else {
                    fail-parse("expected zone name NST or UTC (%Z) at position $si");
                }
            }
            default {
                my Str $lit = '%' ~ $ch;
                unless $str.substr($si).starts-with($lit) {
                    fail-parse("expected literal '$lit' at position $si");
                }
                $si += $lit.chars;
            }
        }
    }

    if $si != $sn {
        fail-parse("unparsed trailing characters '{$str.substr($si)}'");
    }

    %cap<Y> //= %cap<y> if %cap<y>:exists;

    # Resolve %j (day-of-year 1..days-in-year) into month/day when %m/%d omitted
    if %cap<j>:exists {
        my Int $y = %cap<Y> // MINYEAR;
        if $y < MINYEAR || $y > MAXYEAR {
            X::NepaliDateTime::OutOfRange.new(
                message => "BS year $y out of supported range {MINYEAR}..{MAXYEAR}"
            ).throw;
        }
        my Int $diy = days-in-bs-year($y);
        if %cap<j> < 1 || %cap<j> > $diy {
            X::NepaliDateTime::InvalidDate.new(
                message => "strptime: day-of-year %cap<j> out of range 1..$diy for BS year $y"
            ).throw;
        }
        unless (%cap<m>:exists) && (%cap<d>:exists) {
            my Int $ord = ymd-to-ordinal($y, 1, 1) + %cap<j> - 1;
            my ($, $jm, $jd) = ordinal-to-ymd($ord);
            %cap<m> //= $jm;
            %cap<d> //= $jd;
        }
    }

    # Range-validate time fields even when called from Date.strptime
    if (%cap<H>:exists) && !(%cap<H> ~~ 0..23) {
        X::NepaliDateTime::InvalidTime.new(message => "strptime: hour %cap<H> out of range 0..23").throw;
    }
    if (%cap<M>:exists) && !(%cap<M> ~~ 0..59) {
        X::NepaliDateTime::InvalidTime.new(message => "strptime: minute %cap<M> out of range 0..59").throw;
    }
    if (%cap<S>:exists) && !(%cap<S> ~~ 0..59) {
        X::NepaliDateTime::InvalidTime.new(message => "strptime: second %cap<S> out of range 0..59").throw;
    }
    if (%cap<I>:exists) && !(%cap<I> ~~ 1..12) {
        X::NepaliDateTime::InvalidTime.new(message => "strptime: 12-hour value %cap<I> out of range 1..12").throw;
    }

    if (%cap<I>:exists) && !(%cap<H>:exists) {
        my Int $h = %cap<I>;
        if (%cap<p>:exists) && %cap<p> eq 'PM' { $h += 12 unless $h == 12 }
        elsif (%cap<p>:exists) && %cap<p> eq 'AM' { $h = 0 if $h == 12 }
        %cap<H> = $h;
    }

    if (%cap<zone_z>:exists) && (%cap<zone_Z>:exists) && %cap<zone_z> ne %cap<zone_Z> {
        X::NepaliDateTime::InvalidTimeZone.new(
            message => "strptime: conflicting time zone directives (%z gives %cap<zone_z>, %Z gives %cap<zone_Z>)"
        ).throw;
    }
    if (%cap<zone_z>:exists) || (%cap<zone_Z>:exists) {
        %cap<zone> = %cap<zone_z> // %cap<zone_Z>;
    }

    %cap
}

role NepaliDateTime::Dateish:ver<0.06>:auth<zef:sumankhanal> {
    has Int:D $.year  is required;
    has Int:D $.month is required;
    has Int:D $.day   is required;

    method to-ordinal(--> Int:D) {
        ymd-to-ordinal($.year, $.month, $.day)
    }

    method to-ad(--> List:D) {
        jdn-to-ad(REF-JDN + self.to-ordinal - 1)
    }

    method to-ad-string(--> Str:D) {
        my ($y, $m, $d) = self.to-ad;
        sprintf '%04d-%02d-%02d', $y, $m, $d
    }

    method Date(--> Date:D) {
        my ($y, $m, $d) = self.to-ad;
        Date.new($y, $m, $d)
    }

    # 0=Sunday .. 6=Saturday (BS 1975-01-01 == Saturday == 6)
    method weekday(--> Int:D) {
        (self.to-ordinal - 1 + 6) mod 7
    }

    # ISO-8601 weekday: 1=Monday .. 7=Sunday (matches Raku Date.day-of-week)
    method weekday-iso(--> Int:D) {
        my Int $w = self.weekday;
        $w == 0 ?? 7 !! $w
    }

    method day-name(--> Str:D)        { @WDAY-FULL[self.weekday] }
    method day-name-abbr(--> Str:D)   { @WDAY-ABBR[self.weekday] }
    method day-name-np(--> Str:D)     { @WDAY-NP[self.weekday] }

    method month-name(--> Str:D)      { @MONTH-FULL[$.month] }
    method month-name-abbr(--> Str:D) { @MONTH-ABBR[$.month] }
    method month-name-np(--> Str:D)   { @MONTH-NP[$.month] }

    method days-in-month(--> Int:D)   { %DAYS-IN-MONTH{$.year}[$.month] }
    method days-in-year(--> Int:D)    { days-in-bs-year($.year) }
    method day-of-year(--> Int:D)     { %CUMUL{$.year}[$.month - 1] + $.day }

    method week-of-year(--> Int:D) {
        my Int $jan1-wday = (ymd-to-ordinal($.year, 1, 1) - 1 + 6) mod 7;
        my Int $doy       = self.day-of-year;
        my Int $first-sun = (7 - $jan1-wday) mod 7 + 1;
        $doy < $first-sun ?? 0 !! (($doy - $first-sun) div 7) + 1
    }

    method quarter(--> Int:D) {
        (($.month - 1) div 3) + 1
    }

    # Nepal fiscal year runs 1 Shrawan (month 4) to last day of Asar (month 3)
    method fiscal-year(--> List:D) {
        $.month >= 4 ?? ($.year, $.year + 1) !! ($.year - 1, $.year)
    }

    method fiscal-quarter(--> Int:D) {
        my Int $fm = ($.month - 4) mod 12;
        ($fm div 3) + 1
    }

    method is-weekend(--> Bool:D) {
        self.weekday == 6
    }

    method strftime(Str:D $fmt --> Str:D)    { do-strftime(self, $fmt) }
    method strftime-np(Str:D $fmt --> Str:D) { do-strftime(self, $fmt) }

    method _add-month-target(Int:D $n --> List:D) {
        my Int $total = ($.year - MINYEAR) * 12 + ($.month - 1) + $n;
        my Int $ny    = MINYEAR + ($total div 12);
        my Int $nm    = ($total mod 12) + 1;
        if $ny < MINYEAR || $ny > MAXYEAR {
            X::NepaliDateTime::OutOfRange.new(
                message => "Resulting BS year $ny is outside supported range {MINYEAR}..{MAXYEAR}"
            ).throw;
        }
        my Int $dim = %DAYS-IN-MONTH{$ny}[$nm];
        my Int $nd  = $.day > $dim ?? $dim !! $.day;
        ($ny, $nm, $nd)
    }
}
