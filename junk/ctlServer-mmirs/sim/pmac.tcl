# Load the common pmac-comm simulation file.
source sim/common.tcl

# TODO: This code assumes 4 axes.
# TODO: This code must be tested.

# Upload the pmac motor definitions, etc. This is necessary to command
# the PMAC to not move motors, but to copy the commanded position into
# the current position registers - simulating motion.
::pmacIO::upload {
	; Servo loop command output to open memory register
	;
	;i102=$78200
	;i202=$78208
	;i302=$78210
	;i402=$78218
	
	; Set up the encoder table for integrating the commanded output.
	;
	;wy$3501,$578200,0,$578208,0,$578210,0,$578218,0,0
	
	; Tell the feedback to come from the new entries in the encoder table
	; past the default entries.
	;
	;i103=$3502
	;i104=$3502
	;i203=$3504
	;i204=$3504
	;i303=$3506
	;i304=$3506
	;i403=$3508
	;i404=$3508
	
	; Disable limits
	;
	;i125=$02C000
	;i225=$02C000
	;i325=$02C000
	;i425=$02C000
	
	; These are the same for all motors?
	;
	; Set up servo loop gain
	;
	;i130=5000
	;i131=0
	;i132=140
	;i133=0
	;i134=0
	;i135=0
	
	;i230=5000
	;i231=0
	;i232=140
	;i233=0
	;i234=0
	;i235=0
	
	;i330=5000
	;i331=0
	;i332=140
	;i333=0
	;i334=0
	;i335=0
	
	;i430=5000
	;i431=0
	;i432=140
	;i433=0
	;i434=0
	;i435=0
	
	;#1homez
	;#2homez
	;#3homez
	;#4homez
}
