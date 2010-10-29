
# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
proc StrStr {str start end} {
	set pBegin [string first $start $str]
	set pStr   [string range $str $pBegin end]
	set pEnd   [string first $end $pStr]
	set pStr   [string range $pStr 0 [expr $pEnd + 5]]

	return $pStr
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV unmap {Var} {

	if {[catch {set value [preprocess::$Var]}]
	&&  [catch {set value [set         $Var]}]} {
		set value "Error: $Var not defined."
	}

	return $value
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV listprog {Prog} {

	if {[catch {set value [preprocess::$Prog]}]} {
		return "Error: $Prog not defined."
	} else {
		set pc [${createComm::setupName}::StrStr \
			$::PMAC_CODE "open program $value" close]
		return "$pc\nEOF"
	}
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - #
msg_srvproc $PSERV listplc {PLC} {

	if {[catch {set value [preprocess::$PLC]}]} {
		return "Error: $PLC not defined."
	} else {
		set pc [${createComm::setupName}::StrStr \
			$::PMAC_CODE "open plc $value" close]
		return "$pc\nEOF"
	}
}
