
proc set-expsecs  { setup tag args  } {set ::${setup}::${tag}clkexpsecs  [expr int([set ::${setup}::${tag}clktimeleft]/ 1000)] }
proc set-elapsecs { setup tag args  } {set ::${setup}::${tag}clkelapsecs [expr int([set ::${setup}::${tag}clkelapsed]/ 1000)] }
proc set-exptotal { setup tag args } {
    set ::${setup}::${tag}clkelapsed  [set ::${setup}::${tag}clktotal]
    set ::${setup}::${tag}clktotsecs  [expr int([set ::${setup}::${tag}clktotal]/ 1000)]
}


oo::class create timer {
	variable setup tag

    constructor { server setup tag } {
	set [my varname server] $server
	set [my varname setup]  $setup
	set [my varname tag]    $tag


	msg_publish $server ${tag}clktotal     ::${setup}::${tag}clktotal    
	msg_publish $server ${tag}clktimeleft  ::${setup}::${tag}clktimeleft 

	msg_publish $server ${tag}clkexptime   ::${setup}::${tag}clktotal

	msg_publish $server ${tag}clkexpsecs   ::${setup}::${tag}clkexpsecs
	msg_publish $server ${tag}clktotsecs   ::${setup}::${tag}clktotsecs
	msg_publish $server ${tag}clkelapsecs  ::${setup}::${tag}clkelapsecs

	msg_publish $server ${tag}exposeMode   ::${setup}::${tag}exposeMode
	msg_publish $server ${tag}shutterWait  ::${setup}::${tag}shutterWait
	msg_publish $server ${tag}shutterSync  ::${setup}::${tag}shutterSync


	trace add variable ::${setup}::${tag}clktotal    write "set-exptotal $setup $tag"
	trace add variable ::${setup}::${tag}clktimeleft write "set-expsecs  $setup $tag"
	trace add variable ::${setup}::${tag}clkelapsed  write "set-elapsecs $setup $tag"
    }
    method clk_set { exptime } {
	set ::${setup}::${tag}clktimeleft $exptime
	set ::${setup}::${tag}clktotal    $exptime
    }
    method clk_change { exptime } {
	set ::${setup}::${tag}clktimeleft [expr $exptime - ([set ::${setup}::${tag}clktotal] - [set ::${setup}::${tag}clktimeleft])]
	set ::${setup}::${tag}clktotal    $exptime
    }

    method clk_start { } {
	set ::${setup}::${tag}clkexptimer [expr [set ::${setup}::${tag}clktimeleft] * [preprocess::CYCLES_PER_MSEC] - 8388607]
	set ::${setup}::${tag}clkexposing 1
    }
    method clk_stop     { } { set ::${setup}::${tag}clkexposing 0 }
    method clk_pause    { } { set ::${setup}::${tag}clkexposing 0 }
}


timer create s1clk PMACBINO bino shutter1
timer create s2clk PMACBINO bino shutter2

msg_srvproc PMACBINO clk_set    { exptime { clk both } }  { 
    switch $clk {
     1    { s1clk clk_set    $exptime }
     2    { s2clk clk_set    $exptime }
     both { s1clk clk_set    $exptime;  s2clk clk_set    $exptime }
    }
}
msg_srvproc PMACBINO clk_change { exptaime { clk both } }  { 
    switch $clk {
     1    { s1clk clk_change  $exptime }
     2    { s2clk clk_change  $exptime }
     both { s1clk clk_change  ;  s2clk clk_change $exptime }
    }
}
msg_srvproc PMACBINO clk_start  { { clk both } }  { 
    switch $clk {
     1    { s1clk clk_start  }
     2    { s2clk clk_start  }
     both { s1clk clk_start  ;  s2clk clk_start }
    }
}
msg_srvproc PMACBINO clk_pause  { { clk both } }  { 
    switch $clk {
     1    { s1clk clk_pause  }
     2    { s2clk clk_pause  }
     both { s1clk clk_pause  ;  s2clk clk_pause }
    }
}
msg_srvproc PMACBINO clk_stop   { { clk both } }  { 
    switch $clk {
     1    { s1clk clk_stop   }
     2    { s2clk clk_stop   }
     both { s1clk clk_stop   ;  s2clk clk_stop  }
    }
}
