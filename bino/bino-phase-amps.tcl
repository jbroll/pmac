
proc starbase_hash { table op col1 col2 } {
    upvar $table T

    switch $op {
	make {
	    starbase_foreachrow T -colvars {
		set T($col1,hash,[set $col1]) [set $col2]
	    }

	    return
	} 
	lookup {
	    return $T($col1,hash,$col2)
	}
	default { error Huh? }
    }
}

proc amp-set { args } { msg_cmd AMPSBINO "amp-set $args" }
proc amp-get { args } { msg_cmd AMPSBINO "amp-get $args" }

proc phase-amp { amp off } {
    set rap [mcu RAP $amp]
    set pha [expr { int(int($rap/32768.0*4*360)%360+$off) }]

    amp-set $amp phase $pha

    set get [amp-get $amp phase]

    puts "phased $amp : $rap $pha : $get"
}


proc phase-amps { { amps {} } } {
puts HERE
catch {
    starbase_read Offs $::env(MMTIETC)/bino/phase.tab
    starbase_hash Offs make axis off_Avg

    if { $amps eq {} } {
	 set amps "6 8 9 10 18 21 22"
    }

    foreach amp $amps {
	set moto [expr $amp+1]

	set axis [::preprocess::MotorAxis$moto]

	puts "Phase $axis $moto $amp"

	phase-amp $amp [starbase_hash Offs lookup axis $axis]
    }
} reply; puts $reply
}

