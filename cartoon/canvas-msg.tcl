
namespace eval canvas-msg {
    proc canvasitem-setcoords-x { c id name indx op } { upvar $name value;  canvas::amov $c $id $value - - }
    proc canvasitem-setcoords-y { c id name indx op } { upvar $name value;  canvas::amov $c $id - $value - }
    proc canvasitem-setcoords-r { c id name indx op } { upvar $name value;  canvas::amov $c $id - - $value }
    proc canvasitem-setcoords-size { c id name indx op } {
	upvar $name value;  canvas::size $c $id {*}$value
    }
    proc canvasitem-setcoords-coords { c id name indx op } {
	upvar $name value;  canvas::coords $c $id $value
    }
    proc canvasitem-setoption   { c id option name indx op } {
	upvar $name value;  $c itemconfigure $id $option $value
    }

    proc canvasitem-coords { c id axis   value } {
	    trace variable ::$value w [namespace code [list canvasitem-setcoords-$axis $c $id]]
    }
    proc canvasitem-option { c id option value } {
	    trace variable ::$value w [namespace code [list canvasitem-setoption $c $id $option]]
    }
    proc canvasitem-msgcoords { c id axis   server value } {
	    msg_subscribe $server $value $value [namespace code [list canvasitem-setcoords-$axis $c $id]]
    }
    proc canvasitem-msgoption { c id option server value } {
	    msg_subscribe $server $value $value [namespace code [list canvasitem-setoption $c $id $option]]
    }

    proc canvasitem-msgshape  { c type axes args } {
	set argv {}
	set body {}
	set axis  0
	set option [lindex $axes $axis]

	set subs {}
	foreach arg $args {
	    puts "Process arg: $arg"
	    switch -regexp $arg {
	     -rot { set option r }
	     ^-.*   { set option $arg }
	     {^[^ ]*\:.*\,[^ ]*$} {
		foreach { server name value } [split $arg {[ :,]}] break
		set arg $value

		puts "Parsed : $server $name $value : $option"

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
	    puts "Subs: $server $value $option : $type"

	    switch -glob $option {
		 -*      { set type option }
		 default { set type coords }
	    }
	    switch $server {
	     {}      { canvasitem-$type    $c $id $option $value         }
	     default { canvasitem-msg$type $c $id $option $server $value }
	    }
	}

	return $id
    }

    proc poly { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c poly { x y coords } {*}$args] }
    proc rect { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c rect { x y size } {*}$args] }
    proc oval { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c oval { x y size } {*}$args] }
    proc ngon { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c ngon { x y size } {*}$args] }
    proc txti { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c txti { x y -text } {*}$args] }
    proc csys { c args } { uplevel [list canvas-msg::canvasitem-msgshape $c csys { x y } {*}$args] }


    namespace export poly rect oval txti ngon csys
}
