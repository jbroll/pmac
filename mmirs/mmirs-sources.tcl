namespace eval preprocess {
	source                          ./default.setup
	source                      ./dekkerWheel.setup
	source                         ./mosWheel.setup
	source                     ./filter1Wheel.setup
	source                     ./filter2Wheel.setup
	source                       ./grismWheel.setup
	source                     ./pickoffStage.setup
	source                           ./wfsg1X.setup
	source                           ./wfsg1Y.setup
	source                      ./wfsg1Select.setup
	source                       ./wfsg1Focus.setup
	source                        ./gateValve.setup
	source                         ./focusCam.setup
	source                           ./wfsg2X.setup
	source                           ./wfsg2Y.setup
	source                      ./wfsg2Select.setup
	source                       ./wfsg2Focus.setup

	source plcs.pcode
	source programs.pcode
	source detmove.pcode
}
