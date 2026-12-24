#!/usr/bin/env perl
#
# Write a synthetic VCF to STDOUT: one contig, biallelic SNPs, GT and DS
# (dosage) for each sample. The random DS values keep the BCF from
# compressing too well, so its size is roughly proportional to
# records x samples. Seeded, so the output is the same on every run.
#
# Usage: make-vcf.pl <records> <samples>

use strict;
use warnings;

my ($n_records, $n_samples) = @ARGV;
die "Usage: $0 <records> <samples>\n" unless $n_records && $n_samples;

srand(42);

my @bases = qw(A C G T);
my @gts   = ('0/0', '0/1', '1/1', './.');

print "##fileformat=VCFv4.2\n";
print "##contig=<ID=chr1,length=250000000>\n";
print qq(##FORMAT=<ID=GT,Number=1,Type=String,Description="Genotype">\n);
print qq(##FORMAT=<ID=DS,Number=1,Type=Float,Description="Dosage">\n);
print join("\t", '#CHROM', qw(POS ID REF ALT QUAL FILTER INFO FORMAT),
           map { "sample$_" } 1 .. $n_samples), "\n";

for my $i (1 .. $n_records) {
    my $ref = $bases[int rand 4];
    # Any base other than REF
    my $alt = $bases[(index('ACGT', $ref) + 1 + int rand 3) % 4];
    my @samples = map {
        sprintf '%s:%.3f', $gts[int rand 4], rand 2
    } 1 .. $n_samples;
    print join("\t", 'chr1', $i * 10, '.', $ref, $alt, '.', 'PASS', '.',
               'GT:DS', @samples), "\n";
}
