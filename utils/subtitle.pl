#!/usr/bin/perl -w

use strict;
use warnings;
use Cwd;
use File::Basename;

my $comp     = "";
my $line1    = "";
my $line2    = "";
my $filename = "";
my $perf = "";
my $routine = "";

$comp = "2015 Dancesport Championship";
$comp = "2016 Vancouver Challenge Cup";
$comp = "2016 Quest for the Best";
$comp = "2016 DanceSport Nationals";
$comp = "2016 Portland Open";
$comp = "2016 Seattle Star Ball";
$comp = "2016 Delta Cup";
$comp = "2017 Quest for the Best";
$comp = "2017 Competition Kickoff";
$comp = "2017 Healthy Auburn Resource Expo";
$comp = "2017 DanceSport Nationals";
$comp = "2019 Vancouver Challenge Cup";
$comp = "2019 Quest for the Best";
$comp = "2019 Competition Kickoff";
$comp = "2019 DanceSport Nationals";
$comp = "2019 Seattle Star Ball";
$comp = "2019 Quest for the Best";
$comp = "2019 Dancesport Festival";
$comp = "2019 Coming Home";
$comp = "2020 Mosaic";
$comp = "2020 Come As You Are";
$comp = "2021 simple + true";
$comp = "2021 PBD Fall Showcase";
$comp = "2021 Extreme Dancesport Invitational";
$comp = "2021 Seattle Star Ball";
$comp = "2021 Only Love";
$comp = "2021 Fall Adult Showcase";
$comp = "2022 Utah DanceSport Challenge";
$comp = "2022 DanceSport Nationals";
$comp = "2022 PBD Spring Showcase";

my $dir = Cwd::getcwd();

my @dirList = GetDirList($dir);

@dirList = grep { /\.mp4$/ } @dirList;


