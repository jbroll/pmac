
proc set-expsecs  { setup tag args  } {set ::${setup}::${tag}expsecs  [expr int([set ::${setup}::${tag}timeleft]/ 1000)] }
proc set-elapsecs { setup tag args  } {set ::${setup}::${tag}elapsecs [expr int([set ::${setup}::${tag}elapsed]/ 1000)] }
proc set-exptotal { setup tag args } {
    set ::${setup}::${tag}elapsed  [set ::${setup}::${tag}total]
    set ::${setup}::${tag}totsecs  [expr int([set ::${setup}::${tag}total]/ 1000)]
}


class create clock {
    constructor { server setup tag } {

	if { $tag ne {} } { set pre $tag- }
	
	msg_srvproc $server ${pre}clk_set { exptime } [string map [list %setup $setup %tag $tag] {
	    set ::%setup::%tagtimeleft $exptime
	    set ::%setup::%tagtotal    $exptime
	}]
	msg_srvproc $server ${pre}clk_change { exptime } [string map [list %setup $setup %tag $tag] {
	    set ::%setup::%tagtimeleft [expr $exptime - ($::%setup::%tagtotal - $::%setup::%tagtimeleft)]
	    set ::%setup::%tagtotal    $exptime
	}]

	msg_srvproc $server ${pre}clk_start { } [string map [list %setup $setup %tag $tag] {
	    set ::%setup::%tagexptimer [expr $::%setup::%tagtimeleft * [preprocess::CYCLES_PER_MSEC] - 8388607]
	    set ::%setup::%tagexposing 1
	}]
	msg_srvproc $server ${pre}clk_stop     { } [string map [list %setup $setup %tag $tag] { set ::%setup::%tagexposing 0 }]
	msg_srvproc $server ${pre}clk_pause    { } [string map [list %setup $setup %tag $tag] { set ::%setup::%tagexposing 0 }]


	msg_publish $server ${tag}total     ::${setup}::${tag}total    
	msg_publish $server ${tag}timeleft  ::${setup}::${tag}timeleft 

	msg_publish $server ${tag}exptime   ::${setup}::total

	msg_publish $server ${tag}expsecs   ::${setup}::${tag}expsecs
	msg_publish $server ${tag}totsecs   ::${setup}::${tag}totsecs
	msg_publish $server ${tag}elapsecs  ::${setup}::${tag}elapsecs

	trace add variable ::${setup}::${tag}total    write "set-exptotal $setup $tag"
	trace add variable ::${setup}::${tag}timeleft write "set-expsecs  $setup $tag"
	trace add variable ::${setup}::${tag}elapsed  write "set-elapsecs $setup $tag"

    }
}

clock crate PMACBINO bino shutter1clk
clock crate PMACBINO bino shutter2clk

msg_srvproc $server clk_set    { exptime } { s1clk-clk_set    $exptime;  s2clk-clk_set    $exptime }
msg_srvproc $server clk_change { exptime } { s1clk-clk_change $exptime;  s2clk-clk_change $exptime }
msg_srvproc $server clk_start  {}          { s1clk-clk_start;            s2clk-clk_start	   }
msg_srvproc $server clk_pause  {}          { s1clk-clk_pause;            s2clk-clk_pause 	   }
msg_srvproc $server clk_stop   {}          { s1clk-clk_stop ;            s2clk-clk_stop 	   }

