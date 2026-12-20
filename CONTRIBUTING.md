# Contributing to NepaliDateTime (Raku)

Thank you for your interest in contributing to `NepaliDateTime` (`sumanstats/Raku-NepaliDateTime`).

## Prerequisites

- Rakudo (Raku `6.d` or newer) — install via [rakubrew](https://rakubrew.org/) or your system package manager
- `zef` (bundled with Rakudo Star / rakubrew)

## Getting Started

```bash
git clone https://github.com/sumanstats/Raku-NepaliDateTime.git
cd Raku-NepaliDateTime
zef test .
```

You can also run individual test files directly:

```bash
raku -Ilib t/01-date.rakutest
raku -Ilib t/06-conversion-accuracy.rakutest
raku -Ilib t/07-datetime-arithmetic-tz.rakutest
```

Or run the demo script:

```bash
raku -Ilib examples/demo.raku
```

## Project Layout

- `META6.json` — Raku distribution metadata (module name is `NepaliDateTime`, zero runtime dependencies)
- `lib/NepaliDateTime.rakumod` — Public facade exporting types, exceptions, `&to-devanagari`, and operators
- `lib/NepaliDateTime/Data.rakumod` — BS 1975–2100 calendar tables, name tables, and pure-Raku JDN/epoch math
- `lib/NepaliDateTime/Dateish.rakumod` — Shared `NepaliDateTime::Dateish` role, `strftime`, and `strptime`
- `lib/NepaliDateTime/Date.rakumod` — Immutable BS date value class
- `lib/NepaliDateTime/DateTime.rakumod` — Immutable zone-aware BS datetime class (NST `+05:45` and UTC `+00:00`)
- `lib/NepaliDateTime/Exceptions.rakumod` — Typed `X::NepaliDateTime::*` exception hierarchy
- `t/*.rakutest` — Test suites covering dates, datetimes, formatting/parsing, timezones, native Raku interop, 46,021-day conversion bijection, and arithmetic invariants

## Coding & Design Guidelines

- **Zero runtime dependencies:** Keep `"depends": []` in `META6.json`. Do not add external runtime modules.
- **Immutability & value identity:** `NepaliDateTime::Date` and `NepaliDateTime::DateTime` are immutable value types with `WHICH`. Never mutate attributes in place; return new instances.
- **Exact arithmetic:** Use `Int` and `Rat` (never floating-point `Num`) for epoch math, sub-second intervals, and microsecond carry/borrow.
- **Clean separation:** Do not re-export `Date` or `DateTime` as bare names (never shadow Raku core `Date` or `DateTime`). Keep mixed `NepaliDateTime::Date` / `NepaliDateTime::DateTime` comparisons and subtraction throwing `X::NepaliDateTime::TypeMismatch`.
- **Line endings:** Use LF (`\n`) everywhere (`.gitattributes` enforces this).
- **Tests:** Every bug fix or feature must include tests in `t/*.rakutest`. If you modify `%DAYS-IN-MONTH` in `lib/NepaliDateTime/Data.rakumod`, cite the official Nepal Panchanga source and confirm `t/06-conversion-accuracy.rakutest` passes across all 126 BS years.

## Submitting a Pull Request

1. Fork the repository and create a feature branch from `main`.
2. Make focused changes with tests and update `Changes` if user-visible behavior changes.
3. Verify `zef test .` passes cleanly with no precompilation or test warnings.
4. Open a pull request against `main` and ensure all three CI checks (Linux, macOS, and Windows) pass.
