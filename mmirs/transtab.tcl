
source /data/mmti/src/mmtitcl/starbase.tcl
source /data/mmti/src/mmirsbox/2d.tcl

proc transform-check { setup cname { file {} } } {
    if { ![info exists ::${setup}::trans($cname,file)] 	\
      || [set ::${setup}::trans($cname,mtime)] > [file mtime [set ::${setup}::trans($cname,file)]] } {

	if { $file ne {} } {
	    set ::${setup}::trans($cname,file) $file
	}

	set ::${setup}::trans($cname,fwd)   [transform-from-starbase [set ::${setup}::trans($cname,file)]]
	set ::${setup}::trans($cname,rev)   [inverse [set ::${setup}::trans($cname,fwd)]]
	set ::${setup}::trans($cname,mtime) [file mtime $::env(MMTIETC)/$setup/$cname.transform]
    }
}

proc transform-apply { setup cname dir args } {
    transform [set ::${setup}::trans($cname,$dir)] {*}$args
}

proc transform-from-starbase { file } {
    starbase_read T $file
    foreach { angle sx sy tx ty zoom } { 0 1 1 0 0 1 } break

    starbase_foreachrow T -colvars {
	set $NAME $BASIS
    }
    transforms [rotate [expr -($angle)] r] [scale $sx $sy] [translate $tx $ty] [scale $zoom $zoom]
}


