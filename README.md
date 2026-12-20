[![Linux CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-linux.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-linux.yml)
[![macOS CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-macos.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-macos.yml)
[![Windows CI](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-windows.yml/badge.svg)](https://github.com/sumanstats/Raku-NepaliDateTime/actions/workflows/ci-windows.yml)

# NepaliDateTime

Bikram Sambat (B.S.) date and zone-aware datetime library for Raku, with zero external runtime dependencies.

Built with the same verified BS 1975–2100 calendar tables and familiar API as the Perl `NepaliDateTime` module, redesigned around Raku's strengths:

- **Shared `NepaliDateTime::Dateish` role** (mirroring Raku's core `Date` / `DateTime` / `Dateish` design)
- **Immutable value types** with `WHICH` (`===`, `Set`, `Bag`, `unique`)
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
zef install .
```

## Quick Start

```raku
use NepaliDateTime;

# Today in Bikram Sambat (Nepal Standard Time, UTC+05:45)
my $today = NepaliDateTime::Date.today;
say $today.isoformat;          # e.g. 2083-09-05
say $today.format-devanagari;  # e.g. २०८३ पौष ५, आइतबार

# Multiple idiomatic constructors
my $d1 = NepaliDateTime::Date.new(2081, 3, 15);
my $d2 = NepaliDateTime::Date.new(year => 2081, month => 3, day => 15);
my $d3 = NepaliDateTime::Date.new('2081-03-15');
my $d4 = NepaliDateTime::Date.new(Date.new(2024, 6, 29));

# Native Raku Date interop
my Date $ad = $d1.Date;        # 2024-06-29
my ($y, $m, $d) = $d1.to-ad;   # (2024, 6, 29)

# Arithmetic, ranges, and Sets
my $next = $d1 + 7;
my $days = $next - $d1;        # 7
my @week = ($d1 .. $d1 + 6).list;
my Set $dates = set($d1, $d2, $next);  # 2 unique dates

# Nepal fiscal year (1 Shrawan to last day of Asar)
say $d1.fiscal-year.join('/'); # 2080/2081
say $d1.fiscal-quarter;        # 4

# Month calendar
$d1.print-calendar;
$d1.print-calendar(:devanagari);
```

## Zone-Aware DateTime (NST & UTC)

```raku
use NepaliDateTime;

my $now = NepaliDateTime::DateTime.now;       # +05:45 (NST)
my $utc = NepaliDateTime::DateTime.utcnow;    # +00:00 (UTC)

# Immutable zone conversion preserving the exact instant
my $dt     = NepaliDateTime::DateTime.new(2081, 3, 15, 2, 0, 0, 250000);
my $as-utc = $dt.utc;                         # 2081-03-14T20:15:00.250000+00:00
say $dt == $as-utc;                           # True (instant equality)
say $dt - $as-utc;                            # 0 (exact Rat seconds)

# Convert from ANY native Raku DateTime (any timezone) or Instant
my DateTime $ny = DateTime.new('2024-06-29T04:45:00.250000-04:00');
my $bs = NepaliDateTime::DateTime.from-datetime($ny);
say $bs;                                      # 2081-03-15T14:30:00.250000+05:45

# Coerce back to native Raku DateTime or Instant
my DateTime $raku-dt = $bs.DateTime;
my Instant  $inst    = $bs.Instant;

# Formatting and parsing (English & Devanagari, %z and %Z)
say $dt.strftime('%Y-%m-%d %H:%M:%S %z %Z');
say $dt.strftime-np('%K-%n-%D %G %h:%l:%s');
my $parsed = NepaliDateTime::DateTime.strptime(
    '2081-03-15T08:45:00Z', '%Y-%m-%dT%H:%M:%S%z'
);
```

## Testing

```bash
zef test .
# or with prove6:
prove6 -Ilib t/
```

## License

Copyright (c) 2026 Dr Suman Khanal. Licensed under the MIT License.
