#!/data/mmti/bin/tclkit8.6
#

source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/msg/msg.tcl

msg_client POWSBINO
msg_client PMACBINO

proc mcu { args } {
    msg_cmd PMACBINO "mcu $args"
}

proc mcu { args } {
    puts  $::MCU "$args\r"
    flush $::MCU

    set reply [gets $::MCU]

    switch [lindex $args 0] {
     RAP {
	if { [lindex $reply 1] != 0 } {
	    error "MCU Comm Error : $reply"
	}

	return [lindex $reply 2] }
    }
}

proc offset { amp } {
	if { ! [msg_get PMACBINO Safe2Move] } { 
	    puts "Safe2Move not set?"
	    exit 
	}

	set moto [expr $amp+1]

	set axis [msg_cmd PMACBINO "unmap MotorAxis$moto"]
	set cs   [msg_cmd PMACBINO "unmap ${axis}Coord"]
	set cnum [msg_cmd PMACBINO "unmap ${axis}CNumber"]

	set held [msg_cmd PMACBINO "unmap ${axis}BrakeHeldState"]
	set free [msg_cmd PMACBINO "unmap ${axis}BrakeFreeState"]

	msg_set PMACBINO ${cs}BrakeOverride 1
	msg_set PMACBINO ${axis}Brake   $free
	msg_set PMACBINO ${axis}AmpEnbl 0

	msg_set PMACBINO ${axis}AmpEnbl 0
	amp $amp r					; after 2000
	msg_set PMACBINO ${axis}AmpEnbl 1		; after 5000
	msg_set PMACBINO ${axis}AmpEnbl 0

	set pha [amp-get $amp phase]
	set rap [mcu RAP $amp]

	puts "$axis\t$rap\t$pha"

	msg_set PMACBINO ${axis}AmpEnbl 0
	amp $amp r					; after 2000
	msg_set PMACBINO ${axis}AmpEnbl 1		; after 5000

	msg_cmd PMACBINO "pmac &2#${moto}J^600"		; after 5000
}

switch [lindex $argv 0] {
 RAP {
    set amp [lindex $argv 1]

    while 1 {
	puts "[mcu RAP $amp] [amp-get $amp phase]"; after 1000
    }
 }

 sample-offset {
    set argv [lrange $argv 1 end]
    if { $argv eq {} } {
	 set argv "6 8 9 10 18 21 22"
    }

    foreach amp $argv {
	for { set i 0 } { $i < 10 } { incr i } { offset $amp }
    }
 }
}

