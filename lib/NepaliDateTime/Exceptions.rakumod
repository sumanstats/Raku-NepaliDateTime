use v6.d;

class X::NepaliDateTime:ver<0.06>:auth<zef:sumankhanal> is Exception {
    has Str:D $.message is required;
}

class X::NepaliDateTime::OutOfRange      is X::NepaliDateTime {}
class X::NepaliDateTime::InvalidDate     is X::NepaliDateTime {}
class X::NepaliDateTime::InvalidTime     is X::NepaliDateTime {}
class X::NepaliDateTime::InvalidTimeZone is X::NepaliDateTime {}
class X::NepaliDateTime::InvalidArgument is X::NepaliDateTime {}
class X::NepaliDateTime::ParseError      is X::NepaliDateTime {}
class X::NepaliDateTime::TypeMismatch    is X::NepaliDateTime {}
