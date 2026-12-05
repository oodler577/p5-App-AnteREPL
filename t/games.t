use 5.016;
use strict;
use warnings;
use Test::More;
use File::Temp qw(tempdir);
use Cwd qw(getcwd);
use App::AnteREPL;

{
    package GameScreen;
    sub dimensions {
        my ($self) = @_;
        my $size = shift @{ $self->{sizes} } or return;
        @{$self}{qw(width height)} = @$size;
    }
    sub render {
        my ($self, $rows, $legend) = @_;
        push @{ $self->{frames} }, $rows;
        die "Frame overflow\n" if @$rows > $self->{height};
        die "Legend missing RUN/STOP\n" unless $legend =~ /RUN\/STOP/;
    }
    sub key { shift @{ $_[0]{keys} } // 'ESC' }
}

my $cwd = getcwd();
chdir tempdir(CLEANUP => 1) or die $!;
for my $name ('breakout', 'rail-gunner') {
    my $repl = App::AnteREPL->new;
    $repl->load("$name.bperl");
    is $repl->{filename}, undef, "$name loads as a template";
    like $repl->source, qr/App::AnteREPL::Game->start/, "$name listing is editable";
    $repl->{screen} = bless {
        entered => 1, sizes => [[78, 21]], keys => ['CANCEL']
    }, 'GameScreen';
    $repl->run;
    ok $repl->{stopped_game}, "$name stops at a frame boundary";
    ok @{ $repl->{screen}{frames} }, "$name drew its first frame";
    $repl->{screen}{keys} = ['ESC'];
    $repl->dispatch('RRRRR');
    ok !$repl->{stopped_game}, 'Esc leaves the running game';
    $repl->{screen}{keys} = ['CANCEL'];
    {
        local $SIG{__WARN__} = sub { die @_ };
        $repl->run;
    }
    $repl->set_line(100_000, '# edit');
    ok !$repl->{stopped_game}, 'changing the listing clears CONT';
}
my $repl = App::AnteREPL->new;
$repl->load('rail-gunner.bperl');
$repl->{screen} = bless {
    entered => 1, sizes => [[20, 10], [78, 21], [78, 21]],
    keys => ['NONE', 'ENTER', 'CANCEL']
}, 'GameScreen';
$repl->run;
like $repl->{screen}{frames}[0][0], qr/Resize to 42x19/, 'resize reports the required geometry';
is $repl->{screen}{frames}[1][0], 'Enter to resume', 'growing waits for the player';
ok $repl->{stopped_game}, 'RUN/STOP works after resize';
chdir $cwd or die $!;
done_testing;
