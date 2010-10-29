#!/usr/bin/env tclkit8.6
#
package require Tk

set env(PMACBINO) chomp:8020

proc srvinit { who what } {
    set host [string toupper [lindex [split $::env([string toupper $who]) :] 0]]

    if { ![info exists ::INIT-$host] } {
        set ::env(INIT-$host)         [string tolower $host]:7500
        msg_client INIT-$host
    } else {
        # puts "srvinit already open host: $host"
    }

    msg_cmd INIT-$host "$who $what" 60000
}





proc sleep { timer } {
    set sleepvar [namespace current]::sleep[clock seconds][expr int(rand() * 1000)]
    after $timer [list set $sleepvar 0]
    vwait $sleepvar
    unset $sleepvar
}

proc K { x y } { set x }
proc touch file {close [open $file a]}
proc cat { file } { K [read -nonewline [set fp [open $file]]] [close $fp] }
proc echo { string { redirector - } { file - }} {
    switch -- $redirector {
	>       { set fp [open $file w]	}
	>>      { set fp [open $file a]	}
	default { set fp stdout		}
    }

    puts $fp $string
    if { [string compare $file -] } { close $fp }
}
proc file-lock { lock { timer 0 } } {
   incr timer [clock seconds]
   echo [pid] > $lock.[pid]

   incr timer [clock seconds]
   while { 1 } {
	if { ![catch {
		file link -hard $lock.lock $lock.[pid]
		file del $lock.[pid] }] } {
	    file del $lock.[pid]
	    return
	}

	set lpid [cat $lock.lock]

	if { $lpid == [pid] } {
	    file del $lock.[pid]
	    error "pid [pid] locks $lock twice"
	}

	if { [catch { exec kill -0 $lpid } reply] } {
	    file del $lock.lock
	    if { ![catch {
		    file link -hard $lock.lock $lock.[pid]
		    file del $lock.[pid] }] } {
	        file del $lock.[pid]
		return
	    }
	}

        if { [clock seconds] > $timer } {
	    file del $lock.[pid]
            error "cannot aquire lock $lock"
        }
        sleep 200
    }
}
proc file-unlock { lock } {
    if { [cat $lock.lock] != [pid] } {
	error "pid [pid] tries to unlock $lock: locked by [cat $lock.lock]!"
    }

    file del $lock.lock
}
# This is a bunch of tcl that is usefull in general applications.
#

proc nop { x } { }

proc laddset { list args } {

    foreach item $args {
	if { [lsearch $list $item] == -1 } {
	    lappend list $item
	}
    }

    return $list
}

set OnExit ""

proc null { args } {
}


rename exit _exit
proc   exit { { retvalue 0 } } {
		global	OnExit

	foreach code $OnExit {
		eval $code
	}
	_exit $retvalue
}

proc onexit { code } {
		global	OnExit

	lappend OnExit $code
}


proc closewindow { w } {
		set top [winfo toplevel $w]
		upvar #0 ${top}-OnCloseWindow OnCloseWindow


	if { [info exists OnCloseWindow] } {
	    foreach code $OnCloseWindow {
		eval $code
	    }
	    unset OnCloseWindow
	}
        destroy $top
}

proc onclosewindow { w code } {
		set top [winfo toplevel $w]
		upvar #0 ${top}-OnCloseWindow OnCloseWindow

	lappend OnCloseWindow $code
}

proc unmapwindow { w } {
		set top [winfo toplevel $w]

	if { [info exists ${top}-OnUnMapWindow] } {
		upvar #0 ${top}-OnUnMapWindow OnUnMapWindow

	    foreach code $OnUnMapWindow {
		eval $code
	    }
	}
	wm withdraw [winfo toplevel $w]
}

proc onunmapwindow { w code } {
		set top [winfo toplevel $w]
		upvar #0 ${top}-OnUnMapWindow OnUnMapWindow

	lappend OnUnMapWindow $code
}

proc delvalue { w name } {
	upvar #0 $w V

    if { [catch { unset $V($name) } ] } {
	return 
    }
}

proc getvalue { w name } {
	upvar #0 $w V

    if { [catch { set value $V($name) } ] } {
	return 
    }

    return $value
}

proc setvalue { w name value } {
	upvar #0 $w V

    set V($name) $value
}

proc InFrame { w args } {
        eval frame $w [lrange $args 0 [expr [llength $args] -2]]
	set body [lindex $args end]
	regsub -all "%%" $body "\01" body
	regsub -all "%w" $body $w body
	regsub -all "\01" $body "%" body
        uplevel $body
        return $w
}

proc Pack { args } {
	eval pack $args  -fill both -expand yes
}

proc Grid { args } {
	eval grid $args -sticky nsew
}

proc scroll { w type name args } {
    frame $w
    eval $type  $w.$name 					\
		    -yscrollcommand [list "$w.yscroll set"]	\
		    $args
    scrollbar $w.yscroll -command "$w.$name yview"

    grid $w.$name $w.yscroll -sticky news
    grid rowconfigure    $w 0 -weight 1

    return $w
}

proc scrolllist { w args } {
	frame $w
	eval listbox  $w.list 					\
			-yscrollcommand [list "$w.yscroll set"]	\
			$args
	scrollbar $w.yscroll -command "$w.list yview"

	grid $w.list $w.yscroll -sticky news
	grid rowconfigure    $w 0 -weight 1

	return $w
}
proc scrolltext { w args } {
	frame $w
	eval text     $w.text 					\
			-yscrollcommand [list "$w.yscroll set"]	\
			$args
	scrollbar $w.yscroll -command "$w.text yview"

	grid $w.text $w.yscroll -sticky news
	grid rowconfigure    $w 0 -weight 1

	return $w
}

proc ScrollText { w args } {
	frame $w
	eval text  $w.text 	-wrap none 		\
			-yscrollcommand [list "$w.yscroll set"]\
			-xscrollcommand [list "$w.xscroll set"]\
			-width  80			\
			-height 25			\
			$args

	scrollbar $w.xscroll 				\
			-command "$w.text xview"	\
			-orient horizontal
			
	scrollbar $w.yscroll -command "$w.text yview"

	grid $w.text $w.yscroll -sticky news
	grid $w.xscroll         -sticky  ew

	grid rowconfigure    $w 0 -weight 1
	grid columnconfigure $w 0 -weight 1

	return $w.text
}

proc Toplevel { w title { geometry {} } } {
		setvalue $w title $title

	if { $w == "." } {
	    wm protocol $w WM_DELETE_WINDOW "exit"

	    bind [winfo class .] <Unmap> "unmap \[getvalue $w dialogs]"
	    bind [winfo class .] <Map>   "remap \[getvalue $w unmapps]"
	} else {
	    toplevel $w -class ExtraTop
	    wm withdraw $w
	    wm protocol $w WM_DELETE_WINDOW "unmapwindow $w"

	    bind ExtraTop <Unmap> { wm withdraw %W }

	    setvalue . dialogs "[getvalue . dialogs] $w"
	}

	wm title    $w $title
	if { [string compare $geometry ""] != 0 } {
	    wm geometry $w $geometry
	}

	return $w
}

proc ToplevelRaise { w } {
	if { [winfo ismapped $w] == 1 } {
		raise $w
	} else {
		wm deiconify $w
	}
}

proc ToplevelToggle { w } {
	if { [winfo ismapped $w] == 1 } {
		wm iconify $w
	} else {
		wm deiconify $w
	}
}


