use NepaliDateTime::Data;
use NepaliDateTime::Dateish;
need NepaliDateTime::Date;
need NepaliDateTime::Exceptions;

my &to-devanagari := &NepaliDateTime::Data::to-devanagari;

sub _validate-time(Int:D $h, Int:D $m, Int:D $s, Int:D $us) {
    unless 0 <= $h <= 23 {
        X::NepaliDateTime::InvalidTime.new(message => "hour must be 0..23, got $h").throw;
    }
    unless 0 <= $m <= 59 {
        X::NepaliDateTime::InvalidTime.new(message => "minute must be 0..59, got $m").throw;
    }
    unless 0 <= $s <= 59 {
        X::NepaliDateTime::InvalidTime.new(message => "second must be 0..59, got $s").throw;
    }
    unless 0 <= $us <= 999_999 {
        X::NepaliDateTime::InvalidTime.new(message => "microsecond must be 0..999999, got $us").throw;
    }
}

sub _validate-tz($tz --> Str:D) {
    unless $tz.defined && $tz ~~ Str && ($tz eq 'NST' || $tz eq 'UTC') {
        X::NepaliDateTime::InvalidTimeZone.new(
            message => "time-zone must be 'NST' or 'UTC', got {$tz.defined ?? "'$tz'" !! 'Nil'}"
        ).throw;
    }
    $tz
}

sub _check-finite(Real:D $v, Str:D $who) {
    if ($v ~~ Num && ($v.isNaN || $v == Inf || $v == -Inf))
       || ($v ~~ Rational && $v.denominator == 0) {
        my Str $desc = $v ~~ Rational ?? "{$v.numerator}/0" !! $v.Str;
        X::NepaliDateTime::InvalidArgument.new(
            message => "$who requires a finite number, got $desc"
        ).throw;
    }
}

class NepaliDateTime::DateTime:ver<0.05>:auth<zef:sumankhanal> does NepaliDateTime::Dateish {
    has Int:D $.hour        = 0;
    has Int:D $.minute      = 0;
    has Int:D $.second      = 0;
    has Int:D $.microsecond = 0;
    has Str:D $.time-zone   = 'NST';

    submethod TWEAK(:$year, :$month, :$day) {
        validate-bs-ymd($year, $month, $day);
        _validate-time($!hour, $!minute, $!second, $!microsecond);
        _validate-tz($!time-zone);
    }

    multi method new(
        Int:D $year, Int:D $month, Int:D $day,
        Int:D $hour = 0, Int:D $minute = 0, Int:D $second = 0, Int:D $microsecond = 0,
        Str:D :$time-zone = 'NST'
        --> NepaliDateTime::DateTime:D
    ) {
        self.bless(:$year, :$month, :$day, :$hour, :$minute, :$second, :$microsecond, :$time-zone)
    }

    multi method new(
        Int:D :$year!, Int:D :$month!, Int:D :$day!,
        Int:D :$hour = 0, Int:D :$minute = 0, Int:D :$second = 0, Int:D :$microsecond = 0,
        Str:D :$time-zone = 'NST'
        --> NepaliDateTime::DateTime:D
    ) {
        self.bless(:$year, :$month, :$day, :$hour, :$minute, :$second, :$microsecond, :$time-zone)
    }

    multi method new(DateTime:D $dt, Str:D :$time-zone = 'NST' --> NepaliDateTime::DateTime:D) {
        self.from-datetime($dt, :$time-zone)
    }

    multi method new(Str:D $iso --> NepaliDateTime::DateTime:D) {
        self.from-isoformat($iso)
    }

