# Load the common pmac-comm simulation file.
source sim/common.tcl

# TODO: This code assumes 6 axes.

# Upload the pmac motor definitions, etc. This is only necessary if the
# PMAC has been misconfigured or configured to simulate motion.
#::pmacIO::upload {
#	; ENCODER CONVERSION TABLE
#	;    The encoder conversion table implemented with variables I8000 to
#	;    I8191 does the initial processing of the real or simulated
#	;    feedback registers. The default conversion table in Turbo
#	;    PMAC processes encoder channels with timer-based 1/T sub-count
#	;    interpolation, in its first ten entries.
#	;
#	;i8000=$78200
#	;i8001=$78208
#	;i8002=$78210
#	;i8003=$78218
#	;i8004=$78300
#	;i8005=$78308
#	;i8006=0
#	
#	; COMMAND OUTPUT
#	;    Ixx02 instructs Turbo PMAC where to place its output command
#	;    value(s) for Motor xx by specifying the address of the register
#	;    (or the first register if multiple outputs are used).
#	;
#	;i102=$78202
#	;i202=$7820A
#	;i302=$78212
#	;i402=$7821A
#	;i502=$78302
#	;i602=$7830A
#	
#	; POSITION/VELOCITY LOOP FEEDBACK
#	;    Ixx03 specifies the address of the register Turbo PMAC reads
#	;    for the ongoing position-loop feedback for the motor. This is
#	;    the address of a processed feedback data register in the
#	;    encoder conversion table. Ixx04 specifies the address of the
#	;    register Turbo PMAC reads for the velocity-loop feedback for
#	;    the motor. It works just like Ixx03, and contains the same
#	;    address as Ixx03 unless dual feedback is used for the motor.
#	;
#	;i103=@i8000 i104=@i8000
#	;i203=@i8001 i204=@i8001
#	;i303=@i8002 i304=@i8002
#	;i403=@i8003 i404=@i8003
#	;i503=@i8004 i504=@i8004
#	;i603=@i8005 i604=@i8005
#	
#	; FLAGS
#	;    Ixx25, and possibly Ixx42 and Ixx43, specify the addresses of
#	;    the registers Turbo PMAC uses for its flag information for
#	;    Motor xx. If Ixx42 and Ixx43 are set to the default value of 0,
#	;    Ixx25 sets the address of all three sets of flags.
#	;
#	;i125=$78200 i142=$0 i143=$0
#	;i225=$78208 i242=$0 i243=$0
#	;i325=$78210 i342=$0 i343=$0
#	;i425=$78218 i442=$0 i443=$0
#	;i525=$78300 i542=$0 i543=$0
#	;i625=$78308 i642=$0 i643=$0
#}
