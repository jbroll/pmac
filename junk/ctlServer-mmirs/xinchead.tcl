# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc putsDBG {verbosity args} {
	if {$::DBGLevel < $verbosity} {return}
	eval puts $args
	flush stdout
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
# check ParseArgsDone, set if run through pmacctl master application
if [info exists env(PMACCTL_DEBUG)] {set ::DBGLevel $env(PMACCTL_DEBUG)} \
else                                {set ::DBGLevel 0}

parseArgv {
Syntax:  $::exName <arguments>
    -help        display this listing
    -stdout      generate PMAC code to standard output
    -pmac        generate PMAC code, upload to PMAC
    -v\[v*]       verbosity level, eg vv for 2, vvv for 3
} {
	{bool -stdout toUser   -default false}
	{bool -pmac   toPMAC   -default false}
	{rep  -v      DBGLevel               }
}

if $toUser {
	puts $::PMAC_CODE
	exit 0
}

package require clk
package require pmacIO

if {$simLevel ne "server"} {
	pmacIO::verbosity [expr $::DBGLevel < 2 ? 0 : $::DBGLevel] ;# skip pmacIO debug level 1
	pmacIO::open $env(PMACIO)

	if $toPMAC {
		pmacIO::reset
		after 40000
		pmacIO::upload "close\n"
		pmacIO::upload "$::PMAC_CODE\n"
	} else {
		pmacIO::upload "ENABLE PLC [preprocess::PLCInit]\n" ;# if necessary, loads mVars & enables PLCs
	}
}
