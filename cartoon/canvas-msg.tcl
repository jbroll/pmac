# Overlay a msg server subscription mini language on the options of the 
# canvas items.  If an item is specified as:
#
#	-option server:name,default
# fex:  -text PMACMMIRS:wfsg1XActual,0.0
#
#
# If the "server" part of the option spec is left blank (The value begins
# with a leading ":") the option will be bound to the global variable
# "name".  X, Y position, item coordinate geometry and configuration
# options may all be bound to global variables and subscribed msg values.
#
# a subscription to the named value of the server is established and the
# msg_subscribe call back code is set up to change the option to the value
# published by the server.  Often the value of the variable on the server
# will not map directly to the value necessary for setting the option.  A
# syntax is provided to allow the value to be mapped by indexing a list "@",
# looking in an array "%" or calling a proc "!".
#
#    server:name@lookup,0
#
# This will cause the option to the set to the value obtained by indexing
# the global variable "lookup" as a list with the value from server:name.
#
#
# 
namespace eval canvas-msg {
    proc canvasitem-setcoords-x { c id action data name indx op } { upvar $name value;  canvas::amov $c $id [$action $value $data] - -; canvas::draw $c $id }
    proc canvasitem-setcoords-y { c id action data name indx op } { upvar $name value;  canvas::amov $c $id - [$action $value $data] -; canvas::draw $c $id }
    proc canvasitem-setcoords-r { c id action data name indx op } { upvar $name value;  canvas::amov $c $id - - [$action $value $data]; canvas::draw $c $id }
    proc canvasitem-setcoords-size { c id action data name indx op } {
	upvar $name value;  canvas::size $c $id {*}[action $value $data]
    }
    proc canvasitem-setcoords-coords { c id action data name indx op } {
	upvar $name value;  canvas::coords $c $id [$action $value $data]; canvas::draw $c $id
    }
    proc canvasitem-setoption   { c id option action data name indx op } {
	upvar $name value
	$c itemconfigure $id $option [$action $value $data]
    }

    proc canvasitem-msgbind { c id type option server value } {
	set action echo
	set data   {}
	switch -glob $value {
	    *@* { set action indx;  foreach { value data } [split $value @] break }
	    *!* { set action xxec;  foreach { value data } [split $value !] break }
	    *%* { set action hash;  foreach { value data } [split $value %] break }
	}
	switch $type {
	 coords {
	    if { $server eq {} } {
		     trace variable ::$value w      [namespace code [list canvasitem-setcoords-$option $c $id         $action $data]]
	    } else {
	        msg_subscribe $server $value $value [namespace code [list canvasitem-setcoords-$option $c $id         $action $data]] .1
	    }
	 }
	 option {
	    if { $server eq {} } {
		     trace variable ::$value w      [namespace code [list canvasitem-setoption         $c $id $option $action $data]]
	    } else {
	        msg_subscribe $server $value $value [namespace code [list canvasitem-setoption         $c $id $option $action $data]] .1
	    }
	 }
	}
    }

    proc echo { value data } { return $value }
    proc indx { value data } { return [lindex [set ::${data}] $value] }
    proc hash { value data } { 
	try { set reply [set ::${data}($value)] 
	} on error message {
	      set reply [set ::${data}(default)]
	}

	return $reply
    }
    proc xxec { value data } { return [{*}${data} $value] }


    proc canvasitem-msgshape  { c type axes args } {
	set argv {}
	set body {}
	set axis  0
	set option [lindex $axes $axis]

	set subs {}
	foreach arg $args {
	    switch -regexp $arg {
	     -rot { set option r }
	     ^-[^0-9].*   { set option $arg }
	     {^[^ ]*\:.*\,[^ ]*$} {
		foreach { server name value } [split $arg {[ :,]}] break
		set arg $value

		lappend subs $server $name $option

		incr axis
		set   option [lindex $axes $axis]
	     }
	     default {
		incr axis
		set option [lindex $axes $axis]
	     }
	    }

	    lappend argv $arg
	}

	set id [uplevel [list canvas::$type $c {*}$argv] {*}$body]

	foreach { server value option } $subs {
	    switch -glob $option {
		 -*      { set type option }
		 default { set type coords }
	    }
	    canvasitem-msgbind $c $id $type $option $server $value
	}

	return $id
    }

    proc line { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c line { x y coords } {*}$args] }
    proc poly { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c poly { x y coords } {*}$args] }
    proc rect { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c rect { x y size } {*}$args] }
    proc oval { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c oval { x y size } {*}$args] }
    proc arc  { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c arc  { x y size } {*}$args] }
    proc ngon { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c ngon { x y size } {*}$args] }
    proc txti { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c txti { x y -text } {*}$args] }
    proc csys { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c csys { x y } {*}$args] }

    namespace export line poly rect oval arc ngon txti csys 
}
