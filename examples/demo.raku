#!/usr/bin/env raku
use v6.d;
use NepaliDateTime;

say "=== NepaliDateTime (Raku) Demo ===\n";

my $today = NepaliDateTime::Date.today;
say "Today (BS):   {$today.isoformat} ({$today.day-name})";
say "Devanagari:   {$today.format-devanagari}";
say "Gregorian AD: {$today.Date}";

my $d = NepaliDateTime::Date.new(2081, 3, 15);
say "\nReference example: {$d.format-nepali-date}";
say "  Fiscal year: {$d.fiscal-year.join('/')} (Q{$d.fiscal-quarter})";
say "  Range:       {($d .. $d + 3).map(*.Str).join(', ')}";

say "\nMonth calendar:";
$d.print-calendar;

my $dt  = NepaliDateTime::DateTime.new(2081, 3, 15, 2, 0, 0, 250000);
my $utc = $dt.utc;
say "\nZone-aware DateTime:";
say "  NST:   $dt";
say "  UTC:   $utc";
say "  Equal: {$dt == $utc}, Diff: {$dt - $utc}s";

my DateTime $ny = DateTime.new('2024-06-29T04:45:00.250000-04:00');
say "  From New York ($ny) -> BS NST: {NepaliDateTime::DateTime.from-datetime($ny)}";
