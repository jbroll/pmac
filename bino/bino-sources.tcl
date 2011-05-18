namespace eval preprocess {
	source                      setup/default.setup
	source               setup/filterElevAxis.setup
	source                setup/filterArmAxis.setup
	source                 setup/maskElevAxis.setup
	source                  setup/maskArmAxis.setup
	source             setup/grating1TiltAxis.setup
	source              setup/grating1ArmAxis.setup
	source             setup/grating2TiltAxis.setup
	source              setup/grating2ArmAxis.setup
	source                         setup/wfsX.setup
	source                         setup/wfsY.setup
	source                     setup/wfsFocus.setup
	source                      setup/guide1X.setup
	source                  setup/guide1Focus.setup
	source                      setup/guide2X.setup
	source                  setup/guide2Focus.setup
	source                      setup/guideSX.setup
	source                  setup/guideSFocus.setup
	source                 setup/s1largeBlade.setup
	source                 setup/s1smallBlade.setup
	source                 setup/s2largeBlade.setup
	source                 setup/s2smallBlade.setup

	source plc.pcode
}