    method from-isoformat(Str:D $iso --> NepaliDateTime::DateTime:D) {
        if $iso ~~ /^ (<[0..9]> ** 4) '-' (<[0..9]> ** 2) '-' (<[0..9]> ** 2) <[T\ ]> (<[0..9]> ** 2) ':' (<[0..9]> ** 2) ':' (<[0..9]> ** 2) [ '.' (<[0..9]> ** 1..6) ]? ( 'Z' | '+00:00' | '+0000' | '+05:45' | '+0545' )? $/ {
            my Int $y  = +$0;
            my Int $mo = +$1;
            my Int $d  = +$2;
            my Int $h  = +$3;
            my Int $mi = +$4;
            my Int $s  = +$5;
            my Int $us = $6 ?? +($6.Str ~ ('0' x (6 - $6.Str.chars))) !! 0;
            my Str $tz = do given ($7 ?? $7.Str !! '') {
                when '' | '+05:45' | '+0545' { 'NST' }
                when 'Z' | '+00:00' | '+0000' { 'UTC' }
            };
            return self.bless(:year($y), :month($mo), :day($d), :hour($h), :minute($mi), :second($s), :microsecond($us), :time-zone($tz));
        }
        X::NepaliDateTime::ParseError.new(
            message => "Invalid ISO 8601 BS datetime string '$iso'"
        ).throw;
    }

    # --- Class constructors ---

    method now(--> NepaliDateTime::DateTime:D) {
        self.from-timestamp(now.to-posix[0])
    }

    method utcnow(--> NepaliDateTime::DateTime:D) {
        self.from-timestamp(now.to-posix[0], :utc)
    }

    method from-timestamp(Real:D $epoch, Bool :$utc, :$time-zone --> NepaliDateTime::DateTime:D) {
        _check-finite($epoch, 'from-timestamp');
        my Str $tz;
        if $time-zone.defined || $time-zone ~~ Str {
            $tz = _validate-tz($time-zone);
            if $utc.defined {
                my Str $from-utc = $utc ?? 'UTC' !! 'NST';
                if $from-utc ne $tz {
                    X::NepaliDateTime::InvalidArgument.new(
                        message => "from-timestamp: conflicting options :utc($utc) and :time-zone('$tz')"
                    ).throw;
                }
            }
        } elsif $time-zone !=== Any {
            # Explicit :time-zone(Nil) or invalid type
            _validate-tz($time-zone);
        } else {
            $tz = ($utc ?? 'UTC' !! 'NST');
        }

        my Int $offset = $tz eq 'UTC' ?? 0 !! NEPAL-UTC-OFFSET;
        my Int $int-epoch = $epoch.floor;
        my Int $us = (($epoch - $int-epoch) * 1_000_000 + 1/2).floor;
        if $us >= 1_000_000 {
            $int-epoch += 1;
            $us -= 1_000_000;
        }
        my ($ad-y, $ad-m, $ad-d, $h, $min, $s) = epoch-to-ad-hms($int-epoch + $offset);
        my $bs = NepaliDateTime::Date.from-ad($ad-y, $ad-m, $ad-d);
        self.new($bs.year, $bs.month, $bs.day, $h, $min, $s, $us, :time-zone($tz))
    }

    method from-datetime(DateTime:D $dt, Str:D :$time-zone = 'NST' --> NepaliDateTime::DateTime:D) {
        _validate-tz($time-zone);
        self.from-timestamp($dt.Instant.to-posix[0], :$time-zone)
    }

    method from-instant(Instant:D $inst, Str:D :$time-zone = 'NST' --> NepaliDateTime::DateTime:D) {
        _validate-tz($time-zone);
        self.from-timestamp($inst.to-posix[0], :$time-zone)
    }

    method from-ad-datetime(
        Int:D $y, Int:D $m, Int:D $d,
        Int:D $h = 0, Int:D $min = 0, Int:D $s = 0, Int:D $us = 0,
        Str:D :$time-zone = 'NST'
        --> NepaliDateTime::DateTime:D
    ) {
        my $bs = NepaliDateTime::Date.from-ad($y, $m, $d);
        self.new($bs.year, $bs.month, $bs.day, $h, $min, $s, $us, :$time-zone)
    }

    multi method combine(
        NepaliDateTime::Date:D $date,
        Int:D $hour = 0, Int:D $minute = 0, Int:D $second = 0, Int:D $microsecond = 0,
        Str:D :$time-zone = 'NST'
        --> NepaliDateTime::DateTime:D
    ) {
        self.new($date.year, $date.month, $date.day, $hour, $minute, $second, $microsecond, :$time-zone)
    }

