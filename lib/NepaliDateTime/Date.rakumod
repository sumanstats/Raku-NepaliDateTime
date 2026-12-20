use NepaliDateTime::Data;
use NepaliDateTime::Dateish;
need NepaliDateTime::Exceptions;

my &to-devanagari := &NepaliDateTime::Data::to-devanagari;

class NepaliDateTime::Date:ver<0.05>:auth<zef:sumanstats> does NepaliDateTime::Dateish {

    submethod TWEAK(:$year, :$month, :$day) {
        validate-bs-ymd($year, $month, $day);
    }

    multi method new(Int:D $year, Int:D $month, Int:D $day --> NepaliDateTime::Date:D) {
        self.bless(:$year, :$month, :$day)
    }

    multi method new(Int:D :$year!, Int:D :$month!, Int:D :$day! --> NepaliDateTime::Date:D) {
        self.bless(:$year, :$month, :$day)
    }

    multi method new(Str:D $iso --> NepaliDateTime::Date:D) {
        self.from-iso($iso)
    }

    multi method new(Date:D $ad-date --> NepaliDateTime::Date:D) {
        self.from-ad($ad-date)
    }

    # --- Class constructors ---

    method today(--> NepaliDateTime::Date:D) {
        my Int $now-nst = time + NEPAL-UTC-OFFSET;
        my ($ad-y, $ad-m, $ad-d) = epoch-to-ad-hms($now-nst);
        self.from-ad($ad-y, $ad-m, $ad-d)
    }

    multi method from-ad(Date:D $ad --> NepaliDateTime::Date:D) {
        self.from-ad($ad.year, $ad.month, $ad.day)
    }

    multi method from-ad(Int:D $y, Int:D $m, Int:D $d --> NepaliDateTime::Date:D) {
        unless (1 <= $m <= 12) && (1 <= $d <= 31) {
            X::NepaliDateTime::InvalidDate.new(message => "Invalid AD date $y-$m-$d").throw;
        }
        my Int $jdn = ad-to-jdn($y, $m, $d);
        my ($ry, $rm, $rd) = jdn-to-ad($jdn);
        unless $ry == $y && $rm == $m && $rd == $d {
            X::NepaliDateTime::InvalidDate.new(message => "Invalid AD date $y-$m-$d").throw;
        }
        my Int $ord = ($jdn - REF-JDN) + 1;
        if $ord < 1 {
            X::NepaliDateTime::OutOfRange.new(
                message => "AD date $y-$m-$d is before the supported BS range"
            ).throw;
        }
        if $ord > MAXORDINAL {
            X::NepaliDateTime::OutOfRange.new(
                message => "AD date $y-$m-$d is after the supported BS range"
            ).throw;
        }
        my ($by, $bm, $bd) = ordinal-to-ymd($ord);
        self.new($by, $bm, $bd)
    }

    method from-ordinal(Int:D $ord --> NepaliDateTime::Date:D) {
        my ($y, $m, $d) = ordinal-to-ymd($ord);
        self.new($y, $m, $d)
    }

    method from-timestamp(Real:D $epoch --> NepaliDateTime::Date:D) {
        if ($epoch ~~ Num && ($epoch.isNaN || $epoch == Inf || $epoch == -Inf))
           || ($epoch ~~ Rational && $epoch.denominator == 0) {
            my Str $desc = $epoch ~~ Rational ?? "{$epoch.numerator}/0" !! $epoch.Str;
            X::NepaliDateTime::InvalidArgument.new(
                message => "from-timestamp: epoch must be finite, got $desc"
            ).throw;
        }
        my Int $adj = $epoch.floor + NEPAL-UTC-OFFSET;
        my ($ad-y, $ad-m, $ad-d) = epoch-to-ad-hms($adj);
        self.from-ad($ad-y, $ad-m, $ad-d)
    }

    method from-iso(Str:D $iso --> NepaliDateTime::Date:D) {
        if $iso ~~ /^ (<[0..9]>**4) '-' (<[0..9]>**2) '-' (<[0..9]>**2) $/ {
            return self.new((~$0).Int, (~$1).Int, (~$2).Int);
        }
        X::NepaliDateTime::ParseError.new(
            message => "Invalid ISO BS date string '$iso' (expected YYYY-MM-DD)"
        ).throw;
    }