proc unmap { windows } {
	global unmapps

    setvalue . unmapps ""

    foreach w $windows {
	if { [winfo ismapped $w] == 1 } {
		wm withdraw $w
		setvalue . unmapps "[getvalue . unmapps] $w"
	}
    }
}

proc remap { unmapps } {
    foreach w [getvalue . unmapps] {
	wm deiconify $w
    }
}

package require Tcl 8.5
package require Tk
package require Ttk

set layout.debug 0

proc transpose {matrix} {		# From http://wiki.tcl.tk/2748
    set res {}
    for {set j 0} {$j < [llength [lindex $matrix 0]]} {incr j} {
	set newrow {}
	foreach oldrow $matrix {
	    lappend newrow [lindex $oldrow $j]
	}
	lappend res $newrow
    }
    return $res
}

proc K { x y } { set x }

proc shift { V } {
    upvar $V v
    K [lindex $v 0] [set v [lrange [K $v [unset v]] 1 end]]
}

proc yank { opt listName { default {} } } {
	upvar $listName list

    if { [set n [lsearch $list $opt]] < 0 } { return $default }

    K [lindex $list $n+1] [set list [lreplace [K $list [unset list]] $n $n+1]]
}
proc yink { opt listName } {
	upvar $listName list

    if { [set n [lsearch $list $opt]] < 0 } { return 0 }

    set list [lreplace [K $list [unset list]] $n $n]

    return 1
}

proc char { list char } {
    if { [string length [lindex $list 0]] == 1 } { return 1 }

    string compare [string range [lindex $list 0] 0 [string length $char]-1] $char
}

proc array.map { array string { char {} } } {
	upvar $array A
	set map {}
	foreach { name value } [array get A] { lappend map $char$name $value }

	string map $map $string
}
proc layout.register { w args } {
	    global Options

	if { [yink -container args]  } { lappend ::Containers $w }
	if { [set posi [yank -positional args 0]] } { set ::Positional($w) $posi }
	if { [string compare [set proc [yank -proc       args]] {}] } { 
		proc $w {*}$proc
	}

	set Options($w) [array.map Options [lindex $args 0] %]
}

      set Containers {}
array set Options {
    core	{ -text -relief -padx -pady -background -foreground -height -width -justify -anchor -font -relief }
    pad		{ -padx -pady }
}

layout.register     row	 	-container { -sticky -weight -background }	-proc { { w args } { layout $w -type row -verb [yank -verb args 0] {*}$args } }
layout.register     col	 	-container { -sticky -weight -background }	-proc { { w args } { layout $w -type col -verb [yank -verb args 0] {*}$args } }

layout.register     button	{ %core %pad -command }
layout.register     text	{ %core %pad }
layout.register     label	{ %core %pad }
layout.register     entry	{ %core %pad -validate -vcmd -validatecommand -state -disabledbackground -disabledforeground }
layout.register     radiobutton	{ %core %pad -command -variable -value }
layout.register     checkbutton	{ %core %pad -command -variable -value }
layout.register     optmenu	{ %core %pad -command -textvariable -listvariable }

layout.register     ttk::separator { -orient -style -cursor }

proc layout.macro   { macro body } { proc layout.macro.$macro {} [list uplevel $body] }
proc layout.option  { macro body } { proc layout.option.$macro {} [list uplevel $body] }
proc layout.replace { args } { upvar spec spec;  set spec [lreplace [K $spec [unset spec]] 0 0 {*}$args]; lindex $args 0 }
	
layout.macro @  { layout.replace label       -text 	   }
layout.macro =  { layout.replace entry       -textvariable }
layout.macro !  { layout.replace button      -text 	   }
layout.macro *  { layout.replace radiobutton -text 	   }
layout.macro ~  { layout.replace checkbutton -text 	   }
layout.macro _  { layout.replace ttk::separator -orient horizontal }
layout.macro |  { layout.replace ttk::separator -orient vertical   }
layout.macro ?  { layout.replace optmenu  -textvariable }
layout.macro ?+ { layout.replace combobox -textvariable }

layout.option << { layout.replace -justify left   	   }
layout.option >> { layout.replace -justify right  	   }
layout.option >< { layout.replace -justify center 	   }

proc layout.radiobutton.value    { option w defs } { upvar $defs d;  set d(-text) }
proc layout.checkbutton.variable { option w defs } { upvar $defs d;  set d(-text) }
proc layout.button.command       { option w defs } { upvar $defs d;  list [string map { " " - } [string trim [string tolower [set d(-text)]]]] }

proc layout.parent { w } { join [lrange [split $w .] 0 end-1] . }

proc layout.notebook.notebook { w args } {
    ttk::notebook $w {*}[lrange $args 0 end-1]

    layout -in $w -type notebook [lindex $args end]
}
proc layout.notebook.page { w text args } {
    [layout.parent $w] add [row $w [lindex $args end]] -text $text {*}[lrange $args 0 end-1]

    return $w
}
proc layout.notebook.grid { w args } { return $w }

layout.macro notebook { return layout.notebook.notebook }
layout.macro page     { return layout.notebook.page }
layout.register     notebook 	-container { }
layout.register     page 	-container { } -positional 1

proc layout.col.grid { w llchild llsticky row col } {
    set llchild  [transpose $llchild]
    set llsticky [transpose $llsticky]

    layout.row.grid $w $llchild $llsticky $row $col
}

proc layout.row.grid { w llchild llsticky row col }  {
    foreach lchild  $llchild	\
	    lsticky $llsticky {

	grid {*}$lchild 

	foreach child  $lchild	\
		sticky $lsticky {
	    switch -- $child {
	     x - ^ - - { }
	     default { grid configure $child -sticky $sticky }
	    }
	}
    }

    foreach { rc wgt } $row { grid    rowconfigure $w $rc -weight $wgt }
    foreach { rc wgt } $col { grid columnconfigure $w $rc -weight $wgt }

    return $w
}