    multi method combine(
        NepaliDateTime::DateTime:D $dt,
        Int :$hour = $dt.hour, Int :$minute = $dt.minute,
        Int :$second = $dt.second, Int :$microsecond = $dt.microsecond,
        Str :$time-zone = $dt.time-zone
        --> NepaliDateTime::DateTime:D
    ) {
        self.new($dt.year, $dt.month, $dt.day, $hour, $minute, $second, $microsecond, :$time-zone)
    }

    method strptime(Str:D $str, Str:D $fmt --> NepaliDateTime::DateTime:D) {
        my %p  = do-strptime($str, $fmt);
        my Int $y  = %p<Y> // MINYEAR;
        my Int $m  = %p<m> // X::NepaliDateTime::ParseError.new(
            message => "strptime: month not found in '$str' with format '$fmt'"
        ).throw;
        my Int $d  = %p<d> // X::NepaliDateTime::ParseError.new(
            message => "strptime: day not found in '$str' with format '$fmt'"
        ).throw;
        my Int $h  = %p<H> // 0;
        my Int $mi = %p<M> // 0;
        my Int $s  = %p<S> // 0;
        my Int $us = 0;
        if %p<f>:exists {
            my Str $fs = %p<f>;
            $fs ~= '0' x (6 - $fs.chars);
            $us = $fs.Int;
        }
        my Str $tz = %p<zone> // 'NST';
        self.new($y, $m, $d, $h, $mi, $s, $us, :time-zone($tz))
    }

    method min(--> NepaliDateTime::DateTime:D) {
        self.new(MINYEAR, 1, 1, 0, 0, 0, 0, :time-zone('NST'))
    }

    method max(--> NepaliDateTime::DateTime:D) {
        self.new(MAXYEAR, 12, %DAYS-IN-MONTH{MAXYEAR}[12], 23, 59, 59, 999_999, :time-zone('NST'))
    }

    # --- Date & time accessors ---

    method date(--> NepaliDateTime::Date:D) {
        NepaliDateTime::Date.new($.year, $.month, $.day)
    }

    method time-string(--> Str:D) {
        my Str $s = sprintf '%02d:%02d:%02d', $.hour, $.minute, $.second;
        $s ~= sprintf '.%06d', $.microsecond if $.microsecond;
        $s
    }

    # --- Time zone methods ---

    method utcoffset(--> Int:D) {
        $.time-zone eq 'UTC' ?? 0 !! NEPAL-UTC-OFFSET
    }

    method utcoffset-string(--> Str:D) {
        $.time-zone eq 'UTC' ?? '+00:00' !! '+05:45'
    }

    method tzname(--> Str:D) { $.time-zone }
    method is-utc(--> Bool:D) { $.time-zone eq 'UTC' }

    # Immutable zone conversion preserving the exact instant (like Raku DateTime.in-timezone)
    method in-timezone(Str:D $tz --> NepaliDateTime::DateTime:D) {
        _validate-tz($tz);
        return self if $tz eq $.time-zone;
        my Int $new-off = $tz eq 'UTC' ?? 0 !! NEPAL-UTC-OFFSET;
        my $shifted = self.add-seconds($new-off - self.utcoffset);
        $shifted.replace(:time-zone($tz))
    }

    method utc(--> NepaliDateTime::DateTime:D) { self.in-timezone('UTC') }
    method nst(--> NepaliDateTime::DateTime:D) { self.in-timezone('NST') }

    # --- Native Raku & AD conversions ---

    method to-ad-datetime(--> List:D) {
        my ($y, $m, $d) = self.to-ad;
        ($y, $m, $d, $.hour, $.minute, $.second, $.microsecond)
    }

    method DateTime(--> DateTime:D) {
        my ($y, $m, $d) = self.to-ad;
        my Real $sec = $.microsecond ?? ($.second + $.microsecond / 1_000_000) !! $.second;
        DateTime.new(
            year     => $y,
            month    => $m,
            day      => $d,
            hour     => $.hour,
            minute   => $.minute,
            second   => $sec,
            timezone => self.utcoffset,
        )
    }

    method Instant(--> Instant:D) {
        self.DateTime.Instant
    }

    method to-timestamp(--> Rat:D) {
        my ($y, $m, $d) = self.to-ad;
        my Int $days = ad-to-jdn($y, $m, $d) - UNIX-JDN;
        my Int $secs = $days * 86400
                     + $.hour   * 3600
                     + $.minute * 60
                     + $.second
                     - self.utcoffset;
        $secs + ($.microsecond / 1_000_000)
    }

    # Instant-based total seconds (exact integer + microsecond key)
    method _total-secs(--> Int:D) {
        self.to-ordinal * 86400
            + $.hour   * 3600
            + $.minute * 60
            + $.second
            - self.utcoffset
    }

    # --- Arithmetic (all immutable, preserving time-zone) ---

    method add-seconds(Real:D $n --> NepaliDateTime::DateTime:D) {
        _check-finite($n, 'add-seconds');
        my Int $n-int    = $n.floor;
        my Int $frac-us  = (($n - $n-int) * 1_000_000 + 1/2).floor;
        my Int $total-us = $.microsecond + $frac-us;
        $n-int          += $total-us div 1_000_000;
        my Int $new-us   = $total-us mod 1_000_000;

        my Int $total-s   = $.second + $n-int;
        my Int $carry-min = $total-s div 60;
        my Int $new-s     = $total-s mod 60;

        my Int $total-min = $.minute + $carry-min;
        my Int $carry-hr  = $total-min div 60;
        my Int $new-min   = $total-min mod 60;

        my Int $total-hr  = $.hour + $carry-hr;
        my Int $carry-day = $total-hr div 24;
        my Int $new-hr    = $total-hr mod 24;

        my $new-date = self.date.add-days($carry-day);
        self.new($new-date.year, $new-date.month, $new-date.day,
                 $new-hr, $new-min, $new-s, $new-us, :time-zone($.time-zone))
    }

    method add-minutes(Real:D $n --> NepaliDateTime::DateTime:D) {
        _check-finite($n, 'add-minutes');
        self.add-seconds($n * 60)
    }

    method add-hours(Real:D $n --> NepaliDateTime::DateTime:D) {
        _check-finite($n, 'add-hours');
        self.add-seconds($n * 3600)
    }

    method add-days(Int:D $n --> NepaliDateTime::DateTime:D) {
        my $new-date = self.date.add-days($n);
        self.new($new-date.year, $new-date.month, $new-date.day,
                 $.hour, $.minute, $.second, $.microsecond, :time-zone($.time-zone))
    }

    method add-months(Int:D $n --> NepaliDateTime::DateTime:D) {
        my ($ny, $nm, $nd) = self._add-month-target($n);
        self.new($ny, $nm, $nd, $.hour, $.minute, $.second, $.microsecond, :time-zone($.time-zone))
    }

    method add-years(Int:D $n --> NepaliDateTime::DateTime:D) {
        self.add-months($n * 12)
    }

    method replace(
        Int :$year        = $.year,
        Int :$month       = $.month,
        Int :$day         = $.day,
        Int :$hour        = $.hour,
        Int :$minute      = $.minute,
        Int :$second      = $.second,
        Int :$microsecond = $.microsecond,
        Str :$time-zone   = $.time-zone,
        --> NepaliDateTime::DateTime:D
    ) {
        self.new($year, $month, $day, $hour, $minute, $second, $microsecond, :$time-zone)
    }

    # --- Value identity & formatting ---

    multi method WHICH(NepaliDateTime::DateTime:D: --> ValueObjAt:D) {
        ValueObjAt.new("{self.^name}|{$.year}|{$.month}|{$.day}|{$.hour}|{$.minute}|{$.second}|{$.microsecond}|{$.time-zone}")
    }

    method isoformat(Str:D $sep = 'T' --> Str:D) {
        my Str $s = sprintf '%04d-%02d-%02d%s%02d:%02d:%02d',
            $.year, $.month, $.day, $sep, $.hour, $.minute, $.second;
        $s ~= sprintf '.%06d', $.microsecond if $.microsecond;
        $s ~ self.utcoffset-string
    }

    method Str(--> Str:D)  { self.DEFINITE ?? self.isoformat !! self.^name }
    method gist(--> Str:D) { self.DEFINITE ?? "{self.isoformat} (BS {$.time-zone})" !! "({self.^name})" }
    method raku(--> Str:D) {
        self.DEFINITE
            ?? "{self.^name}.new($.year, $.month, $.day, $.hour, $.minute, $.second, $.microsecond, :time-zone('{$.time-zone}'))"
            !! self.^name
    }

    method ctime(--> Str:D) {
        sprintf '%s %s %2d %02d:%02d:%02d %04d',
            @WDAY-ABBR[self.weekday], @MONTH-ABBR[$.month], $.day,
            $.hour, $.minute, $.second, $.year
    }

    method format-devanagari(--> Str:D) {
        my Str $dp = self.date.format-devanagari;
        my Str $h  = to-devanagari(sprintf '%02d', $.hour);
        my Str $m  = to-devanagari(sprintf '%02d', $.minute);
        my Str $s  = to-devanagari(sprintf '%02d', $.second);
        "$dp $h:$m:$s"
    }
}

