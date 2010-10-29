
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

	# Load pmac variables.
	source pmacVars.tcl

	# Load axis definitions.
	source axisDefs.tcl

	# Load macros used in defining PMAC programs.
	source preprocess/macros.tcl

	# Load code for interpreting PMAC programs.
	source preprocess/interpret.tcl

	# Load code for decrypting move tags into counts.
	source preprocess/moveLookup.tcl

	#=======================================================#
	# RUN CODE
	#=======================================================#

	# Load the setup definitions.
	source $::setupDir/${::setup}.conf
	set definition [set [string toupper $::setup]]

	config $::setup $definition
	pcode  $::setupDir/ $::progDir
	runlst $definition
}
