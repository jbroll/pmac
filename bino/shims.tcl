
# shims.tcl: Collection of general shims and of shims for coordinate systems 
# that don't need any other specific code to merit their own file.

# shim for instrument-specific check process
#
shim bino-check { args } {
# BOZO remove when this works    if {  $::bino::EStop == $::bino::EStopErrorState } { error "EStop is pressed" }

# BOZO remove when this works    if { !$::Match           } { error "PMAC program does not match" }
    puts ""
    puts "In bino-check shim"
    puts ""
    if { !$::bino::Safe2Move } { error "Safe2Move not set?" }
    if { !$::bino::EncoderOK } { error "EncoderOK not set?" }
    shim:next bino-check {*}args
}

# shim for SOG guider X axis
#
shim guideSX-check { where args } {

    # BOZO: Add check for mask arm before moving SOG guider (collision possible) 
    #
    if { 0 } {
	error "cannot move SOG when mask arm is in the way"
    }

    shim:next guideSX-check $where {*}$args
}

