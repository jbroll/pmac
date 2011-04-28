
    msg_publish PMACMEGA total     ::mega::total    
    msg_publish PMACMEGA timeleft  ::mega::timeleft 

    msg_srvproc PMACMEGA clk_set { exptime } {
	set ::mega::exposeMode 2
	set ::mega::exposing   0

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

    proc set-exptotal { args } {
	set ::mega::elapsed $::mega::total
	set ::mega::totsecs  [expr int($::mega::total/ 1000)]
    }

    proc set-expsecs  { args } {set ::mega::expsecs  [expr int($::mega::timeleft/ 1000)] }
    proc set-elapsecs { args } {set ::mega::elapsecs [expr int($::mega::elapsed/ 1000)] }

    msg_publish PMACMEGA exptime   ::mega::total

    msg_publish PMACMEGA expsecs   ::mega::expsecs
    msg_publish PMACMEGA totsecs   ::mega::totsecs
    msg_publish PMACMEGA elapsecs  ::mega::elapsecs

    trace add variable ::mega::total    write set-exptotal

    trace add variable ::mega::timeleft write set-expsecs
    trace add variable ::mega::elapsed write set-elapsecs



if 0 {
	set drktimer 838807

}
