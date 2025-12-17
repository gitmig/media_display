#!/usr/bin/perl -w
#
# Name: mediaDisplay.pl
#
# Desc: continous play of media files on raspberryPi
#
#


# standard modules
use strict;
use warnings;
use List::Util qw(shuffle);
use sigtrap qw(die normal-signals);
use File::Basename;    
use Getopt::Long;
use Cwd;

# modules needed to install with apt-get
use Data::Dumper;        # sudo apt-get install libdata-dump-perl
use File::Find::Rule;    # sudo apt-get install libfile-find-rule-perl
use File::Slurp;         # sudo apt-get install libfile-slurp-perl
use Switch;              # sudo apt-get install libswitch-perl
$Data::Dumper::Indent   = 1;
$Data::Dumper::Sortkeys = 1;
$Data::Dumper::Terse    = 1;

# get script name from command line
my ($scriptName) = fileparse($0, (".pl"));
my ($scriptDir)  = cwd();

# logfile handle
my $logFH;

# default options
my $logger       = 1;
my $debug        = 0;
my $dryRun       = 0;
my $imgForce     = 0;
my $baseDir      = "/mnt/flash";
my @mediaDirs    = ();
my @excludeDirs  = ();
my $configFile   = dirname($0) . "/$scriptName.cfg";
my $logDir       = "/var/log/$scriptName";
my $logFile      = "$scriptName.log." . TimeStamp("date");
my $useVLC       = 0;

# for announce video files
my $announceForce = 0;
my $avIdx1        = 0;

# special files
my $stopFile     = dirname($0) . "/stopfile";
my $refreshFile  = dirname($0) . "/refreshfile";

my $videoIntervalTimeSec      =  5 * 60;  # play videos for 5 mins
my $announceIntervalTimeSec   =  13 * 60;  # show announce every 13 mins


#default options hash
my %defaultOpts = (
    'logger'      => $logger,
    'debug'       => $debug, 
    'dryRun'      => $dryRun,
    'imgForce'    => $imgForce,
    'baseDir'     => $baseDir,
    'configFile'  => $configFile,
    'logDir'      => $logDir,
    'logFile'     => $logFile,
    'useVLC'      => $useVLC,
    );

# array options
@{$defaultOpts{'mediaDirs'}}   = @mediaDirs;
@{$defaultOpts{'excludeDirs'}} = @excludeDirs;

# option processing 
my @optSpec = ('debug|d', 
	       'dryRun|n', 
	       'imgForce|i',
	       'logger!',
	       'logDir=s',
	       'logFile=s',
	       'baseDir=s',
	       'configFile|cfg=s',
	       'mediaDirs|mediaDir|mDir=s@',
	       'excludeDirs|excludeDir|exDir=s@',
	       'useVLC|vlc',
    );


# Process command line options
my %cli = ();
GetOptions( \%cli, @optSpec);

# debug & dryrun interdependency
$debug = 1 if( exists($cli{'dryRun'}) && $cli{'dryRun'} );
$debug = $cli{'debug'} if(exists($cli{'debug'}));

# use configfile from command line (if provided)
$configFile = $cli{'configFile'} if(exists($cli{'configFile'}));


#############
# Main Loop 
#############

