
source  comm.tcl
package provide preprocess 1.0

namespace eval preprocess {
	namespace export {[a-z]*}

	#=======================================================#
	# GLOBAL SETTINGS                                       #
	#=======================================================#

	variable runList  { }
	variable srcList  { }

	variable  axisPool
	array set axisPool {
		linear {X Y Z}
		rotary {A B C}
	}
	set ::PMAC_CODE ""

	#=======================================================#
	# PROCEDURES                                            #
	#=======================================================#

	source pmacVars.tcl
	source axisDefs.tcl

	source preprocess/macros.tcl
	source preprocess/interpret.tcl
	source preprocess/moveLookup.tcl


	#=======================================================#
	# RUN CODE
	#=======================================================#

	# Load the setup definitions.
	#
	source $::setupDir/${::setup}.conf
	set definition [set [string toupper $::setup]]

	config $::setup $definition
	pcode  $::setupDir/ $::progDir
	runlst $definition
}
