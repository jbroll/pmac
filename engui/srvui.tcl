
layout.register server -positional 2
layout.register gui    -positional 2

set srvop restart

set inst $::env(inst)
set srvlog $::env(SRVPIDNLOG)/log

set Hint NeedHint

# proc msg_stat is from msgstat.tcl and includes button definition and color mappings for Up/Down/Hung server
# statuses

# BOZO: how to integrate the hint?

proc server { w srv hint } {
        return [list \
            [msg_stat $w-srv $srv $srv "srvinit $srv \$::srvop" 20]                  			\
            [button $w-log -text Log  -command "showlog .log$srv $::srvlog/$::inst/$srv.log" ]]
}

# BOZO: what is mainlocinit and where does it come from ?

proc gui { w gui hint } {
	set guiname $gui
	if { $gui == "paddle++" } {
	    set guiname "paddle"
	}
        return  [list \
            [button $w-gui -text $gui -command "srvinit ${guiname}${::inst} \$srvop" -anchor w -justify l]         \
            [button $w-log -text Log  -command "showlog .log${guiname}${::inst} $::srvlog/$::inst/${guiname}${::inst}.log" ]]
}

layout.define srvinit-ui {} {
                -sticky news

        & @ {       }
        & x row { @ "SrvOp:" * "Restart" -variable ::srvop -value restart * "Start" -variable ::srvop -value start * "Stop" -variable ::srvop -value stop }
        & @ {       }
        & x row {
                -sticky news

                & @ Servers
		& server pmacbino    	{ Binospec motion control server }
		& server powsbino 	{ Binospec power server }
		& server ampsbino 	{ Binospec AccNet amp monitor server }
		& server gdrbino     	{ Binospec guide server }
		& server flxbino     	{ Binospec flexure control server }

		& server ccdcambino  	{ Binospec science/flexure image server }

		& server gdrcam1bino 	{ Binospec guide camera 1 image server }
		& server gdrcam2bino 	{ Binospec guide camera 2 image server }
		& server gdrcamSbino 	{ Binospec single object guider camera image server }
		& server wfscambino 	{ Binospec wavefront sensor camera image server }
		& server uucaservbino 	{ Binospec Upper Unit Calibration Assembly server }
	& @ {}
#		& server telserver 	{ Telescope server }
#		& server mountmag	{ Telescope mount interface simulator }
	   }


           @ {  }
            row {
                -sticky news

                & @ Interfaces
		& gui bobserve	{ Binospec main interface }
		& gui paddle++	{ Telescope control and status interface }
		& gui ds9   	{ Science image display }
		& gui ds9gdr    { Guide, Flexure Control and WFS camera image display }
		& gui cartoon 	{ Binospec engineering cartoon display }
		& @ {}
		& gui bbx	{ Binospec engineering interface }
	   }
        & @ { }
        & x @ .hint Hint -width 40

}

# NOTE: uucagui is not here because it's a tab in bbx

proc showlog { w filename } {
    if { [winfo exists $w] } {
        raise $w
    } else {
        taillog $w $filename
    }
}

proc readlog { w fp } {
  catch {
    set new [read $fp]

    if [string length $new] {
        $w insert end $new
        $w see end
    }

    after 1000 "readlog $w $fp"
  }
}

proc taillog { w filename } {
        set w [toplevel $w]

    wm title $w "Tail of : $filename"

    text $w.text -width 60 -height 10 -yscrollcommand "$w.scroll set"
    scrollbar $w.scroll -command "$w.text yview"
    grid $w.text $w.scroll -sticky news
    grid rowconfigure    $w 0 -weight 1
    grid columnconfigure $w 0 -weight 1

    set fp [open $filename]
    catch { seek $fp -500 end }

    readlog $w.text $fp
}

#Grid [radiobutton $w.srvop.restart -text restart -variable ::srvop -value restart -anchor w] -sticky nes -pady "10 0"
#    Grid [radiobutton $w.srvop.start   -text   start -variable ::srvop -value   start -anchor w] -sticky nes
#    Grid [radiobutton $w.srvop.stop    -text    stop -variable ::srvop -value    stop -anchor w] -sticky nes
