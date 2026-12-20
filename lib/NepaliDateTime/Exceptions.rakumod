unit module NepaliDateTime::Exceptions:ver<0.01>:auth<zef:sumanstats>;

class X::NepaliDateTime is Exception is export {
    has Str:D $.message is required;
}

class X::NepaliDateTime::OutOfRange is X::NepaliDateTime is export {}
class X::NepaliDateTime::InvalidDate is X::NepaliDateTime is export {}
class X::NepaliDateTime::InvalidTime is X::NepaliDateTime is export {}
class X::NepaliDateTime::InvalidTimeZone is X::NepaliDateTime is export {}
class X::NepaliDateTime::InvalidArgument is X::NepaliDateTime is export {}
class X::NepaliDateTime::ParseError is X::NepaliDateTime is export {}
class X::NepaliDateTime::TypeMismatch is X::NepaliDateTime is export {}
