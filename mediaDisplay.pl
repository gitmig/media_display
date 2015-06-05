#!/usr/bin/perl -w

use strict;
use warnings;
use List::Util qw(shuffle);
use sigtrap qw(die normal-signals);
use Switch;


my $debug = 0;
my $stopFile = "/home/pi/stopfile";
my $baseDir = "/mnt/flash";

my @videoFiles = @{GetFileList($baseDir, "mp4")};

if( !@videoFiles )
{
    print " ERROR: no '*.mp4' files found in $baseDir\n";
    exit;
}


# media hash
my %media = ();
my @subDirs = ("bottom", "fire", "future", "other", "PSA", "syllabus", 
	       "victory");

foreach my $subDir (@subDirs)
{
    $media{$subDir}{'files'}     =  [ shuffle(@{GetFileList("$baseDir/$subDir", "jpg")})];
    $media{$subDir}{'idx1'}      = 0;
    $media{$subDir}{'reshuffle'} = 1;
    print " " . scalar(@{$media{$subDir}{'files'}}) . " '$subDir' image files\n" if($debug);
}

print " ". scalar(@videoFiles) . " video files\n" if($debug);

my $videoTimeSec = 3.5 * 60;
my $psaTimeSec   = 9   * 60;

while (1)
{
    my $startTime = time();
    my $psaStartTime = time();

    foreach my $f (shuffle(@videoFiles))
    {
	system('clear');
	chomp($f);
	print " Playing '$f'\n" if($debug);

	# build video player command
	my $cmd = "/usr/bin/omxplayer ";
	$cmd .= "--blank ";
	$cmd .= "--font-size 45 ";
	$cmd .= "--no-ghost-box ";
	$cmd .= "--align center ";
	$cmd .= "\"$f\" ";
	$cmd .= "> /dev/null ";
	
	# video player command
	system($cmd);
	# sleep 1;

	# terminate on stopfile
	if(-e $stopFile) { print " Exiting $0, '$stopFile' FOUND\n"; exit;}

	my $videoDeltaTime = time()-$startTime;
	print " Elapsed $videoDeltaTime of $videoTimeSec (s)\n" if($debug);
	
	my $imgTimeSec = 5;
	my $numImages  = 4;

	if( $videoDeltaTime >= $videoTimeSec or 
	    $f =~ /formation/i )
	{
	    # get image subdirectroy from video file name
	    my $subDir = 'other';
	    foreach my $key (keys %media)
	    {
		if ($f =~ /$key/i)
		{
		    $subDir = $key;
		    last;
		}
	    }

	    print " '$subDir' image files\n" if ($debug);

	    # adjust numImages base on image directory
	    switch ($subDir)
	    {
		case "other"    { $numImages =  6 }
		case "syllabus" { $numImages = 21 }
		else            { $numImages = 15 }
	    }

	    ShowImageFiles($numImages, $imgTimeSec, $subDir, \%media);

	    # recompute start time
	    $startTime = time();
	    sleep 1;

	} # end of if($elapsedTime >= $videoTimeSec )

	my $psaDeltaTime = time() - $psaStartTime;
	print " Elapsed PSA $psaDeltaTime of $psaTimeSec (s)\n" if($debug);

	if( $psaDeltaTime >= $psaTimeSec)
	{
	    my $numImages  = 5;
	    my $imgTimeSec = 6;
	    my $subDir     = "PSA";
	    ShowImageFiles($numImages, $imgTimeSec, $subDir, \%media);
	    
	    # recompute start time
	    $psaStartTime = time();
	    sleep 1;

	} # end of if(time()-$psaStartTime >= $psaTimeSec)

    } # end of foreach $f (@videoFiles)

} # end of while(true)


sub GetFileList
{
    # get parameters
    my ($dir, $ext) = @_;

    opendir(DIR, $dir) || die(" Can NOT open directory '$dir'");
    my @files = grep(/\.${ext}$/i, map{"$dir/$_"} readdir(DIR));
    closedir DIR;
    
    return \@files;

} # end of GetFileList()


sub ShowImageFiles
{
    # get parameters
    my ($numImages, $imgTimeSec, $subDir, $href) = @_;
    my $idx1    = $href->{$subDir}{'idx1'};
    my $imgAref = $href->{$subDir}{'files'};

    print " ShowImageFiles()\n" if($debug);

    my $idx2 = $idx1+($numImages-1);
    $idx2    = $#$imgAref if($idx2 > $#$imgAref);

    my @imgSlice = @{$imgAref}[$idx1..$idx2];
    print " ". scalar(@imgSlice) . " image files\n" if($debug);
    print join("\n", @imgSlice) . "\n" if($debug);
    
    my $cmd = "sudo /usr/bin/fbi ";
    $cmd .= "-autozoom ";
    $cmd .= "-t $imgTimeSec ";
    $cmd .= "-T 1 ";
    $cmd .= "-d /dev/fb0 ";
    $cmd .= "-random ";
    $cmd .= "-once ";
    $cmd .= "-noverbose ";
    $cmd .= "-comments ";
    $cmd .= "@{$imgAref}[$idx1..$idx2]";
    $cmd .= "> /dev/null 2>&1 ";
    
    print " cmd: '$cmd'\n" if($debug);
    system($cmd);
    
    my $sleepTime = $imgTimeSec * ($idx2 + 1 - $idx1);
    print " sleepTime $sleepTime (s)\n" if($debug);
    sleep($sleepTime+1);
    
    # recompute start of next slice
    $idx1 = $idx2+1;
    $idx1 = 0 if($idx1 > $#$imgAref);
    
    # store new idx1 in hash
    $href->{$subDir}{'idx1'} = $idx1;

    # reshuffle image files if necessary
    if( $idx2 == $#$imgAref )
    {
	print " shuffling files\n" if ($debug);
	$href->{$subDir}{'files'} = [ shuffle(@{$href->{$subDir}{'files'}}) ];
    }



    
} # end of ShowImageFiles
