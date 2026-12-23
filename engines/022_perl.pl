use strict;
use warnings;

my $NUMBER = qr/^[+-]?(?:\d+\.?\d*|\.\d+)$/;

sub parse_number {
    my ($text) = @_;
    return undef unless $text =~ $NUMBER;
    my $value = $text + 0.0;
    return undef unless $value == $value && abs($value) != 9**9**9;
    return $value;
}

sub apply_op {
    my ($a, $op, $b) = @_;
    my $value;
    if ($op eq '+') {
        $value = $a + $b;
    } elsif ($op eq '-') {
        $value = $a - $b;
    } elsif ($op eq '*') {
        $value = $a * $b;
    } elsif ($op eq '/') {
        return undef if $b == 0;
        $value = $a / $b;
    } elsif ($op eq '^') {
        return undef if $a < 0 && $b != int($b);
        $value = eval { $a ** $b };
        return undef unless defined $value;
    } else { return undef }
    return undef unless $value == $value && abs($value) != 9**9**9;
    return $value;
}

my $line = <STDIN>;
my @parts = split ' ', (defined $line ? $line : '');
print "ERR\n" and exit 0 unless @parts == 3;
my ($a, $b) = (parse_number($parts[0]), parse_number($parts[2]));
if (!defined $a || !defined $b) {
    print "ERR\n";
    exit 0;
}
my $result = apply_op($a, $parts[1], $b);
print defined($result) ? "$result\n" : "ERR\n";
