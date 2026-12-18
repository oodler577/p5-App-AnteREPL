#!/usr/bin/env perl
use 5.016;
use strict;
use warnings;
use FindBin;
use Cwd qw(abs_path);
my $root = abs_path("$FindBin::Bin/..");
chdir $root or die "chdir $root: $!";
open my $git, '-|', 'git', 'rev-parse', '--short=7', 'HEAD' or die "Cannot start git: $!";
my $sha = <$git> // '';
close $git or die "Cannot determine Git HEAD\n";
chomp $sha;
die "Invalid Git revision\n" unless $sha =~ /\A[0-9a-f]{7,40}\z/;
open my $out, '>', 'lib/App/AnteREPL/BuildInfo.pm' or die $!;
print {$out} "package App::AnteREPL::BuildInfo;\nuse strict;\nuse warnings;\nsub git_sha { '$sha' }\n1;\n";
close $out or die $!;
print "Build Git revision $sha\n";