# --- Instant-based operators for NepaliDateTime::DateTime ---

multi sub infix:<+>(NepaliDateTime::DateTime:D $dt, Int:D $days --> NepaliDateTime::DateTime:D) is export {
    $dt.add-days($days)
}
multi sub infix:<+>(Int:D $days, NepaliDateTime::DateTime:D $dt --> NepaliDateTime::DateTime:D) is export {
    $dt.add-days($days)
}

multi sub infix:<->(NepaliDateTime::DateTime:D $dt, Int:D $days --> NepaliDateTime::DateTime:D) is export {
    $dt.add-days(-$days)
}
multi sub infix:<->(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Rat:D) is export {
    ($a._total-secs - $b._total-secs) + (($a.microsecond - $b.microsecond) / 1_000_000)
}

sub _dt-cmp(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) {
    $a._total-secs <=> $b._total-secs || $a.microsecond <=> $b.microsecond
}

multi sub infix:<cmp>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) is export { _dt-cmp($a, $b) }
multi sub infix:['<=>'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) is export { _dt-cmp($a, $b) }
multi sub infix:<==>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D)  is export { _dt-cmp($a, $b) == Same }
multi sub infix:<!=>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D)  is export { _dt-cmp($a, $b) != Same }
multi sub infix:['<'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D)   is export { _dt-cmp($a, $b) == Less }
multi sub infix:['<='](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D)  is export { _dt-cmp($a, $b) != More }
multi sub infix:['>'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D)   is export { _dt-cmp($a, $b) == More }
multi sub infix:['>='](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) != Less }

