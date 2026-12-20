unit module NepaliDateTime:ver<0.06>:auth<zef:sumankhanal>;

need NepaliDateTime::Data;
need NepaliDateTime::Dateish;
need NepaliDateTime::Date;
need NepaliDateTime::DateTime;
need NepaliDateTime::Exceptions;

our constant Date     = NepaliDateTime::Date;
our constant DateTime = NepaliDateTime::DateTime;
our constant Dateish  = NepaliDateTime::Dateish;

sub to-devanagari(Str() $s --> Str:D) is export {
    NepaliDateTime::Data::to-devanagari($s)
}

# Re-export Date operators
multi sub infix:<+>(NepaliDateTime::Date:D $d, Int:D $days --> NepaliDateTime::Date:D) is export { $d.add-days($days) }
multi sub infix:<+>(Int:D $days, NepaliDateTime::Date:D $d --> NepaliDateTime::Date:D) is export { $d.add-days($days) }
multi sub infix:<->(NepaliDateTime::Date:D $d, Int:D $days --> NepaliDateTime::Date:D) is export { $d.add-days(-$days) }
multi sub infix:<->(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Int:D) is export { $a.to-ordinal - $b.to-ordinal }
multi sub infix:<cmp>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Order:D) is export { $a.to-ordinal cmp $b.to-ordinal }
multi sub infix:['<=>'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Order:D) is export { $a.to-ordinal <=> $b.to-ordinal }
multi sub infix:<==>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal == $b.to-ordinal }
multi sub infix:<!=>(NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal != $b.to-ordinal }
multi sub infix:['<'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal < $b.to-ordinal }
multi sub infix:['<='](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal <= $b.to-ordinal }
multi sub infix:['>'](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal > $b.to-ordinal }
multi sub infix:['>='](NepaliDateTime::Date:D $a, NepaliDateTime::Date:D $b --> Bool:D) is export { $a.to-ordinal >= $b.to-ordinal }

# Re-export DateTime operators (instant-based across NST and UTC)
sub _dt-cmp(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) {
    $a._total-secs <=> $b._total-secs || $a.microsecond <=> $b.microsecond
}
multi sub infix:<+>(NepaliDateTime::DateTime:D $dt, Int:D $days --> NepaliDateTime::DateTime:D) is export { $dt.add-days($days) }
multi sub infix:<+>(Int:D $days, NepaliDateTime::DateTime:D $dt --> NepaliDateTime::DateTime:D) is export { $dt.add-days($days) }
multi sub infix:<->(NepaliDateTime::DateTime:D $dt, Int:D $days --> NepaliDateTime::DateTime:D) is export { $dt.add-days(-$days) }
multi sub infix:<->(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Rat:D) is export {
    ($a._total-secs - $b._total-secs) + (($a.microsecond - $b.microsecond) / 1_000_000)
}
multi sub infix:<cmp>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) is export { _dt-cmp($a, $b) }
multi sub infix:['<=>'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Order:D) is export { _dt-cmp($a, $b) }
multi sub infix:<==>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) == Same }
multi sub infix:<!=>(NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) != Same }
multi sub infix:['<'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) == Less }
multi sub infix:['<='](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) != More }
multi sub infix:['>'](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) == More }
multi sub infix:['>='](NepaliDateTime::DateTime:D $a, NepaliDateTime::DateTime:D $b --> Bool:D) is export { _dt-cmp($a, $b) != Less }

# Re-export symmetric mixed Date / DateTime rejection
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