foreach my $file (@dirList)
{
	# DEBUG
	# print "$file";
	
	# $file = "00080-Faith - Junior A Team (Jive)"
	if ( $comp =~ /Showcase/ )  # for showcase 
	{
		# 2022 Spring Showcase		
		if ($comp =~ /2022/) 
		{
			# remove leading number and file extension
			($line2) = $file =~ /^\d+\-(.+)\.mp4/;

			$perf = "";
			$routine = "";
			# capture $1 [performer] $2 [routine]
			$line2 =~ /(.+)\s-\s(.+)/;
			$perf = $1;
			$routine= $2 if($2);
			# DEBUG
			# print "\n$perf";
			# print "\n$routine\n";
			
			# add quotes around the routine name
			if ($routine) 
			{
				if ($perf =~ /Academy/ || $perf =~ /Open/ ) 
				{ 
					$line2 = "$perf - $routine";
				} else {
					$line2 = "$perf - \"$routine\"";
				}
			}
#			$line2 = "$1 - \"$2\"";
			$line2 =~ s/wAlternates/\(w\/Alternates\)/      if ($line2 =~ /wAlt/);
			$line2 =~ s/ A / \'A\' /      if ($line2 =~ / A /);
			$line2 =~ s/ B / \'B\' /      if ($line2 =~ / B /);
			$line2 =~ s/ B1 / \'B1\' /    if ($line2 =~ / B1 /);
			$line2 =~ s/ B2 / \'B2\' /    if ($line2 =~ / B2 /);
			
			$line1 = "";

		} else {
			# remove leading number and file extension
			($line2) = $file =~ /^\d+\-(.+)\.mp4/;
			# capture $1 [routine] $2 [performer]
			$line2 =~ /(.+)\s-\s(.+)/;
			
			# add quotes around the routine name
			$line1 = "\"$1\"";
			$line2 = "$2";
		
		}
	
	
	}

    if( $comp =~ /Come As/ ) # for straming concert
	{
		## special processing for 'Behind The Scenes'
		if ( $file =~ /BONUS/ )
		{
			if ( $file =~ /Pacific Ballroom Dance/ ) {
				# $file = "BONUS Youth Premier - Opener - Pacific Ballroom Dance.mp4"
				$line1 = "";
				# remove leading 'BONUS' and trailing 'Pacific Ballroom Dance'
				($line2) = $file =~ /^BONUS (.+)\s-\sPacific Ballroom Dance.mp4/;
				# add quotes to routine
				if ($line2 =~ /-/ && $line2 =~ /Human/)
				{
					$line2 =~ s/- /- \"/;
					$line2 .= "\"";
				}	
			
				# append 'Behind The Scenes'
				$line2 .= " [Behind The Scenes]";
			} else {
				# $file = "22-BONUS Thursday - Adam Lee & Rachel Ma.mp4"
				$line1 = "";
				# remove leading 'BONUS' and extension
				($line2) = $file =~ /^\d+\-BONUS (.+).mp4/;
				#  capture $1 [routine name] and $2 [couple]
				$line2 =~ /(.+)\s-\s(.+)/;
				# couple followed by routine in quotes
				$line2 = "$2 - \"$1\"";
			}	
		} else {
			# $file = "02-At This Table - Pacific Ballroom Dance - Youth Premier Team.mp4"
			$line1 = "";
			# remove leading numbers and file extension
			($line2) = $file =~ /^\d+\-(.+)\.mp4/;
			#  capture $1 [routine] and $2 [team name]
			$line2 =~ /(.+)\s-\s.+\s-\s(.+)/;
			# Team first then quotes around routine
			$line2 = "$2 - \"$1\"";
			# remove the " Team"
			$line2 =~ s/ Team//;
		}
	}

	if( $comp =~ /Kickoff/ || 
	    $comp =~ /Expo/    ||
		$comp =~ "Coming Home" ||
		$comp =~ /Mosaic/ ||
		$comp =~ /simple/ ||
		$comp =~ "Only Love"
		)
	{
        # $file = "00652-PBD Junior Premier - Final Answer"
		$line1 = "";
		# remove leading number and file extension
		($line2) = $file =~ /^\d+\-(.+)\.mp4/;
		# capture $1 [team name] $2 [routine]
		$line2 =~ /(.+\s-\s)(.+)/;
		# add quotes around the routine name
		$line2 = "$1\"$2\"";
	}

    if( $comp =~ "Championship" || 
	    $comp =~ "Festival")
    {
        # $file = "00270-Amateur Novice Latin (Round 1) Trevor Migliore & Brynn Stapley (Samba).mp4";
        ($line1, $line2) = $file =~ /^\d+\-(.+)\(.+\)\s-\s(.+)\.mp4/;
    }

    if( $comp =~ "Vancouver Challenge Cup" || 
	    $comp =~ "Portland Open"           || 
	    $comp =~ "Seattle Star Ball"       || 
        $comp =~ "Delta Cup"         
		)
    {
        ($line1, $line2) = $file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
    }
    if( $comp =~ /Quest/          
	    )
    {
		# Quest for the Best
		# $file = "00593-Youth Novice Latin (Final) - Trevor Migliore & Brynn Stapley (Cha Cha)";
        ($line1, $line2) = $file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
        $line1 =~ s/\(Semifinal\)//       if($line1 =~ /\(Semifinal\)/);
        $line1 =~ s/\(Quarterfinal\)//    if($line1 =~ /\(Quarterfinal\)/);
        $line1 =~ s/\(Quarter\-Final\)//  if($line1 =~ /\(Quarter\-Final\)/);
        $line1 =~ s/\(Semi\-Final\)//     if($line1 =~ /\(Semi\-Final\)/);
        $line1 =~ s/\(Final\)//           if($line1 =~ /\(Final\)/);

		# for Formation Teams	
		# $file = "00312-PBD Junior Premier - You Are My Sunshine.mp4"
		if ($line1 =~ /^PBD||USA||Olympic/) { # add quotes around the formation team routine name 
			$file =~ /^\d+\-(.+)\s-\s(.+)\.mp4/;
			$line2 = "$1 - \"$2\"";
			$line1 = "";
		}
		
    }

    if( $comp =~ "Nationals" ||
		$comp =~ "Extreme"   ||
		$comp =~ "Challenge"
		)
    {
		# 01067-Youth Smooth Championship (Round 1) - Jason Brooks & Nichole Hrouda (Waltz).mp4
        # 01321-Preteen Latin Formation (Final) - PBD Preteen Premier - Elvis (1st Place)
        ($line1, $line2) = $file =~ /^\d*\-*(.+?)\s-\s(.+)\.mp4/;
        
		if ($line1 =~ /Formation/i ||
			$line1 =~ /Medley/i ||
			$line1 =~ /Showdance/i 
		) {  # add quotes around the formation routine name
			$line2 =~ /(.+\s-\s)(.[^(.]+\b)(.+)/;
			$line2 = "$1\"$2\"$3";
		} else {
			# remove round designation -- (Round 1) unless it's a (Final)
		    $line1 =~ s/\(.+\)//  if( ($line1 =~ /\)$/) && ($line1 !~ /(Final)/) );
		}
		# print $line1;

    }
	
	# setup first line ($line1)
	if ($line1 eq "") {
		$line1 = $comp;
	} else {	
		$line1 = "$comp - $line1";
	}
	
    ( $filename = $file ) =~ s/mp4$/srt/;
    open(my $fh, '>', $filename) or die "Could not open file '$filename' $!";


    print $fh "1\n";
    print $fh "00:00:00,000 --> 00:08:00,000\n";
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
