#!/usr/bin/perl -w

use strict;
use warnings;
use List::Util qw(shuffle);
use sigtrap qw(die normal-signals);
use Switch;
use File::Find::Rule;
use File::Basename;

my $debug       = 0;
my $dryRun      = 0;
my $logger      = 1;
my $logFH;
$debug  = 1 if($dryRun);
$logger = 1 if($debug);
my $stopFile    = "/home/pi/stopfile";
my $refreshFile = "/home/pi/refreshfile";
my $logFile     = "/home/pi/logfile.log";
my $baseDir     = "/mnt/flash";

my $videoTimeSec =  5 * 60;
my $psaTimeSec   = 13 * 60;

open $logFH, ">", $logFile || warn " WARN: Can't open logfile: '$logFile'\n" if($logger);

while (1)
{
    # media hash
    my %media = ();
    
    my $startTime    = time();
    my $psaStartTime = time();
    my @excludeDirs = ("2015_Nationals", 
#                       "2015_Comp_Kickoff"
                       );
    # @excludeDirs = ();  
    my %videoTags = ();
    my %imageTags = ();

    # read media (*.mp4, *.jpg) from '$baseDir' directory
    print $logFH TimeStamp() . " Reading '$baseDir'\n";
    
    #  Video files (*.mp4)
    my $rule = File::Find::Rule->new; $rule->or($rule->new
                ->directory
                ->name(@excludeDirs)
                ->prune
                ->discard,
            $rule->new);
    my @videoFiles = $rule->name("*.mp4")->in($baseDir);
    
    # shuffle loop
    for (1..5) { @videoFiles = shuffle(@videoFiles); }
    
    print  join("\n", @videoFiles) . "\n" if($debug);
    
    # my @videoFiles = File::Find::Rule->file()->name("*.mp4")->in($baseDir);
    if( !@videoFiles )
    {
        print " ERROR: no '*.mp4' files found in $baseDir\n";
        exit;
    }   
    print " ". scalar(@videoFiles) . " video files\n" if($debug);
    foreach my $f (@videoFiles)
    {
        print "video file: '$f'\n" if($debug);
        my $p = dirname($f);
        $p =~ s/$baseDir\///;
        print "path: '$p'\n" if($debug);
        $videoTags{$p} = 1;
    }
    
    #  Image files (*.jpg)
    $rule = File::Find::Rule->new; $rule->or($rule->new
                         ->directory
                         ->name(@excludeDirs)
                         ->prune
                         ->discard,
                         $rule->new);
    
    my @imageFiles = $rule->name("*.jpg")->in($baseDir);
    print " ". scalar(@imageFiles) . " image files\n" if($debug);
    foreach my $f (@imageFiles)
    {
        #print "image file: '$f'\n" if($debug);
        my $p = dirname($f);
        $p =~ s/$baseDir\///;
        #print "path: '$p'\n" if($debug);
        $imageTags{$p} = 1;
    }
    
    foreach my $t (keys(%imageTags))
    {
        $media{$t}{'files'} = [ shuffle( grep { /$t/ } @imageFiles ) ];
        $media{$t}{'idx1'}  = 0;
        print " " . scalar(@{$media{$t}{'files'}}) . " '$t' image files\n" if($debug);       
    }
    
    foreach my $f (shuffle(@videoFiles))
    {
        system('clear');
        chomp($f);
        print " Playing '$f'\n" if($debug);
    
        # build video player command
        my $cmd = "/usr/bin/omxplayer ";
#        $cmd .= "--blank ";
        $cmd .= "--font-size 45 ";
        $cmd .= "--no-ghost-box ";
        $cmd .= "--align center ";
        $cmd .= "\"$f\" ";
        $cmd .= "> /dev/null ";
        
        # video player command
        print " video cmd: '$cmd'\n" if($debug);
        # log video files played
        $f =~ s/$baseDir\///;
        print $logFH TimeStamp() . " $f\n";

        system($cmd) unless($dryRun);
        # sleep 1;

        # terminate on stopFile
        if(-e $stopFile) { print " Exiting $0, '$stopFile' FOUND\n"; exit;}

        my $videoDeltaTime = time()-$startTime;
        print " Elapsed $videoDeltaTime of $videoTimeSec (s)\n" if($debug);
        
        my $imgTimeSec = 5;
        my $numImages  = 4;
    
        # DEBUG force image selection
        # $videoDeltaTime = $videoTimeSec + 1 if($debug);
        
        if( $videoDeltaTime >= $videoTimeSec or 
            $f =~ /formation/i )
        {
            # get image sub-directory from video file name
            my $imageDir = "";
            foreach my $tag (keys %media)
            {
               # array of tags to match ("2015_Nationals", "bottom") from 2015_Nationals/bottom/*.jpg - imageTags key
                my @tags = split("/", $tag);
                switch ($#tags)
                {
                    case 0 { $imageDir = $tag if($f =~ /$tags[0]/i) }
                    case 1 { $imageDir = $tag if($f =~ /$tags[0]/i && $f =~ /$tags[1]/i) }
                    else   { $imageDir = "" }
                    }
                last if($imageDir ne "");
            }
        
            if($imageDir ne "")
            {
                print " using '$imageDir' image files\n" if ($debug);
                # adjust numImages base on image directory
                switch ($imageDir)
                {
                    case /other/i    { $numImages =  6 }
                    case /syllabus/i { $numImages = 21 }
                    else             { $numImages = 15 }
                }
                ShowImageFiles($numImages, $imgTimeSec, $imageDir, \%media);
        
                # recompute start time
                $startTime = time();
                sleep 1;
            } 
        } # end of if($elapsedTime >= $videoTimeSec )

        my $psaDeltaTime = time() - $psaStartTime;
        print " Elapsed PSA $psaDeltaTime of $psaTimeSec (s)\n" if($debug);
    
        if( $psaDeltaTime >= $psaTimeSec)
        {
            my $numImages  = 5;
            my $imgTimeSec = 6;
            my $imageDir     = "PSA";
            ShowImageFiles($numImages, $imgTimeSec, $imageDir, \%media);
            
            # recompute start time
            $psaStartTime = time();
            sleep 1;
        
        } # end of if(time()-$psaStartTime >= $psaTimeSec)

        # check for refresh file (reprocess media directory)
        last if( -e $refreshFile );

        } # end of foreach $f (@videoFiles)
    
} # end of while(true)


sub GetFileList
{
    # get parameters
    my ($dir, $ext) = @_;
    my @files = File::Find::Rule->file()->name("*.$ext")->in($dir);
    # opendir(DIR, $dir) || die(" Can NOT open directory '$dir'");
    # my @files = grep(/\.${ext}$/i, map{"$dir/$_"} readdir(DIR));
    # closedir DIR;
    return \@files;
} # end of GetFileList()


sub ShowImageFiles
{
    # get parameters
    my ($numImages, $imgTimeSec, $imageDir, $href) = @_;
    my $idx1    = $href->{$imageDir}{'idx1'};
    my $imgAref = $href->{$imageDir}{'files'};

    print " ShowImageFiles()\n" if($debug);

    my $idx2 = $idx1+($numImages-1);
    $idx2    = $#$imgAref if($idx2 > $#$imgAref);

    my @imgSlice = @{$imgAref}[$idx1..$idx2];
    print " ". scalar(@imgSlice) . " image files\n" if($debug);
    print join("\n", @imgSlice) . "\n" if($debug);
    @imgSlice = map { s/$baseDir\///; $_; } @imgSlice;
    print $logFH TimeStamp() . " " . join(", ", @imgSlice) ."\n";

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
    
    print " image cmd: '$cmd'\n" if($debug);
    system($cmd) unless($dryRun);
    
    my $sleepTime = $imgTimeSec * ($idx2 + 1 - $idx1);
    print " sleepTime $sleepTime (s)\n" if($debug);
    sleep($sleepTime+1);
    
    # recompute start of next slice
    $idx1 = $idx2+1;
    $idx1 = 0 if($idx1 > $#$imgAref);
    
    # store new idx1 in hash
    $href->{$imageDir}{'idx1'} = $idx1;

    # reshuffle image files if necessary
    if( $idx2 == $#$imgAref )
    {
        print " shuffling files\n" if ($debug);
        $href->{$imageDir}{'files'} = [ shuffle(@{$href->{$imageDir}{'files'}}) ];
    }
} # end of ShowImageFiles

sub TimeStamp
{
    my @abbr = qw(Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec);
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);
    $year += 1900;

    my $out = "$abbr[$mon] $mday $hour:$min";
    return  $out;
    
} # end of TimeStamp