# --- Explicit symmetric rejection of mixed Date / DateTime comparisons & subtraction ---

sub _reject-mixed(Str:D $op) {
    X::NepaliDateTime::TypeMismatch.new(
        message => "Cannot apply '$op' between NepaliDateTime::Date and NepaliDateTime::DateTime"
    ).throw;
}

multi sub infix:<->(NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('-') }
multi sub infix:<->(NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('-') }
multi sub infix:<==>(NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('==') }
multi sub infix:<==>(NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('==') }
multi sub infix:<!=>(NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('!=') }
multi sub infix:<!=>(NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('!=') }
multi sub infix:<cmp>(NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('cmp') }
multi sub infix:<cmp>(NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('cmp') }
multi sub infix:['<=>'](NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('<=>') }
multi sub infix:['<=>'](NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('<=>') }
multi sub infix:['<'](NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('<') }
multi sub infix:['<'](NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('<') }
multi sub infix:['<='](NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('<=') }
multi sub infix:['<='](NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('<=') }
multi sub infix:['>'](NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('>') }
multi sub infix:['>'](NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('>') }
multi sub infix:['>='](NepaliDateTime::Date:D,     NepaliDateTime::DateTime:D) is export { _reject-mixed('>=') }
multi sub infix:['>='](NepaliDateTime::DateTime:D, NepaliDateTime::Date:D)     is export { _reject-mixed('>=') }
