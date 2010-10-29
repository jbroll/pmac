#!/usr/bin/env tclsh8.5

lappend auto_path $env(MMTITCL) .

foreach conf [glob -directory conf/ *.conf] {
	lappend configs [regsub {^.*/} [regsub {.conf$} $conf ""] ""]
}
if {[llength $configs] == 0} {
	error "Found 0 configurations in: conf/"
}
set bashcmd ""

switch -- [lindex $argv 0] {
	-all {
		foreach conf $configs {
			append bashcmd "
				cd ctlServer/ ;
					rm -f ../conf/mos.tab ;
					cp -p /data/mmti/etc/mmirs/pmacctl/mos.tab  ../conf/mos.tab ;
					rm -f ../exec/${conf}.tcl ;
					./build.tcl -setup $conf -clients ;
					rm -f ../exec/pmac$conf ;
					xinc ../exec/${conf}.tcl > ../exec/pmac$conf ;
					chmod +x ../exec/pmac$conf ;
				cd ../engGUI/ ;
					rm -f ../exec/${conf}eng ;
					./build.tcl -setup $conf ;
					rm -f ../exec/eng$conf ;
					xinc ../exec/${conf}eng > ../exec/eng$conf ;
					chmod +x ../exec/eng$conf ;
			"
		}
	}
	-install {
		foreach conf $configs {
			append bashcmd "
				rm -f $env(MMTI)/sbin/pmac$conf
				rm -f $env(MMTI)/sbin/eng$conf
				rm -f $env(MMTI)/MSGINIT/${conf}pmac.rc
				cp exec/pmac$conf $env(MMTI)/sbin/.
				cp exec/eng$conf  $env(MMTI)/sbin/.
				cp conf/${conf}pmac.rc  $env(MMTI)/MSGINIT/${conf}pmac.rc
			"
		}
	}
}

puts  "bashcmd: $bashcmd"
exec bash -c "
	$bashcmd
"
