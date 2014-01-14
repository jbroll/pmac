
# shims.tcl: Collection of general shims and of shims for coordinate systems 
# that don't need any other specific code to merit their own file.

# Any safety checks here must error out; do not just return 0.

# shim for instrument-specific check process
#

shim bino-check {} {
#    puts "IN SHIM bino-check"
    if { !$::bino::Safe2Move } { error "Safe2Move not set?" }
    if { !$::bino::EncoderOK } { error "EncoderOK not set?" }
    return [shim:next bino-check]
}

# shim for SOG guider X axis
#
shim guideSX-check { where args } {

    switch $where {
     home {

	 if { !$::bino::maskArmHomed || $::bino::maskArmHomed && !$::bino::maskArmEngage } {
		    set ::bino::guideSXHomeToPLimit 0
	 } else   { set ::bino::guideSXHomeToPLimit 1 }

	 return 1
     }
     default { if { !$::bino::maskArmHomed } { error "cannot move SOG X : maskArm not homed" } }
    }
}

