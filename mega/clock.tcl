
if { 0 } {
    msg_srvproc PMACMEGA clk_start { exptime } {
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
	set ::mega::exposing 1
    }
    msg_srvproc PMACMEGA clk_change { exptime } {
	set ::mega::exposing 0
	set ::mega::exptotal $exptime
	set ::mega::exptime  $exptime
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
    }
    msg_srvproc PMACMEGA clk_continue { } { ::pmac:command $::PMAC "i68=16" }
    msg_srvproc PMACMEGA clk_stop     { } { ::pmac:command $::PMAC "i68=15" }
    msg_srvproc PMACMEGA clk_pause    { } { ::pmac:command $::PMAC "i68=15" }
}


    msg_srvproc PMACMEGA clk_start { exptime } {
	set ::mega::exptotal $exptime
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
	set ::mega::exposing 1
    }
    msg_srvproc PMACMEGA clk_change { exptime } {
	set ::mega::exposing 0
	set ::mega::exptime  $exptime
	set ::mega::exptotal $exptime
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
    }
    msg_srvproc PMACMEGA clk_continue { } { 
	set ::mega::exptimer ::mega::exptime
	set ::mega::exposing 1
    }
    msg_srvproc PMACMEGA clk_stop     { } { set ::mega::exposing 0 }
    msg_srvproc PMACMEGA clk_pause    { } { set ::mega::exposing 0 }
