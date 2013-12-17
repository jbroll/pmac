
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

    # BOZO: Add check for mask arm before moving SOG guider (collision possible) 
    #
    if { 0 } {
	error "cannot move SOG when mask arm is in the way"
    }

    return [shim:next guideSX-check $where {*}$args]
}

