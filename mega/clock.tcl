
    msg_srvproc PMACMEGA clk_start { exptime } {
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
	::pmac:command $::PMAC "i68=16"
    }
    msg_srvproc PMACMEGA clk_change { exptime } {
        ::pmac:command $::PMAC "i68=15"
	set ::mega::exptimer [expr $exptime * [preprocess::CYCLES_PER_MSEC] * 1000 - 8388607]
    }
    msg_srvproc PMACMEGA clk_continue { } { ::pmac:command $::PMAC "i68=16" }
    msg_srvproc PMACMEGA clk_stop     { } { ::pmac:command $::PMAC "i68=15" }
    msg_srvproc PMACMEGA clk_pause    { } { ::pmac:command $::PMAC "i68=15" }