    method strptime(Str:D $str, Str:D $fmt --> NepaliDateTime::Date:D) {
        my %p = do-strptime($str, $fmt);
        my Int $y = %p<Y> // MINYEAR;
        my Int $m = %p<m> // X::NepaliDateTime::ParseError.new(
            message => "strptime: month not found in '$str' with format '$fmt'"
        ).throw;
        my Int $d = %p<d> // X::NepaliDateTime::ParseError.new(
            message => "strptime: day not found in '$str' with format '$fmt'"
        ).throw;
        self.new($y, $m, $d)
    }

    method min(--> NepaliDateTime::Date:D) {
        self.new(MINYEAR, 1, 1)
    }

    method max(--> NepaliDateTime::Date:D) {
        self.new(MAXYEAR, 12, %DAYS-IN-MONTH{MAXYEAR}[12])
    }

    method date-range(NepaliDateTime::Date:D $start, NepaliDateTime::Date:D $end --> Seq:D) {
        my Int $s = $start.to-ordinal;
        my Int $e = $end.to-ordinal;
        return ().Seq if $s > $e;
        ($s .. $e).map({ self.from-ordinal($_) })
    }

    method days-in-month-for(Int:D $year, Int:D $month --> Int:D) {
        if $year < MINYEAR || $year > MAXYEAR {
            X::NepaliDateTime::OutOfRange.new(
                message => "BS year $year out of supported range {MINYEAR}..{MAXYEAR}"
            ).throw;
        }
        if $month < 1 || $month > 12 {
            X::NepaliDateTime::InvalidDate.new(message => "BS month $month out of range 1..12").throw;
        }
        %DAYS-IN-MONTH{$year}[$month]
    }

    method is-valid(Int:D $year, Int:D $month, Int:D $day --> Bool:D) {
        return False if $year < MINYEAR || $year > MAXYEAR;
        return False if $month < 1 || $month > 12;
        return False if $day < 1 || $day > %DAYS-IN-MONTH{$year}[$month];
        True
    }

    # --- Timestamp (midnight NST) ---

    method to-timestamp(--> Int:D) {
        my ($y, $m, $d) = self.to-ad;
        my Int $days = ad-to-jdn($y, $m, $d) - UNIX-JDN;
        $days * 86400 - NEPAL-UTC-OFFSET
    }

    # --- Value identity & native Raku sequence support ---

    multi method WHICH(NepaliDateTime::Date:D: --> ValueObjAt:D) {
        ValueObjAt.new("{self.^name}|{$.year}|{$.month}|{$.day}")
    }

    method succ(--> NepaliDateTime::Date:D) { self.add-days(1) }
    method pred(--> NepaliDateTime::Date:D) { self.add-days(-1) }

    # --- Arithmetic & calendar navigation ---

    method add-days(Int:D $n --> NepaliDateTime::Date:D) {
        self.from-ordinal(self.to-ordinal + $n)
    }

    method add-months(Int:D $n --> NepaliDateTime::Date:D) {
        my ($ny, $nm, $nd) = self._add-month-target($n);
        self.new($ny, $nm, $nd)
    }

    method add-years(Int:D $n --> NepaliDateTime::Date:D) {
        self.add-months($n * 12)
    }

    method replace(Int :$year = $.year, Int :$month = $.month, Int :$day = $.day --> NepaliDateTime::Date:D) {
        self.new($year, $month, $day)
    }

    method month-start(--> NepaliDateTime::Date:D) {
        self.new($.year, $.month, 1)
    }

    method month-end(--> NepaliDateTime::Date:D) {
        self.new($.year, $.month, %DAYS-IN-MONTH{$.year}[$.month])
    }

    method year-start(--> NepaliDateTime::Date:D) {
        self.new($.year, 1, 1)
    }

    method year-end(--> NepaliDateTime::Date:D) {
        self.new($.year, 12, %DAYS-IN-MONTH{$.year}[12])
    }

    method fiscal-year-start(--> NepaliDateTime::Date:D) {
        my ($fy-s, $) = self.fiscal-year;
        self.new($fy-s, 4, 1)
    }

    method fiscal-year-end(--> NepaliDateTime::Date:D) {
        my ($, $fy-e) = self.fiscal-year;
        if $fy-e > MAXYEAR {
            X::NepaliDateTime::OutOfRange.new(
                message => "Fiscal year end BS $fy-e is outside supported range {MINYEAR}..{MAXYEAR}"
            ).throw;
        }
        self.new($fy-e, 3, %DAYS-IN-MONTH{$fy-e}[3])
    }

    method age-from(NepaliDateTime::Date:D $birth --> Int:D) {
        my Int $years = $.year - $birth.year;
        if $.month < $birth.month || ($.month == $birth.month && $.day < $birth.day) {
            $years--;
        }
        $years
    }

    method days-until(NepaliDateTime::Date:D $other --> Int:D) {
        $other.to-ordinal - self.to-ordinal
    }

    method days-since(NepaliDateTime::Date:D $other --> Int:D) {
        self.to-ordinal - $other.to-ordinal
    }

    method nth-weekday-of-month(Int:D $n where * >= 1, BSWeekday:D $wday) {
        my Int $first-wday = self.month-start.weekday;
        my Int $offset     = ($wday - $first-wday) mod 7;
        my Int $d          = 1 + $offset + ($n - 1) * 7;
        my Int $dim        = %DAYS-IN-MONTH{$.year}[$.month];
        return Nil if $d > $dim;
        self.new($.year, $.month, $d)
    }

    method last-weekday-of-month(BSWeekday:D $wday --> NepaliDateTime::Date:D) {
        my $last   = self.month-end;
        my Int $offset = ($last.weekday - $wday) mod 7;
        $last.add-days(-$offset)
    }

    method next-weekday(BSWeekday:D $wday --> NepaliDateTime::Date:D) {
        my Int $offset = ($wday - self.weekday) mod 7;
        self.add-days($offset)
    }

    method prev-weekday(BSWeekday:D $wday --> NepaliDateTime::Date:D) {
        my Int $offset = (self.weekday - $wday) mod 7;
        self.add-days(-$offset)
    }

    # --- Formatting ---

    method isoformat(--> Str:D) {
        sprintf '%04d-%02d-%02d', $.year, $.month, $.day
    }

    method Str(--> Str:D)  { self.DEFINITE ?? self.isoformat !! self.^name }
    method gist(--> Str:D) { self.DEFINITE ?? "{self.isoformat} (BS)" !! "({self.^name})" }
    method raku(--> Str:D) { self.DEFINITE ?? "{self.^name}.new($.year, $.month, $.day)" !! self.^name }

    method ctime(--> Str:D) {
        sprintf '%s %s %2d 00:00:00 %04d',
            @WDAY-ABBR[self.weekday], @MONTH-ABBR[$.month], $.day, $.year
    }

    method format-devanagari(--> Str:D) {
        "{to-devanagari($.year.Str)} {@MONTH-NP[$.month]} {to-devanagari($.day.Str)}, {@WDAY-NP[self.weekday]}"
    }

    method format-nepali-date(Str:D :$format = 'full' --> Str:D) {
        given $format {
            when 'full'       { "{$.day} {self.month-name} {$.year}, {self.day-name}" }
            when 'short'      { "{$.day} {self.month-name-abbr} {$.year}" }
            when 'iso'        { self.isoformat }
            when 'devanagari' { self.format-devanagari }
            default {
                X::NepaliDateTime::InvalidArgument.new(
                    message => "format-nepali-date: unknown format '$format' (valid: full, short, iso, devanagari)"
                ).throw;
            }
        }
    }

    method calendar-string(Bool :$devanagari = False --> Str:D) {
        my Str $title = $devanagari
            ?? "{@MONTH-NP[$.month]} {to-devanagari($.year.Str)}"
            !! "{@MONTH-FULL[$.month]} $.year";
        my @lines;
        @lines.push($title);
        @lines.push($devanagari
            ?? 'आइ  सोम  मंग  बुध  बिह  शुक  शनि'
            !! 'Sun Mon Tue Wed Thu Fri Sat');

        my Int $start-wday = self.month-start.weekday;
        my Int $dim        = self.days-in-month;
        my @row            = ('   ') xx $start-wday;
        for 1 .. $dim -> $d {
            my Str $cell = $devanagari
                ?? to-devanagari(sprintf '%2d', $d) ~ ' '
                !! sprintf('%3d', $d);
            @row.push($cell);
            if @row.elems == 7 {
                @lines.push(@row.join(' ').trim-trailing);
                @row = ();
            }
        }
        @lines.push(@row.join(' ').trim-trailing) if @row;
        @lines.join("\n") ~ "\n"
    }

    method print-calendar(Bool :$devanagari = False) {
        print self.calendar-string(:$devanagari);
    }
}

