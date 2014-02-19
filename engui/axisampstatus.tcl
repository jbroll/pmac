
# axisampstatus.tcl: procs to get the Accelnet amp status for each axis,
# and to be called by layout to display them on the "Amps" tab in bbx.
#
# There is one Accelnet amp per axis. The full status bit from each amp
# is "astatus" in accnet.tcl.  

# inner bench axes:
set iBAmpAxes {
    maskArm maskElev 
    guide1X guide1Focus guide2X guide2Focus guideSX guideSFocus	
    wfsX wfsY wfsFocus 
}

# lower bench axes:
set lBAmpAxes {
    filterArm filterElev grating1Arm grating1Tilt grating2Arm grating2Tilt
    shutter1SmallBlade shutter1LargeBlade shutter2SmallBlade shutter2LargeBlade
}

set AmpAxes [concat $iBAmpAxes $lBAmpAxes]



# These are the bits of interest in astatus, using the names from powserv/accnet.tcl, AccNetAStatusBits
#
set aStatusBits { short overvolt undervolt feedback phasing currentlimit \
		 voltlimit notenable ampdisabled ampreset ampfault nophase }


# Hints taken verbatim from the Copley ASCII Interface Programmer's Guide, sec 4.3 "Monitoring Status"
# http://hopper.si.edu/wiki/mmti/MMTI/Binospec/Manuals/ASCII_ProgrammersGuide.pdf
#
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

# Subscribe to amplifier status bits; this is like axissub in axisbox.tcl
#
proc axisampsub { server group axes } {
    foreach axis $axes { 
	foreach bit $::aStatusBits {
	    switch $bit {
	     default {
		msg_subscribe $server ${axis}${bit} ${axis}${bit} \
			"limit ${axis}${bit}  _${axis}${bit} { $::GreenRed4 } {}" {} {} $group
	     }
	    }
	}
    }
}

layout.define axisamprow { axis } {
    [: bit $::aStatusBits name { S O U F P C V N D R LF NP } {
	@ ::_$axis$bit $name -width 2 -hint "$::aStatusBitHints($bit)"
    }]
} 

layout.define axisampstatus { axes } {
    . -sticky nws
      -label.justify l
      -label.anchor w

    [: axis $axes { & @ $axis [axisamprow $axis] }]
}