while (1)
{
    

    # Process config file options
    print " processing config file: '$configFile'\n" if($debug);
    my %cfg = ();
    if( -e $configFile) 
    {
	# read file into string
	my $cfgStr = File::Slurp::read_file($configFile);
	
	# remove comments
	$cfgStr =~ s/#.*//g;   
	
	# process options from string
	Getopt::Long::GetOptionsFromString($cfgStr, \%cfg, @optSpec);
	
	# debug & dryrun interdependency
	$debug = 1 if( exists($cfg{'dryRun'}) && $cfg{'dryRun'} );
	$debug = $cfg{'debug'} if( exists($cfg{'debug'}));
    }
    else
    {
	print " WARNING: Config file: '$configFile', NOT found\n";
    }
    
    # combine options [cli overwrites cfg overwrites default]
    my %opts = (%defaultOpts, %cfg, %cli);
    
    # extract option from %opts hash
    $baseDir     = $opts{'baseDir'};
    $configFile  = $opts{'configFile'};
    $debug       = $opts{'debug'};
    $dryRun      = $opts{'dryRun'};
    @excludeDirs = @{$opts{'excludeDirs'}};
    $imgForce    = $opts{'imgForce'};
    $logDir      = $opts{'logDir'};
    $logFile     = $opts{'logFile'};
    $logger      = $opts{'logger'};
    @mediaDirs   = @{$opts{'mediaDirs'}};
    $useVLC      = $opts{'useVLC'};
    
    #
    # check options
    #
    # base dir must be absolute path (Fatal error)
    if( $baseDir !~ /^\//)
    {
	print " ERROR: baseDir is not an absolute path, ";
	print "\$baseDir: '$baseDir'\n";
	exit;
    }

    # base dir must end with a /
    $baseDir .= "/"  if( $baseDir !~ /\/$/);

    # process options interdependency
    $debug = 1 if($dryRun);
    
    # prepend $baseDir to relative media dirs
    foreach my $d (@mediaDirs)
    {
	$d = "$baseDir$d" unless $d =~ /^\//;
    }
    
    # set @mediaDirs to $baseDir if @mediaDirs is not specified
    push(@mediaDirs, $baseDir) if( !@mediaDirs );
    
    # add the default "exclude" to the beginning of @excludeDirs
    unshift(@excludeDirs, "exclude") unless ( grep { /^exclude$/} @excludeDirs);
    
    # options print format
    my $excludeDirsList = join ", ", map { "'$_'" } @excludeDirs;
    my $mediaDirsList   = join ", ", map { "'$_'" } @mediaDirs;
    my @optsPrintFormat = (
	" baseDir: '$baseDir'\n",
	" configFile: '$configFile'\n",
	" useVLC: '$useVLC'\n",
	" debug: '$debug'\n",
	" dryRun: '$dryRun'\n",
	" excludeDirs: $excludeDirsList\n",
	" imgForce: '$imgForce'\n",
	" logDir: '$logDir'\n",
	" logFile: '$logFile'\n",
	" logger: '$logger'\n",
	" mediaDirs: $mediaDirsList\n",
	);
    
    if($debug)
    {
	# debug output of options hashes 
	print " \%defaultOpts " . Dumper(\%defaultOpts);
	print " \%cli " . Dumper(\%cli);
	print " \%cfg file:'$configFile' " . Dumper(\%cfg);
	print " (combined) \%opts " . Dumper(\%opts);
	
	# print options
	print " \n OPTIONS:\n";
	map { print $_} @optsPrintFormat;
	print "\n";
    }
    
    # setup logging
    if($logger)
    {
	# build full path to log file
	$logDir  = "$baseDir$logDir" unless $logDir =~ /^\//;
	$logFile = "$logDir/$logFile" unless $logFile =~ /^\//;
	
	print " logFile: '$logFile'\n" if($debug);
	my $logOpened = open ($logFH, ">>", $logFile) or
	    warn " WARNING: Can't open logfile: '$logFile'\n";
	$logger = 0 if(!defined $logOpened);
	print " logger: '$logger'\n" if($debug);
	
	# header for log file
	PrintLog(" [***] Starting '$0'\n");
	PrintLog(" OPTIONS\n");
	map { PrintLog(" $_") } @optsPrintFormat if($logger);
    }
    
    # media hash
    my %media     = ();
    my %videoTags = ();
    my %imageTags = ();
    
    # log media directory
    PrintLog(" Reading: $mediaDirsList\n");
    
    #  read video files (*.mp4) from '@mediaDirs'
    my $rule = File::Find::Rule->new; 
    $rule->or($rule->new
	           ->directory
	           ->name(@excludeDirs)
	           ->prune
	           ->discard,
	           $rule->new);
    
    my @videoFiles = $rule->name("*.mp4")->in(@mediaDirs);
    
    # print number of video files on debug
    print " ". scalar(@videoFiles) . " video files\n" if($debug);

    # shuffle loop
    my $randInt = RandInt(2, 5);  # random int between 2 and 5
    PrintLog(" Shuffle $randInt times\n");
    for (1..$randInt) { @videoFiles = shuffle(@videoFiles); }
    
    # exit if no video files found
    if( !@videoFiles )
    {
	my $msg = " ERROR: no '*.mp4' files found in $mediaDirsList";
        print "$msg\n";
	PrintLog("$msg\n");
        exit;
    }   

    # get unique list of video tags (video subdirs)
    foreach my $f (sort(@videoFiles))
    {
        ( my $t = dirname($f) ) =~ s/^$baseDir//;
        $videoTags{$t}++;
        print "tag: '$t'\n" if( $videoTags{$t} == 1 && $debug);
        print "video file: '$f'\n" if($debug);
    }
    
    # collect 'announce' video files
    my @announceVideoFiles = grep { /\/Announce\//}  @videoFiles;
    if(scalar(@announceVideoFiles))
    {
	print " Found " . scalar(@announceVideoFiles) . " announce video files\n" if($debug);
	@videoFiles = grep { ! /\/Announce\// } @videoFiles;
    }
    
    # output video count to logfile
    my $totalNumVideos = 0;
    foreach my $t (sort(keys(%videoTags)))
    {
	$totalNumVideos += $videoTags{$t};
	my $num = sprintf("%3d", $videoTags{$t});
	PrintLog("  $num videos: '$t'\n");
    }
    my $totalNum = sprintf("%3d", $totalNumVideos);
    PrintLog("  $totalNum total videos\n");
    

    #  Read image files (*.jpg) from '@mediaDirs'
    $rule = File::Find::Rule->new; 
    $rule->or($rule->new
                   ->directory
                   ->name(@excludeDirs)
                   ->prune
                   ->discard,
                   $rule->new);
    
    my @imageFiles = $rule->name("*.jpg")->in(@mediaDirs);

    # print number of images files on debug
    print " ". scalar(@imageFiles) . " image files\n" if($debug);

    # get unique list of image tags (subdirs)
    foreach my $f (@imageFiles)
    {
        #print "image file: '$f'\n" if($debug);
        ( my $p = dirname($f) )=~ s/^$baseDir//;
        #print "path: '$p'\n" if($debug);
        $imageTags{$p}++;
    }
    
    # collect image files 
    my $totalNumImageFiles = 0;
    foreach my $t (sort(keys(%imageTags)))
    {
        $media{$t}{'files'} = [shuffle(grep{/$t\/[^\/]+\.jpg/} @imageFiles )];
        $media{$t}{'idx1'}  = 0;
	$totalNumImageFiles += scalar(@{$media{$t}{'files'}});
	my $c = sprintf("%4d", scalar(@{$media{$t}{'files'}}) );
        PrintLog(" $c images '$t'\n");
    }
    my $totalImages = sprintf("%3d", $totalNumImageFiles);
    PrintLog(" $totalImages total images\n");

    my $videoStartTime    = time();
    my $announceStartTime = time();

    #
    # LOOP over all video files
    #
    foreach my $f (shuffle(@videoFiles))
    {
	# play video file
	PlayVideoFile($f);

        # terminate on stopFile
        if(-e $stopFile) 
	{ 
	    my $msg = " Exiting $0, '$stopFile' FOUND\n";
	    print "$msg";
	    PrintLog($msg);
	    unlink( $stopFile );
	    exit;
	}

        my $videoElapsedTime = time()-$videoStartTime;
        print " Elapsed video $videoElapsedTime of $videoIntervalTimeSec (s)\n" if($debug);
        
        my $imgTimeSec = 5;
        my $numImages  = 4;
    
        # 
        if( $videoElapsedTime >= $videoIntervalTimeSec or 
            $imgForce                        or
            $f =~ /formation/i               or
            $f =~ /step_in_time/i
            )
        {
            # get image sub-directory from video file name
            my $imageDir = "";
            foreach my $tag (reverse sort keys %media)
            {
		# array of tags to match ("2015_Nationals", "bottom") 
		#  from 2015_Nationals/bottom/*.jpg - imageTags key
                my @tags = split("/", $tag);
                # create pattern based on tag
                my $pattern = join(".*",@tags);
                $imageDir = $tag if($f =~ /$pattern/i);
                
                last if($imageDir ne "");
            }
            
        # check for 'default' image dir????
        # currently plays images in base dir if no $tag match
        
	    if($imageDir ne "")
            {
                print " using '$imageDir' image files\n" if ($debug);
                # adjust numImages base on image directory
                switch ($imageDir)
                {
                    case /nationals$/i { $numImages =  6 }
                    case /syllabus/i   { $numImages = 21 }
                    else               { $numImages = 15 }
                }
                ShowImageFiles($numImages, $imgTimeSec, $imageDir, \%media);
        
                # recompute start time
                $videoStartTime = time();
                sleep 1;
            } 
        } # end of if($elapsedTime >= $videoIntervalTimeSec )

        my $announceElapsedTime = time() - $announceStartTime;
        print " Elapsed announce $announceElapsedTime of $announceIntervalTimeSec (s)\n" if($debug);
    
	my $numAnnounce = 2;
        if( $announceElapsedTime >= $announceIntervalTimeSec  or
	    $announceForce
	    )
        {
	    # play a slice of @announceVideoFiles
	    my $idx2 = $avIdx1 + ($numAnnounce-1);
	    $idx2 = $#announceVideoFiles if($idx2 > $#announceVideoFiles);
		
	    print " Announce Video ($#announceVideoFiles), avIdx1: '$avIdx1, idx2: '$idx2'\n" if($debug);
	    # play video announcments
	    # foreach my $f (shuffle(@announceVideoFiles))
	    foreach my $f (shuffle(@announceVideoFiles[$avIdx1..$idx2]))
	    {
		PlayVideoFile($f);
	    }

	    # recompute start of next slice
	    $avIdx1 = $idx2+1;
	    $avIdx1 = 0 if($avIdx1 > $#announceVideoFiles);
	    
	    # reshuffle announce video files if necessary
	    if( $idx2 == $#announceVideoFiles )
	    {
		print " shuffling announce video files\n" if ($debug);
		@announceVideoFiles = shuffle(@announceVideoFiles);
	    }


	    # show announment images
            my $numImages  = 3;
            my $imgTimeSec = 6;
            my $imageDir     = "Announce";
            ShowImageFiles($numImages, $imgTimeSec, $imageDir, \%media);
            
            # recompute start time
            $announceStartTime = time();
            sleep 1;
        
        } # end of if($announceElapsedTime >= $announceIntervalTimeSec)
	
        # check for refresh file (reprocess media directory)
 	if( -e $refreshFile )
	{
	    my $msg = " Re-processing options, '$refreshFile' FOUND\n";
	    PrintLog($msg);
	    unlink( $refreshFile );
	    last;
	}
	

    } # end of foreach $f (@videoFiles)

    # only process once for debug mode
    last if ($debug);

    PrintLog(" Re-shuffeling video files\n");
    
} # end of while(true)

##################
# End of Main Loop 
##################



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

    # truncate full path for log output
    @imgSlice = map { s/$baseDir$imageDir\///; $_; } @imgSlice;
    PrintLog(" " . scalar(@imgSlice) . " images, $imageDir: " . join(", ", @imgSlice) ."\n");

    # return if not images to display
    return unless scalar (@imgSlice);
    my $cmd = "sudo /usr/bin/fbi ";
    $cmd .= "-a ";                # autozoom
    $cmd .= "-t $imgTimeSec ";
    $cmd .= "-T 1 ";              
    $cmd .= "-d /dev/fb0 ";
    $cmd .= "-random ";
    $cmd .= "-once ";
    $cmd .= "-noverbose ";
#    $cmd .= "-comments ";
    $cmd .= join ' ', map {qq("$_")} grep {$_} @{$imgAref}[$idx1..$idx2];
    $cmd .= " > /dev/null 2>&1 ";
    
    print " image cmd: '$cmd'\n" if($debug);
    system($cmd) unless($dryRun);
    
    my $sleepTime = $imgTimeSec * ($idx2 + 1 - $idx1);
    print " sleepTime $sleepTime (s)\n" if($debug);
    sleep($sleepTime+1) unless($dryRun);
    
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
    my ($mode) = @_;
    $mode = "log" if ( !defined $mode);

    my @abbr = qw(Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec);
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);

    my $monIdx = $mon;
    # adjust year and month
    $year += 1900;
    $mon  += 1;


    # default log format
    my $format = "%s %02d %02d:%02d:%02d";
    my $out = sprintf($format, $abbr[$monIdx], $mday, $hour, $min, $sec);

    if($mode eq "date")
    {
	$format = "%02d-%02d";
	$out = sprintf($format, $mon, $mday);
    }

    return  $out;
    
} # end of TimeStamp


sub PrintLog 
{
    print $logFH TimeStamp() . "@_" if($logger);

} # end of sub PrintLog()


sub PlayVideoFile
{
    my ($f) = @_; 

    system('clear') if(getpwuid($>) eq 'root');
    chomp($f);
    print " Playing '$f'\n" if($debug);
    
    # build video player command
    # OMXPLAYER
    my $cmd = "/usr/bin/omxplayer ";
    $cmd .= "--blank "  if(getpwuid($>) eq 'root');
    $cmd .= "--font-size 45 ";
    $cmd .= "--no-ghost-box " unless $f =~ /Heather Longhurst/;
    $cmd .= "--align center ";
    $cmd .= "\"$f\" ";
    $cmd .= "> /dev/null ";
 
    if ($useVLC) {
    	# VLC
	# $cmd = "/usr/bin/vlc ";
    	$cmd = "/usr/bin/cvlc ";
    	$cmd .= "-q ";
    	# $cmd .= "-vvv ";
	#$cmd .= "--intf rc ";
	# $cmd .= "ncurses ";
    	#    $cmd .= "--vout mmal_vout ";
    	$cmd .= "--fbdev /dev/fb0 ";
    	$cmd .= "--no-video-title-show ";
    	$cmd .= "--sub-text-scale 70 ";
    	$cmd .= "--play-and-exit ";
    	$cmd .= "\"$f\" ";
    }

    # video player command
    print " video cmd: '$cmd'\n" if($debug);
    
    # log video files played
    my $vf = $f;
    $vf =~ s/$baseDir//;
    PrintLog(" video: $vf\n");
    
    # execute command to play video file
    system($cmd) unless($dryRun);
    # sleep 1;
    
} # end of sub PlayVideoFile()

sub RandInt
{
    # returns a random integer between $X and $Y
    my ($X, $Y) = @_;
    return int( rand( $Y-$X+1 ) ) + $X; 

} # end of sub RandInt()