# --- Operators for NepaliDateTime::Date ---

multi sub infix:<+>(NepaliDateTime::Date:D $d, Int:D $days --> NepaliDateTime::Date:D) is export {
    $d.add-days($days)
}
multi sub infix:<+>(Int:D $days, NepaliDateTime::Date:D $d --> NepaliDateTime::Date:D) is export {
    $d.add-days($days)
}

multi sub infix:<->(NepaliDateTime::Date:D $d, Int:D $days --> NepaliDateTime::Date:D) is export {
    $d.add-days(-$days)
}
multi sub infix:<->(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Int:D) is export {
    $a.to-ordinal - $b.to-ordinal
}

multi sub infix:<cmp>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Order:D) is export {
    $a.to-ordinal cmp $b.to-ordinal
}
multi sub infix:['<=>'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Order:D) is export {
    $a.to-ordinal <=> $b.to-ordinal
}
multi sub infix:<==>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal == $b.to-ordinal
}
multi sub infix:<!=>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal != $b.to-ordinal
}
multi sub infix:['<'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal < $b.to-ordinal
}
multi sub infix:['<='](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal <= $b.to-ordinal
}
multi sub infix:['>'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal > $b.to-ordinal
}
multi sub infix:['>='](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export {
    $a.to-ordinal >= $b.to-ordinal
}
