
# axisampstatus.tcl: procs to get the Accelnet amp status for each axis,
# and to be called by layout to display them on the "Amps" tab in bbx.

# Adapted from axisbox.tcl, and needs code in axisbox.tcl
# source axisbox.tcl

# There is one Accelnet amp per axis. The full status bit from each amp
# is "astatus" in accnet.tcl.  

# These are the bits of interest in astatus, using the names from powserv/accnet.tcl, AccNetAStatusBits

set aStatusBits { short overvolt undervolt feedback phasing currentlimit \
		 voltlimit notenable ampdisabled ampreset ampfault nophase }

# Hints taken verbatim from the Copley ASCII Interface Programmer's Guide, sec 4.3 "Monitoring Status"
# http://hopper.si.edu/wiki/mmti/MMTI/Binospec/Manuals/ASCII_ProgrammersGuide.pdf

array set aStatusBitHints {
	short {Short circuit detected}
	overvolt {Over voltage}
	undervolt {Under voltage}
	feedback {Feedback error}
	phasing {Motor phasing error}
	currentlimit {Current output limited}
	voltlimit {Voltage output limited}
	notenable {Enable input not active}
	ampdisabled {Amplifier is disabled by software}
	ampreset {Amplifier has been reset}
	ampfault {Amplifier fault that was configured as latching has occurred}
	nophase {Phase not yet initialized}
}

# BOZO: how to get the status bits identified per axis?  <axis>AmpStatus?

# BOZO!  Just for initial testing

if {0} {
set _wfsXshort 0
set _wfsXovervolt 0
set _wfsXundervolt 0
set _wfsXfeedback 1
set _wfsXphasing 0
set _wfsXcurrentlimit 0
set _wfsXvoltlimit 0
set _wfsXnotenable 1
set _wfsXampdisabled 1
set _wfsXampreset 0 
set _wfsXampfault 1
set _wfsXnophase 1
}

set wfsXshort 0
set wfsXovervolt 0
set wfsXundervolt 0
set wfsXfeedback 1
set wfsXphasing 0
set wfsXcurrentlimit 0
set wfsXvoltlimit 0
set wfsXnotenable 1
set wfsXampdisabled 1
set wfsXampreset 0 
set wfsXampfault 1
set wfsXnophase 1

# Subscribe to amplifier status bits; this is like axissub in axisbox.tcl

proc bozosetup { axis } {
    foreach bit $::aStatusBits {
        switch $bit {
         default {
#                    limit ${axis}${bit}  _${axis}${bit} { $::GreenRed4 } {}
                    limit ${axis}${bit}  _${axis}${bit} 
         }
        }
    }
} 

proc axisampsub { server group axis } {
    foreach bit $::aStatusBits {
        switch $bit {
         default {
            msg_subscribe $server ${axis}${bit} ${axis}${bit} \
                    "limit ${axis}${bit}  _${axis}${bit} { $::GreenRed4 } {}" {} {} $group
         }
        }
    }
}

proc axisampcol { cs axis } {
    subst {

	& row { @ "$cs $axis" -font "-weight bold" @ {     } @ {     } [: bit $::aStatusBits name { S O U F P C V N D R FLT NP } { @ ::_wfsX$bit $name -hint "$::aStatusBitHints($bit)" }] }  
# BOZO restore this when axisampsub works
#	& row { @ "$cs $axis" -font "-weight bold" @ { } @ { } x [: bit $::aStatusBits name { S O U F P C V N D R FLT NP } { @ ::_$axis$bit $name -hint "$::aStatusBitHints($bit)" }] } - - - 
    }
}

proc axisampstatus { server args } {

    set reply [subst {
    	. -entry.width 3 -sticky news
    }]
    foreach { cs axes } $args {
	foreach axis $axes {
	    append reply [axisampcol $cs $axis]
        }
    }

    #puts " ----------------------"
    #puts $reply
    #puts " ----------------------"

    return $reply
}

