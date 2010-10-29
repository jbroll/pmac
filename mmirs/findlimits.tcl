#!/data/mmti/bin/wish

lappend auto_path $env(MMTITCL)

set conf {
	m6000->X:\$78200,16 ; axis  1 H limit
	m6002->X:\$78200,18 ; axis  1 M limit
	m6001->X:\$78200,17 ; axis  1 P limit
	m6003->X:\$78200,19 ; axis  1 U limit

	m6004->X:\$78208,16 ; axis  2 H limit
	m6006->X:\$78208,18 ; axis  2 M limit
	m6005->X:\$78208,17 ; axis  2 P limit
	m6007->X:\$78208,19 ; axis  2 U limit

	m6008->X:\$78210,16 ; axis  3 H limit
	m6010->X:\$78210,18 ; axis  3 M limit
	m6009->X:\$78210,17 ; axis  3 P limit
	m6011->X:\$78210,19 ; axis  3 U limit

	m6012->X:\$78218,16 ; axis  4 H limit
	m6014->X:\$78218,18 ; axis  4 M limit
	m6013->X:\$78218,17 ; axis  4 P limit
	m6015->X:\$78218,19 ; axis  4 U limit

	m6016->X:\$78300,16 ; axis  5 H limit
	m6018->X:\$78300,18 ; axis  5 M limit
	m6017->X:\$78300,17 ; axis  5 P limit
	m6019->X:\$78300,19 ; axis  5 U limit

	m6020->X:\$78308,16 ; axis  6 H limit
	m6022->X:\$78308,18 ; axis  6 M limit
	m6021->X:\$78308,17 ; axis  6 P limit
	m6023->X:\$78308,19 ; axis  6 U limit

	m6024->X:\$78310,16 ; axis  7 H limit
	m6026->X:\$78310,18 ; axis  7 M limit
	m6025->X:\$78310,17 ; axis  7 P limit
	m6027->X:\$78310,19 ; axis  7 U limit

	m6028->X:\$78318,16 ; axis  8 H limit
	m6030->X:\$78318,18 ; axis  8 M limit
	m6029->X:\$78318,17 ; axis  8 P limit
	m6031->X:\$78318,19 ; axis  8 U limit

	m6032->X:\$79200,16 ; axis  9 H limit
	m6034->X:\$79200,18 ; axis  9 M limit
	m6033->X:\$79200,17 ; axis  9 P limit
	m6035->X:\$79200,19 ; axis  9 U limit

	m6036->X:\$79208,16 ; axis 10 H limit
	m6038->X:\$79208,18 ; axis 10 M limit
	m6037->X:\$79208,17 ; axis 10 P limit
	m6039->X:\$79208,19 ; axis 10 U limit

	m6040->X:\$79210,16 ; axis 11 H limit
	m6042->X:\$79210,18 ; axis 11 M limit
	m6041->X:\$79210,17 ; axis 11 P limit
	m6043->X:\$79210,19 ; axis 11 U limit

	m6044->X:\$79218,16 ; axis 12 H limit
	m6046->X:\$79218,18 ; axis 12 M limit
	m6045->X:\$79218,17 ; axis 12 P limit
	m6047->X:\$79218,19 ; axis 12 U limit

	m6048->X:\$79300,16 ; axis 13 H limit
	m6050->X:\$79300,18 ; axis 13 M limit
	m6049->X:\$79300,17 ; axis 13 P limit
	m6051->X:\$79300,19 ; axis 13 U limit

	m6052->X:\$79308,16 ; axis 14 H limit
	m6054->X:\$79308,18 ; axis 14 M limit
	m6053->X:\$79308,17 ; axis 14 P limit
	m6055->X:\$79308,19 ; axis 14 U limit

	m6056->X:\$79310,16 ; axis 15 H limit
	m6058->X:\$79310,18 ; axis 15 M limit
	m6057->X:\$79310,17 ; axis 15 P limit
	m6059->X:\$79310,19 ; axis 15 U limit

	m6060->X:\$79318,16 ; axis 16 H limit
	m6062->X:\$79318,18 ; axis 16 M limit
	m6061->X:\$79318,17 ; axis 16 P limit
	m6063->X:\$79318,19 ; axis 16 U limit
}

array set confvars { }
array set confstat { }
set confvarl { }
set lastaxs NA

msg_client PMACMMIRS

foreach confline [split $conf "\n"] {
	if {[string trim $confline] eq ""} \
		continue

	msg_cmd PMACMMIRS "command {$confline}"
	puts -nonewline "." ; flush stdout
	after 70 ;# give it room to breathe

	set var [string trim $confline]
	set var [regsub -- {->.*$} $var ""]
	set tgt [regsub {^.*axis +} $confline ""]
	set tgt [regsub { limit$} $tgt ""]
	set axs [lindex $tgt 0]
	set lmt [lindex $tgt 1]
	set confvars($var) $axs,$lmt
	set confstat($axs,$lmt) NA
	lappend confvarl $var

	if {$lastaxs ne $axs} {
		set lastaxs $axs
		pack [frame .ax${axs}] -anchor e
		pack [label .ax${axs}.lbl -text "$axs: " -font {sans-serif 16}] -side left
	}
	pack [label .ax${axs}.lim${lmt} -text "$lmt" -font {sans-serif 16 bold} -fg yellow] -side left
}

proc update_confstat { } {
	global confstat confvars confvarl
	for {set i 0} {$i < [llength $confvarl]} {incr i 25} {
		set partvarl [lrange $confvarl $i [expr $i + 25]]
		set stats [msg_cmd PMACMMIRS "command {$partvarl}"]
		set stats [regsub -all {<[^>]*>} $stats " "]

		foreach var $partvarl stat $stats {
			if {$confstat($confvars($var)) ne $stat} {
				set $confstat($confvars($var)) $stat

				set axs [lindex [split $confvars($var) ,] 0]
				set lmt [lindex [split $confvars($var) ,] 1]

				if {$stat eq "0"} {
					.ax${axs}.lim${lmt} configure -fg green
				} else {
					.ax${axs}.lim${lmt} configure -fg red
				}
			}
		}
	}

	after 500 update_confstat
} ; after 100 update_confstat

