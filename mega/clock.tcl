
    msg_publish PMACMEGA total     ::mega::exptotal    
    msg_publish PMACMEGA timeleft  ::mega::timeleft 

    msg_publish PMACMEGA elapsed   ::mega::elapsed    

    msg_srvproc PMACMEGA clk_set { exptime } {
	set ::mega::exposing 0
	set ::mega::timeleft $exptime
	set ::mega::total    $exptime
    }
    msg_srvproc PMACMEGA clk_change { exptime } {
	set ::mega::timeleft [expr $exptime - ($::mega::total - $::mega::timeleft)]
	set ::mega::total    $exptime
    }

    msg_srvproc PMACMEGA clk_start { } {
	set ::mega::exptimer [expr $::mega::timeleft * [preprocess::CYCLES_PER_MSEC] - 8388607]
	set ::mega::exposing 1
    }
    msg_srvproc PMACMEGA clk_stop     { } { set ::mega::exposing 0 }
    msg_srvproc PMACMEGA clk_pause    { } { set ::mega::exposing 0 }

    proc set-exptotal { args } { set ::mega::exptotal [expr int($::mega::total    / 1000.0)] }
    proc set-exptime  { args } { set ::mega::exptime  [expr int($::mega::timeleft / 1000.0)] }

    msg_publish PMACMEGA exptime   ::mega::exptime
    msg_publish PMACMEGA exptotal  ::mega::exptotal

    trace add variable ::mega::total    write set-exptotal
    trace add variable ::mega::timeleft write set-exptime
