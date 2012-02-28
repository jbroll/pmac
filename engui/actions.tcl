


proc match { args } {
    if { $::Match } {
	$::match configure -background green
    } else {
	$::match configure -background red
    }
}
