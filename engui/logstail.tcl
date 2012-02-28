
set ::logs /data/mmti/bino

proc text-append { w fp } {
    if { [$w bbox "end - 1 line"] ne {} } {
	set adjust 1
    } else { 
	set adjust 0
    }

    while { [gets $fp line] != -1 } {
        $w insert end $line
        $w insert end \n
    }
    if { $adjust } { 
	$w see "end - 1 line"
    }
}

proc tail { log command { tell 0 } } {
  try {
    if { [file exists $log] && [file size $log] > $tell } {
        set   fp [open $log]
        seek $fp $tell

        {*}$command $fp

        set tell [tell $fp]
        close $fp
    }
    if { $tell != -1 } { after 1000 [list tail $log $command $tell] }
  } on error message {
	puts $message
  }
}

proc logname { what } { return "$::logs/$what-[clock format [clock seconds] -format %Y.%m%d]" }

proc logstail { what } { texttail $what [logname $what] } 
proc texttail { what file } {
    if { ![winfo exists .$what] } {
        toplevel .$what
        grid [scrolltext .$what.frame] -sticky news
        grid rowconfigure    .$what 0 -weight 1
        grid columnconfigure .$what 0 -weight 1

        tail $file "text-append .$what.frame.text"
    }
}