proc layout { w args } {
    set type   [yank -type args row]
    set verb   [yank -verb args 0]

    set lchild  {};  set llchild  {}
    set lsticky {};  set llsticky {}

    set spec  [lindex $args end]
    set args  [lrange $args 0 end-1]
    set defs(-sticky) [set -sticky [yank -sticky args]]

    if { $w eq "-in" }	{ set w [shift args]
    } else {
	if { [lsearch $args -text] >=0 } { ttk::labelframe $w {*}$args
	} else  			 { frame           $w {*}$args }
    }

    if { $w eq "." } { set w {} }

    set spec [regsub -all -line -- {((^[ \t]*)|([ \t]+))#.*$} $spec { }]	; # Remove comments

    if { $type eq "col" } {
	upvar R col
	upvar C row
    } else {
	upvar R row
	upvar C col
    }
    set row 0
    set col 0


    while { [llength $spec] } {
	# Look ahead for special notation
	#
	if { ![char [lindex $spec 1] .]  }    { set name $w[lindex $spec 1];  set spec [lreplace $spec 1 1]
	} else                                { set name $w.w[incr n] }
	while { ![char [lindex $spec 1] ::] } { lappend  [lindex $spec 1] $name ;  set spec [lreplace $spec 1 1] }

	if { [catch { layout.macro.[lindex $spec 0] } reply] } {
		set comm [set item [shift spec]]
	} else {
		set comm $reply
		set item [shift spec]
	}

	switch -glob -- $item {
	    -rowweight	{ set RW($row) [shift spec]; continue }
	    -colweight	{ set CW($col) [shift spec]; continue }

	    . { continue }
	    &    {
		if { ![llength $lchild] } { continue }

		lappend llchild  $lchild;   set lchild  {}
		lappend llsticky $lsticky;  set lsticky {}

		incr R

		continue
	    }
	    ^ - x - -	{
		lappend lchild  $item
		lappend lsticky {}
		continue
	    }
	    +*  { catch { unset defs($item) } }
	    -*	{ 	set defs($item) [shift spec]
			continue
		}

	    default {
		set args {}

		set posi {}
		if { [info exists ::Positional($item)] && $::Positional($item) } {
		    set posi [lrange $spec 0 $::Positional($item)-1]
		    set spec [lrange $spec $::Positional($item) end]
		}


		while { ![char $spec -] } {
		    lappend  args [shift spec] [string map "%w $name" [shift spec]]
		    catch { layout.option.[lindex $spec 0] } ; #reply ; puts $reply
		}

		set sticky [yank -sticky args $defs(-sticky)]

		array set d $args

		if { [info exists ::Options($item)] } {
		    foreach option $::Options($item) {
			if { ![catch { set d($option) [string map "%w $name" $defs($option)] }] } 				{ continue }
			if { ![catch { set d($option) [string map "%w $name" $defs(-$item.[string range $option 1 end])] }] }	{ continue }
			catch { set d($option) [layout.$item.[string range $option 1 end] $option $name d] } reply;
		    }
		}

		array set d $args
		set args [array get d]
		if { [lsearch -exact $::Containers $item] >= 0 } { lappend args [shift spec] }

		if { $verb } { puts "$item $name {*}$posi {*}$args" }
		if { [set ::layout.debug] } {
		    puts "{*}$comm $name {*}$posi {*}$args"
		}
		if { [catch { set child [{*}$comm $name {*}$posi {*}$args] } reply] } {
		    puts stderr "$comm $name $posi $args"
		    error $reply
		}

		array unset d
	    }
	}

	if { $child ne {} } {
	    foreach c $child {
		lappend lchild  $c
	        lappend lsticky $sticky
	    }

	    incr C [llength $child]
	}
    }
    if { $lchild ne {} } {
	lappend llchild  $lchild;   set lchild  {}
    	lappend llsticky $lsticky;  set lsticky {}
    }

    if { ![string compare $w {}] } { set w . }

    layout.$type.grid $w $llchild $llsticky [array get RW] [ array get CW]
}


proc optmenu { w args } {
    set textvariable [yank -textvariable args]
    set listvariable [yank -listvariable args %vList]
    set command      [yank -command      args]

    set spec	     [lindex $args end]
    set args         [lrange $args 0 end-1]

    set list $spec


    set listvariable [string map "%v $textvariable" $listvariable]

    if { $list eq "" && $listvariable ne "" && [info exists ::$listvariable] } {
	set list [set ::$listvariable]
    } 
    if { $listvariable ne "" } {
<<<<<<< layout-optmenu.tcl
	trace variable ::$listvariable w "optmenu:setlist $w $listvariable"
=======
	trace variable ::$listvariable w "optmenu:setlist $w $textvariable"
>>>>>>> 1.4
    }
    if { ![info exists ::$textvariable] } {
	set ::$textvariable [lindex $list 0]
    }
    if { $command ne "" } {
	trace variable ::$textvariable w [string map "%w $w %v $textvariable" $command]
    }

    optmenu:create $w $textvariable $list {*}$args
}

proc optmenu:setlist { w textvariable name indx op } {
    upvar $name valu
    optmenu:list $w $textvariable $valu
}


proc optmenu:create {w varName list args} {
    upvar #0 $varName var

    menubutton $w -textvariable $varName -indicatoron 1 -menu $w.menu 	 \
	    -relief raised -bd 2 -highlightthickness 1 -anchor c -padx 3 -pady 3 \
	    -direction flush {*}$args
    menu $w.menu -tearoff 0
    foreach i $list {
    	$w.menu add radiobutton -label $i -variable $varName -indicatoron 1
    }
    return $w
}

proc optmenu:list {w varName list { vals {} } } {
    $w.menu del 0 end
    foreach i $list v $vals {

	if { $v == {} } { set v $i }
        $w.menu add radiobutton -label $i -value $v -variable $varName -indicatoron 1
    }
    return $w.menu
}


# msg.tcl Message Interface
#
# Copyright Smithsonain Institution 2006

package provide msg 2.0

set msg_logger	{}

set ::MsgSetting {}

proc msg_debug { args } {
	global env

    catch {
	if { $env(MSGDEBUG) != 0 } {
 	    puts stderr "[clock format [clock seconds]] $args"
	}
    }
}

proc msg_abort { server { msgid {} } } {
    upvar #0 $server S

    set $S(id,$$S(msgid)) -4
}

proc msg_wait { server msgid { cmd {} } } {
	msg_debug Wait: $server $msgid
	upvar #0 $server S

    if { [lindex $S(id,$msgid) 0] == 0 } {
	vwait ${server}(id,$msgid)
    }

    msg_debug Wait: $server $msgid continue
    catch { after cancel $S(to,$msgid) 
	        msg_debug "Timeout Canceled: $S(to,$msgid)"
    }
    #catch { after cancel $S(reopen_timer) }

    set value $S(id,$msgid)

    catch { unset S(id,$msgid) }
    catch { unset S(to,$msgid) }

    if { [lindex $value 0] == -1 } {
	error [lrange $value 1 end]
    }
    if { [lindex $value 0] == -2 } {
        error "timeout $msgid $cmd"
    }
    if { [lindex $value 0] == -3 } {
        error "server dead $msgid $cmd"
    }
    if { [lindex $value 0] == -4 } {
        error "msg wait aborted $msgid $cmd"
    }
    if { [lindex $value 0] ==  1 } {
	return  [concat [lrange $value 1 end]]
    } 
}

proc msg_waitgroup { server group } {
    upvar #0 $server S

    set result {}
    set errors {}

    foreach msgid $S($group) {
	if { [catch { lappend result [msg_wait $server $msgid] } error] } {
	    lappend errors $error
	}
    }
    unset S($group)


    if { $errors != {} } {
	error $errors
    } else {
        return $result
    }
}

proc msg_timeout { server msgid } {
	msg_debug Timeout: $server $msgid
	upvar #0 $server S

    set S(id,$msgid) -2
}

proc msg_reopen { server } {
	msg_debug Reopen: $server
	upvar #0 $server S

    set S(up) 0
    catch { after cancel $S(reopen_timer) }

    if { [catch {
	set sock [msg_setsock $server]
        set S($sock) [lindex [fconfigure $sock -peername] 1]
	set S($sock,tag) -
    }] } {
        catch { after cancel $S(reopen_timer) }
        set S(reopen_timer) [after $S(reopen) "msg_reopen $server"]
    }

}

proc msg_cmd { server cmd { timeout {} } { sync sync } { code {} } } {
	upvar #0 $server S

    if { [string compare $sync nowait] } {
        set msgid $S(N)
        incr S(N) 2
    } else {
	set msgid 0
    }

    set sock $S(sock)
    set line [join [concat $msgid $cmd]]

    msg_debug Msg: $line

    if { [catch {
	if { [catch {
	    puts $sock $line
            flush $sock
	}] } {
	    if { $S(up) } {
		set sock [msg_setsock $server]
		puts $sock $line
		flush $sock
	    } else {
		return -3
	    }
	}
    }] } {
	msg_kilclient $server $sock
        set S(reopen_timer) [after $S(reopen) "msg_reopen $server"]
	error "server down: $server $S(host) $S(port)"
    }

    if { [string compare $timeout {}] == 0 } {
	set timeout $S(timeout)
    }

    if { [string compare $sync nowait] } {
	set S(id,$msgid) 0
	set S(to,$msgid) [after $timeout "msg_timeout $server $msgid"]
    }

    set S(cb,$msgid) $code
    set S(sy,$msgid) $sync

    if { ![string compare $sync sync] } {
	msg_wait $server $msgid $cmd
    } elseif { ![string compare $sync async] } {
	return $msgid
    } else {
	lappend S($sync) $msgid
	return $msgid
    }
}

proc msg_close { server } {
    upvar #0 $server S
	close $S(sock)
    if { [ string compare $S(logfile) NULL ] != 0 } {
	close $S(logfile)
    }
}

proc msg_sock { server } {
    upvar #0 $server S
	return $S(sock)
}

proc msg_getline { server sock } {
	upvar #0 $server S

    set len 0
    set err [catch { set len [gets $sock line] }]
    if { $len < 0 || $err == 1 } {
	if { $S(type) == 1 } {
	    msg_debug Kil Server $server EOL From server
            msg_kilclient  $server $sock 
	}
	if { $S(type) == 2 } { 
	    msg_debug Kil Client $S($sock) cannot read line from client
            msg_kilclient  $server $sock
        }

	close $sock
	set S(sock) ""

	if { $S(type) == 1 } {
	    set S(connection) Down

	    if { [catch { uplevel #0 $S(done) }] == 1 } {
		    global errorInfo

		tk_messageBox -icon error -type ok  \
		      -message "Error executing client done code: $errorInfo"
	    }

	    catch { after cancel $S(reopen_timer) }
	    set S(reopen_timer) [after $S(reopen) "msg_reopen $server"]

	}
	return {}
    }

    return $line
}

proc msg_blkget { server name code } {
	upvar #0 $server S
	set S($name,blk) $code
}

proc msg_handle { server sock } {
	upvar #0 $server S

    set line [msg_getline $server $sock]

    if { [string compare $line {}] == 0 } {
    	return
	}

    if { [string match {[+0123456789]*} $line] == 0 } {
	set line "0 $line"
    }
    msg_debug Handle: $line
    if { [catch {
        set msgid  [lindex [split $line] 0]
        set cmd    [lindex [split $line] 1]
        set arg    [lindex [split $line] 2]
    }] } {
	error "Bad line from client: $line"
    }
    msg_logmsg $server $sock "cmd" $msgid $cmd $arg


    if { [catch { interp eval $server $cmd $server $sock $line } error] } {
	msg_nak $sock $msgid $error
	msg_logmsg $server $sock "err" "$cmd $arg"
    }
}

proc msg_tag { server value { timeout {} } { sync sync } } {
    if { ![string compare $sync {}] } {
	set sync sync
    }
    msg_cmd $server "tag $value" $timeout $sync
}

proc msg_set { server name value { timeout {} } { sync sync } } {
    if { ![string compare $sync {}] } {
	set sync sync
    }
    msg_cmd $server "set $name $value" $timeout $sync
}

proc msg_get { server name { timeout {} } { sync sync } { code {} } } {
    if { ![string compare $sync {}] } {
	set sync sync
    }
    msg_cmd $server "get $name" $timeout $sync $code
}

proc msg_list { server P { timeout {} } } {
        upvar #0 $server S
	upvar $P p
 
    set sock $S(sock)

    msg_cmd $server "lst" $timeout
    while { 1 } {
        if { ![string compare				\
		[set line [msg_getline $server $sock]]  \
		"----LIST----"] } {
		break
	}
	lappend p "[lindex $line 0] [lindex $line 1] [list [lrange $line 2 end]]"
    }
}

proc msg_alarmhandler { } {
	global ALARM

	upvar #0 $ALARM S
	set S(reopen) 60000
}

proc msg_alarm { server secs } {
	upvar #0 $server S
	global ALARM

  catch { 
    if { $secs } {
	set S(sigalarm) [signal get ALRM]

	signal trap ALRM msg_alarmhandler
	set ALARM $server
	alarm $secs
    } else {
	alarm 0
	signal set $S(sigalarm)
    }
  }
}

proc msg_aset { args } {
#	puts "msg_aset <ENTER> (args=$args)"
}

proc msg_setsock { server } {
	upvar #0 $server S
	msg_debug Sock: $server $S(host) $S(port)

    set host $S(host)
    set port $S(port)

    msg_debug DoSock: $server $S(host) $S(port) $S(reopen)
    msg_alarm $server 2 

    catch { close $S(sock) }
    catch { msg_kilclient $server $S(sock) }


    if { [catch { set sock [socket $host $port] }] } { 
	    global errorInfo

	msg_alarm $server 0
	error "host down : $server $host $port"
    }
    msg_debug DoneSock: $server $S(host) $S(port)
    set S(sock) $sock

    fileevent $sock readable "msg_handle $server $sock"
    fconfigure $sock -buffering line

    msg_alarm $server 0
    set $S(up) 0

    if { [catch { uplevel #0 $S(init) }] == 0 } {
	if { [catch {
	    # Re-sync the variables in the message map
	    #
	    set up $S(up)

	    set wait {}

	    foreach m $S(+vars) { 
		set var  [lindex $m 0]
		set name [lindex $m 1]
		set init [lindex $m 2]

		global   $var
		upvar #0 $var v

		if { [string compare $init Server] == 0 \
		 || ([string compare $init Up]     == 0 && $S(up) == 1) } {
		    lappend wait [msg_get $server $name 30000 resync "msg_aset $var"]
		}
		if { [string compare $init Client] == 0 \
		 || ([string compare $init Up]     == 0 && $S(up) == 0) } {
		    lappend wait [msg_set $server $name $v 30000 resync]
		}
	    }
	    if { [string compare $wait {}] } { msg_waitgroup $server resync }

	    set #S(up) $up
	}] != 0 } {
		close $sock
		puts "Error syncing mapped vars with $server"
		error "Error syncing mapped vars with $server"
	}

	if { [catch {
	    set wait {}

	    # Re-establish the subscriptions
	    #
	    if { [string compare $S(+subs) {}] != 0 } {
		set wait {}

		foreach sub $S(+subs) {
		    lappend wait [msg_cmd $server "sub [lindex $sub 0] [lindex $sub 3]" 30000 subscribe]
		}
	        if { [string compare $wait {}] } {
		    if { [catch { msg_waitgroup $server subscribe } reply] } {
			msg_debug "Error reconnecting subscriptions : $reply"
		    }
		}
	    }
	}] } {
		close $sock

		puts "Error re-establishing subscriptions with $server"
		error "Error re-establishing subscriptions with $server"
	    }
    } else {
		close $sock

		puts "Error in client init code $::errorInfo"
		error "Error in client init code $::errorInfo"
    }

    # try retry here maybe?

    set S(up) 1
    set S(connection) Up
    set S(reopen) 1000

    catch { msg_tag        $server [file tail $::argv0] 3000 nowait } reply ;# puts $reply

    msg_debug Sock $server: DONE
    return $sock
}

proc ackdone { id server index op } {
    upvar $server S

    set response [lindex $S($index) 0]

    if { $S(up) } {
	if  { $response == -2 } {
	    if { $S(hung) == 0 } {
		set S(hung) 1
		set S(connection) Hung
	    }
	} else {
	    if { $S(hung) == 1 } {
		set S(hung) 0
		set S(connection) Up
	    }
	}
    }
    trace vdelete  S($index) wu "ackdone $id"
    unset S($index)
    after cancel $S(to,${id})
    catch { unset S(to,${id}) }
}    

proc msg_keepalive { server timeout updatetime} {
    upvar #0 $server S
    if { ![info exists S(hung)] } {
	set S(hung) 0
    }
    if { $S(up) } {
	catch { set id [msg_cmd $server ack $timeout async]
	    if { [info exists S(id,$id)] } {
		trace variable S(id,$id) wu "ackdone $id"
	    }
	}
    }

    after $updatetime "msg_keepalive $server $timeout $updatetime"
}

proc msg_uplevel { code args } {
	uplevel #0 $code $args
}

proc msg_subscribe { server name var { code {} } { update {} } { timeout {} } { sync sync } } {
	msg_debug CSub: $server $name
	upvar #0 $server S

	if { ![string compare $update {}] } {
		set update 1
	}

	set S($name) $var
	lappend S(+subs) [list $name $var $code $update]
	if { [string compare $code {}] != 0 } {
	    global $var
	    trace variable $var w [list msg_uplevel $code]
	}

	if { $S(up) } { catch { msg_cmd $server "sub $name $update" $timeout $sync } }
}

proc msg_slst { server sock msgid lst } {
	msg_debug SLst: $server $sock $msgid
	upvar #0 $server S

	msg_ack $sock $msgid

	puts $sock "server	$server	$S(host):$S(port)"

	foreach { var comment } [array get S P,*] {
	    msg_debug  "published	[string range $var 2 end]	$comment"
	    puts $sock "published	[string range $var 2 end]	$comment"
	}
	foreach { cmd comment } [array get S R,*] {
	    msg_debug  "registered	[string range $cmd 2 end]	$comment"
	    puts $sock "registered	[string range $cmd 2 end]	$comment"
	}
	msg_puts $sock ----LIST----
	msg_logmsg $server $sock lst
}

proc msg_slog { server log } {
    msg_log $server $log
}

proc msg_blk { server name leng { timeout {} } { sync sync } { code {} } } {
    if { ![string compare $sync {}] } {
	set sync sync
    }
    msg_cmd $server "get $name $leng" $timeout $sync $code
}

proc msg_sget { server sock msgid get name args } {
	msg_debug SGet: $server $sock $msgid $name
	upvar #0 $server S

	if { [catch { set variable $S($name) }] } {
	    msg_nak $sock $msgid "No variable $name"
	    return
	}
	upvar #0 $variable var

	if { [catch { msg_ack $sock $msgid $var }] } {
	    global errorInfo
	    puts $errorInfo
	    msg_nak $sock $msgid "cannot access $name"
	}
	if { [info exists S($name,blk)] } {
	    msg_debug SGet Call Block: $server $sock $msgid $name : $ S($name,blk)
	    catch { eval $S($name,blk) $server $sock $msgid } reply; #puts $reply
	}
}

proc msg_ssource { server sock msgid set args } {
	global env

	if [string compare -length 4 $sock file] \
		return

    	if [catch {
		set fname [subst [lindex $args 0]]
		set fd    [open $fname]
    		eval      [read $fd]
		close     $fd
	} reply] {
		puts $reply
	}
}

proc msg_stag { server sock msgid set args } {
    upvar #0 $server S

    set S($sock,tag) $args
    msg_ack $sock $msgid
}
proc msg_sset { server sock msgid set args } {
	set name  [lindex $args 0]
	set value [lrange $args 1 end]

	msg_debug SSet: $server $sock $msgid $name $value
	upvar #0 $server S

	if { [catch {
 	    set variable $S($name)
	    upvar #0 $variable var

	    set ::MsgSetting $sock
	    set var $value
	    set ::MsgSetting {}
	    msg_ack $sock $msgid
	}] } {
	    msg_nak $sock $msgid "cannot access $name"
	}
}

proc msg_sack { server sock msgid ack args } {
	msg_ack $sock $msgid $args
}

proc msg_cset { server sock msgid set args } {
	set name  [lindex $args 0]
	set value [join [lrange $args 1 end]]

	upvar #0 $server S
	msg_debug CSet: $server $sock $msgid $name $value ($S($name))

	global $S($name)

	set S(setting) $name

	if { [catch { set $S($name) $value }] } {
		global errorInfo
	        puts "Can't set $S($name) : $errorInfo"
	}

	set S(setting) {}
}

proc msg_cnak { server sock msgid ack args } {
	upvar #0 $server S

    set arg [join $args]
    set S(id,$msgid) "-1 $arg"

    catch { unset S(cb,$msgid) }
    catch { unset S(sy,$msgid) }

    catch { after cancel $S(to,$msgid)
            msg_debug "CNak Timeout Canceled: $S(to,$msgid)"
	    unset S(to,$msgid)
    }
}

proc msg_cack { server sock msgid ack args } {
	upvar #0 $server S
	msg_debug CAck: $server $msgid

    set arg [join $args]

    if { [info exists S(cb,$msgid)] && [string compare $S(cb,$msgid) {}] } {
        set S(id,$msgid) [eval $S(cb,$msgid) $server $sock $msgid $ack $args]
	if { ![string compare $S(sy,$msgid) async] } {
    	    unset S(id,$msgid)
	}
    } else {
        set S(id,$msgid) "1 $arg"
    }

    catch { unset S(cb,$msgid) }
    unset S(sy,$msgid)

    catch {
        msg_debug "CAck Timeout Canceled: $S(to,$msgid)"

	after cancel $S(to,$msgid)
	unset S(to,$msgid)
    }
}

proc msg_nak { sock msgid args } {
    msg_debug Nak: $sock $msgid $args
    if { $msgid != 0 } {
	msg_puts $sock $msgid nak $args

	if { [info exists ::MsgClientMap($sock)] } {
	    msg_logmsg $::MsgClientMap($sock) $sock "nak" $msgid ack $args
	}
    }
}

proc msg_ack { sock msgid args } {
    msg_debug Ack: $sock $msgid $args
    if { $msgid != 0 } {
	msg_puts $sock $msgid ack [join $args]

	if { [info exists ::MsgClientMap($sock)] } {
	    msg_logmsg $::MsgClientMap($sock) $sock "ack" $msgid ack $args
	}
    }
}

proc msg_rpy { sock msgid args } {
    msg_debug Rpy: $sock $msgid $args
    if { $msgid != 0 } {
	msg_puts $sock $msgid $args

	if { [info exists ::MsgClientMap($sock)] } {
	    msg_logmsg $::MsgClientMap($sock) $sock "rpy" $msgid ack $args
	}
    }
}
proc msg_security { server peer } {
	upvar #0 $server S
    msg_checkhost $peer $S(hosts.allow) $S(hosts.deny)
}

proc msg_checkhost {hostname allow deny} {
    set host [string tolower $hostname]
    for {set i 0} {$i <= [expr [llength $allow] - 1]} {incr i 1} {
	if {[msg_matchone $host [lindex $allow $i]] == 1} {
	    return 1
	}
    }
    for {set j 0} {$j <= [expr [llength  $deny] - 1]} {incr j 1} {
	if {[msg_matchone $host [lindex  $deny $j]] == 1} {
	    return 0
	}
    }
    return 1
}


proc msg_matchone {hostname pattern} {

        set host [split $hostname .]
        set pat  [split $pattern .] 

        regsub {\*} $pat {.*} pat

	set lenpat  [llength $pat]
        set lenhost [llength $host]

    if {$lenhost < $lenpat} {
	return 0
    }
    if {$lenpat < $lenhost} {
	for {set c 0} {$c < [expr $lenhost - $lenpat]} {incr c 1} {
	    set pat [linsert $pat 0 .]
	}
    }	
    for {set i $lenhost} {$i > 0} {incr i -1} {
	set j [expr $i - 1]  
	set phost [lindex $host $j]
	set ppat [lindex $pat $j]
	if ![regexp ^$ppat$ $phost] {
	    if {$ppat == "."} {
		return 1
	    } else {
		return 0
	    }
	}
    }
    return 1
}




proc msg_accept { server sock addr port } {
	upvar #0 $server S

    set peer [lindex [fconfigure $sock -peername] 1]
    set S($sock) $peer
    set S($sock,tag) -

    set ::MsgClientMap($sock) $server

    msg_debug New Client from $peer

    if { [msg_security $server $peer] == 1 } {
	fileevent $sock readable "msg_handle $server $sock"
	fconfigure $sock -buffering line
	msg_logmsg $server $sock "new"
    } else {
	msg_debug Kil Client no permission for $peer
	msg_logmsg $server $sock "nak" "permission denied"
	close $sock
    }
}

proc msg_init { server address type } {
	global env
	upvar #0 $server S


    if { [string compare $address {}] == 0 } {
	set name [string toupper $env($server)]
    } else {
	set name $address
    }

    set host [lindex [split $name : ] 0]
    if { [string compare $host "."] == 0 } {
	set host [info hostname]
    }
    set port [lindex [split $name : ] 1]

    set S(server)	$server
    set S(up) 		    0
    set S(connection) Down
    set S(timeout) 	 5000
    set S(reopen)  	 1000
    set S(hosts.allow) $host
    set S(hosts.deny)  { * }
    set S(logfile)      NULL
    set S(log)          NULL
    set S(N) 		$type

    set S(type) 	$type
    set S(host) 	$host
    set S(port) 	$port
    
    set S(setting)	{}

    msg_debug Init: $server name: $name host: $host port: $port

    catch { interp delete $server }
    #interp create -safe $server
    interp create $server
}

proc msg_down { server } { 
	upvar #0 $server S

    set sock $S(sock)
    close $sock

    set clients ""
    catch { set clients $S(+$name) }

    foreach sock $clients {
	close $sock
    }
}

proc msg_up { server } { 
	msg_debug Up: $server
	upvar #0 $server S

    set msginit .
    catch { set msginit $::env(MSGINITDIR) }
    catch { set msginit $::env(MSGINIT) }

    if { [file exists $msginit/[string tolower $server].rc] } {
	msg_fakclient $server $msginit/[string tolower $server].rc
    }

    set port $S(port)
    set S(sock) [socket -server "msg_accept $server" $port]
}

proc msg_isup { server } {
	upvar #0 $server S

	return $S(up)
}

proc msg_unknown { command server sock msgid args } {
	puts $args
	msg_nak $sock $msgid "$server : unknown msg id : $id command $command"
}

proc msg_date {} {
	clock format [clock seconds] -format "%Y%m%d.%T"
}

proc msg_server { server { address {} } { log {} } } {
    upvar #0 $server S
    global msg_logger
    msg_init $server $address 2
    msg_log $server $log
    
    interp eval $server rename set \{\}
    interp alias $server tag    {} msg_stag
    interp alias $server set    {} msg_sset
    interp alias $server get    {} msg_sget
    interp alias $server lst    {} msg_slst
    interp alias $server sub    {} msg_ssub
    interp alias $server ack    {} msg_sack
    interp alias $server log    {} msg_slog
    interp alias $server source {} msg_ssource
    interp alias $server spargs {} msg_srvproc_arglst

    interp alias $server unknown {} msg_unknown

    msg_publish $server log msg_logger

}

proc msg_client { server { init { } } { done { } } { address {} } } {
	upvar #0 $server S

    if { [info exists ::$server] } {
	puts stderr "Global variable $server exists : cannot open client connection"
	return
    }
    msg_init $server $address 1

    set S(init) $init
    set S(done) $done
    set S(sock) ""
    set S(+subs) ""
    set S(+vars) ""

    interp eval $server rename set _set
    interp alias $server set {} msg_cset
    interp alias $server ack {} msg_cack
    interp alias $server blk {} msg_cack
    interp alias $server nak {} msg_cnak

    msg_reopen $server
}

# Server side access control
#
proc msg_allow { server allow } {
	upvar #0 $server S

    set S(hosts.allow) $allow
}
proc msg_deny { server deny } {
	upvar #0 $server S

    set S(hosts.deny)  $deny
}

# Server side bindings
#
proc msg_register { server command { comment {} } { proc {} } } {
    if { ![string compare $proc {}] } { set proc $server.$command }

    upvar #0 $server S

    set S(R,$command) $comment
    $server alias $command $proc
}

proc msg_publish { server name { var {} } { code {} } { comment {} } } {
	upvar #0 $server S

    set S($name)       $var
    set S(+$name)      {}
    set S($name,cache) {}
    set S(P,$name) $comment
    upvar #0 $var v

    if { ![info exists v] } {
	set v {}
    }
    if { [string compare $code {}] != 0 } {
	trace variable v rw $code
    }
    trace variable v w "msg_postvar $server $name"
}

proc msg_postvar { server name var index op } {
    msg_post $server $name
}

# Lowest level output
#
# Lowest level output
#
proc msg_puts { sock args } {
        msg_alarm $sock 3
        puts $sock [join $args]
        msg_alarm $sock 0
}

proc msg_setvar { server name code timeout sync variable indx op } {
	upvar #0 $server S 
	upvar $variable value

    if { [string compare $name $S(setting)] } {
	if { $S(up) == 1 } {
	    if { $op == "r" } {
		set value [msg_get $server ${name} $timeout $sync]
	    }
	    if { $op == "w" } {
		msg_set $server ${name} $value $timeout $sync
	    }
	}
    } else {
	if { [string compare $code {}] } {
	   uplevel #0 $code $variable $indx $op
	}
    }
}

proc msg_variable { server name var mode 
			{ def 0 } 
			{ init {} }
			{ code {} } 
			{ timeout {} }
			{ sync sync }
		  } {
	upvar #0 $server S

	global    $var 
	upvar #0  ${var}   v

	if { [info exists  v] == 0 } { 
	    set $var $def
	}

	set S($var) $name
	set S($var,value) $v

	lappend S(+vars) [list $var $name $init]
	if { $S(up) } {
	    if { ![string compare $init Server]
	      || ![string compare $init Up] } {
		set $S(setting) $name
		set $var [msg_get $server $name]
		set $S(setting) {}
	    }
	}

	trace variable $var $mode [list msg_setvar $server $name $code $timeout $sync]
}

proc msg_mapvar { server Map } {
 foreach m $Map {
        set var  [lindex $m 0]
        set name [lindex $m 1]
        set def  [lindex $m 2]
        set init [lindex $m 3]

	if { [string compare $init {}] == 0 } {
	    set init Up
	}
 
	msg_variable $server $name $var rw $def $init
 }
}

proc msg_log {server log} {
    upvar #0 $server S
    if { [string compare $log {} ] != 0 } {
	if { [file exists $log] } {
	    set S(log) $log
	    set S(logfile) [open $log a]
	    fconfigure $S(logfile) -buffering line
	}
    }
}

proc msg_logmsg {server sock type args} {
    upvar #0 $server S

    if { $S(type) == 1 } { return } 

    global msg_logger

    set date [msg_date]

    if { [string compare $S(logfile) NULL] != 0} {
	puts $S(logfile) $msg_logger
    }
    set msg_logger "$date $server $S(host):$S(port) $S($sock) $S($sock,tag) $type $args"
}

#
# Enhancements to msg.tcl to impliment subscription value
# caching and update as the C server does.
#
proc msg_ssub { server sock msgid sub name { update 1 } } {
	msg_debug SSub: $server $sock $msgid $name
	upvar #0 $server S

	if { [catch {
            upvar #0 $S($name) var

	    if { [string compare $S($name) {}] == 0 } {
		error "No variable $name"
		return
	    } }] == 1 } {
		error "No variable $name"
	}

        lappend S(+$sock) $name
	lappend S(+$name) $sock

	set S($name,$sock,update) [expr int($update * 1000)]
	set S($name,$sock,lastup) [clock clicks -milliseconds]
	set S($name,$sock,after)  {}

	if { $update < 0 } {
	    set S($name,$sock,after) [after [expr -($update)] \
			"msg_postafter $server $sock $name"]
	}

	msg_ack $sock $msgid $var
	if { "$name" != "log" } { catch { msg_puts $sock 0 set $name $var } }
}

proc msg_postafter { server sock name } {
	upvar #0 $server S
	upvar #0 $S($name) var

	msg_debug PstA: $server $sock $name $var

	catch {
	    msg_puts $sock 0 set $name $var
	    set S($name,$sock,lastup) [clock clicks -milliseconds]
	}

	set update $S($name,$sock,update)

	if { $update < 0 } {
	    set S($name,$sock,after) [after [expr -($update)] \
			"msg_postafter $server $sock $name"]
	} else {
	    set S($name,$sock,after) {}
	}
}

proc msg_post { server name { post 1 } } {
	upvar #0 $server S
	upvar #0 $S($name) var

	msg_debug Post: $name $var

    set change [string compare $S($name,cache) $var]
    set clock  [clock clicks -milliseconds]
    set S($name,cache) $var


    foreach sock $S(+$name) {
	if { ![string compare $sock $::MsgSetting] } {
	    set S($name,$sock,lastup) $clock
	    continue
	}
	msg_debug Post: $sock $name $var

	set update $S($name,$sock,update)

	if { $update > 0				\
	  && $change					\
	  && ![string compare $S($name,$sock,after) {}] } {

	    set nextup [expr ($S($name,$sock,lastup)	\
		            + $S($name,$sock,update)) - $clock]

	    if { $nextup < 0 } { set nextup 0 }

	    set S($name,$sock,after) [after $nextup 	\
			"msg_postafter $server $sock $name"]
	    if { "$name" != "log" } {
		msg_logmsg $server $sock Set $name $value
	    }
	}
	if { $post && $update == 0 } {
	    catch {
		msg_puts $sock 0 set $name $var
		if { "$name" != "log" } {
		    msg_logmsg $server $sock Set $name $var
		}
	        set S($name,$sock,lastup) $clock
	    }
	}
    }
}

proc msg_kilclient { server sock } {
	    msg_debug Kil Server $server $sock

    upvar #0 $server S

    catch { unset ::MsgClientMap($sock) }

    msg_logmsg $server $sock "kil"
    foreach timer [array names S to,*] {
    	catch { after cancel $S($timer) }
	unset S($timer)
    }
    foreach msgid [array names S {id,[0-9]*}] {
    	catch { set S($msgid) -3 }
    }
    if { [info exists S(+$sock)] } {
	foreach name $S(+$sock) {
	    set ix [lsearch -exact $S(+$name) $sock]
	    set S(+$name) [lreplace $S(+$name) $ix $ix]

	    catch { after cancel $S($name,$sock,after) }

	    catch { array unset S($name,$sock,update) }
	    catch { array unset S($name,$sock,lastup) }
	    catch { array unset S($name,$sock,after)  }
	}
	catch { array unset S(+$sock) }
    }
}

proc rx { exp str rep } {
     regsub -all -- $exp $str $rep rx
     return $rx
}

proc msg_srvproc { server name args body } {
    msg_register $server $name
    proc $name "$args" $body
    set a {}
    foreach arg $args { lappend a [lindex $arg 0] }

    proc $server.$name [concat s sock msgid cmd $args] [subst {
        msg_ack \$sock \$msgid \[[concat $name [rx {([_a-zA-Z0-9]+)} $a {$\1}]]]
    }]
}

proc msg_fakclient { server file } {
	upvar #0 $server S

    set fake [open $file r]
	
    set S($fake) $file
    fconfigure $fake -buffering line
    fileevent $fake readable "msg_handle $server $fake"
}

proc msg_srvproc_arglst {server sock msgid spargs procname} {
	msg_debug SPArgs: $server $sock $msgid $procname
	set arglst ""
	set pname  ${server}.$procname

	# if procname not defined, nak
	if ![llength [info procs $pname]] {
		msg_nak $sock $msgid "srvproc $procname not defined"
		return
	}

	# get arguments, reconstruct default values
	foreach arg [info args $pname] {
		if [info default $pname $arg X] {
			lappend arglst [list $arg $X]
		} else {
			lappend arglst $arg
		}
	}

	# return complete (+ defaults) argument list
	msg_ack $sock $msgid [list $arglst]
}

proc msg_cliproc { server procname {retdef false} {timeout ""} } {
	msg_debug CliProc: $server $procname

	# get arguments for this server-side proc
	set args [msg_cmd $server "spargs $procname"]
	regexp {^s sock msgid cmd (.*)$} $args -> args

	# generate $<argname> for the local body
	foreach arg $args {
		set arg [lindex $arg 0]
		lappend dargs "\$$arg"
	}
	set body [subst -nocommands {
		return [msg_cmd $server "$procname $dargs" $timeout]
	}]

	# make/return the local (copy) procedure
	set procdef [list proc $procname $args $body]

	if $retdef {
		return $procdef
	} else {
		uplevel $procdef
	}
}

proc msg_cliproc_all { server } {
	msg_debug CliProcAll: $server

	set newprocs ""

	# run through list of server defines
	msg_list $server lst
	foreach defn $lst {

		# grab type and name of definition
		set type [lindex $defn 0]
		set name [lindex $defn 1]

		# if it's not registered (a proc), skip
		if ![string equal $type "registered"] \
			continue

		# grab and run a cliproc definition
		lappend newprocs $name
		uplevel [msg_cliproc $server $name true]
	}

	# return list of defined (copy) procedures
	return $newprocs
}


layout.register msg_stat -positional 3

set slots { slot1 slot2 slot3 slot4 empty }
proc pins { where which args } {
    switch $where {
	In {
	    msg_set PMACBINO gratingslot${which}PinsOut 0
	    msg_set PMACBINO gratingslot${which}PinsIn  1
	}
	Out {
	    msg_set PMACBINO gratingslot${which}PinsOut 1
	    msg_set PMACBINO gratingslot${which}PinsIn  0
	}
    }
}

layout -in . {
    	-sticky news
    	-entry.width 8

      msg_stat PMACBINO Binospec "srvinit pmacbino restart" - - -
    & @ {}
    & @ "Changer" ! ::home "Home  " - -
      @ Current optmenu -textvariable grating -listvariable slots -command setslot -

    & @ {}
    & ! ::s1s "Slot 1" @ A ! ::a1p + -command "pins In 1" ! ::a1m - -command "pins Out 1" @ B @ ::b1p + @ ::b1m -
    & ! ::s2s "Slot 2" @ A ! ::a2p + -command "pins In 2" ! ::a2m - -command "pins Out 2" @ B @ ::b2p + @ ::b2m -
    & ! ::s3s "Slot 3" @ A ! ::a3p + -command "pins In 3" ! ::a3m - -command "pins Out 3" @ B @ ::b3p + @ ::b3m -
    & ! ::s4s "Slot 4" @ A ! ::a4p + -command "pins In 4" ! ::a4m - -command "pins Out 4" @ B @ ::b4p + @ ::b4m -
    & ! Empty row { 
		    . -label.width 8
		    @ ::load Loaded @ ::enga Engage @ ::fram Frame
		} - - - - -

		
    & @ {}

    & @ Axis   @ ::alop Arm 	   - -           @ ::tlop Tilt	     - -
    & @ Actual = gratingArmActual >> - - = gratingTiltActual  >> - -
    & @ Limits @ ::apl +     @ ::aml - x @ ::gpl +          @ ::gml - x
    & ! ::obrk Brake -width 5 ! ::abrk "Held" -command "brake Arm" - - ! ::tbrk "Held" -command "brake Tilt" - -
    & @ {}

    & x ! Go -command "move gratingArm  1" = gratingArm1  >> -
        ! Go -command "move gratingTilt 1" = gratingTilt1 >> -
    & x ! Go -command "move gratingArm  2" = gratingArm2  >> -
        ! Go -command "move gratingTilt 2" = gratingTilt2 >> -
    & @ {}

}

proc home   { args } { msg_cmd PMACBINO "grating-changer home"        180000 }
proc slot-1 { args } { msg_cmd PMACBINO "grating-changer select slot1" 90000 }
proc slot-2 { args } { msg_cmd PMACBINO "grating-changer select slot2" 90000 }
proc slot-3 { args } { msg_cmd PMACBINO "grating-changer select slot3" 90000 }
proc slot-4 { args } { msg_cmd PMACBINO "grating-changer select slot4" 90000 }
proc empty  { args } { msg_cmd PMACBINO "grating-changer select empty" 90000 }

proc setslot { args } {
	msg_cmd PMACBINO "grating-changer current $::grating"
}

    set  incolors { green  yellow }
    set outcolors { red    yellow }

    proc slotpins { slot x io colors args } {
	upvar #0 gratingslot${slot}Pins$io pins

	[set ::a$slot$x] configure -background [lindex $colors [expr !!($pins & 1)]]
	[set ::b$slot$x] configure -background [lindex $colors [expr !!($pins & 2)]]
    }

    proc slotframe { slot args } {
	upvar #0 gratingslot${slot}Frame frame

	[set ::s${slot}s] configure -background [lindex { yellow green } [expr !!($frame & 1)]]
    }
    proc limit { var w { colors { green red } } { text {} } args } {
	[set ::$w] configure -background [lindex $colors [set ::$var]]
	if { $text ne {} } {
	    [set ::$w] configure -text [lindex $text [set ::$var]]
	}
    }


    proc move { cs var } {
	msg_cmd PMACBINO "$cs [set ::$cs$var]" 30000
    }

    proc brake { { which Override } } {
	switch $which {
	    Override {	set value [expr !$::BrakeOverride]
			set ::BrakeOverride $value
			msg_set PMACBINO BrakeOverride $value
	    }
	    default  {	set value [expr ![set ::grating${which}AxisBrake]]
			set ::grating${which}AxisBrake $value
			msg_set PMACBINO grating${which}AxisBrake $value
	    }
        }
    }

    set gratingArmHomed 0
    set gratingTiltHomed 0

    proc homed { args } {
	set ::homed [expr $::gratingArmHomed && $::gratingTiltHomed]
    }

    trace variable homed w "limit homed home { red green } { {Run Home} {Homed} }"

puts Here
    msg_client PMACBINO
puts There

    msg_subscribe PMACBINO grating		  grating
    msg_subscribe PMACBINO gratingArmAxisActual	  gratingArmActual
    msg_subscribe PMACBINO gratingTiltAxisActual  gratingTiltActual
    msg_subscribe PMACBINO gratingArmAxisTaget	  gratingArmTaget
    msg_subscribe PMACBINO gratingTiltAxisTaget	  gratingTiltTaget

    msg_subscribe PMACBINO gratingArmAxisHomed	  gratingArmHomed	{ homed }
    msg_subscribe PMACBINO gratingTiltAxisHomed	  gratingTiltHomed	{ homed }

    msg_subscribe PMACBINO gratingslot1PinsAreOut  gratingslot1PinsAreOut "slotpins 1 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot2PinsAreOut  gratingslot2PinsAreOut "slotpins 2 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot3PinsAreOut  gratingslot3PinsAreOut "slotpins 3 m AreOut [list $outcolors]"
    msg_subscribe PMACBINO gratingslot4PinsAreOut  gratingslot4PinsAreOut "slotpins 4 m AreOut [list $outcolors]"

    msg_subscribe PMACBINO gratingslot1PinsAreIn   gratingslot1PinsAreIn  "slotpins 1 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot2PinsAreIn   gratingslot2PinsAreIn  "slotpins 2 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot3PinsAreIn   gratingslot3PinsAreIn  "slotpins 3 p AreIn   [list $incolors]"
    msg_subscribe PMACBINO gratingslot4PinsAreIn   gratingslot4PinsAreIn  "slotpins 4 p AreIn   [list $incolors]"

    msg_subscribe PMACBINO gratingslot1Frame   gratingslot1Frame    "slotframe 1"
    msg_subscribe PMACBINO gratingslot2Frame   gratingslot2Frame    "slotframe 2"
    msg_subscribe PMACBINO gratingslot3Frame   gratingslot3Frame    "slotframe 3"
    msg_subscribe PMACBINO gratingslot4Frame   gratingslot4Frame    "slotframe 4"

    msg_subscribe PMACBINO gratingArmAxisPLimit    gratingArmPLimit   "limit gratingArmPLimit      apl { green red } {}"
    msg_subscribe PMACBINO gratingArmAxisMLimit    gratingArmMLimit   "limit gratingArmMLimit      aml { green red } {}"
    msg_subscribe PMACBINO gratingTiltAxisPLimit   gratingTiltPLimit  "limit gratingTiltPLimit     gpl { green red } {}"
    msg_subscribe PMACBINO gratingTiltAxisMLimit   gratingTiltMLimit  "limit gratingTiltMLimit     gml { green red } {}"

    msg_subscribe PMACBINO gratingArmLoad      gratingArmLoad         "limit gratingArmLoad       load { red green } {}"
    msg_subscribe PMACBINO gratingArmEngage    gratingArmEngage       "limit gratingArmEngage     enga { red green } {}"
    msg_subscribe PMACBINO gratingFramePresent gratingFramePresent    "limit gratingFramePresent  fram { red green } {}"

    msg_subscribe PMACBINO gratingTiltAxisOLop	gratingTiltOLop	      "limit gratingTiltOLop      tlop { green red } {}"
    msg_subscribe PMACBINO gratingArmAxisOLop	gratingArmOLop	      "limit gratingArmOLop       alop { green red } {}"

    msg_subscribe PMACBINO gratingArmAxisBrake	gratingArmAxisBrake   "limit gratingArmAxisBrake  abrk { green yellow } { Held Free }"
    msg_subscribe PMACBINO gratingTiltAxisBrake	gratingTiltAxisBrake  "limit gratingTiltAxisBrake tbrk { green yellow } { Held Free }"

    msg_subscribe PMACBINO BrakeOverride	BrakeOverride         "limit BrakeOverride obrk { green yellow } { Brake Over }"

