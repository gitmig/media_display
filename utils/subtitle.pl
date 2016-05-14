#!/usr/bin/perl -w

use strict;
use warnings;
use Cwd;
use File::Basename;

my $comp     = "";
my $line1    = "";
my $line2    = "";
my $filename = "";

$comp = "2015 Dancesport Championship";
$comp = "2016 Vancouver Challenge Cup";
$comp = "2016 Quest for the Best";
$comp = "2016 DanceSport Nationals";
$comp = "2016 Portland Open";

my $dir = Cwd::getcwd();

my @dirList = GetDirList($dir);

@dirList = grep { /\.mp4$/ } @dirList;


foreach my $file (@dirList)
{

    if( $comp eq "2015 Dancesport Championship" )
    {
        # $file = "00270-Amateur Novice Latin (Round 1) Trevor Migliore & Brynn Stapley (Samba).mp4";
        ($line1, $line2) = $file =~ /^\d+\-(.+)\(.+\)\s(.+)\.mp4/;
    }

    if($comp eq "2016 Vancouver Challenge Cup" || 
	$comp eq "2016 Portland Open"            )
    {
        ($line1, $line2) = $file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
    }

    if($comp eq "2016 Quest for the Best" )
    {
        ($line1, $line2) = $file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
        $line1 =~ s/\(Semi\-Final\)//  if($line1 =~ /\(Semi\-Final\)/);
        $line1 =~ s/\(Final\)//        if($line1 =~ /\(Final\)/);

    }

    if($comp eq "2016 DanceSport Nationals")
    {
        ($line1, $line2) = $file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
        $line1 =~ s/\(.+\)//  if($line1 =~ /\)$/);

    }

    $line1 = "$comp - $line1";
    ( $filename = $file ) =~ s/mp4$/srt/;
    open(my $fh, '>', $filename) or die "Could not open file '$filename' $!";


    print $fh "1\n";
    print $fh "00:00:00,000 --> 00:05:00,000\n";
    print $fh "$line1\n$line2\n\n\n";

    close($fh);

    print "Done..\n";

}

sub GetDirList
{
                my ($dir) = @_;
                my @dirList = ();
                opendir(DIR, $dir) or die " Cannot open directory: '$dir'\n";
                chomp( @dirList = grep(!/^(\.|\.\.)$/, readdir(DIR)) );
                closedir(DIR);
                return sort (@dirList);
} # end of GetDirList()
