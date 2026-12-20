[![Linux CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-linux.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-linux.yml)
[![macOS CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-macos.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-macos.yml)
[![Windows CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-windows.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-windows.yml)

# NepaliDateTime

Bikram Sambat (B.S.) date and zone-aware datetime library for Raku (BS 1975–2100 / AD 1918–2044), with zero external runtime dependencies.

Built with verified BS 1975–2100 calendar tables and redesigned around Raku's strengths:

- **Shared `NepaliDateTime::Dateish` role** (mirroring Raku's core `Date` / `DateTime` / `Dateish` design, without shadowing core `Date` or `DateTime`)
- **Immutable value types** with `WHICH` (`===`, `Set`, `Bag`, `.unique`) and reconstructible `.raku`
- **Exact `Rat` arithmetic** for timestamps, sub-second additions, and intervals (zero IEEE 754 float drift)
- **Native Raku interoperability** with `Date`, `DateTime` (from any timezone), `Instant`, `..` ranges, and `...` sequences
- **Zone-aware NST (`+05:45`) and UTC (`+00:00`)** with pure-Raku Julian Day Number epoch math (no pre-1970 or post-2038 platform limits)
- **Typed exceptions** under `X::NepaliDateTime`
- **Full English and Devanagari** formatting, `strftime` / `strptime`, Nepal fiscal year helpers, and month calendars

## Installation

```bash
zef install NepaliDateTime
```

Or from a local checkout:

```bash
git clone https://github.com/sumanstats/Raku-NepaliDateTime.git
cd Raku-NepaliDateTime
zef install .
```

---

## 1. Constructing BS Dates (`NepaliDateTime::Date`)

```raku
use NepaliDateTime;

# Today in Bikram Sambat (Nepal Standard Time, UTC+05:45)
my $today = NepaliDateTime::Date.today;

# Positional, named, ISO 8601 string, or native Raku Date constructors
my $d1 = NepaliDateTime::Date.new(2081, 3, 15);
my $d2 = NepaliDateTime::Date.new(year => 2081, month => 3, day => 15);
my $d3 = NepaliDateTime::Date.new('2081-03-15');
my $d4 = NepaliDateTime::Date.new(Date.new(2024, 6, 29));

# Alternate class constructors
my $from-ad  = NepaliDateTime::Date.from-ad(2024, 6, 29);
my $from-ad2 = NepaliDateTime::Date.from-ad(Date.new(2024, 6, 29));
my $from-iso = NepaliDateTime::Date.from-iso('2081-03-15');
my $from-ord = NepaliDateTime::Date.from-ordinal(1);             # 1975-01-01
my $from-ts  = NepaliDateTime::Date.from-timestamp(1719650700);  # 2081-03-15 (in NST)

# Supported calendar bounds (BS 1975-01-01 .. BS 2100-12-30)
say NepaliDateTime::Date.min;  # 1975-01-01
say NepaliDateTime::Date.max;  # 2100-12-30

# Validation and month-length lookup without throwing
say NepaliDateTime::Date.is-valid(2081, 2, 32);         # True (Jestha 2081 has 32 days)
say NepaliDateTime::Date.is-valid(2081, 3, 32);         # False (Asar 2081 has 31 days)
say NepaliDateTime::Date.days-in-month-for(2081, 2);    # 32
```

---

## 2. BS ↔ AD Conversion & Native Raku `Date` Interop

```raku
use NepaliDateTime;

my $bs = NepaliDateTime::Date.new(2081, 3, 15);

my ($y, $m, $d) = $bs.to-ad;   # (2024, 6, 29)
say $bs.to-ad-string;          # 2024-06-29
my Date $greg = $bs.Date;      # native Raku Date: 2024-06-29

say $bs.to-ordinal;            # 1-based ordinal from 1975-01-01
say $bs.to-timestamp;          # POSIX epoch (Int) for 00:00:00 NST on that BS date
```

---

## 3. Date Properties, Names & Calendar Metadata

```raku
use NepaliDateTime;

my $d = NepaliDateTime::Date.new(2081, 3, 15);

say $d.year, $d.month, $d.day; # 2081, 3, 15
say $d.weekday;                # 6 (0 = Sunday .. 6 = Saturday)
say $d.weekday-iso;            # 6 (1 = Monday .. 7 = Sunday)
say $d.is-weekend;             # True (Saturday is Nepal's weekly holiday)

say $d.day-name;               # Saturday
say $d.day-name-abbr;          # Sat
say $d.day-name-np;            # शनिबार

say $d.month-name;             # Asar
say $d.month-name-abbr;        # Asa
say $d.month-name-np;          # असार

say $d.days-in-month;          # 31
say $d.days-in-year;           # 365
say $d.day-of-year;            # 78
say $d.week-of-year;           # 11
say $d.quarter;                # 1 (Baishakh–Asar = Q1)
```

---

## 4. Date Arithmetic, Comparisons, Ranges & Sets

```raku
use NepaliDateTime;

my $d = NepaliDateTime::Date.new(2081, 2, 32);  # 32 Jestha 2081

# Day arithmetic (+ and - are commutative for Int days)
say $d + 1;                    # 2081-03-01
say 7 + $d;                    # 2081-03-07
say $d - 32;                   # 2081-01-31
say ($d + 10) - $d;            # 10 (Int days)
say $d.add-days(5);            # 2081-03-05

# Month and year arithmetic (clamps day to target month length)
say $d.add-months(1);          # 2081-03-31 (Asar 2081 has 31 days)
say $d.add-years(1);           # 2082-02-31 (Jestha 2082 has 31 days)

# Immutable field replacement and period boundaries
say $d.replace(day => 1);      # 2081-02-01
say $d.month-start;            # 2081-02-01
say $d.month-end;              # 2081-02-32
say $d.year-start;             # 2081-01-01
say $d.year-end;               # 2081-12-31

# Comparisons (<, <=, >, >=, ==, !=, <=>, cmp)
say $d < ($d + 1);             # True
say $d <=> $d;                 # Same

# Native Raku Ranges (..), Sequences (...), .succ/.pred, and date-range
my @week = ($d .. $d + 3).list;                   # 2081-02-32, 2081-03-01, 2081-03-02, 2081-03-03
my @back = ($d, *.pred ... $d - 2).list;          # 2081-02-32, 2081-02-31, 2081-02-30
my @seq  = NepaliDateTime::Date.date-range($d, $d + 2).list;

# Value identity (WHICH): works natively with ===, Set, Bag, and .unique
my $copy = NepaliDateTime::Date.new(2081, 2, 32);
say $d === $copy;              # True
say set($d, $copy, $d + 1).elems;  # 2
say bag($d, $copy){$d};            # 2
```

---

## 5. Weekday Searches, Age & Distance Helpers

```raku
use NepaliDateTime;

my $d = NepaliDateTime::Date.new(2081, 3, 15);  # Saturday

# Weekday numbers: 0=Sun, 1=Mon, 2=Tue, 3=Wed, 4=Thu, 5=Fri, 6=Sat
say $d.nth-weekday-of-month(1, 6);   # 2081-03-01 (1st Saturday of Asar 2081)
say $d.nth-weekday-of-month(6, 6);   # Nil (no 6th Saturday)
say $d.last-weekday-of-month(6);     # 2081-03-29 (last Saturday of Asar 2081)

say $d.next-weekday(0);              # 2081-03-16 (next Sunday; returns self if same weekday)
say $d.prev-weekday(0);              # 2081-03-09 (previous Sunday)

# Distance and age
my $target = NepaliDateTime::Date.new(2081, 4, 1);
say $d.days-until($target);          # 17
say $target.days-since($d);          # 17

my $birth = NepaliDateTime::Date.new(2051, 3, 15);
say $d.age-from($birth);             # 30
```

---

## 6. Nepal Fiscal Year Helpers

Nepal's fiscal year runs from **1 Shrawan** (month 4) through the **last day of Asar** (month 3 of the following BS year).

```raku
use NepaliDateTime;

my $asar    = NepaliDateTime::Date.new(2081, 3, 15);
my $shrawan = NepaliDateTime::Date.new(2081, 4, 1);

say $asar.fiscal-year.join('/');     # 2080/2081
say $asar.fiscal-quarter;            # 4
say $asar.fiscal-year-start;         # 2080-04-01
say $asar.fiscal-year-end;           # 2081-03-31

say $shrawan.fiscal-year.join('/');  # 2081/2082
say $shrawan.fiscal-quarter;         # 1
say $shrawan.fiscal-year-start;      # 2081-04-01
say $shrawan.fiscal-year-end;        # 2082-03-32
```

---

## 7. Month Calendars

```raku
use NepaliDateTime;

my $d = NepaliDateTime::Date.new(2081, 3, 15);

# Print directly to stdout
$d.print-calendar;
$d.print-calendar(:devanagari);

# Or capture as a String
my Str $cal-en = $d.calendar-string;
my Str $cal-np = $d.calendar-string(:devanagari);
```

---

## 8. Zone-Aware `NepaliDateTime::DateTime` (NST & UTC)

`NepaliDateTime::DateTime` supports **NST** (`+05:45`, default) and **UTC** (`+00:00`) with exact `Rat` sub-second math and pure-Raku Julian Day Number epoch conversion (pre-1970 and post-2038 safe on all platforms, independent of `$*ENV<TZ>`).

### Construction

```raku
use NepaliDateTime;

# Current time
my $now = NepaliDateTime::DateTime.now;       # NST (+05:45)
my $utc = NepaliDateTime::DateTime.utcnow;    # UTC (+00:00)

# Positional, named, ISO string, or native Raku DateTime constructors
my $dt1 = NepaliDateTime::DateTime.new(2081, 3, 15, 14, 30, 45, 250_000);
my $dt2 = NepaliDateTime::DateTime.new(
    year => 2081, month => 3, day => 15,
    hour => 8, minute => 45, second => 45, microsecond => 250_000,
    time-zone => 'UTC',
);
my $dt3 = NepaliDateTime::DateTime.new('2081-03-15T14:30:45.250000+05:45');
my $dt4 = NepaliDateTime::DateTime.from-isoformat('2081-03-15T08:45:45.25Z');

# From POSIX timestamp (Int or exact Rat; default NST, or :utc / :time-zone('UTC'))
my $from-ts-nst = NepaliDateTime::DateTime.from-timestamp(1719650700.25);
my $from-ts-utc = NepaliDateTime::DateTime.from-timestamp(1719650700.25, :utc);

# From ANY native Raku DateTime (any global timezone) or Instant
my DateTime $ny = DateTime.new('2024-06-29T04:45:00.250000-04:00');
my $bs-nst = NepaliDateTime::DateTime.from-datetime($ny);                       # 2081-03-15T14:30:00.250000+05:45
my $bs-utc = NepaliDateTime::DateTime.from-datetime($ny, time-zone => 'UTC');   # 2081-03-15T08:45:00.250000+00:00
my $from-i = NepaliDateTime::DateTime.from-instant(now);

# From Gregorian AD fields or by combining a NepaliDateTime::Date with a time
my $from-ad  = NepaliDateTime::DateTime.from-ad-datetime(2024, 6, 29, 14, 30, 0);
my $combined = NepaliDateTime::DateTime.combine(
    NepaliDateTime::Date.new(2081, 3, 15), 14, 30, 0
);

say NepaliDateTime::DateTime.min;  # 1975-01-01T00:00:00+05:45
say NepaliDateTime::DateTime.max;  # 2100-12-30T23:59:59.999999+05:45
```

### Timezone Inspection, Conversion & Native Raku Coercion

```raku
use NepaliDateTime;

my $dt = NepaliDateTime::DateTime.new(2081, 3, 15, 2, 0, 0, 250_000);

say $dt.date;              # 2081-03-15 (NepaliDateTime::Date)
say $dt.time-string;       # 02:00:00.250000
say $dt.time-zone;         # NST (alias: .tzname)
say $dt.utcoffset;         # 20700 (seconds)
say $dt.utcoffset-string;  # +05:45
say $dt.is-utc;            # False

# Immutable zone conversion preserving the exact instant
my $as-utc = $dt.utc;                  # 2081-03-14T20:15:00.250000+00:00
my $as-nst = $as-utc.nst;              # 2081-03-15T02:00:00.250000+05:45
my $same   = $dt.in-timezone('UTC');   # same as .utc

# Re-labeling wall clock time without shifting hours/minutes
my $relabelled = $dt.replace(time-zone => 'UTC');  # 2081-03-15T02:00:00.250000+00:00

# Coerce back to AD tuple, native Raku DateTime, Instant, or exact Rat POSIX timestamp
my ($y, $mo, $d, $h, $mi, $s, $us) = $dt.to-ad-datetime;
my DateTime $raku-dt = $dt.DateTime;
my Instant  $inst    = $dt.Instant;
my Rat      $posix   = $dt.to-timestamp;
```

### Exact `Rat` Arithmetic & Cross-Zone Comparisons

```raku
use NepaliDateTime;

my $dt = NepaliDateTime::DateTime.new(2081, 3, 15, 23, 59, 59, 500_000);

# Exact Rat sub-second math (zero IEEE 754 float drift: 0.1 + 0.2 == 0.3)
say $dt.add-seconds(0.5);       # 2081-03-16T00:00:00+05:45
say $dt.add-minutes(90);        # 2081-03-16T01:29:59.500000+05:45
say $dt.add-hours(2);           # 2081-03-16T01:59:59.500000+05:45
say $dt + 1;                    # 2081-03-16T23:59:59.500000+05:45 (Int days)
say $dt.add-months(1);          # clamps day if needed, preserves time & zone
say $dt.add-years(1);

# Cross-zone instant equality, ordering, and exact Rat subtraction (seconds)
my $nst = NepaliDateTime::DateTime.new(2081, 3, 15, 10, 0, 0);                 # 04:15 UTC
my $utc = NepaliDateTime::DateTime.new(2081, 3, 15,  5, 0, 0, time-zone => 'UTC'); # 10:45 NST
say $nst == $nst.utc;           # True (same instant)
say $nst === $nst.utc;          # False (distinct zone in WHICH)
say $nst < $utc;                # True (04:15 UTC < 05:00 UTC)
say $utc - $nst;                # 2700 (exact Rat seconds)
```

---

## 9. Formatting & Parsing (`strftime`, `strptime`, Devanagari)

```raku
use NepaliDateTime;

my $d  = NepaliDateTime::Date.new(2081, 3, 15);
my $dt = NepaliDateTime::DateTime.new(2081, 3, 15, 14, 30, 45, 250_000);

# Built-in formatters
say $d.isoformat;                        # 2081-03-15
say $d.ctime;                            # Sat Asa 15 00:00:00 2081
say $d.format-nepali-date;               # 15 Asar 2081, Saturday
say $d.format-nepali-date(format => 'short');  # 15 Asa 2081
say $d.format-nepali-date(format => 'iso');    # 2081-03-15
say $d.format-devanagari;                # २०८१ असार १५, शनिबार
say $dt.format-devanagari;               # २०८१ असार १५, शनिबार १४:३०:४५
say to-devanagari('2081-03-15');         # २०८१-०३-१५

# strftime / strftime-np (English & Devanagari)
say $dt.strftime('%Y-%m-%d %H:%M:%S.%f %z %Z');    # 2081-03-15 14:30:45.250000 +0545 NST
say $dt.strftime('%A, %d %B %Y %I:%M %p');         # Saturday, 15 Asar 2081 02:30 PM
say $dt.strftime-np('%K-%n-%D (%G) %h:%l:%s');     # २०८१-०३-१५ (शनिबार) १४:३०:४५

# Strict strptime (Date and DateTime, English and Devanagari month names, %z and %Z)
my $p-date = NepaliDateTime::Date.strptime('15 Asar 2081', '%d %B %Y');
my $p-np   = NepaliDateTime::Date.strptime('15 असार 2081', '%d %N %Y');
my $p-dt   = NepaliDateTime::DateTime.strptime('2081-03-15T08:45:00Z', '%Y-%m-%dT%H:%M:%S%z');
my $p-tz   = NepaliDateTime::DateTime.strptime('2081-03-15 08:45:00 UTC', '%Y-%m-%d %H:%M:%S %Z');
```

### Supported `strftime` / `strptime` Directives

| Directive | Meaning | Example |
|---|---|---|
| `%Y` / `%y` | 4-digit / 2-digit BS year | `2081` / `81` |
| `%m` / `%B` / `%b` | 2-digit / full / abbreviated BS month | `03` / `Asar` / `Asa` |
| `%N` | Devanagari BS month name (`strftime` & `strptime`) | `असार` |
| `%d` / `%j` | 2-digit day of month / 3-digit day of year | `15` / `078` |
| `%A` / `%a` / `%w` | Full / abbreviated / numeric weekday (`0`=Sun) | `Saturday` / `Sat` / `6` |
| `%H` / `%I` / `%p` | 24-hour / 12-hour / AM-PM | `14` / `02` / `PM` |
| `%M` / `%S` / `%f` | Minute / second / 6-digit microsecond | `30` / `45` / `250000` |
| `%z` / `%Z` | UTC offset (`+0545`, `+0000`, `Z`) / zone name (`NST`, `UTC`) | `+0545` / `NST` |
| `%K` / `%k` | Devanagari 4-digit / 2-digit BS year (`strftime`) | `२०८१` / `८१` |
| `%n` / `%D` / `%G` | Devanagari month / day / weekday name (`strftime`) | `०३` / `१५` / `शनिबार` |
| `%h` / `%l` / `%s` | Devanagari hour / minute / second (`strftime`) | `१४` / `३०` / `४५` |
| `%%` | Literal `%` | `%` |

---

## 10. Shared `NepaliDateTime::Dateish` Role & Reconstructible `.raku`

Both `NepaliDateTime::Date` and `NepaliDateTime::DateTime` compose `NepaliDateTime::Dateish` while remaining cleanly separated (just like Raku core `Date` and `DateTime`):

```raku
use NepaliDateTime;

sub fiscal-label(NepaliDateTime::Dateish:D $x --> Str:D) {
    "FY {$x.fiscal-year.join('/')} Q{$x.fiscal-quarter}"
}

say fiscal-label(NepaliDateTime::Date.new(2081, 3, 15));            # FY 2080/2081 Q4
say fiscal-label(NepaliDateTime::DateTime.new(2081, 4, 1, 9, 0));   # FY 2081/2082 Q1

my $d = NepaliDateTime::Date.new(2081, 3, 15);
say $d.raku;  # NepaliDateTime::Date.new(2081, 3, 15)
```

---

## 11. Typed Exceptions

All errors throw subclasses of `X::NepaliDateTime`:

- `X::NepaliDateTime::OutOfRange` — BS year outside 1975–2100 or Gregorian date/timestamp outside supported bounds
- `X::NepaliDateTime::InvalidDate` — invalid BS or Gregorian month/day (e.g. `2023-02-29` or `2081-03-32`)
- `X::NepaliDateTime::InvalidTime` — invalid hour, minute, second, or microsecond
- `X::NepaliDateTime::InvalidTimeZone` — unsupported timezone (only `NST` and `UTC` are accepted)
- `X::NepaliDateTime::InvalidArgument` — non-finite timestamps (`NaN`, `Inf`) or conflicting `from-timestamp` options
- `X::NepaliDateTime::ParseError` — invalid ISO 8601 or `strptime` input
- `X::NepaliDateTime::TypeMismatch` — comparing or subtracting a `NepaliDateTime::Date` with a `NepaliDateTime::DateTime`

```raku
use NepaliDateTime;

try {
    NepaliDateTime::Date.new(2081, 3, 32);
    CATCH {
        when X::NepaliDateTime::InvalidDate {
            say "Bad date: {.message}";
        }
    }
}
```

---

## Testing & Contributing

```bash
zef test .
# or:
prove6 -Ilib t/
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for development guidelines and [RELEASING.md](RELEASING.md) for release instructions.

## License

Copyright (c) 2026 Dr Suman Khanal. Licensed under the MIT License.
